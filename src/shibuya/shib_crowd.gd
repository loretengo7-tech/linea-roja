class_name ShibCrowd
extends Crowd
## Los peatones con cuerpo entero de Shibuya (se les puede hablar, se asustan, se caen). Mismo comportamiento que en la ciudad
## sobre la red de veredas del barrio; el grueso de la gente lo pone ShibFolk.

var graph: ShibGraph


func setup(w: Node3D) -> void:
	super(w)
	if graph == null:
		graph = w.streets
	streets = graph
	_rng.seed = 1203


func wanted() -> int:
	if not enabled or world.insides.is_flat():
		return 0
	var h := Life.hour()
	return int(folk.size() * (0.35 if h < 5.0 else 1.0) * density)


func _place(k: Walk, p: Vector3, far_only: bool) -> bool:
	var q := Vector2(p.x - ShibuyaPlan.ORIGIN.x, p.z)
	for tries in 60:
		var j := _rng.randi() % graph.ped.size()
		var d := graph.ped[j].distance_to(q)
		if d > 60.0 or d < (30.0 if far_only else 5.0):
			continue
		var cam := get_viewport().get_camera_3d()
		if far_only and cam and cam.is_position_in_frustum(graph.spot(j) + Vector3.UP):
			continue
		k.i = j
		k.prev = -1
		k.cr = -1
		k.pos = graph.spot(j)
		k.goal = k.pos
		k.state = "walk"
		k.speed = _rng.randf_range(0.95, 1.5)
		k.used = true
		k.h.visible = true
		k.h.process_mode = Node.PROCESS_MODE_INHERIT
		k.h.scale = Vector3.ONE
		if _rng.randf() < 0.2:
			_settle(k)
		return true
	return false


func _settle(k: Walk) -> void:
	k.state = "phone"
	k.t = _rng.randf_range(8, 22)
	k.yaw = _rng.randf() * TAU


func _resume(k: Walk) -> void: k.goal = graph.spot(k.i)
func _back(k: Walk) -> void: _resume(k)
func _floor(k: Walk) -> float: return ShibuyaPlan.height(k.pos.x, k.pos.z) + (0.02 if k.state == "cross" or graph._walk[k.i] != 49 else 0.14)


func _on_road(p: Vector3) -> bool:
	var s := ShibuyaPlan.nearest_street(p, true)
	return s[2] < ShibuyaPlan.streets[s[0]].w * 0.5 if s[0] >= 0 else false


func _at_corner(k: Walk) -> void:
	var n := graph.wander(k.i, k.prev, _rng, 0.2)
	k.prev = k.i
	k.i = n[0]
	k.cr = n[1]
	if k.cr >= 0:
		k.state = "wait"
		k.t = 0.0
	else:
		_resume(k)


func _turn_corner(k: Walk) -> void:                 # se canso de esperar: sigue por la vereda
	k.state = "walk"
	var from := k.prev
	k.prev = k.i
	k.i = from
	k.cr = -1
	_resume(k)


func _landing(k: Walk) -> Vector3: return graph.spot(k.i)


func _crossed(k: Walk) -> void:
	k.state = "walk"
	k.cr = -1
	_at_corner(k)


func _may_cross(k: Walk) -> bool:
	return graph.may_cross(k.cr, world.traffic.clock) > k.pos.distance_to(graph.spot(k.i)) / (k.speed * 1.25)
