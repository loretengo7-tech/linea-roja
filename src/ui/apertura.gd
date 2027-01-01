class_name Apertura
extends Node3D
## La apertura: se ve una sola vez, al empezar una partida (o la primera vez que se entra con una vieja). La cuenta Akari, y los dos
## primeros renglones son los mismos del final de la historia. Cada plano es un escenario chico armado aca; todo va por reloj (`PLANOS`).

signal ready_to_show
signal termino

## [voz, texto, cuando entra]
const VOZ := [
	["719207386e", "…¿Todo?", 0.9],
	["6d4aa0167b", "Bueno. Había una escalera. Y el cielo estaba naranja.", 4.6],
	["41491b9ed9", "Y había un hilo rojo. Nadie más lo veía.", 16.0],
	["6a2ad5736b", "Cruzaba las montañas, los pueblos con nieve, las ciudades que nunca duermen…", 26.0],
	["a9b2e20cc9", "Y siempre terminaba en la misma mano.", 53.4],
	["153c57dfeb", "Hasta que una noche la luna se puso roja.", 58.8],
	["3b1364b09b", "A la mañana, nadie se acordaba de mí.", 72.4],
	["f2c82e8fde", "Nadie. Solo el hilo.", 86.0],
	["13fde9a5e4", "Si alguna vez tira dos veces… soy yo.", 99.6],
]
## [desde, escenario, plano]
const PLANOS := [
	[0.0, "", ""], [3.3, "escalera", "lejos"], [9.8, "escalera", "abajo"], [15.6, "escalera", "muneca"], [19.9, "escalera", "sube"],
	[25.0, "torii", "vuela"], [30.0, "nieve", "vuela"], [34.8, "nieve", "ventana"], [38.6, "neon", "vuela"], [43.4, "neon", "alto"],
	[47.0, "muelle", "lejos"], [52.8, "muelle", "mano"], [58.0, "muelle", "luna"], [66.6, "muelle", "cielo"], [71.6, "muelle", "cara"], [76.6, "muelle", "se_va"], [80.2, "muelle", "vacio"], [85.4, "muelle", "hilo"],
	[91.6, "", ""], [92.6, "alba", "lejos"], [99.0, "alba", "muneca"], [105.2, "alba", "cara"], [109.2, "alba", "cielo"], [TITULO, "", "titulo"], [TITULO + 5.8, "", "fin"],
]
const TITULO := 114.4
const TIRON := [105.5, 106.4]            ## los dos tirones
const NEGRO := [[0.0, 3.3, 1.2], [90.6, 92.6, 1.3], [TITULO, 999.0, 0.0]]      ## [desde, hasta, cuanto tarda en abrir]
const BLANCO := [[25.0, 0.35], [47.0, 0.45]]                                ## destellos de corte

## Lo que cambia quien hereda (la escena final, src/ui/final.gd).
var planos: Array = PLANOS
var voces: Array = VOZ
var duras: Array = DURA
var negros: Array = NEGRO
var blancos: Array = BLANCO
var cuando_titulo := TITULO
var musica := "akari"

static var repetir := false              ## se pidio desde el menu: al terminar vuelve ahi
var is_ready_to_show := false
var cam: Camera3D
var t := 0.0
var quieta := false                      ## la mueven desde afuera (fotos)
var _set: Dictionary = {}                ## nombre -> Node3D
var _amb: Dictionary = {}                ## nombre -> Environment
var _hilos: Dictionary = {}              ## nombre -> {m, c, punta}
var _muelle: MenuStage
var _yo: Human
var _aka: Human
var _plano := -1
var _voz := 0
var _pantalla: Control
var _tela: ColorRect
var _claro: ColorRect
var _sub: Label
var _titulo: Control
var _saltar: Button
var _listo := false
var _polvo: CPUParticles3D
var _brillo: MeshInstance3D
var _tiro := 0
var _rumbo := 0.0
var _antes_noche := 0.0


func _ready() -> void:
	Estilo.pintada(1)
	_antes_noche = Vuelo.clima
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 1600.0
	add_child(cam)
	_muelle = MenuStage.new()
	_muelle.luces = 24
	_muelle.parado = true
	add_child(_muelle)      # va primero: pone la resolucion completa mientras dura
	_muelle.set_process(false)      # la camara y Akari las maneja la apertura
	_set.muelle = _muelle
	_aka = _muelle.akari
	_yo = _protagonista()
	_lugares()
	_interfaz()
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	RenderingServer.global_shader_parameter_set("shib_snow", 0.0)
	cam.current = true
	for k: String in _set:      # un cuadro de cada escenario detras del telon: compila sus materiales antes de empezar
		_mostrar(k)
		_encuadre(k, {"escalera": "abajo", "muelle": "luna"}.get(k, "vuela"), 0.3, 1.0)
		await get_tree().process_frame
		await get_tree().process_frame
	_mostrar("")
	is_ready_to_show = true
	ready_to_show.emit()
	AudioManager.play_music("")
	AudioManager.play_ambient("")
	await get_tree().create_timer(0.5).timeout
	_listo = true
	AudioManager.play_story(musica)
	if not repetir:
		Warm.begin()


func _lugares() -> void:
	_escalera()
	_monte()
	_nieve()
	_neon()
	_orilla()


func _exit_tree() -> void:
	Estilo.pintada(-1)
	Vuelo.clima = _antes_noche
	RenderingServer.global_shader_parameter_set("night", 0.0)
	RenderingServer.global_shader_parameter_set("shib_snow", 0.0)


static func hace_falta() -> bool: return Life.active and not Life.s.get("apertura", false)


# ---------------------------------------------------------------- escenarios

const CIELO_AP := """shader_type sky;
uniform sampler2D tarde : source_color, filter_linear, repeat_enable;
uniform vec3 arriba : source_color; uniform vec3 medio : source_color; uniform vec3 abajo : source_color; uniform vec3 nube : source_color; uniform vec3 sol; uniform vec3 csol : source_color;
uniform float estrellas = 0.0; uniform float cuanta = 1.0;
float h(vec3 p) { return fract(sin(dot(p, vec3(41.3, 289.1, 97.7))) * 43758.5); }
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0); vec3 c = mix(abajo, medio, smoothstep(0.0, 0.22, y)); c = mix(c, arriba, smoothstep(0.16, 0.75, y));
	float u = atan(d.x, d.z) / 6.2831853; float v = pow(asin(clamp(d.y, 0.0, 1.0)) / 1.5707963, 0.7407);
	vec3 n = textureLod(tarde, vec2(u + TIME * 0.0004, 1.0 - max(v, 0.004)), 0.0).rgb; float l = dot(n, vec3(0.3, 0.5, 0.2));
	float k = max(dot(d, normalize(sol)), 0.0); c = mix(c, nube + csol * pow(k, 6.0) * 0.5, smoothstep(0.42, 0.86, l) * cuanta * (1.0 - smoothstep(0.5, 0.95, y)));
	c += csol * (pow(k, 900.0) * 3.0 + pow(k, 40.0) * 0.45 + pow(k, 7.0) * 0.22);
	if (estrellas > 0.0) { vec3 g = floor(d * 170.0); float s = h(g); c += vec3(0.9, 0.95, 1.0) * step(0.9965, s) * smoothstep(0.55, 0.1, length(fract(d * 170.0) - 0.5)) * estrellas * smoothstep(0.02, 0.3, y) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 900.0)); }
	COLOR = c;
}"""


func _escenario(n: String, cielo: Dictionary, luz: Array, amb: Color, fuerza: float, niebla := Color.BLACK, densa := 0.0) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	_set[n] = g
	var m := MenuStage._mat(CIELO_AP)
	m.set_shader_parameter("tarde", load("res://assets/estilo/cielo_tarde.webp"))
	for k: String in cielo: m.set_shader_parameter(k, cielo[k])
	var s := Sky.new()
	s.sky_material = m
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = amb
	e.ambient_light_energy = fuerza
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = GraphicsSettings.bloom_enabled()
	e.glow_intensity = 0.6
	e.glow_hdr_threshold = 0.9
	if densa > 0.0:
		e.fog_enabled = true
		e.fog_light_color = niebla
		e.fog_density = densa
		e.fog_sky_affect = 0.0
	_amb[n] = e
	for l: Array in luz:
		var d := DirectionalLight3D.new()
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l.size() > 3 and GraphicsSettings.level > 0
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		d.directional_shadow_max_distance = 40.0
		g.add_child(d)
		d.look_at_from_position((l[0] as Vector3).normalized() * 10.0, Vector3.ZERO)
	return g


static func _pon(g: Node3D, m: Mesh, at: Vector3, giro := 0.0, esc := 1.0, mat: Material = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.position = at
	i.rotation.y = giro
	i.scale = Vector3.ONE * esc
	g.add_child(i)
	return i


static func _liso(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


static func _caja(b: MeshBuffer, o: Vector3, s: Vector3, c := Color.WHITE) -> void:
	for q: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = q[0]
		var u: Vector3 = q[1] * s * 0.5
		var w: Vector3 = q[2] * s * 0.5
		var p := o + n * s * 0.5
		var i := b.vert(p - u - w, n, Vector2(0, 1), c)
		b.vert(p + u - w, n, Vector2(0, 0), c)
		b.vert(p + u + w, n, Vector2(1, 0), c)
		b.vert(p - u + w, n, Vector2(1, 1), c)
		b.quad(i, i + 1, i + 2, i + 3)


static func _malla(b: MeshBuffer) -> ArrayMesh:
	var a := ArrayMesh.new()
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	return a


## La escalera de siempre: sube derecho entre las casas, con la baranda roja en el medio. Se usa dos veces: al atardecer y al amanecer.
const ESC := 46
const HU := 0.34
const AL := 0.165

func _escalera() -> void:
	var g := _escenario("escalera", {"arriba": Color("5a4a8c"), "medio": Color("ff9a4d"), "abajo": Color("ffd27a"), "nube": Color("ff8f6a"), "sol": Vector3(-0.10, 0.60, -1.0), "csol": Color("ffc070")},
		[[Vector3(-0.35, 0.62, -1.0), Color(1.0, 0.66, 0.36), 1.7, 1], [Vector3(0.6, 0.9, 1.0), Color(1.0, 0.70, 0.62), 0.40]], Color(1.0, 0.66, 0.50), 0.60, Color(1.0, 0.62, 0.40), 0.004)
	_calle_escalera(g)
	g.add_child(_yo)
	_yo.position = _peld(7, 0.95)
	var otra := Human.create(StoryRun.look_of("akari").duplicate(true), true)
	otra.name = "Arriba"
	g.add_child(otra)
	otra.position = _peld(ESC, -0.55)
	otra.rotation.y = PI
	otra.play("idle", 1.0, 0.0)
	_viento(otra, Vector3(1.9, 0.1, 0.4), 1.5)
	Rostro.en(otra).poner("dulce", 1.0, 0.01)
	_hilo("escalera", g, 0.0042, func() -> PackedVector3Array:
		var a := _nudo_de(_yo, SALE)
		var z := _mano_de(otra)
		return PackedVector3Array([a, a + SALE * 0.10, a + Vector3(-0.32, 0.17, -0.02), a + Vector3(-0.55, 0.45, -0.75), a.lerp(z, 0.2) + Vector3(-0.55, 0.25, 0), a.lerp(z, 0.45) + Vector3(0.35, 0.10, 0), a.lerp(z, 0.72) + Vector3(-0.30, 0.35, 0), z + Vector3(0.12, -0.1, 0.35), z]))
	_mota(g, Vector3(0, 5, -8), Vector3(5, 5, 9), Color(1.0, 0.72, 0.62, 0.95), 70, Vector2(0.05, 0.036))
	# la misma escalera, vacia, con la primera luz del dia
	var h := _escenario("alba", {"arriba": Color("6f8fd0"), "medio": Color("b9c8f0"), "abajo": Color("ffe3cf"), "nube": Color("ffd0c8"), "sol": Vector3(0.5, 0.30, -1.0), "csol": Color("fff0d0")},
		[[Vector3(0.75, 0.75, -0.4), Color(1.0, 0.90, 0.80), 1.35, 1], [Vector3(-0.6, 0.5, 1.0), Color(0.72, 0.82, 1.0), 0.50]], Color(0.66, 0.72, 0.92), 0.70, Color(0.80, 0.85, 1.0), 0.006)
	_calle_escalera(h)
	_hilo("alba", h, 0.0030, func() -> PackedVector3Array:
		var a := _nudo_de(_yo, SALE)
		return PackedVector3Array([a, a + SALE * 0.10, a + Vector3(-0.32, 0.17, -0.02), a + Vector3(-1.15, 0.75, -1.0), a + Vector3(-0.25, 1.9, -5.4), a + Vector3(-0.9, 3.7, -9.0), a + Vector3(-1.1, 6.2, -14.5)]))


static func _peld(i: float, x := 0.0) -> Vector3: return Vector3(x, i * AL, -i * HU)


func _calle_escalera(g: Node3D) -> void:
	var b := MeshBuffer.new()
	var gris := Color(0.72, 0.70, 0.72)
	for i in range(-2, ESC):
		var p := _peld(i + 1)
		_caja(b, p + Vector3(0, -0.6, HU * 0.5), Vector3(4.6, 1.2, HU), gris.darkened(0.04 * (i % 2)))
		_caja(b, p + Vector3(0, -0.02, HU + 0.004), Vector3(4.6, 0.030, 0.02), Color(0.50, 0.46, 0.50))      # el borde de cada escalon
	_caja(b, _peld(ESC) + Vector3(0, -0.60, -8.0), Vector3(14, 1.2, 16), gris)
	_caja(b, _peld(-1) + Vector3(0, -0.60, 7.0), Vector3(16, 1.2, 14.0), Color(0.56, 0.55, 0.60))
	for s: float in [-1.0, 1.0]:      # muros de los costados, escalonados
		for i in range(-2, ESC, 6):
			var p := _peld(i + 3)
			_caja(b, p + Vector3(s * 2.6, 0.0, 0), Vector3(0.6, 2.2, HU * 6.0), Color(0.80, 0.76, 0.74))
			_caja(b, p + Vector3(s * 7.0, -1.2, 0), Vector3(8.4, 4.0, HU * 6.0), Color(0.62, 0.60, 0.62))
	var m := _liso(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	_pon(g, _malla(b), Vector3.ZERO, 0.0, 1.0, m)
	var r := MeshBuffer.new()      # la baranda roja
	var rojo := _liso(Color(0.80, 0.10, 0.10))
	for i in range(0, ESC + 1, 5):
		_caja(r, _peld(i) + Vector3(0, 0.47, 0), Vector3(0.055, 0.98, 0.055))
	_pon(g, _malla(r), Vector3.ZERO, 0.0, 1.0, rojo)
	for h: float in [0.55, 0.96]:
		var c := CylinderMesh.new()
		c.top_radius = 0.032
		c.bottom_radius = 0.032
		c.radial_segments = 8
		c.height = _peld(ESC).length()
		var i := _pon(g, c, _peld(ESC * 0.5) + Vector3(0, h, 0), 0.0, 1.0, rojo)
		i.rotation.x = -(PI * 0.5 - atan2(AL, HU))
	var casas := ["c_1", "k_barrio1", "c_4", "k_barrio2", "c_6", "k_barrio3", "c_2", "k_solar"]
	var n := 0
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var me := Models.pueblo(casas[n % casas.size()])
			var a := me.get_aabb()
			var giro := -s * PI * 0.5
			var hondo := a.size.z
			var pos := _peld(5 + i * 15 + (5 if s > 0 else 0)) + Vector3(s * (3.4 + hondo * 0.5), 0.75, 0)
			_pon(g, me, pos - (Basis(Vector3.UP, giro) * Vector3(a.get_center().x, a.position.y, a.get_center().z)), giro)
			n += 1
	for q: Array in [["sakura", Vector3(-4.6, _peld(ESC).y, _peld(ESC).z - 2.5), 0.8], ["sakura", Vector3(4.9, _peld(ESC).y, _peld(ESC).z - 3.5), 0.72], ["bush_a", _peld(3, -3.4) + Vector3.UP * 0.7, 0.7], ["bush_a", _peld(20, 3.5) + Vector3.UP * 0.7, 0.7], ["bush_a", _peld(33, -3.5) + Vector3.UP * 0.7, 0.6]]:
		_pon(g, Models.tree(q[0])[0], q[1], float(n) * 1.7, q[2])
		n += 1
	for i in 3:
		_pon(g, Models.pueblo("poste"), _peld(2 + i * 19, 2.75) + Vector3(0, 0.6, 0), PI * 0.5)


## Un tunel de torii que sube por el monte.
var _camino: Curve3D

func _monte() -> void:
	var g := _escenario("torii", {"arriba": Color("274a5a"), "medio": Color("7fae8c"), "abajo": Color("e6e2a8"), "nube": Color("cfe0b0"), "sol": Vector3(0.3, 0.6, -1.0), "csol": Color("fff0b0")},
		[[Vector3(0.7, 1.0, -0.5), Color(1.0, 0.92, 0.70), 1.6, 1], [Vector3(-0.5, 0.5, 1.0), Color(0.60, 0.82, 0.86), 0.45]], Color(0.52, 0.66, 0.58), 0.62, Color(0.62, 0.78, 0.60), 0.016)
	_camino = Curve3D.new()
	for q: Array in [[Vector3(0, 0, 0), Vector3(0, 0, -14)], [Vector3(-6, 3.4, -30), Vector3(-1, 1, -12)], [Vector3(3, 8.2, -62), Vector3(3, 1, -13)], [Vector3(-2, 13, -96), Vector3(-2, 1, -12)]]:
		_camino.add_point(q[0], -q[1], q[1])
	var b := MeshBuffer.new()
	var rojo := Color(0.90, 0.20, 0.09)
	var negro := Color(0.13, 0.10, 0.10)
	for s: float in [-1.0, 1.0]:
		_caja(b, Vector3(s * 1.18, 1.45, 0), Vector3(0.20, 2.9, 0.20), rojo)
		_caja(b, Vector3(s * 1.18, 0.16, 0), Vector3(0.28, 0.34, 0.28), negro)
	_caja(b, Vector3(0, 2.46, 0), Vector3(2.72, 0.16, 0.14), rojo)
	_caja(b, Vector3(0, 2.96, 0), Vector3(3.10, 0.20, 0.24), rojo)
	_caja(b, Vector3(0, 3.11, 0), Vector3(3.34, 0.10, 0.36), negro)
	var m := _liso(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	var xf: Array = []
	var pisos: Array = []
	var l := _camino.get_baked_length()
	var s := 1.0
	while s < l:
		var p := _camino.sample_baked(s)
		var d := (_camino.sample_baked(s + 0.4) - _camino.sample_baked(s - 0.4))
		var giro := atan2(-d.x, -d.z)
		xf.append(Transform3D(Basis(Vector3.UP, giro), p))
		for k in 3:
			var o := _camino.sample_baked(s + k * 0.42)
			pisos.append(Transform3D(Basis(Vector3.UP, giro), Vector3(o.x, floorf(o.y / 0.14) * 0.14 - 0.2, o.z)))
		s += 1.26
	var tm := _multi(g, _malla(b), xf, m)
	tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var pb := BoxMesh.new()
	pb.size = Vector3(3.0, 0.4, 0.5)
	_multi(g, pb, pisos, _liso(Color(0.60, 0.58, 0.55)))
	# la ladera y los sugi
	var st := MeshBuffer.new()
	var nx := 28
	var nz := 34
	for j in nz + 1:
		for i in nx + 1:
			var z := 16.0 - j * 4.0
			var c := _camino.sample_baked(_camino.get_closest_offset(Vector3(0, 0, z)))
			var x := lerpf(-46.0, 46.0, float(i) / nx)
			var lejos := absf(x - c.x)
			var y := c.y - 0.25 + maxf(lejos - 1.8, 0.0) * 0.16 + sin(x * 0.7 + z * 0.4) * 0.25 * smoothstep(2.0, 6.0, lejos)
			st.vert(Vector3(x, y, z), Vector3(0, 1, 0), Vector2.ZERO, Color(0.17, 0.27, 0.13).lerp(Color(0.27, 0.24, 0.14), 0.5 + 0.5 * sin(x * 1.3 + z)))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			st.quad(a, a + 1, a + nx + 2, a + nx + 1)
	var lm := m.duplicate() as StandardMaterial3D
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(g, _malla(st), Vector3.ZERO, 0.0, 1.0, lm)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for id: String in ["sugi", "helecho"]:
		var x2: Array = []
		for i in (150 if id == "sugi" else 90):
			var o := _camino.sample_baked(r.randf() * l)
			var lado := (1.0 if r.randf() > 0.5 else -1.0) * (r.randf_range(3.6, 26.0) if id == "sugi" else r.randf_range(2.0, 7.0))
			var p := Vector3(o.x + lado, 0, o.z)
			var c := _camino.sample_baked(_camino.get_closest_offset(Vector3(o.x, o.y, o.z)))
			p.y = c.y - 0.35 + maxf(absf(lado) - 1.8, 0.0) * 0.16
			x2.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.75, 1.2)), p))
		_multi(g, Models.bosque(id), x2, null)
	_hilo("torii", g, 0.012, func() -> PackedVector3Array:
		var o := PackedVector3Array()
		for i in 60:
			var q := l * (i + 0.5) / 60.0
			o.append(_camino.sample_baked(q) + Vector3(-0.42 + sin(q * 0.42) * 0.34, 1.62 + 0.38 * sin(q * 0.27 + 1.0), 0))
		return o)
	_mota(g, Vector3(0, 4, -20), Vector3(9, 5, 24), Color(0.75, 0.86, 0.35, 0.9), 60, Vector2(0.07, 0.04))


static func _multi(g: Node3D, me: Mesh, xf: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = me
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return mi


## El pueblo de techos de paja, de noche y nevando.
func _nieve() -> void:
	var g := _escenario("nieve", {"arriba": Color("0b1230"), "medio": Color("223a72"), "abajo": Color("5f78b4"), "nube": Color("3a5490"), "sol": Vector3(-0.4, 0.5, -1.0), "csol": Color("9fc0ff"), "estrellas": 1.0, "cuanta": 0.6},
		[[Vector3(-0.5, 0.9, -0.5), Color(0.70, 0.82, 1.0), 0.95, 1]], Color(0.40, 0.50, 0.86), 0.62, Color(0.36, 0.48, 0.80), 0.007)
	var st := MeshBuffer.new()
	var alto := func(x: float, z: float) -> float: return 0.5 * sin(x * 0.11) * cos(z * 0.09) + maxf(absf(x) - 34.0, 0.0) * 0.42 + maxf(-z - 95.0, 0.0) * 0.55
	for j in 49:
		for i in 41:
			var x := -80.0 + i * 4.0
			var z := 30.0 - j * 4.0
			var y: float = alto.call(x, z)
			var n := Vector3(y - float(alto.call(x + 1.0, z)), 1.0, y - float(alto.call(x, z + 1.0))).normalized()
			st.vert(Vector3(x, y, z), n, Vector2.ZERO, Color(0.92, 0.95, 1.0))
	for j in 48:
		for i in 40:
			var a := j * 41 + i
			st.quad(a, a + 1, a + 42, a + 41)
	var m := _liso(Color(0.93, 0.96, 1.0))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(g, _malla(st), Vector3.ZERO, 0.0, 1.0, m)
	var casa := _gassho()
	var cm := m.duplicate() as StandardMaterial3D
	cm.albedo_color = Color.WHITE
	cm.vertex_color_use_as_albedo = true
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var tibio := MenuStage._mat("""shader_type spatial; render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float d = max(1.0 - length(UV * 2.0 - 1.0), 0.0); ALBEDO = vec3(1.0, 0.62, 0.26) * d * d * 0.55; }""")
	var q := QuadMesh.new()
	q.size = Vector2(9, 7)
	for c: Array in [[-11, -14, 0.3], [12, -20, -0.35], [-15, -36, 0.1], [9, -44, -0.1], [-7, -62, 0.4], [18, -66, -0.4], [-24, -58, 0.2], [2, -84, 0.0], [27, -38, -0.5], [-30, -26, 0.5]]:
		var p := Vector3(c[0], alto.call(float(c[0]), float(c[1])) - 0.1, c[1])
		var e := r.randf_range(0.85, 1.1)
		_pon(g, casa[0], p, c[2], e, cm)
		_pon(g, casa[1], p, c[2], e, MenuStage._plano(Color(1.0, 0.74, 0.36))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pon(g, q, p + Basis(Vector3.UP, c[2]) * Vector3(0, 2.6, 7.2) * e, 0.0, 1.0, tibio).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for id: String in ["abeto", "sugi"]:
		var xf: Array = []
		for i in 90:
			var x := r.randf_range(-76.0, 76.0)
			var z := r.randf_range(-150.0, 8.0)
			if absf(x) < 34.0 and z > -92.0:
				continue
			xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.3)), Vector3(x, float(alto.call(x, z)) - 0.3, z)))
		_multi(g, Models.bosque(id), xf, null)
	_hilo("nieve", g, 0.035, func() -> PackedVector3Array: return PackedVector3Array([Vector3(1.5, 5.0, 16), Vector3(-1.5, 4.4, 2), Vector3(1.8, 5.2, -16), Vector3(-2.0, 5.6, -32), Vector3(0.5, 7.6, -50), Vector3(3.0, 12.0, -74), Vector3(-2.0, 24.0, -110)]))
	var c := _mota(g, Vector3(0, 9, -14), Vector3(20, 9, 22), Color(1, 1, 1, 0.95), 420, Vector2(0.075, 0.075))
	c.direction = Vector3(-0.3, -1, 0.1)
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.9
	c.initial_velocity_max = 1.7


## Casa gassho: techo de paja a dos aguas, muy parado y cargado de nieve, con las ventanitas del entrepiso prendidas. [casa, luces]
static func _gassho() -> Array:
	var b := MeshBuffer.new()
	var l := MeshBuffer.new()
	var madera := Color(0.24, 0.16, 0.13)
	_caja(b, Vector3(0, 1.4, 0), Vector3(8.4, 2.8, 12.0), madera)
	var ala := 5.4
	var alto := 10.6
	var base := 2.5
	for s: float in [-1.0, 1.0]:
		var n := Vector3(s * (alto - base), ala, 0).normalized()
		for q: Array in [[0.0, 7.2, Color(0.42, 0.33, 0.25)], [0.32, 7.0, Color(0.93, 0.96, 1.0)]]:      # la paja, y encima la nieve
			var o: Vector3 = n * q[0]
			var z: float = q[1]
			var a0 := Vector3(s * ala, base, z) + o
			var a1 := Vector3(0, alto, z) + o
			b.quad_pts(a0, Vector3(a0.x, a0.y, -z), Vector3(a1.x, a1.y, -z), a1, Vector2.ONE, q[2])
			for f: float in [-1.0, 1.0]:      # el canto
				b.quad_pts(Vector3(a0.x, a0.y, z * f), Vector3(a1.x, a1.y, z * f), Vector3(a1.x, a1.y, z * f) - n * 0.6, Vector3(a0.x, a0.y, z * f) - n * 0.6, Vector2.ONE, (q[2] as Color).darkened(0.12))
	_caja(b, Vector3(0, alto + 0.22, 0), Vector3(1.2, 0.5, 14.2), Color(0.95, 0.97, 1.0))
	for f: float in [-1.0, 1.0]:
		var z := 6.0 * f
		var i := b.vert(Vector3(-4.7, base, z), Vector3(0, 0, f), Vector2.ZERO, madera.lightened(0.10))
		b.vert(Vector3(4.7, base, z), Vector3(0, 0, f), Vector2.ZERO, madera.lightened(0.10))
		b.vert(Vector3(0, alto - 0.6, z), Vector3(0, 0, f), Vector2.ZERO, madera.lightened(0.10))
		b.vert(Vector3(0, alto - 0.6, z), Vector3(0, 0, f), Vector2.ZERO, madera.lightened(0.10))
		b.quad(i, i + 1, i + 2, i + 3)
		for v: Array in [[0.0, 7.2, 0.7, 0.8], [-1.15, 5.0, 0.95, 1.15], [1.15, 5.0, 0.95, 1.15], [0.0, 5.0, 0.95, 1.15], [-2.7, 1.45, 1.9, 1.7], [0.0, 1.35, 1.7, 1.9], [2.7, 1.45, 1.9, 1.7]]:
			for k in 2:      # hoja de papel, partida al medio
				_caja(l, Vector3(v[0] + (k - 0.5) * v[2] * 0.52, v[1], z + 0.06 * f), Vector3(v[2] * 0.46, v[3], 0.05))
	return [_malla(b), _malla(l)]


## Una calle angosta llena de carteles, con el piso mojado que los devuelve.
const EDIF := """shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying vec3 w; varying vec3 n; varying float k;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); k = COLOR.r; }
void fragment() {
	float u = abs(n.x) > 0.5 ? w.z : w.x; vec2 g = vec2(u / 1.5, abs(w.y) / 3.0); vec2 i = floor(g); vec2 f = fract(g); float r = h(i + floor(k * 57.0 + 0.5) * 13.0);
	vec3 c = mix(vec3(0.030, 0.026, 0.075), vec3(0.075, 0.045, 0.135), k); c *= abs(n.x) > 0.5 ? 1.0 : 1.35; c += vec3(0.16, 0.05, 0.16) * exp(-abs(w.y) * 0.16);
	float v = step(0.14, f.x) * step(f.x, 0.86) * step(0.22, f.y) * step(f.y, 0.80); vec3 luz = r < 0.33 ? vec3(1.0, 0.78, 0.42) : r < 0.45 ? vec3(0.55, 0.85, 1.0) : vec3(0.055, 0.06, 0.13);
	c = mix(c, luz * (0.75 + 0.25 * h(i + 3.0)), v * (r < 0.45 ? 0.95 : 0.7)); ALBEDO = mix(c, vec3(0.30, 0.12, 0.36), smoothstep(40.0, 190.0, -VERTEX.z) * 0.8);
}"""
const CARTEL := """shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
varying float k;
void vertex() { k = COLOR.r; }
void fragment() { vec3 c = texture(atlas, FRONT_FACING ? UV : UV).rgb; float t = 0.94 + 0.06 * sin(TIME * (5.0 + k * 9.0) + k * 80.0); ALBEDO = mix(c * 1.22 * t + 0.05, vec3(0.36, 0.14, 0.40), smoothstep(40.0, 190.0, -VERTEX.z) * 0.65); }"""

func _neon() -> void:
	var g := _escenario("neon", {"arriba": Color("0a0820"), "medio": Color("2a1450"), "abajo": Color("7a2a78"), "nube": Color("3a1c60"), "sol": Vector3(0, 0.3, -1.0), "csol": Color("ff70c0"), "cuanta": 0.5}, [], Color(0.5, 0.4, 0.9), 0.8)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var e := MeshBuffer.new()
	var c := MeshBuffer.new()
	for s: float in [-1.0, 1.0]:
		var z := 14.0
		while z > -190.0:
			var an := r.randf_range(7.0, 12.0)
			var al := r.randf_range(18.0, 46.0)
			var x := s * (4.6 + r.randf_range(0.0, 0.7))
			_caja(e, Vector3(x + s * 6.0, al * 0.5, z - an * 0.5), Vector3(12.0, al, an - 0.25), Color(r.randf(), 0, 0))
			var y := 3.6
			while y < minf(al - 5.0, 24.0):      # carteles en bandera, uno sobre otro
				var hz := z - r.randf_range(0.8, an - 0.8)
				var alto := r.randf_range(3.4, 5.4)
				var ancho := alto * 0.21
				var i := r.randi() % 21
				var j := r.randi() % 5
				_lamina(c, Vector3(x - s * (0.35 + ancho * 0.5), y + alto * 0.5, hz), Vector3(ancho, alto, 0), Vector3.BACK, Rect2((2048.0 + i * 96.0) / 4096.0, j * 480.0 / 4096.0, 96.0 / 4096.0, 480.0 / 4096.0), r.randf())
				y += alto * r.randf_range(0.55, 1.05)
			if r.randf() < 0.55:      # pantalla de anime contra la fachada
				var w := minf(an - 1.4, 6.5)
				var q := r.randi() % 12
				_lamina(c, Vector3(x - s * 0.12, r.randf_range(8.0, 15.0), z - an * 0.5), Vector3(0, w * 0.94, w), Vector3.LEFT * s, Rect2((2048.0 + (q % 4) * 512.0) / 4096.0, (2400.0 + (q / 4) * 480.0) / 4096.0, 512.0 / 4096.0, 480.0 / 4096.0), r.randf())
			for k in int(an / 3.4):      # vidrieras y toldos a la altura de la calle
				var q := r.randi() % 200
				_lamina(c, Vector3(x - s * 0.10, 3.05, z - 1.9 - k * 3.4), Vector3(0, 0.62, 3.1), Vector3.LEFT * s, Rect2((q % 4) * 512.0 / 4096.0, (q / 4) * 80.0 / 4096.0, 512.0 / 4096.0, 80.0 / 4096.0), r.randf())
			z -= an
	var em := MenuStage._mat(EDIF)
	var cm := MenuStage._mat(CARTEL)
	cm.set_shader_parameter("atlas", load("res://assets/shibuya/carteles.png"))
	var me := _malla(e)
	var mc := _malla(c)
	_pon(g, me, Vector3.ZERO, 0.0, 1.0, em)
	_pon(g, mc, Vector3.ZERO, 0.0, 1.0, cm)
	for m: Array in [[me, em], [mc, cm]]:      # el reflejo: lo mismo dado vuelta debajo de un piso que deja ver
		_pon(g, m[0], Vector3.ZERO, 0.0, 1.0, m[1]).scale = Vector3(1, -1, 1)
	var p := PlaneMesh.new()
	p.size = Vector2(24, 260)
	var pm := MenuStage._mat("""shader_type spatial; render_mode unshaded, shadows_disabled, blend_mix;
uniform sampler2D n : repeat_enable, filter_linear_mipmap; varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float a = texture(n, w.xz * 0.07).r; float raya = step(abs(abs(w.x) - 3.2), 0.07); ALBEDO = mix(vec3(0.050, 0.035, 0.095), vec3(0.62, 0.55, 0.72), raya * 0.55); ALPHA = mix(0.50, 0.93, smoothstep(0.42, 0.60, a)); }""")
	pm.set_shader_parameter("n", MenuStage._nt)
	_pon(g, p, Vector3(0, 0.0, -100), 0.0, 1.0, pm)
	_hilo("neon", g, 0.030, func() -> PackedVector3Array: return PackedVector3Array([Vector3(1.2, 2.2, 12), Vector3(-1.6, 3.0, 0), Vector3(1.8, 4.6, -16), Vector3(-1.9, 5.6, -34), Vector3(1.6, 4.4, -54), Vector3(-1.2, 7.0, -78), Vector3(0.6, 12.0, -110), Vector3(0.0, 26.0, -160)]))


static func _lamina(b: MeshBuffer, o: Vector3, s: Vector3, n: Vector3, uv: Rect2, k: float) -> void:
	var x := Vector3.UP.cross(n).normalized() * (s.x + s.z) * 0.5
	var y := Vector3.UP * s.y * 0.5
	var c := Color(k, 0, 0)
	var i := b.vert(o - x - y, n, Vector2(uv.position.x, uv.end.y), c)
	b.vert(o - x + y, n, uv.position, c)
	b.vert(o + x + y, n, Vector2(uv.end.x, uv.position.y), c)
	b.vert(o + x - y, n, uv.end, c)
	b.quad(i, i + 1, i + 2, i + 3)


## El muelle del menu, con Akari en la punta.
func _orilla() -> void:
	_aka.position = Vector3(1.35, 0, -5.55)
	_aka.rotation.y = 0.0
	_aka.play("idle", 1.0, 0.0)
	_hilo("muelle", _muelle, 0.0065, func() -> PackedVector3Array:
		var a := _nudo_de(_aka, Vector3(0.45, 0.60, 0.20))
		return PackedVector3Array([a + Vector3(-9.0, 5.0, -16.0), a + Vector3(-4.0, 1.5, -7.0), a + Vector3(-0.35, 0.60, -1.7), a + Vector3(0.24, 0.20, -0.34), a + Vector3(0.05, 0.06, 0.0), a]))
	_hilo("suelto", _muelle, 0.0065, func() -> PackedVector3Array: return PackedVector3Array([Vector3(1.02, 0.012, -5.28), Vector3(1.18, 0.012, -5.40), Vector3(1.34, 0.012, -5.30), Vector3(1.42, 0.012, -5.52), Vector3(1.22, 0.012, -5.66), Vector3(1.12, 0.012, -5.92), Vector3(1.40, 0.012, -6.25), Vector3(1.26, 0.03, -6.70), Vector3(1.1, -0.2, -7.1), Vector3(0.4, -0.50, -8.6), Vector3(-1.6, -0.50, -12.0), Vector3(-1.0, -0.50, -20.0)]))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_brillo = _pon(_muelle, q, Vector3.ZERO, 0.0, 1.0, MenuStage._mat("""shader_type spatial; render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled; uniform float k = 0.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); VERTEX.xy *= vec2(1.7, 2.9); }
void fragment() { float d = max(1.0 - length(UV * 2.0 - 1.0), 0.0); ALBEDO = mix(vec3(1.0, 0.45, 0.30), vec3(1.0, 0.93, 0.86), d) * d * d * 2.6 * k; }"""))
	_brillo.visible = false
	_polvo = CPUParticles3D.new()
	var b := QuadMesh.new()
	b.size = Vector2(0.055, 0.055)
	b.material = MenuStage._mat("""shader_type spatial; render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float d = max(1.0 - length(UV * 2.0 - 1.0), 0.0); ALBEDO = mix(vec3(1.0, 0.35, 0.22), vec3(1.0, 0.92, 0.80), d) * d * d * 1.8 * COLOR.a; }""")
	_polvo.mesh = b
	_polvo.emitting = false
	_polvo.one_shot = true
	_polvo.amount = 260
	_polvo.lifetime = 4.2
	_polvo.explosiveness = 0.55
	_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_polvo.emission_box_extents = Vector3(0.22, 0.75, 0.18)
	_polvo.direction = Vector3(-0.7, 0.8, -0.5)
	_polvo.spread = 40.0
	_polvo.gravity = Vector3(-0.35, 0.30, -0.25)
	_polvo.initial_velocity_min = 0.12
	_polvo.initial_velocity_max = 0.55
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	_polvo.color_ramp = g
	_polvo.position = _aka.position + Vector3(0, 0.85, 0)
	_muelle.add_child(_polvo)


static func _mota(g: Node3D, o: Vector3, caja: Vector3, c: Color, n: int, tam: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = tam
	p.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	p.material_override = m
	p.amount = n
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = caja
	p.position = o
	p.direction = Vector3(-1.0, -0.3, 0.2)
	p.spread = 18.0
	p.gravity = Vector3(-0.05, -0.05, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -80.0
	p.angular_velocity_max = 90.0
	g.add_child(p)
	return p


# ---------------------------------------------------------------- gente

func _protagonista() -> Human:
	var l: Dictionary = (Life.s.look if Life.active else Gente.look(Gente.PROTA[1])).duplicate(true)
	if not "hilo" in l.get("acc", []):
		l.acc = Array(l.get("acc", [])) + ["hilo"]
	var h := Human.create(l, true)
	h.play("idle", 1.0, 0.0)
	_viento(h, Vector3(1.6, 0.1, 0.5), 1.4)
	return h


static func _viento(h: Human, v: Vector3, k: float) -> void:
	var u := Vuelo.en(h)
	if u:
		u.viento = v
		u.fuerza = k


## Hay personajes elegibles sin cara con gestos (Frieren, Toji, los chicos): la apertura sigue igual, sin gestos.
static func _cara(h: Human, gesto: String, cuanto := 1.0, tarda := 0.4) -> void:
	var r := Rostro.en(h)
	if r: r.poner(gesto, cuanto, tarda)


static func _ojos(h: Human, a: Variant) -> void:
	var r := Rostro.en(h)
	if r: r.mira = a


static func _cuerpo(h: Human, gesto: String) -> void:
	var c := Cuerpo.en(h)
	if c: c.poner(gesto)


static func _corte(h: Human) -> void:
	var c := Cuerpo.en(h)
	if c: c.corte()


## Donde va atado el hilo: la muneca izquierda.
static func _mano_de(h: Human) -> Vector3:
	var n := h.skeleton.find_child("Hilo", true, false) as Node3D
	if n == null:
		n = h.attach("Bip01 L Hand")
		n.name = "Hilo"
	var sk := h.skeleton
	var m: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 L Hand")).origin
	var p := n.global_position
	return p + (m - p).limit_length(0.055)


## Hacia donde sale el hilo de la mano de quien juega: para arriba y al costado, lejos de la camara que mira la muneca de frente.
const SALE := Vector3(-0.60, 0.75, -0.25)

## Punto de la pulsera de donde sale el hilo: en la superficie, del lado de `hacia`. Desde el hueso iba por adentro de la manga y asomaba a mitad del brazo.
static func _nudo_de(h: Human, hacia: Vector3) -> Vector3:
	var n := h.skeleton.find_child("Hilo", true, false) as MeshInstance3D
	if n == null:
		return _mano_de(h)
	var eje := n.global_basis.y.normalized()
	var d := (hacia - eje * hacia.dot(eje)).normalized()
	return n.global_position + d * 0.0245 * n.global_basis.x.length()


# ---------------------------------------------------------------- el hilo

const HILO := """shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float va = 1.0; uniform float amp = 0.05; uniform float largo = 10.0; uniform float viejo = 0.0;
varying float u;
void vertex() {
	u = UV.x; float s = u * largo; float b = sin(3.14159 * u); b = sqrt(max(b, 0.0));
	VERTEX += vec3(sin(s * 0.9 - TIME * 1.7), cos(s * 0.7 - TIME * 1.3) * 0.8, sin(s * 0.8 + TIME * 1.1) * 0.5) * amp * b;
}
void fragment() { if (u > va) { discard; } float p = smoothstep(0.10, 0.0, va - u) * step(va, 0.999); ALBEDO = mix(vec3(0.93, 0.045, 0.075), vec3(1.0, 0.62, 0.42), p * 0.8) * (0.78 + 0.30 * abs(NORMAL.y)); }"""
const LADOS := 6

func _hilo(n: String, g: Node3D, r: float, por: Callable) -> void:
	var m := MenuStage._mat(HILO)
	var i := MeshInstance3D.new()
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.top_level = true
	g.add_child(i)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 26.0
	var luz := MenuStage._mat("""shader_type spatial; render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float d = max(1.0 - length(UV * 2.0 - 1.0), 0.0); ALBEDO = (vec3(1.0, 0.28, 0.16) * d * d + vec3(1.0, 0.9, 0.75) * pow(d, 7.0)) * 0.9; }""")
	var p := MeshInstance3D.new()
	p.mesh = q
	p.material_override = luz
	p.top_level = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(p)
	_hilos[n] = {"i": i, "m": m, "r": r, "por": por, "punta": p, "c": null, "va": 1.0}


## Vuelve a tender el hilo entre las manos, donde esten ahora.
func _tender(n: String) -> void:
	var h: Dictionary = _hilos[n]
	var pts: PackedVector3Array = (h.por as Callable).call()
	var c := Curve3D.new()
	c.bake_interval = 0.05 if pts[0].distance_to(pts[-1]) < 40.0 else 0.4
	for i in pts.size():
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var v := (b - a) / 6.0
		c.add_point(pts[i], -v, v)
	var l := c.get_baked_length()
	var pasos := 110 if l < 24.0 else clampi(int(l / 0.12), 110, 420)
	var b := MeshBuffer.new()
	var lado := Vector3.RIGHT
	for i in pasos + 1:
		var u := float(i) / pasos
		if l < 24.0:
			u = pow(u, 1.9) if n != "muelle" else 1.0 - pow(1.0 - u, 1.9)      # mas puntos cerca de la mano, que es lo que se ve de cerca
		var p := c.sample_baked(u * l, true)
		var d := (c.sample_baked(minf(u * l + 0.05, l), true) - c.sample_baked(maxf(u * l - 0.05, 0.0), true)).normalized()
		lado = (lado - d * lado.dot(d)).normalized()
		var alto := d.cross(lado)
		var r: float = h.r if l >= 24.0 else h.r * lerpf(0.42, 1.0, smoothstep(0.2, 1.6, minf(u * l if n != "muelle" else l - u * l, 1.6)))      # fino donde se lo mira de cerca
		for k in LADOS:
			var a := TAU * k / LADOS
			var n2 := lado * cos(a) + alto * sin(a)
			b.vert(p + n2 * r, n2, Vector2(u, 0))
	for i in pasos:
		for k in LADOS:
			var a := i * LADOS + k
			var e := i * LADOS + (k + 1) % LADOS
			b.quad(a, a + LADOS, e + LADOS, e)
	h.i.mesh = _malla(b)
	h.i.custom_aabb = AABB(Vector3(-300, -60, -300), Vector3(600, 200, 600))
	h.c = c
	(h.m as ShaderMaterial).set_shader_parameter("largo", l)


func _corre(n: String, va: float, amp := 0.05) -> void:
	var h: Dictionary = _hilos[n]
	if h.c == null:
		_tender(n)
	h.va = va
	h.m.set_shader_parameter("va", va)
	h.m.set_shader_parameter("amp", amp)
	var c: Curve3D = h.c
	h.i.visible = va > 0.001
	h.punta.visible = va > 0.001 and va < 0.995
	h.punta.global_position = c.sample_baked(clampf(va, 0.0, 1.0) * c.get_baked_length(), true)


# ---------------------------------------------------------------- planos

func _mostrar(n: String) -> void:
	for k: String in _set:
		_set[k].visible = k == n
	if n in ["alba", "escalera"] and _yo.get_parent() != _set[n]:
		_yo.reparent(_set[n], false)
	cam.environment = _amb.get(n)
	RenderingServer.global_shader_parameter_set("night", 1.0 if n in ["nieve", "neon", "muelle"] else 0.0)
	RenderingServer.global_shader_parameter_set("shib_snow", 1.0 if n == "nieve" else 0.0)


func _mira(p: Vector3, a: Vector3, fov: float, rolido := 0.0) -> void:
	cam.fov = fov
	var q := Vector3(sin(t * 0.83), cos(t * 0.61), 0) * 0.006      # pulso de mano, apenas
	cam.look_at_from_position(p + q * minf(p.distance_to(a), 3.0), a, Vector3.UP)
	if rolido != 0.0:
		cam.rotate_object_local(Vector3.BACK, rolido)


static func _su(x: float, a := 0.0, b := 1.0) -> float: return smoothstep(a, b, x)


## Empieza un plano: gestos, caras y luces. Despues `_encuadre` mueve la camara en cada cuadro.
func _empieza(n: String, que: String) -> void:
	match n + "/" + que:
		"escalera/lejos", "alba/lejos":
			_yo.play("idle", 1.0, 0.0)
			_yo.rotation.y = 0.0
			_cara(_yo, "sereno", 1.0, 0.01)
			_ojos(_yo, null)
			_hilos[n].c = null
		"muelle/lejos":
			_muelle.roja(0.0)
			_muelle.apagar(0.0)
			_aka.visible = true
			_aka.rotation.y = 0.0
			_aka.play("idle", 1.0, 0.0)
			_ojos(_aka, null)
			_viento(_aka, Vector3(-3.4, 0.2, 1.1), 1.4)
			_hilos.muelle.c = null
		"muelle/cielo":
			_muelle.roja(1.0)
			_aka.visible = false      # va muy cerca de la luna: si no, asoma el pelo
		"muelle/vacio":
			_muelle.roja(1.0)
			_aka.visible = false
			_brillo.visible = false
		"alba/cielo":
			_ojos(_yo, _yo.global_position + Vector3(-1.1, 4.2, -9.0))
		"escalera/abajo":
			_yo.play("idle", 1.0, 0.0)
			_yo.rotation.y = 0.0
			_cara(_yo, "sereno", 1.0, 0.01)
			_ojos(_yo, _set.escalera.get_node("Arriba"))
		"escalera/muneca", "alba/muneca":
			_yo.play("mira_muneca", 1.0, 0.0)
			_corte(_yo)
			_ojos(_yo, null)
			_cara(_yo, "melancolia" if n == "alba" else "sorpresa", 0.7, 0.01)
			_cuerpo(_yo, "sereno")
		"escalera/sube":
			_yo.play("idle", 1.0, 0.0)
			_cara(_yo, "sereno", 1.0, 0.01)
			_ojos(_yo, _set.escalera.get_node("Arriba"))
		"muelle/mano":
			_muelle.roja(0.0)
			_muelle.apagar(0.0)
			_aka.visible = true
			_aka.rotation.y = 0.0
			_aka.play("mira_muneca", 1.0, 0.0)
			_corte(_aka)
			_ojos(_aka, null)
			_cara(_aka, "dulce", 1.0, 0.01)
		"muelle/luna":
			_aka.play("idle", 1.0, 0.0)
			_hilos.muelle.c = null
			_viento(_aka, Vector3(-3.4, 0.2, 1.1), 2.0)
		"muelle/cara":
			_aka.visible = true
			_aka.play("idle", 1.0, 0.0)
			_aka.rotation.y = PI * 0.62
			_cara(_aka, "sonrisa_llorosa", 1.0, 0.8)
			_cuerpo(_aka, "melancolia")
			_ojos(_aka, cam)
		"muelle/se_va":
			_muelle.roja(1.0)
			_aka.play("idle", 1.0, 0.3)
			_aka.rotation.y = 0.0
			_ojos(_aka, null)
			_hilos.muelle.c = null
		"muelle/hilo":
			_muelle.roja(1.0)
			_aka.visible = false
			_brillo.visible = false
		"alba/cara":
			_yo.play("mira_muneca", 1.0, 0.0)
			_cara(_yo, "sereno", 1.0, 0.2)
	if _set.has(n):
		_tiro = 0 if n != "alba" else _tiro


## x: segundos dentro del plano; d: cuanto dura.
func _encuadre(n: String, que: String, x: float, d: float) -> void:
	var u := clampf(x / d, 0.0, 1.0)
	match n + "/" + que:
		"escalera/lejos":      # la calle entera, con el sol en el borde de los techos
			if x < 0.12:
				_tender(n)
			var p := _yo.position
			_mira(p + Vector3(1.5 - 0.9 * u, 0.9 + 0.5 * _su(u), 8.6 - 2.4 * _su(u)), p + Vector3(-0.1, 2.5 + 0.3 * u, -6.0), 44.0)
			_corre(n, 0.0)
		"alba/lejos":
			if x < 0.12:
				_tender(n)
			var p := _yo.position
			_mira(p + Vector3(-1.4 + 0.6 * u, 3.4 - 1.5 * _su(u), 7.4 - 1.2 * u), p + Vector3(0.1, 1.9, -6.0), 46.0)
			_corre(n, 1.0, 0.02)
		"alba/cielo":      # el hilo se va por arriba de los techos, y la camara con el
			_tender(n)
			var p := _yo.position
			var k := _su(u, 0.0, 0.95)
			_mira(p + Vector3(0.55 - 0.3 * k, 1.75 + 1.9 * k, 2.1 - 1.4 * k), p + Vector3(-0.5 - 0.5 * k, 2.0 + 7.5 * k, -9.0), 46.0 - 4.0 * k)
			_corre(n, 1.0, 0.03)
		"nieve/ventana":      # a ras de la nieve, junto a las ventanas prendidas
			_mira(Vector3(2.6 - 1.2 * u, 1.15 + 0.35 * u, 9.0 - 5.0 * u), Vector3(-3.6, 2.3 + 0.8 * u, -9.0), 38.0, 0.02 * u)
			_corre("nieve", 0.72 + 0.2 * u, 0.10)
		"neon/alto":      # desde el piso, los carteles y el hilo contra el cielo
			_mira(Vector3(0.5 - 0.4 * u, 1.0 + 0.7 * u, -8.0 - 5.0 * u), Vector3(0.0, 11.0 + 5.0 * u, -26.0 - 5.0 * u), 64.0, -0.10 + 0.20 * u)
			_corre("neon", 0.62 + 0.38 * u, 0.12)
		"muelle/lejos":      # la punta del muelle, sola, con la luna todavia blanca
			if x < 0.12:
				_tender("muelle")
			_mira(Vector3(MenuStage.EJE - 0.115 * (3.6 - 1.2 * _su(u)), 1.75 - 0.35 * _su(u), 3.6 - 1.2 * _su(u)), Vector3(MenuStage.EJE + 0.115 * 8.0, 1.95, -9.05), 46.0 - 3.0 * u)
			_corre("muelle", 0.70, 0.05)
		"muelle/cielo":      # la luna llena la pantalla
			_mira(Vector3(MenuStage.EJE + 0.115 * 2.0, 1.3, -3.0), Vector3(MenuStage.EJE + 0.115 * 8.0, 2.55 - 0.05 * u, -9.05), 20.0 - 5.0 * _su(u))
			_corre("muelle", 0.0)
		"muelle/vacio":      # el mismo lugar, sin nadie
			_muelle.apagar(1.1)
			_mira(Vector3(MenuStage.EJE - 0.115 * (2.2 + 1.3 * u), 1.45 + 0.35 * u, 2.2 + 1.3 * u), Vector3(MenuStage.EJE + 0.115 * 8.0, 1.90, -9.05), 44.0)
			_corre("muelle", 0.0)
		"escalera/abajo":
			var p := _yo.position
			_mira(p + Vector3(-1.15 + u * 0.35, 0.55 + u * 0.55, 4.2 - u * 0.9), p + Vector3(-0.55, 2.25 + u * 0.55, -4.0), 46.0 - u * 3.0)
			_corre("escalera", 0.0)
		"escalera/muneca":
			_tender("escalera")
			var m := _mano_de(_yo)
			_mira(m + Vector3(-0.34 + 0.06 * u, 0.10, -0.46), m + Vector3(0.05, 0.07, 0.10), 40.0)
			_corre("escalera", 0.164 * _su(u, 0.12, 0.8), 0.012)
		"escalera/sube":
			if x < 0.5:
				_tender("escalera")
			var p := _yo.position
			_mira(p + Vector3(-1.75, 1.15 + 1.9 * _su(u), 2.3 - 0.9 * u), p + Vector3(-0.75 - 0.4 * u, 1.5 + 2.4 * _su(u), -2.6 - 3.6 * _su(u)), 50.0)
			_corre("escalera", lerpf(0.10, 1.0, _su(u, 0.0, 0.92)), 0.035)
		"torii/vuela":
			var l := _camino.get_baked_length()
			var s := 5.0 + 27.0 * u + 9.0 * u * u
			var o := _camino.sample_baked(s) + Vector3(0.38, 1.36 + 0.1 * sin(x * 2.0), 0)
			_mira(o, _camino.sample_baked(s + 7.0) + Vector3(0, 1.55, 0), 72.0, sin(x * 1.3) * 0.05)
			_corre("torii", (s + 8.0) / l, 0.10)
		"nieve/vuela":
			var c: Variant = _hilos.nieve.c
			if c == null:
				_tender("nieve")
			_mira(Vector3(5.2 - 3.5 * u, 3.4 + 4.6 * _su(u), 17.0 - 17.0 * u), Vector3(-0.5, 4.2 + 2.6 * u, -14.0 - 16.0 * u), 58.0, 0.03 - 0.06 * u)
			_corre("nieve", 0.10 + 0.62 * _su(u, 0.0, 1.0), 0.22)
		"neon/vuela":
			_mira(Vector3(0.6 * sin(x * 1.1), 1.7 + 2.8 * _su(u), 11.0 - 42.0 * u - 8.0 * u * u), Vector3(0.0, 4.6 + 4.0 * u, -22.0 - 52.0 * u), 70.0, sin(x * 1.5) * 0.06)
			_corre("neon", 0.18 + 0.60 * u, 0.20)
		"muelle/mano":
			_tender("muelle")
			var m := _mano_de(_aka)
			_mira(m + Vector3(0.66 - 0.12 * u, 0.34, 0.62 - 0.1 * u), m + Vector3(-0.10, 0.10, -0.22), 40.0)
			_corre("muelle", lerpf(0.72, 1.0, _su(u, 0.05, 0.55)), 0.015)
		"muelle/luna":
			if x < 0.12:
				_tender("muelle")
			_mira(Vector3(MenuStage.EJE + 0.115 * 0.75 * u, 1.05 + 0.10 * u, -1.05 - 0.75 * u), Vector3(MenuStage.EJE + 0.115 * 8.0, 1.05 + 0.10 * u + 0.80, -9.05), 42.0 - 3.0 * u)      # todo en el eje: torii, luna y ella
			var r := _su(x, 1.4, 5.6)
			_muelle.roja(r)
			_viento(_aka, Vector3(-3.4, 0.2, 1.1), 1.6 + 1.6 * r)
			_corre("muelle", 1.0, 0.05 + 0.05 * r)
		"muelle/cara":
			_muelle.roja(1.0)
			_muelle.apagar(_su(x, 0.4, d) * 1.1)
			var c := _aka.position + Vector3(0, 1.44, 0)
			var f := Basis(Vector3.UP, _aka.rotation.y) * Vector3(0, 0, -1)
			_mira(c + (f.rotated(Vector3.UP, 0.34)) * (1.02 - 0.12 * u) + Vector3(0, 0.02, 0), c + Vector3(0, -0.02, 0) + f.cross(Vector3.UP) * 0.08, 30.0)
			_corre("muelle", 0.0)
		"muelle/se_va":
			if x < 0.12:
				_tender("muelle")
			_muelle.apagar(1.1)
			_mira(Vector3(MenuStage.EJE + 0.115 * (0.85 - 0.5 * u), 1.18, -1.9 + 0.5 * u), Vector3(MenuStage.EJE + 0.115 * 8.0, 1.85, -9.05), 42.0)
			if not _polvo.emitting and x > 0.15 and x < 0.4:
				_polvo.restart()
				_polvo.emitting = true
			var k := _su(x, 0.3, 1.35) * (1.0 - _su(x, 1.35, 2.4))
			_brillo.visible = k > 0.01
			_brillo.position = _aka.position + Vector3(0, 0.88, 0)
			(_brillo.material_override as ShaderMaterial).set_shader_parameter("k", k)
			_aka.visible = x < 1.32
			_corre("muelle", 1.0 - _su(x, 1.2, 1.5), 0.05)
		"muelle/hilo":
			if x < 0.12 and _hilos.suelto.c == null:
				_tender("suelto")
			_muelle.apagar(1.1)
			_corre("muelle", 0.0)
			_mira(Vector3(1.75 - 0.15 * u, 0.62 + 0.08 * u, -4.45), Vector3(1.15, 0.05, -5.9), 40.0)
			_corre("suelto", 1.0, 0.008)
		"alba/muneca":
			_tender("alba")
			var m := _mano_de(_yo)
			_mira(m + Vector3(-0.30 - 0.06 * u, 0.06, -0.48), m + Vector3(0.05, 0.07, 0.10), 38.0)
			_corre("alba", 1.0, 0.022)
		"alba/cara":
			var c := _yo.position + Vector3(0, 1.36, 0)
			var tira := 0.0
			for i in 2:
				var q: float = t - TIRON[i]
				if q > 0.0 and q < 0.55:
					tira = maxf(tira, exp(-q * 7.0) * _su(q, 0.0, 0.05))
				if q > 0.0 and _tiro == i:
					_tiro = i + 1
					_tironazo(i)
			_tender("alba")
			_mira(c + Vector3(-0.50, 0.10, -1.05) + Vector3(-0.02, 0.012, 0.0) * tira, c + Vector3(-0.05, -0.02 + 0.03 * _su(x, 1.0, 2.0), 0), 36.0 - 3.0 * _su(x, 1.0, 2.8))
			_corre("alba", 1.0, lerpf(0.030, 0.0, tira))


func _tironazo(i: int) -> void:
	AudioManager.ui("note_%d" % (2 + i * 2), -4.0)
	Haptics.pulse(60 + 40 * i, 0.8)
	_cara(_yo, "sorpresa", 0.7, 0.12)
	if i == 1:
		_yo.play("aprieta_manos", 1.0, 0.5)
		_ojos(_yo, _yo.global_position + Vector3(-1.1, 4.2, -9.0))


# ---------------------------------------------------------------- pantalla y reloj

func _interfaz() -> void:
	var c := CanvasLayer.new()
	c.layer = 5
	add_child(c)
	_pantalla = Control.new()
	_pantalla.theme = UITheme.get_theme()
	_pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(_pantalla)
	for q: Array in [[0.0, 0.085], [0.915, 1.0]]:      # franjas de cine
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.anchor_right = 1.0
		f.anchor_top = q[0]
		f.anchor_bottom = q[1]
		_pantalla.add_child(f)
	_claro = ColorRect.new()
	_claro.color = Color(1.0, 0.95, 0.90, 0.0)
	_tela = ColorRect.new()
	_tela.color = Color.BLACK
	for r: ColorRect in [_claro, _tela]:
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pantalla.add_child(r)
	_sub = HiloMenu.serif(33)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.04, 0.85))
	_sub.add_theme_constant_override("outline_size", 9)
	_sub.anchor_left = 0.12
	_sub.anchor_right = 0.88
	_sub.anchor_top = 0.885
	_sub.anchor_bottom = 0.885
	_sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pantalla.add_child(_sub)
	_titulo = CenterContainer.new()
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := HiloMenu.titulo(190)
	for l: Label in v.find_children("*", "Label", true, false):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.add_child(v)
	_titulo.modulate.a = 0.0
	_pantalla.add_child(_titulo)
	_titulo.draw.connect(_hilo_del_titulo)
	var m := UITheme.safe_margins(_pantalla)
	_saltar = UITheme.button("Saltear", saltar)
	_saltar.flat = true
	_saltar.anchor_left = 1.0
	_saltar.anchor_right = 1.0
	_saltar.offset_left = -190.0 - m.z
	_saltar.offset_right = -26.0 - m.z
	_saltar.offset_top = 8.0 + m.y
	_saltar.offset_bottom = 60.0 + m.y
	_saltar.modulate.a = 0.0
	_pantalla.add_child(_saltar)


## Una linea roja que cruza la pantalla por debajo del nombre y se ata sola.
func _hilo_del_titulo() -> void:
	var s := _titulo.size
	var x := t - cuando_titulo - 0.6
	var k := _su(x, 0.0, 1.5)
	var pts := PackedVector2Array()
	var y0 := s.y * 0.5 + 168.0
	for i in 121:
		var u := i / 120.0
		if u > k:
			break
		pts.append(Vector2(u * s.x, y0 + sin(u * 9.0 + t * 0.9) * 14.0 * sin(u * PI) - 5.0 * sin(u * 23.0 - t * 1.3)))
	if pts.size() > 1:
		_titulo.draw_polyline(pts, Color(1.0, 0.15, 0.15, 0.25), 9.0, true)
		_titulo.draw_polyline(pts, HiloMenu.ROJO, 3.2, true)
	if k > 0.55:
		HiloMenu.monito(_titulo, pts[60], 15.0 * _su(x, 0.8, 1.2), 0.0)


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		saltar()


func _process(dt: float) -> void:
	if not _listo or quieta:
		return
	if not repetir:
		Warm.pump()      # mientras tanto el mundo se va leyendo en otro hilo
	_a(t + minf(dt, 0.1))


## Pone la apertura en el segundo `s`.
func _a(s: float) -> void:
	t = s
	var k := 0
	while k + 1 < planos.size() and t >= float(planos[k + 1][0]):
		k += 1
	var p: Array = planos[k]
	if k != _plano:
		_plano = k
		if p[2] == "fin":
			saltar()
			return
		_mostrar(p[1])
		_empieza(p[1], p[2])
		if p[2] == "titulo":
			AudioManager.ui("bell", -9.0)
	if p[1] != "":
		_encuadre(p[1], p[2], t - float(p[0]), float(planos[k + 1][0]) - float(p[0]))
	var n := 0.0
	for q: Array in negros:
		if t >= q[0] - 0.6 and t < q[1]:
			n = maxf(n, _su(t, q[0] - 0.6, q[0]) if q[2] > 0.0 else float(t >= q[0]))
		elif t >= q[1] and q[2] > 0.0:
			n = maxf(n, 1.0 - _su(t, q[1], q[1] + q[2]))
	_tela.color.a = n
	var b := 0.0
	for q: Array in blancos:
		b = maxf(b, maxf(0.0, 1.0 - absf(t - q[0]) / q[1]))
	_claro.color.a = b * 0.9
	_titulo.modulate.a = _su(t, cuando_titulo + 0.4, cuando_titulo + 1.4) * (1.0 - _su(t, cuando_titulo + 4.9, cuando_titulo + 5.7))
	if _titulo.modulate.a > 0.0:
		_titulo.queue_redraw()
	_saltar.modulate.a = 0.55 * _su(t, 2.0, 3.0) * (1.0 - _su(t, cuando_titulo - 0.6, cuando_titulo))
	while _voz < voces.size() and t >= float(voces[_voz][2]):
		if t < float(voces[_voz][2]) + 0.5:
			AudioManager.voz(voces[_voz][0])
		_voz += 1
	var a := 0.0
	if _voz > 0:
		var q: Array = voces[_voz - 1]
		var fin: float = minf(float(q[2]) + duras[_voz - 1] + 0.7, float(voces[_voz][2]) - 0.15 if _voz < voces.size() else 1e9)
		a = _su(t, q[2], float(q[2]) + 0.25) * (1.0 - _su(t, fin - 0.3, fin))
		if _sub.text != q[1]:
			_sub.text = q[1]
	_sub.modulate.a = a


const DURA := [2.1, 6.6, 5.8, 5.5, 3.3, 4.4, 4.8, 3.7, 5.4]
var _saliendo := false


func saltar() -> void:
	if _saliendo:
		return
	_saliendo = true
	_listo = false
	AudioManager.callar()
	_tela.color.a = 1.0
	_titulo.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_saltar.visible = false
	if not repetir and Life.active:
		Life.s.apertura = true
		Life.save_game()
	termino.emit()
	if get_tree().current_scene == self:
		Game.change_scene("res://scenes/menu.tscn" if repetir else "res://scenes/open_world.tscn")
