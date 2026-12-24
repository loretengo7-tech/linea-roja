class_name ContactShadows
extends MultiMeshInstance3D
## Sombras de contacto de toda la gente y el transito que hay cerca. Sin ellas las figuras parecen flotar, sobre todo de noche.
## Los autos propios traen la suya (VehicleVisual).

const MAX := [36, 64, 96, 128]
const REACH := [24.0, 38.0, 55.0, 70.0]

var world: Node3D
var _buf := PackedFloat32Array()
var _n := 0
var _cap := 0
var _eye := Vector3.ZERO
var _far := 50.0
var _fy := 0.0


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	process_priority = 15
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/contact.gdshader")
	m.render_priority = -1
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or world == null or world.walker == null:
		visible = false
		return
	var lv := GraphicsSettings.level
	if _cap != MAX[lv]:
		_cap = MAX[lv]
		multimesh.instance_count = _cap
		_buf.resize(_cap * 16)
	_far = REACH[lv]
	_eye = cam.global_position
	_n = 0
	var k := lerpf(0.55, 0.80, world.sky.night)
	var w: Walker = world.walker
	for h: Human in get_tree().get_nodes_in_group("gente"):
		if not h.is_visible_in_tree():
			continue
		var p := h.global_position
		var f := 1.0
		if h == w.human and w.mode == Walker.Mode.FOOT:
			if w.is_on_floor() or absf(p.y - _fy) > 4.0:
				_fy = p.y
			f = clampf(1.0 - (p.y - _fy) * 0.45, 0.15, 1.0)
			p.y = _fy
		_put(p, h.global_basis.get_euler().y, 0.19, 0.16, 0.52, k * f)
	if world.shib and world.shib.visible:
		for o: ShibFolk.One in world.shib.folk.folk:
			if o.slot >= 0:
				_put(world.shib.folk.at(o), 0.0, 0.18, 0.15, 0.50, k)
	for c: Dictionary in world.traffic.list:
		var xf: Transform3D = c.xf
		_put_xf(xf.origin, xf.basis.x, xf.basis.y, xf.basis.z, c.w * 0.5, c.len * 0.5, 0.5, minf(k * 1.2, 0.92))
	visible = _n > 0
	if _n == 0:
		return
	multimesh.visible_instance_count = _n
	multimesh.buffer = _buf
	custom_aabb = AABB(_eye - Vector3.ONE * _far * 1.2, Vector3.ONE * _far * 2.4)


func _put(p: Vector3, yaw: float, hx: float, hz: float, soft: float, k: float) -> void:
	_put_xf(p, Vector3(cos(yaw), 0, -sin(yaw)), Vector3.UP, Vector3(sin(yaw), 0, cos(yaw)), hx, hz, soft, k)


func _put_xf(p: Vector3, x: Vector3, y: Vector3, z: Vector3, hx: float, hz: float, soft: float, k: float) -> void:
	if _n >= _cap:
		return
	var d := p.distance_to(_eye)
	if d > _far or k < 0.02:
		return
	var i := _n * 16
	_n += 1
	_buf[i] = x.x; _buf[i + 1] = y.x; _buf[i + 2] = z.x; _buf[i + 3] = p.x
	_buf[i + 4] = x.y; _buf[i + 5] = y.y; _buf[i + 6] = z.y; _buf[i + 7] = p.y + 0.02
	_buf[i + 8] = x.z; _buf[i + 9] = y.z; _buf[i + 10] = z.z; _buf[i + 11] = p.z
	_buf[i + 12] = hx; _buf[i + 13] = hz; _buf[i + 14] = soft
	_buf[i + 15] = k * clampf((_far - d) / (_far * 0.25), 0.0, 1.0)
