class_name CityMap
extends Control
## Mapa de la ciudad: minimapa que gira con el jugador o mapa completo con zoom, arrastre y destino tocando.

signal picked(name: String, pos: Vector3)

const POI := {"bank": ["$", "5fb6ff"], "supermarket": ["S", "7ee08a"], "convenience": ["K", "7ee08a"], "restaurant": ["R", "ffb05c"], "fastfood": ["R", "ffb05c"], "cafe": ["C", "ffb05c"], "hospital": ["H", "ff6a6a"], "pharmacy": ["F", "ff6a6a"],
	"garaje": ["Mi", "ff6a3c"], "gas": ["G", "ffd23a"], "workshop": ["T", "c9b6ff"], "dealer_new": ["A", "c9b6ff"], "dealer_lux": ["A", "c9b6ff"], "used_cars": ["U", "c9b6ff"], "jobcenter": ["E", "ffffff"], "realty": ["I", "ff9ad5"], "petshop": ["M", "8ff0d8"], "vet": ["V", "8ff0d8"],
	"clothes": ["Ro", "ff9ad5"], "furniture": ["Mu", "ff9ad5"], "gym": ["Gy", "8ff0d8"], "airport": ["Ae", "ffffff"], "marina": ["Ma", "5fb6ff"], "hotel": ["Ho", "ffb05c"], "club": ["Cl", "d77bff"], "bar": ["B", "d77bff"], "depot": ["D", "ffffff"], "busdepot": ["D", "ffffff"]}

var world: OpenWorld
var mini := true
var scale_px := 1.0
var center := Vector2.ZERO
var filter := ""
var rot := 0.0
var _base: Base
var _over: Over
var _touch: Dictionary = {}
var _moved := 0.0
var _zoom0 := 0.0


## Node2D y no Control: un Control se descarta por su rectangulo propio y al girar el mapa mas de 90 grados desaparecia.
class Base extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-3000, 412, 6000, 3000), Color("0d2836"))
		draw_rect(Rect2(-CityPlan.NX * 50.0, CityPlan.Z0 - 0.0, CityPlan.NX * 100.0, CityPlan.COAST_Z - CityPlan.Z0 + 14), Color("20242b"))
		for b: Vector2i in CityPlan.blocks:
			var c := CityPlan.center(b)
			var k: String = CityPlan.blocks[b].kind
			var col := Color("343a44") if k == "towers" else Color("23402c") if k == "park" else Color("3b3a33") if k in ["houses", "villas"] else Color("3a3f46")
			draw_rect(Rect2(c.x - 40, c.z - 40, 80, 80), col)
		for bd: Dictionary in CityPlan.buildings:
			draw_rect(Rect2(bd.c.x - bd.w * 0.5, bd.c.z - bd.d * 0.5, bd.w, bd.d), Color("4a5160").lightened(clampf(float(bd.h) / 700.0, 0.0, 0.25)))
		var r := PackedVector2Array()
		for i in range(0, Terrain.road.size(), 4):
			r.append(Vector2(Terrain.road[i].x, Terrain.road[i].z))
		if r.size() > 1:
			draw_polyline(r, Color("5b616b"), 9.0)
		draw_rect(Rect2(55, 415, 9, 140), Color("6a5a44"))
		draw_circle(Vector2(-420, -900), 72.0, Color("0d2836"))


class Over extends Control:
	var m: CityMap
	func _draw() -> void: m._draw_over(self)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE if mini else Control.MOUSE_FILTER_STOP
	_base = Base.new()
	add_child(_base)
	_over = Over.new()
	_over.m = self
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_over)


func to_px(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - center).rotated(rot) * scale_px + size * 0.5


func to_world(q: Vector2) -> Vector3:
	var v := ((q - size * 0.5) / scale_px).rotated(-rot) + center
	return Vector3(v.x, 0, v.y)


func _process(_dt: float) -> void:
	if not is_visible_in_tree() or world == null:
		return
	if mini:
		var p := world.focus()
		center = Vector2(p.x, p.z)
		rot = world.heading() if not world.fleet.driving else world.fleet.driving.global_rotation.y
	_base.scale = Vector2.ONE * scale_px
	_base.rotation = rot
	_base.position = size * 0.5 - (center * scale_px).rotated(rot)
	_over.queue_redraw()


func _dot(o: Control, p: Vector3, c: Color, r: float, t := "", edge := false) -> void:
	var q := to_px(p)
	var box := Rect2(Vector2.ZERO, size).grow(-r - 2)
	if not box.has_point(q):
		if not edge:
			return
		q = q.clamp(box.position, box.end)
	o.draw_circle(q, r + 1.5, Color(0, 0, 0, 0.65))
	o.draw_circle(q, r, c)
	if t != "":
		var f := UITheme.font("num")
		var fs := int(r * 1.45)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		o.draw_string(f, q + Vector2(-w * 0.5, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.04, 0.05, 0.06))


func _draw_over(o: Control) -> void:
	if world == null or world.fleet == null:
		return
	if world.route.size() > 1:
		var l := PackedVector2Array()
		var from := world.focus()
		l.append(to_px(from))
		for p in world.route:
			l.append(to_px(p))
		o.draw_polyline(l, Color(0, 0, 0, 0.6), 8.0 if mini else 9.0)
		o.draw_polyline(l, UITheme.ACCENT, 4.5 if mini else 5.5)
	var r := 7.0 if mini else clampf(scale_px * 13.0, 8.0, 15.0)
	if scale_px > 0.45 or filter != "":
		for v: Dictionary in CityPlan.venues.values():
			if POI.has(v.type) and (filter == "" or v.type == filter):
				_dot(o, v.out, Color(POI[v.type][1]), r, POI[v.type][0])
	if true:
		for id: String in Life.s.props:
			_dot(o, Life.estate.door(id), UITheme.GOOD, r * 1.1, "P")
		for c: Dictionary in Life.s.cars:
			var p := world.fleet.position_of(c)
			if p.is_finite() and str(int(c.uid)) != world.fleet.uid:
				_dot(o, p, Color("ffffff"), r * 0.9, "v")
		if filter in ["", "race"] and (not mini):
			for id: String in LifeEvents.RACE_AT:
				_dot(o, LifeEvents.RACE_AT[id], UITheme.ACCENT if Life.events.open(id) else Color("6a6a6a"), r, "X")
		for s: Dictionary in Transit.STOPS:
			if not mini and (scale_px > 0.7 or filter == "bus"):
				_dot(o, s.pos, Color("3ac0d8"), r * 0.8, "b")
	for f: Dictionary in world.net.friends.values():
		if f.to != Vector3.INF:
			_dot(o, f.to, Color("3aff9a"), r, f.name.left(1), true)
	if not world.target.is_empty():
		_dot(o, world.target.pos, UITheme.ACCENT, r * 1.25, "!", true)
	var me := to_px(world.focus())
	var a := rot - world.heading()
	var t := PackedVector2Array([Vector2(0, -12), Vector2(8.5, 9), Vector2(0, 4.5), Vector2(-8.5, 9)])
	for i in 4:
		t[i] = me + t[i].rotated(a)
	o.draw_colored_polygon(t, Color.WHITE)
	if not mini:
		var f := UITheme.font("num")
		for lb: Array in [["Núcleo", 50, 0], ["Distrito Neón", 300, 60], ["Barrio Residencial", -200, -350], ["Altos del Lago", -550, -100], ["Zona Industrial", -500, 250], ["Distrito Automotor", -280, -440], ["Costanera", -100, 430], ["Aeropuerto", 500, -300], ["Sierras", 0, -1150], ["Lago Espejo", -420, -900]]:
			var q := to_px(Vector3(lb[1], 0, lb[2]))
			o.draw_string_outline(f, q, lb[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, 6, Color(0, 0, 0, 0.7))
			o.draw_string(f, q, lb[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(1, 1, 1, 0.75))


func zoom(k: float) -> void:
	scale_px = clampf(scale_px * k, 0.18, 3.0)


func _gui_input(e: InputEvent) -> void:
	if mini:
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
		zoom(1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89)
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			_moved = 0.0 if _touch.size() == 1 else 99.0
		else:
			if _moved < 14.0 and _touch.size() == 1:
				_pick(e.position)
			_touch.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and _touch.has(e.index):
		if _touch.size() == 1:
			center -= e.relative / scale_px
			_moved += e.relative.length()
		else:
			var k := _touch.keys()
			var d0: float = _touch[k[0]].distance_to(_touch[k[1]])
			_touch[e.index] = e.position
			zoom(clampf(_touch[k[0]].distance_to(_touch[k[1]]) / maxf(d0, 20.0), 0.8, 1.25))
		_touch[e.index] = e.position
		center = center.clamp(Vector2(-1500, -1750), Vector2(1500, 1100))
		accept_event()


func _pick(q: Vector2) -> void:
	var best := 26.0
	var nm := ""
	var at := Vector3.ZERO
	for v: Dictionary in CityPlan.venues.values():
		if POI.has(v.type) and (filter == "" or v.type == filter) and to_px(v.out).distance_to(q) < best:
			best = to_px(v.out).distance_to(q)
			nm = v.name
			at = v.out
	for id: String in LifeEvents.RACE_AT:
		if to_px(LifeEvents.RACE_AT[id]).distance_to(q) < best:
			best = to_px(LifeEvents.RACE_AT[id]).distance_to(q)
			nm = Life.data.races[id].name
			at = LifeEvents.RACE_AT[id]
	for c: Dictionary in Life.s.cars:
		var p := world.fleet.position_of(c)
		if p.is_finite() and to_px(p).distance_to(q) < best:
			best = to_px(p).distance_to(q)
			nm = Life.garage.title(c)
			at = p
	if nm == "":
		at = to_world(q)
		nm = CityPlan.address(CityPlan.block_at(at), at) if CityPlan.in_city(at) else "Punto marcado"
	picked.emit(nm, at)
