class_name Puesto
extends Node3D
## Puesto de manejo para la camara interior: tablero con agujas, volante que gira, parantes, techo, asientos, espejos, capo y parabrisas con gotas y limpiaparabrisas.
## Reemplaza a la carroceria vista desde adentro en los autos cuyo modelo no trae interior propio. Se arma una vez, alrededor de los ojos del conductor.

enum { PLASTICO, CUERO, TECHO, METAL, RELOJES, PANTALLA, PINTURA, ESPEJO, TELA, MADERA }

var volante: Node3D
var baja := 0.05      ## cuanto hay que bajar la carroceria que da sombra para que no raye el capo
var mat: ShaderMaterial
var vidrio: ShaderMaterial
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _u := PackedVector2Array()
var _t := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


static func crear(cfg: VehicleConfig, carroceria: Array[MeshInstance3D], pintura: Color) -> Puesto:
	var p := Puesto.new()
	p.mat = ShaderMaterial.new()
	p.mat.shader = preload("res://shaders/puesto.gdshader")
	p.mat.set_shader_parameter("pintura", pintura)
	p.vidrio = ShaderMaterial.new()
	p.vidrio.shader = preload("res://shaders/puesto_vidrio.gdshader")
	p._arma(cfg, carroceria)
	return p


## Para los autos con interior propio: solo los relojes, el mapa y los tres espejos, puestos sobre los del modelo.
static func crear_propia(cfg: VehicleConfig, d: Dictionary, pintura: Color) -> Puesto:
	var p := Puesto.new()
	p.mat = ShaderMaterial.new()
	p.mat.shader = preload("res://shaders/puesto.gdshader")
	p.mat.set_shader_parameter("pintura", pintura)
	p._largo = cfg.size.z
	var re: Array = d.relojes
	p._plano(re[0], re[1], Basis(Vector3.RIGHT, -deg_to_rad(re[2])), RELOJES, Color(0.01, 0.01, 0.012), 0.7)
	var ma: Array = d.mapa
	var b := Basis(Vector3.UP, d.giro) * Basis(Vector3.RIGHT, -deg_to_rad(ma[2]))
	if d.has("marco"):
		p._caja(ma[0] - b.z * 0.007, Vector3(ma[1].x + 0.014, ma[1].y + 0.014, 0.012), b, PLASTICO, Color(0.012, 0.012, 0.014), 0.8)
		p._caja(ma[0] - b.y * (ma[1].y * 0.5 + 0.02) - b.z * 0.012, Vector3(0.05, 0.06, 0.010), b, PLASTICO, Color(0.012, 0.012, 0.014), 0.6)
	p._plano(ma[0], ma[1], b, PANTALLA, Color(0.02, 0.02, 0.03), 0.9)
	p._razon = ma[1].x / ma[1].y
	p.mat.set_shader_parameter("razon", p._razon)
	var es: Array = d.espejo
	var la: Array = d.lados
	for k in 3:
		var de := p._t.size()
		if k == 0: p._plano(es[0], es[1], Basis(Vector3.UP, es[3]) * Basis(Vector3.RIGHT, -deg_to_rad(es[2])), ESPEJO, Color(0.75, 0.80, 0.85), 1.0)
		else:
			var s := -1.0 if k == 1 else 1.0
			p._plano(la[0] * Vector3(s, 1, 1), la[1], Basis(Vector3.UP, -s * la[3]) * Basis(Vector3.RIGHT, -deg_to_rad(la[2])), ESPEJO, Color(0.75, 0.80, 0.85), 1.0)
		for q in range(de, p._t.size()): p._t[q].y = k + 1.0
	p._afuera = la[0]
	p._suelta(p, p.mat)
	p._colgante(es[0] + Vector3(0, -(es[1] as Vector2).y * 0.5 + 0.022, 0.006), 0.035)
	return p


## El mapa de la pantalla es el de verdad: el mismo minimapa del juego, dibujado cada varios cuadros en una vista chica.
var _razon := 0.245 / 0.135
var _mapa: CityMap
var _vmapa: SubViewport
func _navega() -> void:
	if _mapa == null:
		var w := get_parent()
		while w and not w is OpenWorld: w = w.get_parent()
		if w == null: return
		_vmapa = SubViewport.new()
		_vmapa.size = Vector2i(int(192 * _razon), 192)
		_vmapa.disable_3d = true
		_vmapa.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_vmapa)
		_mapa = CityMap.new()
		_mapa.world = w
		_mapa.scale_px = 0.75
		_mapa.size = _vmapa.size
		_mapa.process_mode = Node.PROCESS_MODE_DISABLED
		_vmapa.add_child(_mapa)
		mat.set_shader_parameter("mapa_tex", _vmapa.get_texture())
		mat.set_shader_parameter("hay_mapa", 1.0)
	_mapa._process(1.0)
	_vmapa.render_target_update_mode = SubViewport.UPDATE_ONCE


func marca(vel: float, rpm: float, tope: float, cambio: int, luces: bool) -> void:
	mat.set_shader_parameter("vel", vel)
	mat.set_shader_parameter("rpm", clampf(rpm / maxf(tope, 1.0), 0.0, 1.08))
	mat.set_shader_parameter("cambio", cambio)
	mat.set_shader_parameter("luces", 1.0 if luces else 0.0)


## Espejo del medio con el transito de verdad: una segunda camara detras del auto, chica y de a ratos. Desde el nivel Medio: dibuja la calle otra vez.
var _vp: SubViewport
var _ojo: Camera3D
var _cuadro := 0
var _largo := 4.0
var _lados: Array = []            ## [vista, camara] de los espejos de afuera, izquierdo y derecho
var _afuera := Vector3.ZERO       ## donde esta el espejo de afuera, sin el signo del lado
var hojas := 0.0                  ## hojas trabadas contra el parabrisas al subir
var _aire := 0.0
var _barre := 0.0


## Hojas del parabrisas: el aire de la marcha las va soltando y la escobilla las corre.
func sopla(dt: float, vel: float, mojado: float) -> void:
	if hojas <= 0.0: return
	_aire = minf(_aire + dt * smoothstep(5.0, 22.0, absf(vel)) * 0.35, 1.0)
	if mojado > 0.05: _barre = minf(_barre + dt * 0.45, 1.2)
	vidrio.set_shader_parameter("hojas", hojas)
	vidrio.set_shader_parameter("aire", _aire)
	vidrio.set_shader_parameter("barre", _barre)
	vidrio.set_shader_parameter("marcha", absf(vel))
	if _aire >= 1.0 and _barre >= 1.2: hojas = 0.0


## Un golpe fuerte de frente astilla el vidrio. `x`: hacia que lado pego.
func astilla(x: float, k: float) -> void:
	vidrio.set_shader_parameter("grieta", Vector3(x, 0.16, k))
func _process(_dt: float) -> void:
	_cuadro += 1
	if _cuadro % 6 == 2 and is_visible_in_tree(): _navega()
	var va := is_visible_in_tree() and GraphicsSettings.level >= 1 and bool(SaveSystem.setting("mirrors")) and get_viewport().get_camera_3d() != null
	if va and _vp == null:
		_vp = SubViewport.new()
		_vp.size = Vector2i(444, 100)
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vp.positional_shadow_atlas_size = 0
		_igual(_vp)
		add_child(_vp)
		_vp.world_3d = get_world_3d()
		_ojo = Camera3D.new()
		_ojo.fov = 15.0
		_ojo.far = 260.0
		_ojo.cull_mask = 0xFFFFF & ~4
		_vp.add_child(_ojo)
		mat.set_shader_parameter("atras", _vp.get_texture())
		for l: String in ["i", "d"]:      # y los de afuera: cada uno mira hacia atras por su lado
			var q := SubViewport.new()
			q.size = Vector2i(236, 148)
			q.render_target_update_mode = SubViewport.UPDATE_DISABLED
			q.positional_shadow_atlas_size = 0
			_igual(q)
			add_child(q)
			q.world_3d = get_world_3d()
			var o := Camera3D.new()
			o.fov = 24.0
			o.far = 200.0
			o.cull_mask = _ojo.cull_mask
			q.add_child(o)
			_lados.append([q, o])
			mat.set_shader_parameter("atras_" + l, q.get_texture())
	if _vp == null: return
	mat.set_shader_parameter("hay_atras", float(va))
	var cada: int = [8, 6, 4, 2][GraphicsSettings.level]      # en los niveles bajos el espejo se refresca menos veces
	if va and _cuadro % 24 == 2 or va and _aire_atras == null: _ambiente()
	if va and _cuadro % (cada * 2) == 1:      # se turnan: nunca se dibuja mas de una vista extra por cuadro
		var k := (_cuadro / (cada * 2)) % 2
		var s := -1.0 if k == 0 else 1.0
		var xa := get_parent_node_3d().get_global_transform_interpolated()
		(_lados[k][1] as Camera3D).global_transform = xa * Transform3D(Basis(Vector3.UP, PI + s * 0.20) * Basis(Vector3.RIGHT, -0.06), Vector3(s * _afuera.x, _afuera.y, _afuera.z))
		(_lados[k][0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	if va and _cuadro % cada == 0:
		_ojo.far = 260.0 if cada == 2 else 140.0
		var xf := get_parent_node_3d().get_global_transform_interpolated()
		_ojo.global_transform = xf * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.02), Vector3(0, 1.25, _largo * 0.5 + 0.15))
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## El mismo aire que afuera pero sin resplandor, que en una vista tan chica no tiene donde achicarse.
var _aire_atras: Environment
var _props: PackedStringArray = []
func _ambiente() -> void:
	var de := get_world_3d().environment
	if de == null: return
	if _aire_atras == null:
		_aire_atras = de.duplicate()
		_aire_atras.glow_enabled = false
		for p: Dictionary in de.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_STORAGE and not String(p.name).begins_with("glow") and not String(p.name).begins_with("resource"): _props.append(p.name)
		_ojo.environment = _aire_atras
		for l: Array in _lados: (l[1] as Camera3D).environment = _aire_atras
	for n: String in _props:
		var x: Variant = de.get(n)
		if _aire_atras.get(n) != x: _aire_atras.set(n, x)


## Mismo formato que la pantalla: si no, cada material se prepara de nuevo para el espejo (tirones y memoria).
func _igual(q: SubViewport) -> void:
	var p := get_tree().root
	q.msaa_3d = p.msaa_3d
	q.screen_space_aa = p.screen_space_aa
	q.use_hdr_2d = p.use_hdr_2d
	q.use_debanding = p.use_debanding
	q.scaling_3d_scale = 0.95      # distinto de 1: asi va por el mismo camino que la pantalla
	q.mesh_lod_threshold = maxf(p.mesh_lod_threshold, 2.0)


func _arma(cfg: VehicleConfig, carroceria: Array[MeshInstance3D]) -> void:
	var e := cfg.cockpit_camera
	_largo = cfg.size.z
	var w := clampf(cfg.size.x * 0.5 - 0.09, absf(e.x) + 0.30, 1.05)
	var negro := Color(0.030, 0.031, 0.034)
	var gris := Color(0.060, 0.061, 0.066)
	var claro := Color(0.40, 0.39, 0.37)
	# tablero: perfil (z, y) respecto de los ojos, de la base del parabrisas hacia abajo
	_perfil([Vector2(-1.02, -0.300), Vector2(-0.92, -0.285), Vector2(-0.78, -0.280), Vector2(-0.68, -0.288), Vector2(-0.635, -0.305), Vector2(-0.62, -0.330)], e, -w, w, PLASTICO, negro, 0.75)
	_perfil([Vector2(-0.62, -0.330), Vector2(-0.625, -0.36), Vector2(-0.64, -0.44)], e, -w, w, CUERO, gris, 0.55)
	_perfil([Vector2(-0.64, -0.44), Vector2(-0.62, -0.455), Vector2(-0.60, -0.50), Vector2(-0.64, -0.62), Vector2(-0.72, -0.78), Vector2(-0.80, -1.0)], e, -w, w, PLASTICO, negro, 0.4)
	_caja(Vector3(0, e.y - 0.437, e.z - 0.628), Vector3((w - 0.05) * 2.0, 0.007, 0.02), Basis.IDENTITY, METAL, Color(0.5, 0.5, 0.52), 0.6)
	# visera y reloj
	var r := Basis(Vector3.RIGHT, -0.42)
	_perfil([Vector2(-0.84, -0.283), Vector2(-0.72, -0.252), Vector2(-0.63, -0.243), Vector2(-0.580, -0.249), Vector2(-0.574, -0.256), Vector2(-0.580, -0.262), Vector2(-0.64, -0.268)], e, e.x - 0.205, e.x + 0.205, PLASTICO, negro, 0.8, 0.05)
	_plano(e + Vector3(0, -0.334, -0.603), Vector2(0.36, 0.145), r, RELOJES, Color(0.01, 0.01, 0.012), 0.7)
	# pantalla del medio, salidas de aire y palanca
	var cx := -e.x * 0.12
	var m := Vector3(cx, e.y, e.z)
	_caja(m + Vector3(0, -0.334, -0.612), Vector3(0.27, 0.165, 0.030), Basis(Vector3.RIGHT, -0.22), PLASTICO, Color(0.012, 0.012, 0.014), 0.8)
	_plano(m + Vector3(0, -0.332, -0.5945), Vector2(0.245, 0.135), Basis(Vector3.RIGHT, -0.22), PANTALLA, Color(0.02, 0.02, 0.03), 0.9)
	for x: float in [-w + 0.13, e.x + 0.27 if e.x < 0.0 else e.x - 0.27, w - 0.13]:
		var o := Vector3(x, e.y - 0.385, e.z - 0.628)
		_caja(o, Vector3(0.125, 0.072, 0.016), Basis.IDENTITY, METAL, Color(0.32, 0.32, 0.34), 0.7)
		_caja(o + Vector3(0, 0, 0.005), Vector3(0.113, 0.060, 0.012), Basis.IDENTITY, PLASTICO, Color(0.004, 0.004, 0.005), 0.4)
		for k in 4:
			_caja(o + Vector3(0, -0.021 + k * 0.014, 0.011), Vector3(0.109, 0.003, 0.010), Basis(Vector3.RIGHT, 0.5), PLASTICO, gris, 0.8)
	_caja(m + Vector3(0, -0.60, -0.42), Vector3(0.20, 0.16, 0.75), Basis(Vector3.RIGHT, 0.10), PLASTICO, negro, 0.45)
	_tubo([m + Vector3(0, -0.52, -0.40), m + Vector3(0, -0.41, -0.385)], [Vector2(0.011, 0.011), Vector2(0.010, 0.010)], METAL, Color(0.6, 0.6, 0.62), 0.6)
	_tubo([m + Vector3(0, -0.425, -0.387), m + Vector3(0, -0.405, -0.384), m + Vector3(0, -0.375, -0.380), m + Vector3(0, -0.362, -0.378)], [Vector2(0.012, 0.012), Vector2(0.024, 0.024), Vector2(0.024, 0.024), Vector2(0.006, 0.006)], CUERO, gris, 0.7)
	# parantes, marco del parabrisas y techo
	var yt := 0.262
	for s: float in [-1.0, 1.0]:
		var ab := Vector3(s * (w + 0.015), e.y - 0.30, e.z - 1.00)
		var ar := Vector3(s * (w - 0.13), e.y + yt, e.z - 0.40)
		_tubo([ab, ab.lerp(ar, 0.5) + Vector3(s * 0.012, 0.012, 0), ar, Vector3(s * (w - 0.145), e.y + yt + 0.02, e.z + 0.25), Vector3(s * (w - 0.145), e.y + yt, e.z + 1.05), Vector3(s * (w - 0.03), e.y - 0.26, e.z + 1.50)],
			[Vector2(0.040, 0.050), Vector2(0.034, 0.040), Vector2(0.040, 0.040), Vector2(0.040, 0.035), Vector2(0.05, 0.05), Vector2(0.09, 0.07)], TECHO, claro, 0.62)
		_tubo([Vector3(s * (w - 0.14), e.y + yt, e.z + 0.30), Vector3(s * (w - 0.01), e.y - 0.30, e.z + 0.24), Vector3(s * w, e.y - 0.8, e.z + 0.22)], [Vector2(0.050, 0.035), Vector2(0.075, 0.04), Vector2(0.09, 0.05)], TECHO, claro, 0.5)
		# puerta: apoyabrazos, tapizado y manija
		_puerta(e, s, w, negro, gris)
		# espejo de afuera
		var sp := Vector3(s * (w + 0.20), e.y - 0.235, e.z - 0.72)
		var gir := Basis(Vector3.UP, -s * 0.30)
		_elipse(sp + gir * Vector3(0, 0, -0.052), Vector3(0.112, 0.076, 0.068), gir, PINTURA, Color.WHITE, 0.9)
		_afuera = Vector3(absf(sp.x), sp.y, sp.z)
		var de := _t.size()
		_plano(sp + gir * Vector3(0, 0, 0.019), Vector2(0.185, 0.115), gir, ESPEJO, Color(0.75, 0.80, 0.85), 1.0)
		for k in range(de, _t.size()): _t[k].y = 2.0 if s < 0.0 else 3.0
		_tubo([sp + Vector3(-s * 0.08, -0.05, -0.03), Vector3(s * (w - 0.01), e.y - 0.31, e.z - 0.76)], [Vector2(0.022, 0.03), Vector2(0.026, 0.035)], PLASTICO, negro, 0.8)
	_perfil([Vector2(-0.425, yt - 0.020), Vector2(-0.41, yt - 0.028), Vector2(-0.36, yt - 0.010), Vector2(-0.10, yt + 0.030), Vector2(0.5, yt + 0.045), Vector2(1.10, yt + 0.005)], e, w - 0.12, -w + 0.12, TECHO, claro, 0.55)
	for s: float in [-1.0, 1.0]:
		_caja(Vector3(s * absf(e.x), e.y + yt - 0.022, e.z - 0.315), Vector3(0.34, 0.014, 0.15), Basis(Vector3.RIGHT, 0.10), TELA, claro * 0.9, 0.6)
	# espejo de adentro
	var em := Vector3(0, e.y + 0.150, e.z - 0.515)
	var gm := Basis(Vector3.UP, signf(e.x) * 0.32) * Basis(Vector3.RIGHT, 0.10)
	_elipse(em + gm * Vector3(0, 0, -0.012), Vector3(0.128, 0.036, 0.026), gm, PLASTICO, negro, 0.8)
	var antes := _t.size()
	_plano(em + gm * Vector3(0, 0, 0.0155), Vector2(0.222, 0.050), gm, ESPEJO, Color(0.75, 0.80, 0.85), 1.0)
	for k in range(antes, _t.size()): _t[k].y = 1.0
	_tubo([em + Vector3(0, 0.02, -0.02), Vector3(0, e.y + yt - 0.015, e.z - 0.46)], [Vector2(0.008, 0.008), Vector2(0.014, 0.014)], PLASTICO, negro, 0.7)
	# asientos (el propio no: la camara esta ahi), luneta
	_asiento(Vector3(-e.x, e.y - 0.62, e.z + 0.16), 0.25, gris)
	var bu := CabinaPropia.asiento(cfg)      # la de quien maneja: solo el almohadon, que el respaldo queda detras de los ojos
	_elipse(Vector3(e.x, e.y - 0.775, e.z - 0.02), Vector3(0.24, 0.085, 0.27), Basis.IDENTITY, CUERO, gris, 0.4, 0.35)
	var py: float = bu.piso
	_caja(Vector3(0, py - 0.01, e.z - 0.30), Vector3(w * 2.0, 0.02, 1.5), Basis.IDENTITY, TELA, negro * 1.3, 0.5)
	for x: float in [-0.13, 0.0, 0.12]:
		_caja(Vector3(e.x + x, py + 0.10, float(bu.pedal) - 0.05), Vector3(0.055, 0.11 if x < 0.1 else 0.17, 0.012), Basis(Vector3.RIGHT, -0.5), METAL, Color(0.30, 0.30, 0.32), 0.7)
	_asiento(Vector3(0, e.y - 0.62, e.z + 1.05), w - 0.10, gris)
	_perfil([Vector2(1.62, -0.24), Vector2(1.15, -0.22), Vector2(1.08, -0.30)], e, w, -w, TELA, negro, 0.5)
	_perfil([Vector2(-0.80, -1.0), Vector2(0.0, -1.02), Vector2(1.2, -1.0)], e, w, -w, TELA, negro, 0.25)
	_capo(e, w, cfg, carroceria)
	_suelta(self, mat)
	# volante aparte: gira sobre su eje
	volante = Node3D.new()
	volante.transform = Transform3D(Basis(Vector3.RIGHT, -0.42), e + Vector3(0, -0.352, -0.475))
	add_child(volante)
	var aro: Array = []
	var gr: Array = []
	for k in 33:
		var a := TAU * k / 32.0
		aro.append(Vector3(sin(a) * 0.178, cos(a) * 0.178 * (0.965 if cos(a) < -0.5 else 1.0), 0))
		gr.append(Vector2(0.0145, 0.0155))
	_tubo(aro, gr, CUERO, negro * 1.3, 0.85)
	for a: float in [PI * 0.5, -PI * 0.5, PI]:
		var d := Vector3(sin(a), cos(a), 0)
		_tubo([d * 0.045 + Vector3(0, 0, -0.022), d * 0.110 + Vector3(0, 0, -0.012), d * 0.172], [Vector2(0.026, 0.008), Vector2(0.018, 0.007), Vector2(0.015, 0.007)], METAL, Color(0.42, 0.42, 0.44), 0.8)
	_elipse(Vector3(0, 0, -0.022), Vector3(0.068, 0.055, 0.026), Basis.IDENTITY, PLASTICO, negro, 0.85)
	_elipse(Vector3(0, 0, 0.0025), Vector3(0.016, 0.016, 0.004), Basis.IDENTITY, METAL, Color(0.7, 0.7, 0.72), 0.9)
	_suelta(volante, mat)
	_tubo([e + Vector3(0, -0.36, -0.50), e + Vector3(0, -0.42, -0.70)], [Vector2(0.045, 0.045), Vector2(0.055, 0.06)], PLASTICO, negro, 0.5)
	for s: float in [-1.0, 1.0]:      # palancas de giro y de limpiaparabrisas
		_tubo([e + Vector3(s * 0.04, -0.365, -0.535), e + Vector3(s * 0.155, -0.335, -0.530), e + Vector3(s * 0.185, -0.327, -0.528)], [Vector2(0.007, 0.006), Vector2(0.007, 0.008), Vector2(0.004, 0.005)], PLASTICO, negro, 0.7)
	_suelta(self, mat)
	# parabrisas: UV en metros desde el medio de la base
	var b0 := Vector3(0, e.y - 0.295, e.z - 1.035)
	var b1 := Vector3(0, e.y + yt, e.z - 0.43)
	var largo := b0.distance_to(b1)
	var nn := (b1 - b0).cross(Vector3.RIGHT).normalized() * -1.0
	var gajos := 12
	for k in gajos + 1:
		var f := k / float(gajos) * 2.0 - 1.0
		var comba := Vector3(0, 0, -0.085 * (1.0 - f * f))
		_pon(b0 + Vector3(f * (w + 0.02), 0, 0) + comba, nn, Vector2(f * (w + 0.02), 0), 0, Color.WHITE, 1.0)
		_pon(b1 + Vector3(f * (w - 0.12), 0, 0) + comba * 0.7, nn, Vector2(f * (w - 0.12), largo), 0, Color.WHITE, 1.0)
		if k: _cuad(_v.size() - 4, _v.size() - 2, _v.size() - 1, _v.size() - 3)
	_suelta(self, vidrio)
	# escobillas: la malla va acostada y la gira el sombreador, con la misma cuenta que limpia las gotas
	var dir := (b1 - b0).normalized()
	for q: Vector2 in [Vector2(-0.52, 0.0), Vector2(0.06, 0.0)]:
		var x0 := q.x * w / 0.8
		var pv := b0 + Vector3(x0, 0, -0.085 * (1.0 - pow(x0 / w, 2.0)) - 0.012)
		var mm := ShaderMaterial.new()
		mm.shader = preload("res://shaders/puesto_escobilla.gdshader")
		_caja(Vector3(0.24, 0, 0), Vector3(0.48, 0.012, 0.008), Basis.IDENTITY, PLASTICO, negro, 1.0)
		_caja(Vector3(0.335, 0, 0.007), Vector3(0.38, 0.016, 0.006), Basis.IDENTITY, PLASTICO, negro, 1.0)
		var mi := _suelta(self, mm)
		mi.transform = Transform3D(Basis(Vector3.RIGHT, dir, Vector3.RIGHT.cross(dir)), pv)
	vidrio.set_shader_parameter("ejes", Vector2(-0.52, 0.06) * w / 0.8)
	_colgante(em)


## Omamori colgado del espejo: se hamaca con lo que acelera, frena y dobla el auto.
var amuleto: Node3D
var _ang := Vector2.ZERO
var _vang := Vector2.ZERO
var _antes := Vector3.ZERO
func _colgante(em: Vector3, sube := 0.0) -> void:
	amuleto = Node3D.new()
	amuleto.position = em + Vector3(0, -0.026, 0.004)
	add_child(amuleto)
	_tubo([Vector3.ZERO, Vector3(0, sube - 0.055, 0)], [Vector2(0.0011, 0.0011), Vector2(0.0011, 0.0011)], TELA, Color(0.85, 0.80, 0.68), 0.9)
	_elipse(Vector3(0, sube - 0.060, 0), Vector3(0.006, 0.004, 0.004), Basis.IDENTITY, TELA, Color(0.85, 0.80, 0.68), 0.9)
	_caja(Vector3(0, sube - 0.087, 0), Vector3(0.030, 0.044, 0.006), Basis.IDENTITY, TELA, Color(0.46, 0.035, 0.050), 0.9)
	_caja(Vector3(0, sube - 0.066, 0), Vector3(0.024, 0.006, 0.0066), Basis.IDENTITY, TELA, Color(0.62, 0.46, 0.13), 0.9)
	_caja(Vector3(0, sube - 0.089, 0), Vector3(0.010, 0.028, 0.0068), Basis.IDENTITY, TELA, Color(0.80, 0.74, 0.60), 0.9)
	_suelta(amuleto, mat)


func hamaca(dt: float, v: Vector3) -> void:
	if amuleto == null or dt <= 0.0: return
	var a := (v - _antes) / dt
	_antes = v
	if a.length() > 60.0: return      # lo acaban de mover de lugar
	var g := global_basis.orthonormalized().inverse() * (a + Vector3(0, 9.8, 0))
	var quiere := Vector2(clampf(atan2(-g.z, g.y), -1.0, 1.0), clampf(atan2(g.x, g.y), -1.0, 1.0))
	_vang += ((quiere - _ang) * 95.0 - _vang * 1.5) * minf(dt, 0.033)
	_ang = (_ang + _vang * minf(dt, 0.033)).limit_length(1.1)
	amuleto.basis = Basis(Vector3.RIGHT, -_ang.x) * Basis(Vector3.BACK, _ang.y)


func _puerta(e: Vector3, s: float, w: float, negro: Color, gris: Color) -> void:
	var pts := [Vector2(w + 0.03, -0.300), Vector2(w - 0.005, -0.285), Vector2(w - 0.030, -0.300), Vector2(w - 0.035, -0.36), Vector2(w - 0.02, -0.46), Vector2(w - 0.085, -0.475), Vector2(w - 0.09, -0.50), Vector2(w - 0.02, -0.53), Vector2(w - 0.03, -0.95)]
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var n := Vector3(-s * (a.y - b.y), -(b.x - a.x), 0).normalized() if k else Vector3(0, 1, 0)
		var z0 := e.z - 0.95
		var z1 := e.z + 1.45
		var i0 := _v.size()
		var tipo := CUERO if k in [3, 4] else PLASTICO
		var ao := lerpf(0.75, 0.35, clampf((-a.y - 0.3) * 2.0, 0.0, 1.0))
		for q: Array in [[a, z0], [a, z1], [b, z1], [b, z0]]:
			_pon(Vector3(s * q[0].x, e.y + q[0].y, q[1]), n, Vector2(q[1], q[0].y), tipo, gris if tipo == CUERO else negro, ao)
		if s < 0.0: _cuad(i0, i0 + 1, i0 + 2, i0 + 3)
		else: _cuad(i0 + 3, i0 + 2, i0 + 1, i0)
	_tubo([Vector3(s * (w - 0.035), e.y - 0.395, e.z - 0.44), Vector3(s * (w - 0.065), e.y - 0.392, e.z - 0.41), Vector3(s * (w - 0.062), e.y - 0.392, e.z - 0.33), Vector3(s * (w - 0.035), e.y - 0.395, e.z - 0.31)], [Vector2(0.008, 0.012), Vector2(0.007, 0.012), Vector2(0.007, 0.011), Vector2(0.006, 0.008)], METAL, Color(0.6, 0.6, 0.62), 0.8)


func _asiento(p: Vector3, medio: float, c: Color) -> void:
	_elipse(p + Vector3(0, 0, -0.25), Vector3(medio, 0.09, 0.30), Basis.IDENTITY, CUERO, c, 0.4, 0.35)
	_elipse(p + Vector3(0, 0.30, 0.05), Vector3(medio, 0.33, 0.085), Basis(Vector3.RIGHT, 0.16), CUERO, c, 0.5, 0.35)
	for x: float in [0.0] if medio < 0.3 else [-medio * 0.6, medio * 0.6]:
		_elipse(p + Vector3(x, 0.72, 0.12), Vector3(0.125, 0.085, 0.055), Basis(Vector3.RIGHT, 0.10), CUERO, c, 0.6, 0.5)


## El capo sale de la carroceria de verdad: se mide el alto cada tantos centimetros.
func _capo(e: Vector3, w: float, cfg: VehicleConfig, carroceria: Array[MeshInstance3D]) -> void:
	var frente := -cfg.size.z * 0.5
	var z0 := e.z - 1.02
	if z0 - frente < 0.12:
		return
	var tm: Array = []
	for mi in carroceria:
		tm.append([mi.mesh.generate_triangle_mesh(), mi.transform.affine_inverse()])
	var nz := 16
	var nx := 18
	var alto := PackedFloat32Array()
	for iz in nz + 1:
		for ix in nx + 1:
			var x := (ix / float(nx) * 2.0 - 1.0) * (cfg.size.x * 0.5 - 0.03)
			var z := lerpf(z0, frente + 0.03, iz / float(nz))
			var y := -1.0
			for t: Array in tm:
				var inv: Transform3D = t[1]
				var o := inv * Vector3(x, e.y - 0.12, z)
				var h: Dictionary = (t[0] as TriangleMesh).intersect_ray(o, inv.basis * Vector3.DOWN) if t[0] else {}
				if not h.is_empty(): y = maxf(y, (inv.affine_inverse() * (h.position as Vector3)).y)
			alto.append(y)
	var techo := e.y - 0.300      # nada del capo sube por encima de la base del parabrisas
	var i0 := _v.size()
	var fila := nx + 1
	for iz in nz + 1:
		var tz := iz / float(nz)
		for ix in fila:
			var k := iz * fila + ix
			var y := alto[k]
			if y < e.y - 0.85: y = e.y - 0.36 - tz * 0.30      # sin dato
			baja = maxf(baja, y + 0.06 - techo)
			alto[k] = minf(y + 0.03, techo)      # apenas por encima: la chapa de verdad sigue dando sombra y si no se raya
	for pasada in 4:      # alisa los saltos del parabrisas, faros y guardabarros
		var b := alto.duplicate()
		for iz in range(1, nz):
			for ix in range(1, nx):
				var k := iz * fila + ix
				alto[k] = (b[k] * 2.0 + b[k - 1] + b[k + 1] + b[k - fila] + b[k + fila]) / 6.0
	for iz in nz + 1:
		for ix in fila:
			var k := iz * fila + ix
			var p := Vector3((ix / float(nx) * 2.0 - 1.0) * (cfg.size.x * 0.5 - 0.03), alto[k], lerpf(z0, frente + 0.03, iz / float(nz)))
			var dx := alto[k + (1 if ix < nx else 0)] - alto[k - (1 if ix > 0 else 0)]
			var dz := alto[k + (fila if iz < nz else 0)] - alto[k - (fila if iz > 0 else 0)]
			_pon(p, Vector3(-dx / (cfg.size.x / nx * 2.0), 1.0, dz / (absf(frente - z0) / nz * 2.0)).normalized(), Vector2(p.x, p.z), PINTURA, Color.WHITE, 1.0)
			if ix and iz: _cuad(i0 + k - fila - 1, i0 + k - 1, i0 + k, i0 + k - fila)


func _pon(p: Vector3, n: Vector3, uv: Vector2, tipo: int, c: Color, ao: float) -> void:
	_v.append(p); _n.append(n); _u.append(uv); _t.append(Vector2(tipo, 0)); _c.append(Color(c.r, c.g, c.b, ao))


func _cuad(a: int, b: int, c: int, d: int) -> void: _i.append_array([a, b, c, a, c, d])


func _perfil(pts: Array, e: Vector3, x0: float, x1: float, tipo: int, c: Color, ao: float, redondo := 0.0) -> void:
	var nn: Array[Vector3] = []
	for k in pts.size():
		var d: Vector2 = pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
		nn.append(Vector3(0, d.x, -d.y).normalized() * signf(x1 - x0))
	var col := 8 if redondo > 0.0 else 1
	var i0 := _v.size()
	var l := 0.0
	for k in pts.size():
		if k: l += (pts[k] as Vector2).distance_to(pts[k - 1])
		for j in col + 1:
			var f := j / float(col)
			var baja := redondo * pow(absf(f * 2.0 - 1.0), 4.0)
			var x := lerpf(x0, x1, f)
			_pon(Vector3(x, e.y + pts[k].y - baja, e.z + pts[k].x), (nn[k] + Vector3((f * 2.0 - 1.0) * minf(redondo * 10.0, 0.8), 0, 0)).normalized(), Vector2(x, l), tipo, c, ao)
			if j and k:
				var q := i0 + k * (col + 1) + j
				_cuad(q - 1, q - col - 2, q - col - 1, q)


func _plano(p: Vector3, tam: Vector2, b: Basis, tipo: int, c: Color, ao: float) -> void:
	var i0 := _v.size()
	for q: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
		_pon(p + b * Vector3((q.x - 0.5) * tam.x, (q.y - 0.5) * tam.y, 0), b.z, q, tipo, c, ao)
	_cuad(i0, i0 + 1, i0 + 2, i0 + 3)


func _caja(p: Vector3, tam: Vector3, b: Basis, tipo: int, c: Color, ao: float) -> void:
	for q: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI), Basis(Vector3.UP, PI * 0.5), Basis(Vector3.UP, -PI * 0.5), Basis(Vector3.RIGHT, PI * 0.5), Basis(Vector3.RIGHT, -PI * 0.5)]:
		var s := (q.inverse() * tam).abs()
		_plano(p + b * (q.z * s.z * 0.5), Vector2(s.x, s.y), b * q, tipo, c, ao)


## Tubo de seccion ovalada que sigue unos puntos.
func _tubo(pts: Array, radios: Array, tipo: int, c: Color, ao: float) -> void:
	var lados := 12
	var lado := Vector3.RIGHT
	var i0 := _v.size()
	var l := 0.0
	for k in pts.size():
		var d: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)])
		if (pts[0] as Vector3).distance_to(pts[-1]) < 0.001 and (k == 0 or k == pts.size() - 1): d = pts[1] - pts[-2]
		d = d.normalized()
		if k == 0: lado = (Vector3.BACK if absf(d.z) < 0.75 else Vector3.UP).cross(d).normalized()
		else: lado = (lado - d * lado.dot(d)).normalized()      # arrastra el marco: si no, el tubo se retuerce
		var alto := d.cross(lado)
		if k: l += (pts[k] as Vector3).distance_to(pts[k - 1])
		for j in lados + 1:
			var a := TAU * j / lados
			var q: Vector2 = radios[k]
			_pon(pts[k] + lado * cos(a) * q.x + alto * sin(a) * q.y, (lado * cos(a) / q.x + alto * sin(a) / q.y).normalized(), Vector2(l, a * (q.x + q.y) * 0.5), tipo, c, ao)
			if j and k:
				var m := i0 + k * (lados + 1) + j
				_cuad(m - 1, m, m - lados - 1, m - lados - 2)


## Elipsoide; con cuadrado < 1 se acerca a una caja de puntas redondas (almohadones).
func _elipse(p: Vector3, r: Vector3, b: Basis, tipo: int, c: Color, ao: float, cuadrado := 0.8) -> void:
	var na := 16
	var nb := 9
	var i0 := _v.size()
	for j in nb + 1:
		var v := PI * j / nb - PI * 0.5
		for k in na + 1:
			var u := TAU * k / na
			var d := Vector3(cos(v) * sin(u), sin(v), cos(v) * cos(u))
			var q := Vector3(signf(d.x) * pow(absf(d.x), cuadrado), signf(d.y) * pow(absf(d.y), cuadrado), signf(d.z) * pow(absf(d.z), cuadrado))
			_pon(p + b * (q * r), b * (d / r).normalized(), Vector2(q.x * r.x, q.y * r.y + q.z * r.z), tipo, c, ao)
			if j and k:
				var m := i0 + j * (na + 1) + k
				_cuad(m - 1, m, m - na - 1, m - na - 2)


func _suelta(padre: Node3D, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_TEX_UV2] = _t; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = m
	mi.layers = 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _u = PackedVector2Array(); _t = PackedVector2Array(); _c = PackedColorArray(); _i = PackedInt32Array()
	return mi
