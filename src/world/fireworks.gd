class_name Fireworks
extends Node3D
## Fuegos artificiales: cohetes que suben y revientan en esferas, palmeras y anillos. Pocas particulas y todas en un solo dibujo.

const N := 560                    ## chispas en total
const PER := 80
const PAL := [Color(1.0, 0.16, 0.08), Color(1.0, 0.62, 0.18), Color(1.0, 0.30, 0.62), Color(0.45, 0.70, 1.0), Color(1.0, 0.92, 0.70), Color(0.50, 1.0, 0.62)]

var keep := 0.0                   ## segundos que sigue el espectaculo
var _mm: MultiMesh
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _life := PackedFloat32Array()
var _full := PackedFloat32Array()
var _shells: Array = []           ## cohetes subiendo: {p, v, t, c}
var _slot := 0
var _next := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 32
	g.height = 32
	m.albedo_texture = g
	q.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_mm.instance_count = N
	var n := MultiMeshInstance3D.new()
	n.multimesh = _mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-160, -10, -120), Vector3(320, 240, 240))
	add_child(n)
	_p.resize(N)
	_v.resize(N)
	_c.resize(N)
	_life.resize(N)
	_full.resize(N)
	for i in N:
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


func _process(dt: float) -> void:
	keep -= dt
	_next -= dt
	if keep > 0.0 and _next <= 0.0:
		_next = randf_range(0.35, 1.3)
		_shells.append({"p": Vector3(randf_range(-75, 75), 0, randf_range(-25, 25)), "v": Vector3(randf_range(-4, 4), randf_range(48, 62), 0), "t": randf_range(1.5, 2.1), "c": PAL.pick_random()})
	for s: Dictionary in _shells:
		s.v.y -= 22.0 * dt
		s.p += s.v * dt
		s.t -= dt
		_spark(s.p, Vector3(randf_range(-1, 1), -3, randf_range(-1, 1)), Color(1.0, 0.7, 0.35), 0.5)
		if s.t <= 0.0:
			_burst(s.p, s.c)
	_shells = _shells.filter(func(s: Dictionary) -> bool: return s.t > 0.0)
	var any := false
	for i in N:
		if _life[i] <= 0.0:
			continue
		any = true
		_life[i] -= dt
		var u := clampf(_life[i] / _full[i], 0.0, 1.0)
		_v[i] = _v[i] * pow(0.30, dt) + Vector3.DOWN * 7.0 * dt
		_p[i] += _v[i] * dt
		var tw := 0.7 + 0.3 * sin(_life[i] * 40.0 + i)
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.5 + 0.9 * u) if _life[i] > 0.0 else Vector3.ZERO), _p[i]))
		_mm.set_instance_color(i, _c[i] * (u * u * 3.4 * tw))
	visible = any or keep > 0.0
	if not visible and _shells.is_empty():
		set_process(false)


func light() -> void:
	keep = 2.0
	set_process(true)
	visible = true


func _spark(p: Vector3, v: Vector3, c: Color, l: float) -> void:
	_slot = (_slot + 1) % N
	_p[_slot] = p
	_v[_slot] = v
	_c[_slot] = c
	_life[_slot] = l
	_full[_slot] = l


func _burst(p: Vector3, c: Color) -> void:
	var kind := randi() % 3
	var two: Color = PAL.pick_random()
	for i in PER:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		if kind == 1:
			d = Vector3(cos(i * TAU / PER), 0.25 * sin(i * 2.0 * TAU / PER), sin(i * TAU / PER)).rotated(Vector3.RIGHT, 0.9)
		var sp := randf_range(24, 30) if kind != 2 else randf_range(8, 34)
		_spark(p, d * sp, c if i % 3 else two, randf_range(1.5, 2.6))
	if is_inside_tree():
		AudioManager.at(self, "thunder", global_position + p, -10.0, randf_range(1.7, 2.3), 700.0)
