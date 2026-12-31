class_name ContactShadows
extends MultiMeshInstance3D
## Sombras de contacto de toda la gente y el transito que hay cerca. Sin ellas las figuras parecen flotar, sobre todo de noche.
## Los autos propios traen la suya (VehicleVisual).

const MAX := [36, 64, 96, 128]
const REACH := [24.0, 38.0, 55.0, 70.0]

var world: Node3D
var _rid: RID
var _n := 0
var _cap := 0
var _eye := Vector3.ZERO
var _far := 50.0
var _fy := 0.0
var _cerca: Array = []
var _de: ShibFolk
var _desde := Vector3.INF
var _vuelta := 0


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
	_rid = multimesh.get_rid()


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or world == null or world.walker == null:
		visible = false
		return
	var lv := GraphicsSettings.level
	if _cap != MAX[lv]:
		_cap = MAX[lv]
		multimesh.instance_count = _cap
		_vuelta = 0
	_far = REACH[lv]
	_eye = cam.global_position
	_n = 0
	var k := lerpf(0.55, 0.80, world.sky.night)
	var w: Walker = world.walker
	var lejos := _far * _far
	if world.shib and world.shib.visible: _multitud(k)
	for h: Human in get_tree().get_nodes_in_group("gente"):
		var p := h.global_position
		if p.distance_squared_to(_eye) > lejos or not h.is_visible_in_tree():
			continue
		var f := 1.0
		if h == w.human and w.mode == Walker.Mode.FOOT:
			if w.is_on_floor() or absf(p.y - _fy) > 4.0:
				_fy = p.y
			f = clampf(1.0 - (p.y - _fy) * 0.45, 0.15, 1.0)
			p.y = _fy
		_put(p, h.global_rotation.y, 0.19, 0.16, 0.52, k * f)
	for c: Dictionary in world.traffic.list:
		var xf: Transform3D = c.xf
		if xf.origin.distance_squared_to(_eye) > lejos:
			continue
		_put_xf(xf.origin, xf.basis.x, xf.basis.y, xf.basis.z, c.w * 0.5, c.len * 0.5, 0.5, minf(k * 1.2, 0.92))
	visible = _n > 0
	if _n == 0:
		return
	multimesh.visible_instance_count = _n
	custom_aabb = AABB(_eye - Vector3.ONE * _far * 1.2, Vector3.ONE * _far * 2.4)


## Los de la multitud van primero y cada uno en su lugar fijo: asi alcanza con mover la mitad por cuadro (a paso de hombre son 2 cm).
func _multitud(k: float) -> void:
	_vuelta -= 1
	var todos: bool = _vuelta <= 0 or _de != world.shib.folk or _eye.distance_squared_to(_desde) > 36.0
	if todos:      # son cientos: se elige cada tanto quienes estan cerca, con margen
		_vuelta = 10
		_de = world.shib.folk
		_desde = _eye
		_cerca.clear()
		var r := (_far + 9.0) * (_far + 9.0)
		for o: ShibFolk.One in _de.folk:
			if o.slot >= 0 and _de.at(o).distance_squared_to(_eye) < r:
				_cerca.append(o)
				if _cerca.size() >= _cap * 3 / 4: break      # siempre queda lugar para los autos y los conocidos
	for i in range(0 if todos else _vuelta % 2, _cerca.size(), 1 if todos else 2):
		var o: ShibFolk.One = _cerca[i]
		_n = i
		if o.slot >= 0: _put(_de.at(o), 0.0, 0.18, 0.15, 0.50, k)
		if _n == i: RenderingServer.multimesh_instance_set_custom_data(_rid, i, Color(0, 0, 0, 0))
	_n = _cerca.size()


func _put(p: Vector3, yaw: float, hx: float, hz: float, soft: float, k: float) -> void:
	if p.distance_squared_to(_eye) > _far * _far:
		return
	_put_xf(p, Vector3(cos(yaw), 0, -sin(yaw)), Vector3.UP, Vector3(sin(yaw), 0, cos(yaw)), hx, hz, soft, k)


func _put_xf(p: Vector3, x: Vector3, y: Vector3, z: Vector3, hx: float, hz: float, soft: float, k: float) -> void:
	if _n >= _cap:
		return
	var d := p.distance_to(_eye)
	if d > _far or k < 0.02:
		return
	RenderingServer.multimesh_instance_set_transform(_rid, _n, Transform3D(x, y, z, Vector3(p.x, p.y + 0.02, p.z)))
	RenderingServer.multimesh_instance_set_custom_data(_rid, _n, Color(hx, hz, soft, k * clampf((_far - d) / (_far * 0.25), 0.0, 1.0)))
	_n += 1
