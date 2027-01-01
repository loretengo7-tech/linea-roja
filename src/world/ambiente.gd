class_name Ambiente
extends Node3D
## El aire del campo: polen a contraluz, hojas que caen, luciernagas de noche y haces de sol entre los arboles. Todo gira alrededor de la camara y se
## apaga con lluvia, bajo techo y en Bajo.

const CELDA := 9.0                     ## un haz por casillero, siempre en el mismo lugar del mundo
const LADO := 5

var _polen: GPUParticles3D
var _hojas: GPUParticles3D
var _bichos: GPUParticles3D
var _haces: MultiMeshInstance3D
var _mh: ShaderMaterial
var _celda := Vector2i(1 << 20, 0)
var _verde := 0.0
var _t := 0.0
var _dentro := false
var _pasto := Hierba.new()
var todo := false                      ## siembra todo el pasto de una vez (capturas)


func _init() -> void:
	name = "Ambiente"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	add_child(_pasto)
	_polen = _nube(110, 9.0, Vector3(13, 4, 13), Vector2(0.018, 0.018), Color(1.0, 0.93, 0.72, 0.55), 0.25, Vector3(0.12, 0.05, 0.03), false)
	_hojas = _nube(26, 9.0, Vector3(14, 1.5, 14), Vector2(0.075, 0.05), Color(0.62, 0.60, 0.20, 1.0), 0.5, Vector3(0.05, -0.22, 0.03), true)
	_bichos = _nube(46, 7.0, Vector3(16, 1.1, 16), Vector2(0.05, 0.05), Color(1.9, 2.6, 0.55, 1.0), 0.35, Vector3(0.0, 0.03, 0.0), false)
	_mh = ShaderMaterial.new()
	_mh.shader = load("res://shaders/haz.gdshader")
	_mh.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.5, 0)
	q.material = _mh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = LADO * LADO * 2
	_haces = MultiMeshInstance3D.new()
	_haces.multimesh = mm
	_haces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haces.extra_cull_margin = 60.0
	_haces.layers = 4
	_haces.visible = false
	add_child(_haces)


func _nube(n: int, vida: float, caja: Vector3, tam: Vector2, c: Color, revuelo: float, cae: Vector3, gira: bool) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = caja
	m.direction = cae.normalized()
	m.spread = 25.0
	m.initial_velocity_min = cae.length() * 0.6
	m.initial_velocity_max = cae.length() * (4.0 if gira else 1.4)
	m.gravity = Vector3.ZERO
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.turbulence_enabled = true
	m.turbulence_noise_strength = revuelo
	m.turbulence_noise_scale = 2.4
	m.turbulence_influence_min = 0.05
	m.turbulence_influence_max = 0.16
	if gira:
		m.angle_min = -180.0
		m.angle_max = 180.0
		m.angular_velocity_min = -140.0
		m.angular_velocity_max = 140.0
		m.hue_variation_min = -0.06
		m.hue_variation_max = 0.05
	var g := Gradient.new()      # aparecen y se van de a poco; las luciernagas, ademas, titilan
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0]) if n != 46 else PackedFloat32Array([0.0, 0.12, 0.26, 0.42, 0.56, 0.72, 0.86, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]) if n != 46 else PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.05), Color.WHITE, Color(1, 1, 1, 0.0), Color.WHITE, Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if not gira else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.billboard_keep_scale = true
	mt.albedo_texture = load("res://assets/textures/glow.png")
	mt.albedo_color = c
	if gira:
		var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)      # una hoja: dos arcos y el nervio
		for y in 32:
			for x in 32:
				var u := (x + 0.5) / 16.0 - 1.0
				var v := absf((y + 0.5) / 16.0 - 1.0)
				var l := (1.0 - u * u) * 0.62
				im.set_pixel(x, y, Color(1, 1, 1, clampf((l - v) * 8.0, 0.0, 1.0)) * Color(0.7, 0.7, 0.7, 1.0) if v < 0.07 else Color(1, 1, 1, clampf((l - v) * 8.0, 0.0, 1.0)))
		im.generate_mipmaps()
		mt.albedo_texture = ImageTexture.create_from_image(im)
	var q := QuadMesh.new()
	q.size = tam
	q.material = mt
	var p := GPUParticles3D.new()
	p.process_material = m
	p.draw_pass_1 = q
	p.amount = n
	p.lifetime = vida
	p.preprocess = vida
	p.visibility_aabb = AABB(-caja - Vector3.ONE * 6.0, caja * 2.0 + Vector3.ONE * 12.0)
	p.layers = 4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.visible = false
	add_child(p)
	return p


static func _az(i: int, j: int, k: int) -> float:
	return fposmod(sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453, 1.0)


## Llamar en cada cuadro. `campo` = la camara esta al aire libre en el pais.
func tick(dt: float, cam: Transform3D, sky: WorldSky, campo: bool, quien := Vector3.INF, auto := Vector4.ZERO, barrio: Ward = null) -> void:
	var hay: bool = campo and GraphicsSettings.look > 0 and not sky.indoor
	var dentro := WorldSky.tapado(cam.origin)      # en la terminal de un aeropuerto no hay polen ni hojas volando
	if hay or barrio: _pasto.lugar(barrio.id if barrio else "", barrio.origin if barrio else Vector3.ZERO)
	_pasto.tick(cam.origin, hay or barrio != null and not sky.indoor, todo)
	if _pasto.visible:
		_pasto.pisa(Vector4(quien.x, quien.y, quien.z, 0.55) if quien.is_finite() and auto.w == 0.0 else Vector4.ZERO, auto)
		_pasto.rocio(smoothstep(4.6, 5.6, sky.hour) * smoothstep(8.6, 6.8, sky.hour) * float(float(sky.state.get("rain", 0.0)) < 0.1))
	_t -= dt
	if dentro != _dentro:
		_dentro = dentro
		_t = 0.0
	if _t <= 0.0:
		_t = 0.3
		if hay and not dentro:
			var b := Pais.bioma(cam.origin.x, cam.origin.z)
			_verde = clampf(b.r * 1.3 + b.g * 0.4, 0.0, 1.0) * (1.0 - b.a)
		else:
			_verde = 0.0
		var seco := clampf(1.0 - float(sky.state.get("rain", 0.0)) * 4.0, 0.0, 1.0) * (1.0 - sky.nevando)
		var sol := float(sky.sun.shadow_enabled) * (1.0 - sky.night) * (1.0 - float(sky.state.get("grey", 0.0)))
		var va := Viento.dir() * Viento.fuerza      # hojas y polen van para donde sopla
		var mo := _hojas.process_material as ParticleProcessMaterial
		mo.direction = (va * 2.4 + Vector3(0, -0.22, 0)).normalized()
		mo.initial_velocity_min = 0.14 + va.length() * 1.2
		mo.initial_velocity_max = 0.9 + va.length() * 3.6
		var mp := _polen.process_material as ParticleProcessMaterial
		mp.direction = (va + Vector3(0, 0.05, 0)).normalized()
		mp.initial_velocity_max = 0.18 + va.length() * 1.5
		_on(_polen, _verde * seco * sol)
		_on(_hojas, _verde * seco * (1.0 - sky.night) * smoothstep(0.35, 0.7, _verde) * (0.6 + 0.9 * Viento.fuerza))
		_on(_bichos, _verde * seco * smoothstep(0.75, 1.0, sky.night))
		var f := smoothstep(0.45, 0.85, _verde) * sol * (0.6 + 1.5 * smoothstep(0.75, 0.25, sky.sun.basis.z.y)) if not Estilo.mundo else 0.0      # con el sol bajo se marcan mas
		_haces.visible = f > 0.02 and GraphicsSettings.look > 0
		_mh.set_shader_parameter("fuerza", f)
		_mh.set_shader_parameter("sol", sky.sun.basis.z)
		_mh.set_shader_parameter("color", sky.sun.light_color)
		if _haces.visible:
			_sembrar(cam.origin)
	var ad := -cam.basis.z
	var c := cam.origin + Vector3(ad.x, 0, ad.z).normalized() * 9.0
	_polen.global_position = c + Vector3.UP
	_hojas.global_position = c + Vector3.UP * 4.0
	_bichos.global_position = Vector3(c.x, cam.origin.y - 0.6, c.z)


## Los dos que mas aire mueven cerca de la camara: el propio y el mas proximo del transito. Los camiones y micros, el doble.
func pasa(cam: Vector3, auto: Vehicle, transito: Array) -> void:
	if not _pasto.visible: return
	var a := [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	if auto and auto.linear_velocity.length() > 6.0:
		var v := auto.linear_velocity
		var u := Vector2(v.x, v.z).normalized()
		a[0] = Vector4(auto.global_position.x, auto.global_position.y, auto.global_position.z, auto.config.size.z * 0.5)
		a[1] = Vector4(u.x, u.y, smoothstep(6.0, 26.0, v.length()), auto.config.size.x * 0.5)
	var cerca := 2500.0
	for c: Dictionary in transito:
		var x: Transform3D = c.xf
		var d := x.origin.distance_squared_to(cam)
		if d < cerca and float(c.v) > 6.0:
			cerca = d
			var u := Vector2(-x.basis.z.x, -x.basis.z.z).normalized()
			a[2] = Vector4(x.origin.x, x.origin.y, x.origin.z, float(c.len) * 0.5)
			a[3] = Vector4(u.x, u.y, smoothstep(5.0, 18.0, float(c.v)) * (1.0 + 0.8 * smoothstep(5.5, 9.0, float(c.len))), float(c.w) * 0.5)
	if RailLine.pasa_v > 5.0:      # el tren le gana a los autos: mueve mucho mas aire y su cola es larga
		var x := RailLine.pasa
		var u := Vector2(-x.basis.z.x, -x.basis.z.z).normalized()
		a[2] = Vector4(x.origin.x, x.origin.y, x.origin.z, ShibKit.CAR_L * 1.5)
		a[3] = Vector4(u.x, u.y, smoothstep(5.0, 16.0, RailLine.pasa_v) * 2.2, 1.5)
	_pasto.estela(a)


func _on(p: GPUParticles3D, k: float) -> void:
	var on := k > 0.05
	if on != p.visible:
		p.visible = on
		p.emitting = on
		if on:
			p.restart()
	p.amount_ratio = clampf(k * float(GraphicsSettings.profile.particles), 0.05, 1.0)


func _sembrar(at: Vector3) -> void:
	var c := Vector2i(floori(at.x / CELDA), floori(at.z / CELDA))
	if c == _celda:
		return
	_celda = c
	var mm := _haces.multimesh
	var n := 0
	for j in range(-LADO + 1, LADO + 1):
		for i in LADO:
			var a := c.x + (i - 2) * 2
			var b := c.y + j
			var x := (a + _az(a, b, 1)) * CELDA
			var z := (b + _az(a, b, 2)) * CELDA
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(x, Pais.suelo(x, z), z)))
			mm.set_instance_custom_data(n, Color(_az(a, b, 3), 0, 0))
			n += 1
