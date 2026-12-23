class_name OwnGarage
extends Node3D
## Interior del garaje del jugador: cada auto guardado se ve en su lugar. Los modelos se cargan de a uno en segundo plano.

const ID := "garaje_0"
const BAYS := 18

var it: Interior
var fleet: Fleet
var _shown: Dictionary = {}      ## uid -> {vis, shape, thing}
var _queue: Array = []
var _t := 0.0


## Centro de cada lugar en metros del local: 8 contra la vidriera, a los lados del porton, y 10 al fondo.
static func bay(i: int) -> Vector3:
	if i < 8:
		return Vector3((4.7 + (i / 2) * 3.1) * (-1.0 if i % 2 == 0 else 1.0), 0.02, 3.7)
	return Vector3((i - 8 - 4.5) * 3.1, 0.02, 16.4)


## Lugares de salida sobre el playon, mirando a la calle.
static func exits() -> Array:
	var v: Dictionary = CityPlan.venues[ID]
	var o := CityPlan.side_dir(v.side)
	var lat := Vector3(-o.z, 0, o.x)
	var r := []
	for s in [0.0, 6.5, -6.5, 11.0, -11.0]:
		r.append(Transform3D(Basis(Vector3.UP, v.yaw), (v.front as Vector3) + o * 5.6 + lat * s + Vector3(0, CityBuilder.WALK_Y + 0.12, 0)))
	return r


## El auto esta en el playon o adentro: se puede guardar.
static func at_door(p: Vector3) -> bool:
	var v: Dictionary = CityPlan.venues[ID]
	var d := p - (v.front as Vector3)
	var o := CityPlan.side_dir(v.side)
	var out := d.dot(o)
	return absf(d.y) < 4.0 and out > -float(v.d) and out < 13.0 and absf(d.dot(Vector3(-o.z, 0, o.x))) < float(v.w) * 0.5 + 1.0


func setup(interior: Interior, f: Fleet) -> void:
	it = interior
	fleet = f
	it.add_child(self)
	refresh()


## Iguala lo que se ve con las fichas guardadas.
func refresh() -> void:
	var want := {}
	for c: Dictionary in Life.s.cars:
		if c.garage == ID:
			want[str(int(c.uid))] = c
	for id: String in _shown.keys():
		if not want.has(id):
			_shown[id].vis.queue_free()
			_shown[id].shape.queue_free()
			it.things.erase(_shown[id].thing)
			_shown.erase(id)
	_queue = _queue.filter(func(id: String) -> bool: return want.has(id))
	for id: String in want:
		if not _shown.has(id) and not _queue.has(id):
			_queue.append(id)
			ResourceLoader.load_threaded_request(VehicleRegistry.config(want[id].model).model_path)
	_queue.sort_custom(func(a: String, b: String) -> bool: return int(want[a].get("bay", 0)) < int(want[b].get("bay", 0)))


func pending() -> int: return _queue.size()


func _process(dt: float) -> void:
	_t -= dt
	if _queue.is_empty() or _t > 0.0:
		return
	_t = 0.06
	var c := Life.garage.car(_queue[0])
	if c.is_empty():
		_queue.pop_front()
		return
	var path := VehicleRegistry.config(c.model).model_path
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_queue.pop_front()
	_show(c)


func _show(c: Dictionary) -> void:
	var vis := VehicleVisual.new()
	add_child(vis)
	vis.setup(VehicleRegistry.config(c.model), c.custom)
	vis.set_wear(float(c.dirt), clampf(1.0 - float(c.body) / 100.0, 0.0, 1.0))
	vis.position = bay(int(c.get("bay", 0)))
	_lighten(vis)
	var s := vis.config.size
	var shape := Models.box_shape(it.body, s, vis.transform * Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0)))
	var front := vis.position.z < 8.0
	var hand := vis.position + Vector3(0, 1.0, s.z * 0.5 + 0.5 if front else -s.z * 0.5 - 0.5)
	var thing := {"local": hand, "pos": it.to_global(hand), "text": "Salir en " + vis.config.display_name, "act": "take_car", "data": {"uid": str(int(c.uid))}, "r": 1.75, "f": true}
	it.things.append(thing)
	_shown[str(int(c.uid))] = {"vis": vis, "shape": shape, "thing": thing}


## Muchos autos juntos: el modelo completo solo a un paso de distancia y sin sombra de sol, que adentro no llega.
func _lighten(vis: VehicleVisual) -> void:
	for m: GeometryInstance3D in vis.find_children("*", "GeometryInstance3D", true, false):
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			m.queue_free()
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if is_equal_approx(m.visibility_range_end, VehicleVisual.LOD_NEAR) or is_equal_approx(m.visibility_range_end, 9.0):
			m.visibility_range_end = 3.6
		elif is_equal_approx(m.visibility_range_begin, VehicleVisual.LOD_NEAR) or is_equal_approx(m.visibility_range_begin, 9.0):
			m.visibility_range_begin = 3.6
		elif is_equal_approx(m.visibility_range_end, 22.0):
			m.visibility_range_end = 5.0
