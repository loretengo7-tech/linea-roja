class_name Vaho
extends Node3D
## Lo que se ve en el aire segun el tiempo: el aliento y el escape cuando hace frio, el vapor del asfalto caliente cuando le caen las primeras gotas
## y el granizo de las tormentas de primavera, que rebota en el piso y no pasa los techos.

var _aliento: GPUParticles3D
var _escape: GPUParticles3D
var _asfalto: GPUParticles3D
var _granizo: GPUParticles3D
var _gotea: GPUParticles3D
var empapado := 0.0                    ## 0..1: cuanta agua lleva la ropa de quien camina
var _t := 0.0
var _seco := 0.0                       ## segundos de sol sobre la calle: sin eso no hay vapor
var _vapor := 0.0


func _init() -> void:
	name = "Vaho"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_aliento = _nube(12, 1.5, 0.02, Vector2(0.09, 0.42), 0.17, 0.35)
	_aliento.explosiveness = 0.55
	_aliento.one_shot = true
	_escape = _nube(16, 1.7, 0.03, Vector2(0.14, 0.75), 0.15, 0.5)
	_asfalto = _nube(30, 5.0, 0.0, Vector2(1.3, 2.6), 0.075, 0.22)
	var m := _asfalto.process_material as ParticleProcessMaterial
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(15, 0.1, 15)
	m.direction = Vector3.UP
	_asfalto.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 8, 40))
	_granizo = _piedras()
	_gotea = _ropa()


func tick(dt: float, cam: Vector3, sky: WorldSky, boca: Transform3D, a_pie: bool, auto: Vehicle, piso: float) -> void:
	var anda := GraphicsSettings.look > 0 and not sky.indoor
	var lluvia: float = sky.state.get("rain", 0.0)
	var nieva := sky.nevando
	var frio := anda and (nieva > 0.05 or sky.frio > 0.3 or Life.season() == 0 or Life.season() != 2 and (sky.hour < 7.5 or sky.hour > 21.5) and Life.season() == 3)
	var tono := lerpf(1.0, 0.28, sky.night)
	# --- aliento: una bocanada cada tres segundos y pico
	_t -= dt
	if frio and a_pie and _t <= 0.0 and boca.origin.distance_to(cam) < 14.0:
		_t = randf_range(3.0, 3.8)
		_aliento.global_transform = boca
		_tono(_aliento, tono)
		_aliento.restart()
	# --- escape: con el auto en marcha y casi quieto; andando el aire se lo lleva
	var sale := frio and auto != null and not auto.config.exhausts.is_empty() and auto.linear_velocity.length() < 9.0
	if sale:
		_escape.global_transform = auto.global_transform * Transform3D(Basis(Vector3.UP, PI), auto.config.exhausts[0])
		_tono(_escape, tono)
		_escape.set_instance_shader_parameter("suelo", piso)
	_escape.emitting = sale
	# --- asfalto caliente: hace falta que antes le haya dado el sol
	if lluvia < 0.05 and sky.night < 0.2 and float(sky.state.get("grey", 0.0)) < 0.5 and sky.wetness < 0.05 and Life.season() != 0:
		_seco = minf(_seco + dt, 60.0)
	elif lluvia > 0.15 and _seco > 20.0:
		_seco = 0.0
		_vapor = 45.0
	_vapor = maxf(_vapor - dt, 0.0)
	_asfalto.emitting = anda and _vapor > 0.0
	if _asfalto.emitting:
		_asfalto.global_position = Vector3(cam.x, piso + 0.5, cam.z)
		_asfalto.set_instance_shader_parameter("suelo", piso)
		_tono(_asfalto, tono * minf(_vapor / 12.0, 1.0))
	# --- granizo: en lo peor de una tormenta de primavera
	_granizo.emitting = anda and lluvia > 0.92 and nieva < 0.05 and Life.season() == 1
	if _granizo.emitting:
		_granizo.global_position = cam + Vector3(0, 7.0, 0)


## La ropa se empapa a la intemperie y despues gotea un rato bajo techo. `llueve`: la lluvia que le cae encima (0 con paraguas o a cubierto).
func moja(dt: float, llueve: float, cuerpo: Transform3D, se_ve: bool) -> void:
	empapado = minf(empapado + llueve * dt / 14.0, 1.0) if llueve > 0.08 else maxf(empapado - dt / 75.0, 0.0)
	var gotea := GraphicsSettings.look > 0 and se_ve and llueve < 0.08 and empapado > 0.12
	if gotea:
		_gotea.global_transform = Transform3D(Basis.IDENTITY, cuerpo.origin + Vector3(0, 0.72, 0))
		_gotea.amount_ratio = empapado
	_gotea.emitting = gotea


var _mira := 0.0
var _cubierto := false
## Hay algo encima de la cabeza? Se mira dos veces por segundo.
func cubierto(dt: float, w: World3D, p: Vector3) -> bool:
	_mira -= dt
	if _mira <= 0.0:
		_mira = 0.5
		_cubierto = not w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.UP * 14.0, 1)).is_empty()
	return _cubierto


func _ropa() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.20, 0.28, 0.13)
	m.direction = Vector3.DOWN
	m.spread = 6.0
	m.initial_velocity_min = 0.0
	m.initial_velocity_max = 0.25
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.6
	m.scale_max = 1.2
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mt.billboard_keep_scale = true
	mt.albedo_color = Color(0.72, 0.80, 0.90, 0.55)
	var p := _arma(m, mt, 14, 0.36, Vector2(0.006, 0.026))
	p.local_coords = false
	return p


func _tono(p: GPUParticles3D, k: float) -> void:
	((p.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("tinte", Color(0.90 * k, 0.93 * k, 0.97 * k))


## Bocanadas que se abren y se borran. `tam`: de cuanto a cuanto crecen; sale hacia -Z.
func _nube(n: int, vida: float, r: float, tam: Vector2, alfa: float, vel: float) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = maxf(r, 0.001)
	m.direction = Vector3(0, 0.05, -1)
	m.spread = 14.0
	m.initial_velocity_min = vel * 0.6
	m.initial_velocity_max = vel
	m.damping_min = vel * 0.35
	m.damping_max = vel * 0.5
	m.gravity = Vector3(0, 0.12, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	var c := Curve.new()
	c.add_point(Vector2(0, tam.x / tam.y))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.scale_min = tam.y * 0.8
	m.scale_max = tam.y * 1.2
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.15, Color(1, 1, 1, alfa))
	g.add_point(0.5, Color(1, 1, 1, alfa * 0.5))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/humo.gdshader")
	mt.set_shader_parameter("cerca", Vector2(0.05, 0.5))
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.45, Color(1, 1, 1, 0.42))
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	mt.set_shader_parameter("dibujo", tx)
	return _arma(m, mt, n, vida, Vector2.ONE)


func _piedras() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 1.5, 9)
	m.direction = Vector3.DOWN
	m.spread = 4.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 11.0
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.6
	m.scale_max = 1.3
	m.collision_mode = ParticleProcessMaterial.COLLISION_RIGID
	m.collision_bounce = 0.32
	m.collision_friction = 0.25
	var mt := StandardMaterial3D.new()
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.billboard_keep_scale = true
	mt.albedo_color = Color(0.90, 0.95, 1.0)
	mt.roughness = 0.25
	var p := _arma(m, mt, 240 if GraphicsSettings.look > 1 else 120, 2.4, Vector2(0.018, 0.018))
	p.collision_base_size = 0.01
	return p


func _arma(m: Material, mt: Material, n: int, vida: float, tam: Vector2) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = tam
	q.material = mt
	p.process_material = m
	p.draw_pass_1 = q
	p.amount = n
	p.lifetime = vida
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	p.layers = 4
	p.visibility_aabb = AABB(Vector3(-14, -16, -14), Vector3(28, 32, 28))
	add_child(p)
	return p
