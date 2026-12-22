class_name SkidMarks
extends MeshInstance3D
## Huellas de goma. Un anillo de cuadrilateros de tamaño fijo compartido por todos los autos: memoria y costo constantes.

const MAX := 900
const MIN_STEP := 0.35

var _v := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()
var _n := 0
var _last := {}
var _dirty := false
var _mesh := ArrayMesh.new()
var _vehicles: Array[Vehicle] = []
var _acc := 0.0


func setup(cars: Array[Vehicle]) -> void:
	_vehicles = cars
	_v.resize(MAX * 4)
	_c.resize(MAX * 4)
	_uv.resize(MAX * 4)
	for q in MAX:
		var o := q * 4
		_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		_uv[o] = Vector2(0, 0)
		_uv[o + 1] = Vector2(1, 0)
		_uv[o + 2] = Vector2(1, 1)
		_uv[o + 3] = Vector2(0, 1)
	mesh = _mesh
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://assets/textures/skid.png")
	m.roughness = 0.7
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(dt: float) -> void:
	for c in _vehicles:
		if not is_instance_valid(c):
			continue
		for k in 4:
			var w := c.wheels[k]
			var key := c.get_instance_id() * 4 + k
			var wet := 1.0 - c.wetness * 0.75
			var hard := w.surface in ["asphalt", "curb", "sidewalk"]
			var a := clampf((w.slip - (0.12 if hard else -0.3)) * 0.8, 0.0, 0.55) * wet
			if not w.grounded or a < 0.03 or absf(c.speed) < 2.0:
				_last.erase(key)
				continue
			var p := w.contact + w.normal * 0.018
			if not _last.has(key):
				_last[key] = [p, null, null, 0.0]
				continue
			var l: Array = _last[key]
			var d: Vector3 = p - l[0]
			if d.length() < MIN_STEP:
				continue
			if d.length() > 6.0:
				_last.erase(key)
				continue
			var half := 0.13 if k < 2 else 0.155
			var side := d.normalized().cross(w.normal) * half
			var o := _n * 4
			var col := Color(0.012, 0.012, 0.013, a) if hard else Color(0.10, 0.075, 0.05, a * 0.8)
			var prev := Color(col, l[3])
			_v[o] = l[1] if l[1] != null else l[0] - side
			_v[o + 1] = l[2] if l[2] != null else l[0] + side
			_v[o + 2] = p + side
			_v[o + 3] = p - side
			_c[o] = prev
			_c[o + 1] = prev
			_c[o + 2] = col
			_c[o + 3] = col
			_n = (_n + 1) % MAX
			_last[key] = [p, p - side, p + side, a]
			_dirty = true
	_acc += dt
	if _dirty and _acc > 0.05:
		_acc = 0.0
		_dirty = false
		_mesh.clear_surfaces()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_COLOR] = _c
		arr[Mesh.ARRAY_TEX_UV] = _uv
		arr[Mesh.ARRAY_INDEX] = _i
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
