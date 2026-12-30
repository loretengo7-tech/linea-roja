class_name Aleros
extends Node3D
## Lo que hacen los techos con el tiempo: en un aguacero las canaletas desbordan en hilos de agua, y cuando afloja la nevada se desprenden tandas de
## nieve. Usa los mismos aleros que anotan los barrios para las gotas (Cables) y solo los que rodean a la camara.

const ALCANCE := 34.0
const HILOS := [0, 10, 18, 28]

var _mm: MultiMesh
var _nodo: MultiMeshInstance3D
var _mat: ShaderMaterial
var _nieve: GPUParticles3D
var _colma := 0.0                      ## 0..1: cuanta agua junto la canaleta; tarda en desbordar y sigue un rato despues
var _peso := 0.0                       ## nieve acumulada en los techos
var _t := 0.0
var _cae := 6.0
var _en := Vector3.INF


func _init() -> void:
	name = "Aleros"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = Vector2.ONE
	p.subdivide_depth = 6
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/desborde.gdshader")
	p.material = _mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = p
	_mm.instance_count = HILOS[3]
	_mm.visible_instance_count = 0
	_nodo = MultiMeshInstance3D.new()
	_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nodo.multimesh = _mm
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_nodo.layers = 4
	_nodo.visible = false
	add_child(_nodo)
	_nieve = _tanda()


func _tanda() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1.1, 0.06, 0.12)
	m.direction = Vector3(0, -0.2, 1)
	m.spread = 25.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.8
	m.gravity = Vector3(0, -6.5, 0)
	m.angle_max = 360.0
	m.scale_min = 0.4
	m.scale_max = 1.5
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.8, Color.WHITE)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/humo.gdshader")
	mt.set_shader_parameter("dibujo", load("res://assets/textures/smoke.png"))
	mt.set_shader_parameter("hojas", 2.0)
	mt.set_shader_parameter("cerca", Vector2(0.2, 1.0))
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	q.material = mt
	var n := GPUParticles3D.new()
	n.process_material = m
	n.draw_pass_1 = q
	n.amount = 70
	n.lifetime = 1.3
	n.one_shot = true
	n.explosiveness = 0.82
	n.emitting = false
	n.local_coords = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers = 4
	n.visibility_aabb = AABB(Vector3(-4, -14, -4), Vector3(8, 16, 8))
	add_child(n)
	return n


func tick(dt: float, cam: Vector3, sky: WorldSky, afuera: bool) -> void:
	var lluvia: float = sky.state.get("rain", 0.0)
	_colma = move_toward(_colma, smoothstep(0.75, 0.98, lluvia), dt * (0.05 if lluvia > 0.7 else 0.025))
	_peso = clampf(_peso + dt * (0.02 * sky.nevando if sky.nevando > 0.1 else -0.004 if sky.frio > 0.3 else -0.03), 0.0, 1.0)
	var anda := afuera and GraphicsSettings.level > 0 and not sky.indoor
	_nodo.visible = anda and _colma > 0.05
	if _nodo.visible:
		_mat.set_shader_parameter("fuerza", _colma)
		var b := CityGlow.at(cam)
		_mat.set_shader_parameter("luz", Vector3(0.62, 0.68, 0.76).lerp(Vector3(0.10 + b.r * 0.5, 0.11 + b.g * 0.5, 0.15 + b.b * 0.5), sky.night))
		_t -= dt
		if _t <= 0.0 and (_en.distance_to(cam) > 4.0 or _t < -4.0):
			_t = 0.5
			_en = cam
			_hilos(cam)
	else:
		_en = Vector3.INF
	if anda and _peso > 0.3:      # cada tanto, y mas seguido cuanto mas cargado
		_cae -= dt * lerpf(0.4, 1.6, _peso)
		if _cae <= 0.0:
			_cae = randf_range(7.0, 16.0)
			_suelta(cam, sky.night)


static func _techos(cam: Vector3) -> Array:
	return Cables.cerca(cam, ALCANCE).filter(func(v: Array) -> bool: return v[4] and (v[0] as Vector3).distance_to(v[1]) > 0.8 and Cables._lejos(v, cam) < ALCANCE)


func _hilos(cam: Vector3) -> void:
	var l := _techos(cam)
	l.sort_custom(func(x: Array, y: Array) -> bool: return Cables._lejos(x, cam) < Cables._lejos(y, cam))
	var n := 0
	for v: Array in l:
		var a: Vector3 = v[0]
		var z: Vector3 = v[1]
		var largo := a.distance_to(z)
		for k in maxi(1, int(largo / 3.5)):      # donde rebalsa es siempre el mismo lugar del techo
			if n >= HILOS[GraphicsSettings.level]: break
			var s := fposmod(sin(a.x * 12.9898 + a.z * 78.233 + k * 37.7) * 43758.5453, 1.0)
			var p := a.lerp(z, (k + 0.2 + 0.6 * s) / maxf(1.0, int(largo / 3.5)))
			var alto := float(v[3]) + p.y - a.y
			for w: Array in l:      # si abajo hay otro techo, el agua termina ahi
				var baja: float = p.y - w[0].y
				if baja > 0.6 and baja < alto:
					var q := Geometry3D.get_closest_point_to_segment(p, w[0], w[1])
					if Vector2(q.x - p.x, q.z - p.z).length() < 5.0: alto = baja
			var x := (z - a).normalized() * (0.16 + 0.30 * fposmod(s * 7.3, 1.0))
			_mm.set_instance_transform(n, Transform3D(Basis(x, Vector3.UP * alto, x.normalized().cross(Vector3.UP)), p - Vector3(0, alto * 0.5, 0)))
			_mm.set_instance_custom_data(n, Color(s, alto, 0, 0))
			n += 1
	_mm.visible_instance_count = n
	_mm.custom_aabb = AABB(cam - Vector3.ONE * 50.0, Vector3.ONE * 100.0)


func _suelta(cam: Vector3, noche: float) -> void:
	var l := _techos(cam).filter(func(v: Array) -> bool: return Cables._lejos(v, cam) > 4.0)
	if l.is_empty():
		return
	var v: Array = l.pick_random()
	var a: Vector3 = v[0]
	var z: Vector3 = v[1]
	var x := (z - a).normalized()
	_nieve.global_transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), a.lerp(z, randf_range(0.15, 0.85)))
	_nieve.set_instance_shader_parameter("suelo", a.y - float(v[3]) - 0.3)
	((_nieve.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("tinte", Color(0.95, 0.97, 1.0) * lerpf(1.0, 0.30, noche))
	_nieve.restart()
	_peso = maxf(_peso - 0.08, 0.0)
	AudioManager.at(self, "land", _nieve.global_position - Vector3(0, float(v[3]), 0), -14.0)
