class_name Interior
extends Node3D
## Construye un interior caminable a partir de un plano (InteriorPlans): muros con aberturas, pisos, puertas, luces, muebles y puntos de interaccion.

const T := 0.18
## Accion que habilita cada mueble: [accion, texto]
const USES := {"bed_basic": ["sleep", "Dormir"], "bed_single": ["sleep", "Dormir"], "bed_double": ["sleep", "Dormir"], "bed_luxury": ["sleep", "Dormir"], "fridge": ["fridge", "Abrir la heladera"], "fridge_small": ["fridge", "Abrir la heladera"], "stove": ["cook", "Cocinar"], "bbq": ["cook", "Usar la parrilla"], "counter": ["prep", "Preparar algo"], "coffee_machine": ["coffee", "Hacer café"],
	"shower": ["shower", "Ducharse"], "bathtub": ["bath", "Darse un baño"], "toilet": ["toilet", "Usar el baño"], "sink_bath": ["wash", "Lavarse"], "kitchen_sink": ["tap", "Tomar agua"], "sofa_2": ["sit", "Sentarse"], "sofa_3": ["sit", "Sentarse"], "sofa_l": ["sit", "Sentarse"], "sofa_leather": ["sit", "Sentarse"], "sofa_out": ["sit", "Sentarse"], "armchair": ["sit", "Sentarse"], "chair_gamer": ["sit", "Sentarse"], "sunbed": ["relax", "Tomar sol"], "jacuzzi": ["relax", "Relajarse"],
	"tv_small": ["tv", "Mirar TV"], "tv_large": ["tv", "Mirar TV"], "tv_wall": ["tv", "Mirar TV"], "computer": ["computer", "Usar la computadora"], "computer_gamer": ["computer", "Usar la computadora"], "wardrobe": ["wardrobe", "Cambiarse de ropa"], "wardrobe_large": ["wardrobe", "Cambiarse de ropa"], "dresser": ["wardrobe", "Cambiarse de ropa"], "arcade": ["arcade", "Jugar"], "console": ["arcade", "Jugar"], "treadmill": ["gym", "Correr en la cinta"], "weights": ["gym", "Levantar pesas"],
	"piano": ["piano", "Tocar el piano"], "pool_table": ["poolgame", "Jugar al pool"], "bookcase": ["read", "Leer"], "pet_bowl": ["petfeed", "Llenar el comedero"], "smart_hub": ["smart", "Control del hogar"], "alarm_panel": ["smart", "Control del hogar"], "washer": ["laundry", "Lavar la ropa"], "aquarium": ["watch", "Mirar los peces"], "lamp_floor": ["lamp", "Encender o apagar"], "lamp_arc": ["lamp", "Encender o apagar"], "atm": ["atm", "Usar el cajero"], "vending": ["vending", "Máquina expendedora"]}

var id := ""
var plan: Dictionary = {}
var things: Array = []               ## [{pos (mundo), text, act, data, r}]
var staff: Array = []                ## posiciones de empleados y clientes (en mundo)
var furniture: Array = []            ## nodos de muebles (viviendas)
var records: Array = []
var body: StaticBody3D
var pool := {}                       ## agua: {rect, y}
var lights: Array[OmniLight3D] = []
var lit := true
var _doors: Array = []               ## [nodo, tipo, abierta 0-1, eje]
var _furn_root: Node3D
var _live := false
var _closed: CollisionShape3D
static var _planes: Dictionary = {}


static func plan_for(prop: String) -> Dictionary:
	return InteriorPlans.home(CityPlan.properties[prop].template)


func setup(id_: String, p: Dictionary, xf: Transform3D, colors := {}) -> void:
	id = id_
	plan = p
	transform = xf
	body = StaticBody3D.new()
	add_child(body)
	_shell(colors)


func world(x: float, y: float, z: float) -> Vector3: return global_transform * Vector3(x, y, z)


func _shell(colors: Dictionary) -> void:
	var buf := {}
	var get := func(role: String) -> MeshBuffer:
		var m := WorldMaterials.get_role(role)
		if not buf.has(m):
			buf[m] = MeshBuffer.new()
		return buf[m]
	var wall := Color(colors.get("wall", plan.wall)).srgb_to_linear()
	var h: float = plan.h
	var house: bool = plan.has("roof")
	var lv: int = plan.get("levels", 1)
	var fm: String = colors.get("floor", plan.floor)
	var fc := Color(plan.fcol).srgb_to_linear()
	if colors.has("floor"):
		fc = Color({"wood": "7a5a3c", "marble": "b9b4aa", "carpet": "59606b", "concrete": "5b5a58", "tile": "a8acae"}[fm]).srgb_to_linear()
	for l in lv:
		var y0 := l * (h + 0.2)
		for r: Array in plan.rooms:
			_floor(get, r, fm, fc, y0, l)
		for k in ["tile", "wood"]:
			if l == 0:
				for r: Array in plan.get(k, []):
					var c := Color("a9b0b2" if k == "tile" else "80603f").srgb_to_linear()
					_slab(get.call({"tile": "gloss", "wood": "wood"}[k]), r, y0 + 0.006, 0.012, c)
		for w: Array in plan.get("walls2" if l == 1 else "walls"):
			_wall(get, w, y0, h, wall, house)
	# Cielorraso y techo
	var r: Array = plan.rooms[0]
	var top := lv * (h + 0.2) - 0.2
	var white := Color(0.62, 0.61, 0.59)
	var cb: MeshBuffer = get.call("matte")
	for l in lv:
		var y := l * (h + 0.2) + h
		if l == 0 and plan.has("stairs"):
			var s: Array = plan.stairs
			for q: Array in [[r[0], r[1], s[0] - r[0], r[3]], [s[0] + s[2], r[1], r[0] + r[2] - s[0] - s[2], r[3]], [s[0], r[1], s[2], s[1] - r[1]], [s[0], s[1] + s[3], s[2], r[1] + r[3] - s[1] - s[3]]]:
				cb.box(Transform3D(Basis.IDENTITY, Vector3(q[0] + q[2] * 0.5, y + 0.1, q[1] + q[3] * 0.5)), Vector3(q[2], 0.18, q[3]), white, true)
		else:
			cb.quad_pts(Vector3(r[0], y, r[1]), Vector3(r[0] + r[2], y, r[1]), Vector3(r[0] + r[2], y, r[1] + r[3]), Vector3(r[0], y, r[1] + r[3]), Vector2(r[2], r[3]), white)
	if plan.has("led"):      # Garganta de luz perimetral
		var e := WorldMaterials.get_role("emit", Color(plan.led))
		buf[e] = buf.get(e, MeshBuffer.new())
		for l in lv:
			var y := l * (h + 0.2) + h - 0.07
			for q: Array in [[0.0, r[1] + r[3] - 0.13, r[2] - 0.3, 0.03], [r[0] + 0.13, r[1] + r[3] * 0.5, 0.03, r[3] - 0.3], [r[0] + r[2] - 0.13, r[1] + r[3] * 0.5, 0.03, r[3] - 0.3]]:
				buf[e].box(Transform3D(Basis.IDENTITY, Vector3(q[0], y, q[1])), Vector3(q[2], 0.03, q[3]), Color(plan.led).srgb_to_linear())
	if plan.has("panels"):
		var e: MeshBuffer = get.call("emit")
		var c: Color = Color(plan.led).lerp(Color.WHITE, 0.6).srgb_to_linear() * 0.8
		for s: Array in plan.panels:
			e.box(Transform3D(Basis.IDENTITY, Vector3(s[0], h - 0.03, s[1])), Vector3(1.5, 0.05, 0.22), c, true)
	if plan.get("flat", false):
		_corridor(get, h)
	if plan.has("terrace"):
		_terrace(get)
	if house:
		_roof(get, top)
	if plan.get("class", false):
		_classroom()
	if plan.has("deck"):
		var d: Array = plan.deck
		_slab(get.call("wood"), d, 0.02, 0.14, Color("6b4a30").srgb_to_linear())
	if plan.has("stairs"):
		_stairs(get, plan.stairs, h + 0.2)
	if plan.has("pool"):
		_pool(get, plan.pool)
	if plan.get("shop", false) and id.begins_with("lobby"):
		_lift(get, Vector3(0, 0, float(plan.d) - 0.12), PI)
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from(buf)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)
	# Suelo fisico
	var gy := 0.15
	Models.box_shape(body, Vector3(float(r[2]), 0.3, float(r[3])), Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, -gy, r[1] + r[3] * 0.5)))
	if lv > 1:
		var s: Array = plan.stairs
		var y := h + 0.1
		for q: Array in [[r[0], r[1], s[0] - r[0], r[3]], [s[0] + s[2], r[1], r[0] + r[2] - s[0] - s[2], r[3]], [s[0], r[1], s[2], s[1] - r[1]], [s[0], s[1] + s[3], s[2], r[1] + r[3] - s[1] - s[3]]]:
			Models.box_shape(body, Vector3(q[2], 0.2, q[3]), Transform3D(Basis.IDENTITY, Vector3(q[0] + q[2] * 0.5, y, q[1] + q[3] * 0.5)))
	if plan.get("flat", false) or not house:
		Models.box_shape(body, Vector3(float(r[2]), 0.2, float(r[3])), Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, top + 0.12, r[1] + r[3] * 0.5)))


## Aula anime (modelo externo con luz pintada) dentro del instituto.
func _classroom() -> void:
	if not ResourceLoader.exists("res://assets/models/classroom.glb"):
		return
	var root := (load("res://assets/models/classroom.glb") as PackedScene).instantiate()
	var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	mi.owner = null
	mi.get_parent().remove_child(mi)
	root.free()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/classroom.gdshader")
	m.set_shader_parameter("tex", load("res://assets/models/classroom_c.jpg"))
	mi.material_override = m
	mi.position = InteriorPlans.CLASS_AT + Vector3(0, 0.012, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var a := InteriorPlans.CLASS_AT
	Models.box_shape(body, Vector3(7.4, 3.2, 0.2), Transform3D(Basis.IDENTITY, a + Vector3(3.7, 1.6, 0.05)))
	Models.box_shape(body, Vector3(0.3, 3.2, 9.0), Transform3D(Basis.IDENTITY, a + Vector3(7.45, 1.6, -4.5)))
	Models.box_shape(body, Vector3(1.4, 0.9, 0.6), Transform3D(Basis.IDENTITY, a + Vector3(3.85, 0.45, -1.15)))
	for c in 5:
		for r in 5:
			if not (c == 2 and r in [1, 2]):
				Models.box_shape(body, Vector3(0.6, 0.76, 0.8), Transform3D(Basis.IDENTITY, InteriorPlans.seat(c, r) + Vector3(0, 0.38, 0.22)))


func _floor(get: Callable, r: Array, kind: String, c: Color, y: float, _l: int) -> void:
	var role: String = {"wood": "wood", "marble": "marble", "carpet": "fabric", "tile": "gloss", "concrete": "matte"}[kind]
	var b: MeshBuffer = get.call(role)
	if kind in ["tile", "marble"]:     # Placas con junta
		var s := 1.0 if kind == "marble" else 0.6
		var nx := ceili(r[2] / s)
		var nz := ceili(r[3] / s)
		for i in nx:
			for j in nz:
				var x0: float = r[0] + i * s
				var z0: float = r[1] + j * s
				var x1 := minf(x0 + s, r[0] + r[2]) - 0.004
				var z1 := minf(z0 + s, r[1] + r[3]) - 0.004
				var k := 0.93 + 0.12 * fposmod(sin(i * 12.99 + j * 78.2) * 43758.5, 1.0)
				b.quad_pts(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), Vector2(s, s), c * k, Vector2(i * 0.37, j * 0.61))
		(get.call("matte") as MeshBuffer).quad_pts(Vector3(r[0], y - 0.002, r[1] + r[3]), Vector3(r[0] + r[2], y - 0.002, r[1] + r[3]), Vector3(r[0] + r[2], y - 0.002, r[1]), Vector3(r[0], y - 0.002, r[1]), Vector2.ONE, c * 0.35)
	elif kind == "wood":
		var n := ceili(r[3] / 0.19)
		for j in n:
			var z0: float = r[1] + j * 0.19
			var z1 := minf(z0 + 0.187, r[1] + r[3])
			var k := 0.86 + 0.28 * fposmod(sin(j * 91.7) * 43758.5, 1.0)
			b.quad_pts(Vector3(r[0], y, z1), Vector3(r[0] + r[2], y, z1), Vector3(r[0] + r[2], y, z0), Vector3(r[0], y, z0), Vector2(r[2], 0.19), c * k, Vector2(j * 0.77, j * 0.31))
	else:
		b.quad_pts(Vector3(r[0], y, r[1] + r[3]), Vector3(r[0] + r[2], y, r[1] + r[3]), Vector3(r[0] + r[2], y, r[1]), Vector3(r[0], y, r[1]), Vector2(r[2], r[3]), c)


func _slab(b: MeshBuffer, r: Array, y: float, th: float, c: Color) -> void:
	b.box(Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, y - th * 0.5 + 0.001, r[1] + r[3] * 0.5)), Vector3(r[2], th, r[3]), c)


## Muro recto con aberturas.
func _wall(get: Callable, w: Array, y: float, h: float, col: Color, house: bool) -> void:
	var a := Vector3(w[0], y, w[1])
	var b := Vector3(w[2], y, w[3])
	var d := (b - a).normalized()
	var ln := a.distance_to(b)
	var bs := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	var m: MeshBuffer = get.call("matte")
	var trim := Color(0.03, 0.03, 0.034)
	var put := func(x0: float, x1: float, y0: float, y1: float) -> void:
		if x1 - x0 < 0.02 or y1 - y0 < 0.02:
			return
		var c := a + d * (x0 + x1) * 0.5 + Vector3(0, (y0 + y1) * 0.5, 0)
		m.box(Transform3D(bs, c), Vector3(x1 - x0, y1 - y0, T), col, true)
		Models.box_shape(body, Vector3(x1 - x0, y1 - y0, T), Transform3D(bs, c))
		if y0 < 0.01 and not house or y0 < 0.01 and ln < 24.0:
			m.box(Transform3D(bs, a + d * (x0 + x1) * 0.5 + Vector3(0, 0.05, 0)), Vector3(x1 - x0, 0.1, T + 0.03), col * 0.45)
	var x := 0.0
	var ops: Array = w[4].duplicate()
	ops.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for o: Array in ops:
		var x0: float = o[0] - o[1] * 0.5
		var x1: float = o[0] + o[1] * 0.5
		put.call(x, x0, 0.0, h)
		x = x1
		var kind: String = o[2]
		var lo: float = {"win": 0.9}.get(kind, 0.0)
		var hi: float = {"door": 2.12, "front": 2.14, "gap": 2.45, "win": 2.45, "glass": h - 0.28, "slide": 2.6, "garage": minf(h - 0.4, 3.4)}[kind]
		put.call(x0, x1, 0.0, lo)
		put.call(x0, x1, hi, h)
		var fr: MeshBuffer = get.call("metal")
		var frame := func(xa: float, xb: float, ya: float, yb: float) -> void:
			fr.box(Transform3D(bs, a + d * (xa + xb) * 0.5 + Vector3(0, (ya + yb) * 0.5, 0)), Vector3(xb - xa, yb - ya, T + 0.04), trim, true)
		if kind != "gap" or house:
			frame.call(x0 - 0.05, x0 + 0.03, lo, hi)
			frame.call(x1 - 0.03, x1 + 0.05, lo, hi)
			frame.call(x0, x1, hi - 0.03, hi + 0.05)
		var gl: MeshBuffer = get.call("glass")
		var pane := func(xa: float, xb: float, ya: float, yb: float) -> void:
			var c := a + d * (xa + xb) * 0.5 + Vector3(0, (ya + yb) * 0.5, 0)
			var n := bs.z
			var s := (xb - xa) * 0.5
			var t := (yb - ya) * 0.5
			gl.quad_pts(c - d * s - Vector3.UP * t, c + d * s - Vector3.UP * t, c + d * s + Vector3.UP * t, c - d * s + Vector3.UP * t, Vector2(xb - xa, yb - ya))
			Models.box_shape(body, Vector3(xb - xa, yb - ya, 0.06), Transform3D(bs, a + d * (xa + xb) * 0.5 + Vector3(0, (ya + yb) * 0.5, 0) + n * 0.0))
		if kind in ["win", "glass"]:
			var n := maxi(1, roundi((x1 - x0) / 1.7))
			for i in n:
				var p0 := x0 + (x1 - x0) * i / n
				var p1 := x0 + (x1 - x0) * (i + 1) / n
				pane.call(p0, p1, lo, hi)
				if i > 0:
					frame.call(p0 - 0.03, p0 + 0.03, lo, hi)
			frame.call(x0, x1, lo, lo + 0.05)
		elif kind in ["door", "front"]:
			_door(a + d * x0, d, x1 - x0, kind)
		elif kind == "slide":
			_slide(a + d * o[0], d, float(o[1]), hi)
	put.call(x, ln, 0.0, h)


func _door(hinge: Vector3, d: Vector3, w: float, kind: String) -> void:
	var piv := Node3D.new()
	piv.position = hinge
	var bs := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	piv.basis = bs
	add_child(piv)
	var leafs := 2 if w > 1.3 else 1
	for k in leafs:
		var sw := Node3D.new()
		sw.position = Vector3(w * k, 0, 0)
		piv.add_child(sw)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.furn("door_out" if kind == "front" else "door_int")
		mi.scale = Vector3((w / leafs) / (0.98 if kind == "front" else 0.92) * (1.0 if k == 0 else -1.0), 1, 1)
		sw.add_child(mi)
		_doors.append([sw, kind, 0.0, 1.0 if k == 0 else -1.0])
	if kind == "front":
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(w, 2.1, 0.1)
		c.shape = s
		c.transform = Transform3D(bs, hinge + d * w * 0.5 + Vector3(0, 1.05, 0))
		body.add_child(c)
		_closed = c
		c.disabled = true


func _slide(c: Vector3, d: Vector3, w: float, h: float) -> void:
	for k in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = c + d * k * w * 0.25 + Vector3(0, h * 0.5, 0)
		n.basis = Basis(d, Vector3.UP, d.cross(Vector3.UP))
		add_child(n)
		var mi := MeshInstance3D.new()
		var b := MeshBuffer.new()
		var f := MeshBuffer.new()
		b.quad_pts(Vector3(-w * 0.25, -h * 0.5, 0), Vector3(w * 0.25, -h * 0.5, 0), Vector3(w * 0.25, h * 0.5, 0), Vector3(-w * 0.25, h * 0.5, 0))
		for q in [-1, 1]:
			f.box(Transform3D(Basis.IDENTITY, Vector3(q * (w * 0.25 - 0.03), 0, 0)), Vector3(0.06, h, 0.06), Color(0.04, 0.04, 0.045))
		f.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5 + 0.05, 0)), Vector3(w * 0.5, 0.1, 0.06), Color(0.04, 0.04, 0.045))
		mi.mesh = Models.mesh_from({WorldMaterials.get_role("glass"): b, WorldMaterials.get_role("metal"): f})
		n.add_child(mi)
		n.set_meta("base", n.position)
		n.set_meta("dir", d * k * w * 0.46)
		_doors.append([n, "slide", 0.0, k])
	var cs := Models.box_shape(body, Vector3(w, h, 0.1), Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), c + Vector3(0, h * 0.5, 0)))
	cs.disabled = true
	_closed = cs


## Local cerrado o vivienda con llave.
func set_locked(on: bool) -> void:
	if _closed and _closed.disabled == on:
		_closed.set_deferred("disabled", not on)
	set_meta("locked", on)


func _corridor(get: Callable, h: float) -> void:
	var w: float = maxf(plan.w, 7.0)
	var d: float = plan.d
	var c := Color("6a6258").srgb_to_linear()
	_floor(get, [-w * 0.5, d + 0.09, w, 2.5], "carpet", Color("5c4247").srgb_to_linear(), 0.0, 0)
	_wall(get, [-w * 0.5, d + 2.6, w * 0.5, d + 2.6, []], 0.0, h, c, false)
	_wall(get, [-w * 0.5, d + 0.1, -w * 0.5, d + 2.6, []], 0.0, h, c, false)
	_wall(get, [w * 0.5, d + 0.1, w * 0.5, d + 2.6, []], 0.0, h, c, false)
	(get.call("matte") as MeshBuffer).quad_pts(Vector3(-w * 0.5, h, d), Vector3(w * 0.5, h, d), Vector3(w * 0.5, h, d + 2.6), Vector3(-w * 0.5, h, d + 2.6), Vector2(w, 2.6), Color(0.4, 0.38, 0.36))
	Models.box_shape(body, Vector3(w, 0.3, 2.6), Transform3D(Basis.IDENTITY, Vector3(0, -0.15, d + 1.35)))
	_lift(get, Vector3(0, 0, d + 2.5), PI)
	things.append({"local": Vector3(0, 1.0, d + 1.9), "text": "Tomar el ascensor", "act": "leave", "data": {}, "r": 1.6})
	var e: MeshBuffer = get.call("emit")
	for k in [-1, 1]:
		e.box(Transform3D(Basis.IDENTITY, Vector3(k * w * 0.28, h - 0.02, d + 1.3)), Vector3(0.9, 0.04, 0.12), Color(1.0, 0.8, 0.55) * 0.8, true)


func _lift(get: Callable, p: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var m: MeshBuffer = get.call("chrome")
	var f: MeshBuffer = get.call("metal")
	for k in [-1, 1]:
		m.box(Transform3D(bs, p + bs * Vector3(k * 0.46, 1.1, 0.03)), Vector3(0.9, 2.2, 0.05), Color(0.42, 0.43, 0.45))
		f.box(Transform3D(bs, p + bs * Vector3(k * 1.0, 1.15, 0.05)), Vector3(0.14, 2.4, 0.12), Color(0.05, 0.05, 0.055))
	f.box(Transform3D(bs, p + bs * Vector3(0, 2.35, 0.05)), Vector3(2.14, 0.22, 0.12), Color(0.05, 0.05, 0.055))
	(get.call("emit") as MeshBuffer).box(Transform3D(bs, p + bs * Vector3(0, 2.35, 0.12)), Vector3(0.34, 0.12, 0.02), Color(1.0, 0.25, 0.05))
	(get.call("emit") as MeshBuffer).box(Transform3D(bs, p + bs * Vector3(1.2, 1.15, 0.05)), Vector3(0.05, 0.12, 0.02), Color(0.2, 0.8, 1.0))


func _terrace(get: Callable) -> void:
	var w: float = plan.w
	var d: float = plan.terrace
	_slab(get.call("matte"), [-w * 0.5 - 0.2, -d, w + 0.4, d], -0.01, 0.5, Color(0.20, 0.20, 0.21))
	var wood: MeshBuffer = get.call("wood")
	for i in int(d / 0.2):
		wood.quad_pts(Vector3(-w * 0.5, 0.004, -i * 0.2 - 0.1), Vector3(w * 0.5, 0.004, -i * 0.2 - 0.1), Vector3(w * 0.5, 0.004, -i * 0.2 - 0.29), Vector3(-w * 0.5, 0.004, -i * 0.2 - 0.29), Vector2(w, 0.2), Color("5e4330").srgb_to_linear() * (0.85 + 0.3 * fposmod(sin(i * 7.7) * 91.3, 1.0)), Vector2(i * 0.3, 0))
	Models.box_shape(body, Vector3(w + 0.4, 0.5, d), Transform3D(Basis.IDENTITY, Vector3(0, -0.25, -d * 0.5)))
	var g: MeshBuffer = get.call("glass")
	var m: MeshBuffer = get.call("chrome")
	for e: Array in [[Vector3(-w * 0.5, 0, -d), Vector3(w * 0.5, 0, -d)], [Vector3(-w * 0.5, 0, 0), Vector3(-w * 0.5, 0, -d)], [Vector3(w * 0.5, 0, -d), Vector3(w * 0.5, 0, 0)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var u := (b - a).normalized()
		g.quad_pts(a, b, b + Vector3.UP * 1.15, a + Vector3.UP * 1.15)
		m.box(Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), (a + b) * 0.5 + Vector3(0, 1.17, 0)), Vector3(a.distance_to(b), 0.05, 0.06), Color(0.4, 0.4, 0.42), true)
		Models.box_shape(body, Vector3(a.distance_to(b), 2.4, 0.1), Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), (a + b) * 0.5 + Vector3(0, 1.2, 0)))
	var em := WorldMaterials.get_role("emit", Color(plan.led))
	var n := MeshInstance3D.new()
	var eb := MeshBuffer.new()
	eb.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.12, -d - 0.01)), Vector3(w, 0.05, 0.03), Color(plan.led).srgb_to_linear())
	n.mesh = Models.mesh_from({em: eb})
	add_child(n)


func _roof(get: Callable, top: float) -> void:
	var r: Array = plan.rooms[0]
	var c := Color(plan.rcol).srgb_to_linear()
	var m: MeshBuffer = get.call("matte")
	var cx: float = r[0] + r[2] * 0.5
	var cz: float = r[1] + r[3] * 0.5
	if plan.roof == "gable":
		var x := float(r[2]) * 0.5 + 0.6
		var z := float(r[3]) * 0.5 + 0.7
		var rise := float(r[3]) * 0.30
		var a := Vector3(cx - x, top, cz + z); var b := Vector3(cx + x, top, cz + z); var e := Vector3(cx + x, top + rise, cz); var f := Vector3(cx - x, top + rise, cz); var g := Vector3(cx + x, top, cz - z); var i := Vector3(cx - x, top, cz - z)
		m.quad_pts(a, b, e, f, Vector2(x * 2, 6), c)
		m.quad_pts(g, i, f, e, Vector2(x * 2, 6), c)
		m.quad_pts(b, a, i, g, Vector2.ONE, c * 0.6)
		var wc := Color(plan.out).srgb_to_linear()
		for s in [-1.0, 1.0]:
			var p := Vector3(cx + s * r[2] * 0.5, top, cz + r[3] * 0.5); var q := Vector3(p.x, top, cz - r[3] * 0.5); var t := Vector3(p.x, top + rise * 0.86, cz)
			var k := m.vert(p, Vector3(s, 0, 0), Vector2.ZERO, wc)
			m.vert(q, Vector3(s, 0, 0), Vector2(9, 0), wc)
			m.vert(t, Vector3(s, 0, 0), Vector2(4.5, 3), wc)
			m.idx.append_array([k, k + 2, k + 1] if s > 0 else [k, k + 1, k + 2])
		m.box(Transform3D(Basis.IDENTITY, Vector3(cx + 3.4, top + rise * 0.8, cz + 1.4)), Vector3(0.8, 2.0, 0.8), Color(0.22, 0.13, 0.10))
		Models.box_shape(body, Vector3(x * 2, 0.2, z * 2), Transform3D(Basis.IDENTITY, Vector3(cx, top + 0.1, cz)))
	else:
		m.box(Transform3D(Basis.IDENTITY, Vector3(cx, top + 0.22, cz - 0.4)), Vector3(r[2] + 1.8, 0.4, r[3] + 2.6), c, true)
		Models.box_shape(body, Vector3(r[2] + 1.8, 0.4, r[3] + 2.6), Transform3D(Basis.IDENTITY, Vector3(cx, top + 0.22, cz - 0.4)))
		var em := WorldMaterials.get_role("emit", Color(plan.led))
		var eb := MeshBuffer.new()
		eb.box(Transform3D(Basis.IDENTITY, Vector3(cx, top + 0.04, cz - r[3] * 0.5 - 1.6)), Vector3(r[2] + 1.6, 0.05, 0.05), Color(plan.led).srgb_to_linear())
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh_from({em: eb})
		add_child(n)
		if plan.get("upper", false):      # Volumen superior cerrado
			var u := Vector3(float(r[2]) * 0.62, 2.9, float(r[3]) * 0.72)
			var p := Vector3(cx + 1.6, top + 0.42 + 1.45, cz)
			m.box(Transform3D(Basis.IDENTITY, p), u, Color(plan.out).srgb_to_linear() * 0.55)
			m.box(Transform3D(Basis.IDENTITY, p + Vector3(0, 1.6, -0.3)), u * Vector3(1, 0, 1) + Vector3(1.0, 0.25, 1.4), c, true)
			(get.call("glassdark") as MeshBuffer).box(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.0, -u.z * 0.5 - 0.02)), Vector3(u.x * 0.86, 2.2, 0.08))
			Models.box_shape(body, u, Transform3D(Basis.IDENTITY, p))
	# Zocalo y sendero
	m.box(Transform3D(Basis.IDENTITY, Vector3(cx, -0.16, cz)), Vector3(r[2] + 0.3, 0.3, r[3] + 0.3), Color(0.16, 0.16, 0.16))
	if plan.get("porch", false) or plan.roof == "flat":
		m.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.10, -1.4)), Vector3(3.6, 0.2, 2.6), Color(0.22, 0.21, 0.20))
		Models.box_shape(body, Vector3(3.6, 0.2, 2.6), Transform3D(Basis.IDENTITY, Vector3(0, -0.10, -1.4)))
	if plan.get("porch", false):
		var wd: MeshBuffer = get.call("wood")
		for s in [-1, 1]:
			wd.box(Transform3D(Basis.IDENTITY, Vector3(s * 1.6, 1.3, -2.5)), Vector3(0.14, 2.7, 0.14), Color(0.14, 0.08, 0.045))
		wd.box(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 2.74, -1.5)), Vector3(4.0, 0.12, 3.0), c, true)
	for k: Array in plan.get("cars", []):
		if absf(k[1]) < 5.0:
			m.box(Transform3D(Basis.IDENTITY, Vector3(k[0], -0.105, -7.5)), Vector3(3.6, 0.22, 16.0), Color(0.13, 0.13, 0.135))


func _stairs(get: Callable, s: Array, rise: float) -> void:
	var n := 18
	var m: MeshBuffer = get.call("marble")
	var run: float = s[3]
	for i in n:
		m.box(Transform3D(Basis.IDENTITY, Vector3(s[0] + s[2] * 0.5, rise * (i + 0.5) / n, s[1] + run * (i + 0.5) / n)), Vector3(s[2] - 0.2, rise / n + 0.01, run / n + 0.03), Color(0.50, 0.47, 0.42), true)
	var ln := Vector2(run, rise).length()
	Models.box_shape(body, Vector3(s[2], 0.2, ln), Transform3D(Basis(Vector3.RIGHT, -atan2(rise, run)), Vector3(s[0] + s[2] * 0.5, rise * 0.5 - 0.09, s[1] + run * 0.5)))
	var g: MeshBuffer = get.call("glass")
	for k in [0.0, 1.0]:
		var x: float = s[0] + 0.06 + k * (float(s[2]) - 0.12)
		g.quad_pts(Vector3(x, 0, s[1]), Vector3(x, rise, s[1] + run), Vector3(x, rise + 1.0, s[1] + run), Vector3(x, 1.0, s[1]))
		Models.box_shape(body, Vector3(0.06, 1.1, run), Transform3D(Basis.IDENTITY, Vector3(x, rise + 0.55, s[1] + run * 0.5)))
	Models.box_shape(body, Vector3(s[2], 1.1, 0.06), Transform3D(Basis.IDENTITY, Vector3(s[0] + s[2] * 0.5, rise + 0.55, s[1])))
	g.quad_pts(Vector3(s[0], rise, s[1]), Vector3(s[0] + s[2], rise, s[1]), Vector3(s[0] + s[2], rise + 1.0, s[1]), Vector3(s[0], rise + 1.0, s[1]))


## Pileta elevada con borde, escalera y luz subacuatica.
func _pool(get: Callable, p: Array) -> void:
	var h: float = p[4]
	var m: MeshBuffer = get.call("marble")
	var t := 0.35
	var c := Color(0.40, 0.42, 0.43)
	var x: float = p[0]; var z: float = p[1]; var w: float = p[2]; var d: float = p[3]
	for q: Array in [[x - t, z - t, w + t * 2, t], [x - t, z + d, w + t * 2, t], [x - t, z, t, d], [x + w, z, t, d]]:
		m.box(Transform3D(Basis.IDENTITY, Vector3(q[0] + q[2] * 0.5, h * 0.5, q[1] + q[3] * 0.5)), Vector3(q[2], h, q[3]), c)
		Models.box_shape(body, Vector3(q[2], h, q[3]), Transform3D(Basis.IDENTITY, Vector3(q[0] + q[2] * 0.5, h * 0.5, q[1] + q[3] * 0.5)))
	var g: MeshBuffer = get.call("gloss")
	g.quad_pts(Vector3(x, 0.03, z + d), Vector3(x + w, 0.03, z + d), Vector3(x + w, 0.03, z), Vector3(x, 0.03, z), Vector2(w, d), Color(0.05, 0.40, 0.50))
	(get.call("emit") as MeshBuffer).box(Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, h * 0.45, z + d - 0.01)), Vector3(w - 0.4, 0.06, 0.02), Color(0.1, 0.8, 1.0))
	var wt: MeshBuffer = get.call("water")
	var y := h - 0.08
	wt.quad_pts(Vector3(x, y, z + d), Vector3(x + w, y, z + d), Vector3(x + w, y, z), Vector3(x, y, z), Vector2(w, d))
	pool = {"x": x, "z": z, "w": w, "d": d, "y": y}
	if h > 0.8:        # Escalones exteriores
		for i in 4:
			var sh := h * (4 - i) / 4.0
			m.box(Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, sh * 0.5, z - t - 0.2 - i * 0.36)), Vector3(2.2, sh, 0.38), c)
		var run := 1.7
		Models.box_shape(body, Vector3(2.2, 0.2, Vector2(run, h).length()), Transform3D(Basis(Vector3.RIGHT, -atan2(h, run)), Vector3(x + w * 0.5, h * 0.5 - 0.09, z - t - run * 0.5)))
	things.append({"local": Vector3(x + w * 0.5, 0.8, z - t - 0.5), "text": "Entrar al agua", "act": "pool", "data": {"to": Vector3(x + w * 0.5, 0.2, z + d * 0.5)}, "r": 1.8})


# ---------------------------------------------------------------- amoblado y luces

## Muebles, luces y puntos de interaccion. `recs` son registros de decoracion; si esta vacio usa los del plano.
func furnish(recs: Array) -> void:
	clear_furniture()
	_live = true
	records = recs
	_furn_root = Node3D.new()
	add_child(_furn_root)
	if plan.get("shop", false):
		var g := {}
		for f: Dictionary in recs:
			if not g.has(f.id):
				g[f.id] = []
			g[f.id].append(xf_of(f))
		for k: String in g:
			var n := Models.multi(Models.furn(k), g[k])
			_furn_root.add_child(n)
			var a := Models.furn(k).get_aabb()
			if a.position.y < 0.9 and a.size.y > 0.12:
				for x: Transform3D in g[k]:
					Models.box_shape(body, a.size, x * Transform3D(Basis.IDENTITY, a.get_center())).set_meta("f", true)
		_shadows(recs)
	else:
		for f: Dictionary in recs:
			add_piece(f)
		_shadows(recs)
	for f: Dictionary in recs:
		if USES.has(f.id) and not (plan.get("shop", false) and not f.id in ["atm", "vending"]):
			var u: Array = USES[f.id]
			var a := Models.furn(f.id).get_aabb()
			things.append({"local": xf_of(f) * Vector3(0, 0.9 - 0.0, a.end.z + 0.25), "text": u[1], "act": u[0], "data": {"piece": f}, "r": 1.35, "f": true})
	for e: Array in plan.get("do", []):
		things.append({"local": Vector3(e[1], 1.0, e[2]), "text": e[3], "act": e[0], "data": {}, "r": 1.7, "f": true})
	for e: Array in plan.get("lights", []):
		var l := OmniLight3D.new()
		l.position = Vector3(e[0], e[1], e[2])
		l.omni_range = e[5] if e.size() > 5 else 6.5
		l.light_energy = float(e[3])
		l.light_color = Color(e[4]) if e.size() > 4 else Color(1.0, 0.86, 0.68)
		l.omni_attenuation = 1.1
		l.light_specular = 0.5
		l.shadow_enabled = false
		_furn_root.add_child(l)
		lights.append(l)
	if plan.get("flat", false):
		var hall := OmniLight3D.new()
		hall.position = Vector3(0, float(plan.h) - 0.7, float(plan.d) + 1.3)
		hall.omni_range = 5.0
		hall.light_energy = 1.6
		hall.light_color = Color(1.0, 0.88, 0.72)
		hall.light_specular = 0.3
		_furn_root.add_child(hall)
	set_lights(lit)
	if GraphicsSettings.profile.get("probes", true):
		var pr := ReflectionProbe.new()
		var r: Array = plan.rooms[0]
		pr.size = Vector3(float(r[2]) + 0.4, float(plan.h) + 0.6, float(r[3]) + 0.4)
		pr.position = Vector3(r[0] + r[2] * 0.5, float(plan.h) * 0.5, r[1] + r[3] * 0.5)
		pr.interior = true
		pr.box_projection = true
		pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		pr.update_mode = ReflectionProbe.UPDATE_ONCE
		_furn_root.add_child(pr)
	for t: Dictionary in things:
		t.pos = global_transform * (t.local as Vector3)


static func xf_of(f: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(f.get("rot", 0.0)))), Vector3(float(f.x), float(f.get("y", 0.0)), float(f.z)))


static func to_records(list: Array) -> Array:
	return list.map(func(e: Array) -> Dictionary: return {"id": e[0], "x": e[1], "z": e[2], "rot": e[3], "y": e[4] if e.size() > 4 else 0.0, "tint": "", "bought": false})


func add_piece(f: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.transform = xf_of(f)
	var mi := MeshInstance3D.new()
	mi.name = "M"
	var m := Models.furn(f.id)
	mi.mesh = m
	n.add_child(mi)
	tint_piece(mi, String(f.get("tint", "")))
	var a := m.get_aabb()
	if a.position.y < 0.9 and a.size.y > 0.12:
		var sb := StaticBody3D.new()
		Models.box_shape(sb, a.size, Transform3D(Basis.IDENTITY, a.get_center()))
		n.add_child(sb)
	_furn_root.add_child(n)
	n.set_meta("rec", f)
	furniture.append(n)
	return n


static func tint_piece(mi: MeshInstance3D, tint: String) -> void:
	if tint == "":
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, null)
		return
	var c := Color(tint)
	var src := Models.furn_roles(mi.mesh)
	for s in mi.mesh.get_surface_count():
		if src[s] in ["tint", "fabric", "leather", "wood", "paint", "emit", "marble"]:
			mi.set_surface_override_material(s, WorldMaterials.get_role(src[s], c))


func _shadows(recs: Array) -> void:
	var xf: Array = []
	for f: Dictionary in recs:
		var a := Models.furn(f.id).get_aabb()
		if a.position.y > 0.3 or a.size.y < 0.1 or float(f.get("y", 0.0)) > 0.3 and float(f.get("y", 0.0)) < 3.0:
			continue
		var x := xf_of(f)
		xf.append(x * Transform3D(Basis.from_scale(Vector3(a.size.x * 1.35 + 0.1, 1, a.size.z * 1.35 + 0.1)), Vector3(a.get_center().x, 0.026, a.get_center().z)))
	if xf.is_empty():
		return
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://assets/textures/contact_shadow.png")
	m.albedo_color = Color(1, 1, 1, 0.8)
	q.material = m
	var n := Models.multi(q, xf)
	n.name = "Sombras"
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_furn_root.add_child(n)


func refresh_shadows() -> void:
	var o := _furn_root.get_node_or_null("Sombras")
	if o:
		o.free()
	_shadows(records)


func clear_furniture() -> void:
	if _furn_root:
		_furn_root.queue_free()
		_furn_root = null
	for c in body.get_children():
		if c.has_meta("f"):
			c.queue_free()
	furniture.clear()
	lights.clear()
	staff.clear()
	things = things.filter(func(t: Dictionary) -> bool: return not t.has("f"))
	_live = false


func is_live() -> bool: return _live


func set_lights(on: bool, tint := "", level := 1.0) -> void:
	lit = on
	for i in lights.size():
		var e: Array = plan.lights[i]
		lights[i].visible = on
		lights[i].light_energy = float(e[3]) * level * 1.5
		if tint != "":
			lights[i].light_color = Color(tint)


## Puertas automaticas segun la distancia de `p` (mundo).
func animate(p: Vector3, dt: float) -> void:
	var l := global_transform.affine_inverse() * p
	var locked: bool = get_meta("locked", false)
	for d: Array in _doors:
		var n: Node3D = d[0]
		var at: Vector3 = n.get_meta("base") if d[1] == "slide" else (n.get_parent() as Node3D).transform * n.position
		var near := Vector2(at.x - l.x, at.z - l.z).length() < (3.0 if d[1] == "slide" else 1.75) and absf(at.y - l.y - (1.3 if d[1] == "slide" else 0.0)) < 2.0
		var want := 1.0 if near and not (locked and d[1] in ["slide", "front"]) else 0.0
		if is_equal_approx(d[2], want):
			continue
		d[2] = move_toward(d[2], want, dt * 3.0)
		var k := smoothstep(0.0, 1.0, float(d[2]))
		if d[1] == "slide":
			n.position = n.get_meta("base") + (n.get_meta("dir") as Vector3) * k
		else:
			n.rotation.y = d[3] * k * deg_to_rad(96)
		if want == 1.0 and d[2] < dt * 4.0:
			AudioManager.at(self, "door", global_transform * at, -8.0)


func contains(p: Vector3, margin := 0.0) -> bool:
	var l := global_transform.affine_inverse() * p
	var r: Array = plan.rooms[0]
	var back: float = 2.6 if plan.get("flat", false) else 0.0
	return l.x > r[0] - margin and l.x < r[0] + r[2] + margin and l.z > r[1] - margin and l.z < r[1] + r[3] + back + margin and l.y > -1.0 and l.y < float(plan.h) * plan.get("levels", 1) + 1.0


func in_pool(p: Vector3) -> float:      ## profundidad bajo el agua o -1
	if pool.is_empty():
		return -1.0
	var l := global_transform.affine_inverse() * p
	return pool.y - l.y if l.x > pool.x and l.x < pool.x + pool.w and l.z > pool.z and l.z < pool.z + pool.d else -1.0
