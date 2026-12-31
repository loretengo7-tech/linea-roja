class_name Interior
extends Node3D
## Construye un interior caminable a partir de un plano (InteriorPlans): muros con aberturas, pisos, puertas, luces, muebles y puntos de interaccion.

const T := 0.18
## Accion que habilita cada mueble: [accion, texto]. Lo que se hace con el cuerpo (tocar, entrenar, lavarse...) esta en Doing.F.
const USES := {"fridge": ["fridge", "Abrir la heladera"], "fridge_small": ["fridge", "Abrir la heladera"], "fridge_double": ["fridge", "Abrir la heladera"], "fridge_retro": ["fridge", "Abrir la heladera"], "stove": ["cook", "Cocinar"], "range_pro": ["cook", "Cocinar"], "bbq": ["cook", "Usar la parrilla"], "grill_island": ["cook", "Usar la parrilla"], "counter": ["prep", "Preparar algo"], "microwave": ["prep", "Preparar algo"], "toaster": ["prep", "Preparar algo"], "coffee_machine": ["coffee", "Hacer café"],
	"island": ["prep", "Preparar algo"], "computer": ["computer", "Usar la computadora"], "computer_gamer": ["computer", "Usar la computadora"], "setup_gamer": ["computer", "Usar la computadora"], "wardrobe": ["wardrobe", "Cambiarse de ropa"], "wardrobe_large": ["wardrobe", "Cambiarse de ropa"], "wardrobe_open": ["wardrobe", "Cambiarse de ropa"], "dresser": ["wardrobe", "Cambiarse de ropa"], "arcade": ["arcade", "Jugar"],
	"piano": ["piano", "Seguir la melodía"], "pool_table": ["poolgame", "Jugar un partido"], "pet_bowl": ["petfeed", "Llenar el comedero"], "smart_hub": ["smart", "Control del hogar"], "alarm_panel": ["smart", "Control del hogar"], "lamp_floor": ["lamp", "Encender o apagar"], "lamp_arc": ["lamp", "Encender o apagar"], "lamp_tripod": ["lamp", "Encender o apagar"], "lamp_paper": ["lamp", "Encender o apagar"], "atm": ["atm", "Usar el cajero"], "vending": ["vending", "Máquina expendedora"]}


## Todo lo que se puede hacer con un mueble.
static func uses_of(id: String) -> Array:
	var o := []
	if USES.has(id):
		o.append(USES[id])
	elif id.begins_with("island_"):
		o.append(USES.island)
	if Doing.BEDS.has(id):
		o.append(["sleep", "Dormir"])
	if Doing.SEATS.has(id):
		o.append(["sit", "Sentarse"])
	for k: String in Doing.of(id):
		o.append(["do:" + k, Doing.D[k].t])
	return o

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
var _closed: Array[CollisionShape3D] = []
var grid: HomeGrid                   ## vivienda por celdas (los locales siguen con muros sueltos)
var shell: HomeShell
var windows: MeshInstance3D          ## vidrios de afuera: oscuros si no esta armado por dentro
var editing := false                 ## decorando: un nodo por mueble
var _task := -1                      ## calculo en otro hilo
var _data: Dictionary = {}
var _first: Array = []               ## colisiones pendientes: van antes que cualquier otra cosa
var _queue: Array = []               ## tandas de nodos por agregar, una por cuadro
var _fbody: StaticBody3D
var _probe: ReflectionProbe
var _old_probe: ReflectionProbe
var _probe_age := 0
var _group := -1
var _lt := 0.0
var calm := 0.0                      ## segundos sin cambios antes de volver a juntar los muebles
var holding := false                 ## decorando en este telefono
static var _planes: Dictionary = {}


## `slow`: el local se levanta de a un paso por cuadro (busy() avisa cuando termino); si no, en el acto.
func setup(id_: String, p: Dictionary, xf: Transform3D, colors := {}, slow := false) -> void:
	id = id_
	plan = p
	transform = xf
	body = StaticBody3D.new()
	if plan.has("grid"):
		grid = plan.grid
		shell = HomeShell.new(self, grid, plan.style, colors)
		_first = shell.physics()
		if not slow:
			_solidify()
		if plan.has("pool"):
			var buf := {}
			_pool(func(role: String) -> MeshBuffer:
				var m := WorldMaterials.get_role(role)
				if not buf.has(m):
					buf[m] = MeshBuffer.new()
				return buf[m], plan.pool)
			var mi := MeshInstance3D.new()
			mi.mesh = Models.mesh_from(buf)
			add_child(mi)
		add_child(body)
		return
	add_child(body)
	var steps := _shell(colors)
	if slow:
		_queue = steps
		return
	for f: Callable in steps:
		f.call()


## Fachada de la vivienda. Sin `now` se calcula en otro hilo y aparece unos cuadros despues.
func raise_shell(now := false) -> void:
	if grid == null or windows or _task >= 0:
		return
	if now:
		shell.attach_outside(shell.outside_data())
	else:
		_data = {}
		_task = WorkerThreadPool.add_task(func() -> void: _data = {"out": shell.outside_data()})


func world(x: float, y: float, z: float) -> Vector3: return global_transform * Vector3(x, y, z)


## Local comercial: planta unica con muros sueltos.
func _shell(colors: Dictionary) -> Array:
	var buf := {}
	var o := []
	var get := func(role: String) -> MeshBuffer:
		var m := WorldMaterials.get_role(role)
		if not buf.has(m):
			buf[m] = MeshBuffer.new()
		return buf[m]
	var wall := Color(colors.get("wall", plan.wall)).srgb_to_linear()
	var h: float = plan.h
	var fc := Color(plan.fcol).srgb_to_linear()
	o.append(func() -> void:
		for r: Array in plan.rooms:
			_floor(get, r, plan.floor, fc, 0.0, 0)
		for k in ["tile", "wood"]:
			for r: Array in plan.get(k, []):
				_slab(get.call({"tile": "gloss", "wood": "wood"}[k]), r, 0.006, 0.012, Color("a9b0b2" if k == "tile" else "80603f").srgb_to_linear()))
	for w: Array in plan.walls:
		o.append(func() -> void: _wall(get, w, 0.0, h, Color(w[5]).srgb_to_linear() if w.size() > 5 else wall))
	if plan.has("zone"):
		o.append(_zone_trim.bind(get, h))
	elif plan.has("look"):
		o.append(_shop_trim.bind(get, h))
	var r: Array = plan.rooms[0]
	o.append(func() -> void:
		var cb: MeshBuffer = get.call("matte")
		cb.quad_pts(Vector3(r[0], h, r[1]), Vector3(r[0] + r[2], h, r[1]), Vector3(r[0] + r[2], h, r[1] + r[3]), Vector3(r[0], h, r[1] + r[3]), Vector2(r[2], r[3]), Color(plan.ceil).srgb_to_linear() if plan.has("ceil") else Color(0.62, 0.61, 0.59))
		if plan.has("led"):      # Garganta de luz perimetral
			var e := WorldMaterials.get_role("emit", Color(plan.led))
			buf[e] = buf.get(e, MeshBuffer.new())
			var y := h - 0.07
			for q: Array in [[0.0, r[1] + r[3] - 0.13, r[2] - 0.3, 0.03], [r[0] + 0.13, r[1] + r[3] * 0.5, 0.03, r[3] - 0.3], [r[0] + r[2] - 0.13, r[1] + r[3] * 0.5, 0.03, r[3] - 0.3]]:
				buf[e].box(Transform3D(Basis.IDENTITY, Vector3(q[0], y, q[1])), Vector3(q[2], 0.03, q[3]), Color(plan.led).srgb_to_linear())
		if plan.has("panels"):
			var e: MeshBuffer = get.call("emit")
			var c: Color = Color(plan.led).lerp(Color.WHITE, 0.6).srgb_to_linear() * 0.8
			for s: Array in plan.panels:
				e.box(Transform3D(Basis.IDENTITY, Vector3(s[0], h - 0.03, s[1])), Vector3(1.5, 0.05, 0.22), c, true)
		if plan.get("class", false):
			_classroom()
		if plan.has("mall"):
			ShibMall.build(self, get, plan)
		for q: Array in plan.get("maqueta", []):
			add_child(ShibDiorama.make(Vector2(q[2], q[3]), body, Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])), Vector3(q[0], 0, q[1]))))
		if id.begins_with("lobby"):
			_lift(get, Vector3(0, 0, float(plan.d) - 0.12), PI))
	o.append(func() -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = Models.mesh_from(buf)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		mi.layers = 1 << 7
		add_child(mi)
		Models.box_shape(body, Vector3(float(r[2]), 0.3, float(r[3])), Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, -0.15, r[1] + r[3] * 0.5)))
		Models.box_shape(body, Vector3(float(r[2]), 0.2, float(r[3])), Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, h + 0.12, r[1] + r[3] * 0.5))))
	return o


## Terminacion de los locales de la ciudad: zocalo, franja de color con luz, cielorraso segun el estilo.
func _shop_trim(get: Callable, h: float) -> void:
	var w: float = plan.w
	var d: float = plan.d
	var look: String = plan.look
	var m: MeshBuffer = get.call("matte")
	var band := Color(plan.band).srgb_to_linear()
	var wall := Color(plan.wall).srgb_to_linear()
	var along := func(b: MeshBuffer, y: float, hh: float, th: float, c: Color) -> void:
		for q: Array in [[-w * 0.5 + T * 0.5 + th * 0.5, d * 0.5, th, d - T], [w * 0.5 - T * 0.5 - th * 0.5, d * 0.5, th, d - T], [0.0, d - T * 0.5 - th * 0.5, w - T, th]]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(q[0], y, q[1])), Vector3(q[2], hh, q[3]), c, true)
	along.call(m, 0.07, 0.14, 0.02, band * 0.5 if look != "market" else Color(0.06, 0.06, 0.07))
	match look:
		"market", "deposito":
			along.call(m, h - 0.42, 0.30, 0.03, band)
			along.call(get.call("emit"), h - 0.585, 0.03, 0.035, Color(1.0, 0.95, 0.86) * 0.9)
		"calido":      # revestimiento de listones hasta media altura y moldura
			var b: MeshBuffer = get.call("wood")
			var c := Color("7a5236").srgb_to_linear().lerp(band, 0.25)
			along.call(b, 0.55, 1.10, 0.012, c * 0.6)
			var n := int((d - T) / 0.16)
			for i in n:
				for sx: float in [-1.0, 1.0]:
					b.box(Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 - T * 0.5 - 0.02), 0.6, 0.12 + (i + 0.5) * (d - 0.24) / n)), Vector3(0.026, 1.0, 0.095), c, true)
			var k := int(w / 0.16)
			for i in k:
				b.box(Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 + (i + 0.5) * w / k, 0.6, d - T * 0.5 - 0.02)), Vector3(0.095, 1.0, 0.026), c, true)
			along.call(b, 1.12, 0.05, 0.05, c * 0.8)
			along.call(m, h - 0.06, 0.12, 0.06, wall.lerp(Color.WHITE, 0.4))
		"oscuro":
			for y: float in [1.05, 1.12]:
				along.call(get.call("emit"), y, 0.018, 0.02, Color(plan.led).srgb_to_linear() * 0.9)
			along.call(m, 0.6, 0.9, 0.012, wall * 0.6)
	if look == "market":      # cielorraso de placas
		for i in range(1, int(w / 1.2)):
			m.box(Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 + i * w / int(w / 1.2), h - 0.004, d * 0.5)), Vector3(0.025, 0.012, d - T), Color(0.42, 0.42, 0.42), true)
		for i in range(1, int(d / 0.6)):
			m.box(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.004, i * d / int(d / 0.6))), Vector3(w - T, 0.012, 0.025), Color(0.42, 0.42, 0.42), true)
	elif look == "calido":
		var b2: MeshBuffer = get.call("wood")
		var n2 := maxi(3, int(d / 1.5))
		for i in n2:
			b2.box(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.08, d * (i + 0.5) / n2)), Vector3(w - T, 0.16, 0.12), Color("5e3f2a").srgb_to_linear(), true)
	else:      # conductos a la vista
		var t: MeshBuffer = get.call("metal")
		var c2 := Color(0.45, 0.46, 0.48) if look == "deposito" else Color(0.10, 0.10, 0.12)
		for sx: float in [-0.26, 0.26]:
			_pipe(t, Vector3(sx * w, h - 0.24, 0.2), Vector3(sx * w, h - 0.24, d - 0.2), 0.17, c2)
			for i in int(d / 1.4):
				_pipe(t, Vector3(sx * w, h - 0.24, 0.8 + i * 1.4), Vector3(sx * w, h - 0.24, 0.85 + i * 1.4), 0.185, c2 * 0.8)
		for i in int(d / 2.2):
			m.box(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.05, 1.1 + i * 2.2)), Vector3(w - T, 0.10, 0.08), c2 * 0.5, true)


## Conducto redondo horizontal entre dos puntos.
static func _pipe(b: MeshBuffer, p: Vector3, q: Vector3, r: float, c: Color, sides := 12) -> void:
	var f := (q - p).normalized()
	var u := f.cross(Vector3.UP).normalized()
	var o := []
	for i in sides + 1:
		var a := TAU * i / sides
		var k := u * cos(a) + Vector3.UP * sin(a)
		o.append([b.vert(p + k * r, k, Vector2(i / float(sides), 0), c), b.vert(q + k * r, k, Vector2(i / float(sides), 1), c)])
	for i in sides:
		b.quad(o[i][0], o[i][1], o[i + 1][1], o[i + 1][0])


## Shibuya: cartel del frente mas alto que el techo, zocalo, friso y vigas a la vista.
func _zone_trim(get: Callable, h: float) -> void:
	var w: float = plan.w
	var d: float = plan.d
	var top: float = plan.front_h
	var fc := Color(plan.walls[0][5]).srgb_to_linear()
	var m: MeshBuffer = get.call("matte")
	if top - h > 0.01:
		m.box(Transform3D(Basis.IDENTITY, Vector3(0, (h + top) * 0.5, 0)), Vector3(w, top - h, T), fc, true)
	var wood: bool = plan.trad
	var b: MeshBuffer = get.call("wood" if wood else "matte")
	var c := Color("6b4128").srgb_to_linear() if wood else Color(plan.wall).srgb_to_linear() * 0.62
	var y := 0.95 if wood else 0.16
	for q: Array in [[-w * 0.5 + T * 0.5 + 0.012, d * 0.5, 0.024, d - T], [w * 0.5 - T * 0.5 - 0.012, d * 0.5, 0.024, d - T], [0.0, d - T * 0.5 - 0.012, w - T, 0.024]]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(q[0], y * 0.5, q[1])), Vector3(q[2], y, q[3]), c, true)
		b.box(Transform3D(Basis.IDENTITY, Vector3(q[0], y + 0.02, q[1])), Vector3(q[2] + 0.03, 0.045, q[3] + 0.03), c * 0.7, true)
	if wood:
		var n := maxi(2, int(d / 1.6))
		for i in n:
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, h - 0.07, d * (i + 0.5) / n)), Vector3(w - T, 0.14, 0.12), c * 0.75, true)
		for x: float in [-w * 0.5 + 0.14, w * 0.5 - 0.14]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(x, h - 0.2, d * 0.5)), Vector3(0.1, 0.16, d - T), c * 0.6, true)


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
		(get.call("matte") as MeshBuffer).quad_pts(Vector3(r[0], y - 0.002, r[1] + r[3]), Vector3(r[0] + r[2], y - 0.002, r[1] + r[3]), Vector3(r[0] + r[2], y - 0.002, r[1]), Vector3(r[0], y - 0.002, r[1]), Vector2.ONE, c * 0.45)
	else:
		b.quad_pts(Vector3(r[0], y, r[1] + r[3]), Vector3(r[0] + r[2], y, r[1] + r[3]), Vector3(r[0] + r[2], y, r[1]), Vector3(r[0], y, r[1]), Vector2(r[2], r[3]), c)


func _slab(b: MeshBuffer, r: Array, y: float, th: float, c: Color) -> void:
	b.box(Transform3D(Basis.IDENTITY, Vector3(r[0] + r[2] * 0.5, y - th * 0.5 + 0.001, r[1] + r[3] * 0.5)), Vector3(r[2], th, r[3]), c)


## Muro recto con aberturas.
func _wall(get: Callable, w: Array, y: float, h: float, col: Color) -> void:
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
		if y0 < 0.01:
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
		var lo: float = {"win": 0.9, "kiosk": 1.02, "lattice": 0.42}.get(kind, 0.0)
		var hi: float = {"door": 2.12, "front": 2.14, "gap": 2.45, "win": 2.45, "glass": h - 0.28, "slide": 2.6, "garage": minf(h - 0.4, 3.4), "kiosk": 2.45, "lattice": 2.6}[kind]
		if kind == "glass" and plan.has("zone"):
			hi = 2.6
		put.call(x0, x1, 0.0, lo)
		put.call(x0, x1, hi, h)
		var fr: MeshBuffer = get.call("metal")
		var frame := func(xa: float, xb: float, ya: float, yb: float) -> void:
			fr.box(Transform3D(bs, a + d * (xa + xb) * 0.5 + Vector3(0, (ya + yb) * 0.5, 0)), Vector3(xb - xa, yb - ya, T + 0.04), trim, true)
		if kind != "gap":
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
		elif kind == "lattice":      # celosia de madera sobre vidrio
			pane.call(x0, x1, lo, hi)
			var wd: MeshBuffer = get.call("wood")
			var wc := Color(0.16, 0.075, 0.03)
			var n := maxi(2, roundi((x1 - x0) / 0.115))
			for i in n:
				wd.box(Transform3D(bs, a + d * (x0 + (x1 - x0) * (i + 0.5) / n) + Vector3(0, (lo + hi) * 0.5, 0) + bs.z * 0.075), Vector3(0.034, hi - lo, 0.04), wc)
			for q: float in [lo + 0.03, lerpf(lo, hi, 0.62), hi - 0.04]:
				wd.box(Transform3D(bs, a + d * (x0 + x1) * 0.5 + Vector3(0, q, 0) + bs.z * 0.09), Vector3(x1 - x0, 0.06, 0.05), wc, true)
		elif kind == "kiosk":
			(get.call("wood") as MeshBuffer).box(Transform3D(bs, a + d * (x0 + x1) * 0.5 + Vector3(0, lo, 0)), Vector3(x1 - x0 + 0.06, 0.05, 0.5), Color(0.42, 0.24, 0.12), true)
			Models.box_shape(body, Vector3(x1 - x0, hi - lo, 0.06), Transform3D(bs, a + d * (x0 + x1) * 0.5 + Vector3(0, (lo + hi) * 0.5, 0)))
		elif kind in ["door", "front"]:
			_door(a + d * x0, d, x1 - x0, kind)
		elif kind == "slide":
			_slide(a + d * o[0], d, float(o[1]), hi)
	put.call(x, ln, 0.0, h)


func _door(hinge: Vector3, d: Vector3, w: float, kind: String, root: Node3D = null) -> void:
	var piv := Node3D.new()
	piv.position = hinge
	var bs := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	piv.basis = bs
	(root if root else self).add_child(piv)
	var leafs := 2 if w > 1.3 else 1
	for k in leafs:
		var sw := Node3D.new()
		sw.position = Vector3(w * k, 0, 0)
		piv.add_child(sw)
		var mi := MeshInstance3D.new()
		if grid:
			mi.mesh = _leaf(w / leafs, kind == "front")
			mi.scale.x = 1.0 if k == 0 else -1.0
			mi.layers = 0xFFF81
		else:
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
		_closed.append(c)
		c.disabled = true


static var _leaves: Dictionary = {}


## Hoja de puerta con el material del estilo: tableros, umbral y manija a los dos lados.
func _leaf(w: float, front: bool) -> Mesh:
	var st: String = plan.style
	var key := "%s%.2f%s" % [st, w, front]
	if _leaves.has(key):
		return _leaves[key]
	var b := ShellBuffer.new()
	var m := MeshBuffer.new()
	var d: Array = {"nordic": ["paint", "f1efea"], "japandi": ["oak", "ffffff"], "industrial": ["paint", "26282b"], "luxe": ["walnut", "ffffff"], "classic": ["paint", "f4f1ea"], "neon": ["paint", "24262e"], "coastal": ["paint", "e8efee"], "cabin": ["walnut", "ffffff"], "boho": ["oak", "f3e2cc"]}.get(st, ["paint", "f1efea"])
	if front:
		d = {"nordic": ["paint", "4d6158"], "classic": ["paint", "6b1f1c"], "coastal": ["paint", "2f6170"], "boho": ["paint", "2f6b66"]}.get(st, ["walnut", "ffffff"])
	var mt := HomeShell.mat(d[0])
	var c := HomeShell.lin(d[1])
	var h := 2.05
	b.box(Transform3D(Basis.IDENTITY, Vector3(w * 0.5, h * 0.5 + 0.005, 0)), Vector3(w - 0.01, h, 0.042), mt, c, true)
	var rows: Array = [[0.12, 0.92], [1.08, 1.93]] if st in ["classic", "nordic", "coastal", "boho"] else [[0.10, 0.52], [0.58, 1.0], [1.06, 1.48], [1.54, 1.95]] if st in ["japandi", "cabin"] else []
	for r: Array in rows:
		for z in [-1, 1]:
			b.box(Transform3D(Basis.IDENTITY, Vector3(w * 0.5, (r[0] + r[1]) * 0.5, z * 0.022)), Vector3(w - 0.24, r[1] - r[0], 0.012), mt, c * 0.93, true)
	var steel := Color(0.55, 0.45, 0.28) if st in ["luxe", "classic", "boho"] else Color(0.06, 0.06, 0.065) if st in ["industrial", "japandi", "cabin"] else Color(0.6, 0.61, 0.63)
	for z in [-1, 1]:
		m.box(Transform3D(Basis.IDENTITY, Vector3(w - 0.09, 1.02, z * 0.026)), Vector3(0.045, 0.16, 0.012), steel, true)
		m.box(Transform3D(Basis.IDENTITY, Vector3(w - 0.09, 1.04, z * 0.05)), Vector3(0.018, 0.018, 0.05), steel, true)
		m.box(Transform3D(Basis.IDENTITY, Vector3(w - 0.14, 1.04, z * 0.07)), Vector3(0.12, 0.02, 0.018), steel, true)
	var am := ArrayMesh.new()
	b.add_to(am, WorldMaterials.get_role("shell"))
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.arrays())
	am.surface_set_material(am.get_surface_count() - 1, WorldMaterials.get_role("metal"))
	_leaves[key] = am
	return am


## Porton de garaje: se levanta hacia adentro.
func _tilt(mid: Vector3, d: Vector3, w: float, h: float) -> void:
	var n := Node3D.new()
	var bs := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	n.transform = Transform3D(bs, mid + Vector3(0, h - 0.04, 0))
	add_child(n)
	var b := ShellBuffer.new()
	b.room = 0.0
	var c := HomeShell.lin(HomeStyles.get_style(plan.style).frame).lerp(Color(0.3, 0.3, 0.3), 0.25)
	for i in 5:
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, -(i + 0.5) * (h - 0.05) / 5.0, 0)), Vector3(w - 0.05, (h - 0.05) / 5.0 - 0.012, 0.05), 0, c * (1.0 + 0.06 * (i % 2)), true)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, -(h - 0.05) * 0.5, 0)), Vector3(w - 0.06, h - 0.06, 0.03), 0, c * 0.35)
	var am := ArrayMesh.new()
	b.add_to(am, WorldMaterials.get_role("shell"))
	var mi := MeshInstance3D.new()
	mi.mesh = am
	n.add_child(mi)
	n.set_meta("base", mid)
	_doors.append([n, "tilt", 0.0, 1.0])
	var cs := Models.box_shape(body, Vector3(w, h, 0.1), Transform3D(bs, mid + Vector3(0, h * 0.5, 0)))
	cs.disabled = true
	_closed.append(cs)


func _slide(c: Vector3, d: Vector3, w: float, h: float, kind := "glass") -> void:
	for k in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = c + d * k * w * 0.25 + Vector3(0, h * 0.5, 0)
		n.basis = Basis(d, Vector3.UP, d.cross(Vector3.UP))
		add_child(n)
		var mi := MeshInstance3D.new()
		var b := MeshBuffer.new()
		var f := MeshBuffer.new()
		var fc := Color(0.04, 0.04, 0.045)
		if kind == "paper":      # shoji: papel con bastidor de madera
			fc = Color(0.16, 0.09, 0.045)
			b.box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(w * 0.5, h, 0.012), Color(0.86, 0.82, 0.72))
			for i in range(1, 6):
				f.box(Transform3D(Basis.IDENTITY, Vector3(0, -h * 0.5 + h * i / 6.0, 0)), Vector3(w * 0.5, 0.014, 0.03), fc, true)
			for i in range(1, 3):
				f.box(Transform3D(Basis.IDENTITY, Vector3(-w * 0.25 + w * 0.5 * i / 3.0, 0, 0)), Vector3(0.014, h, 0.03), fc)
		else:
			b.quad_pts(Vector3(-w * 0.25, -h * 0.5, 0), Vector3(w * 0.25, -h * 0.5, 0), Vector3(w * 0.25, h * 0.5, 0), Vector3(-w * 0.25, h * 0.5, 0))
		for q in [-1, 1]:
			f.box(Transform3D(Basis.IDENTITY, Vector3(q * (w * 0.25 - 0.03), 0, 0)), Vector3(0.06, h, 0.06), fc)
			f.box(Transform3D(Basis.IDENTITY, Vector3(0, q * (h * 0.5 - 0.05), 0)), Vector3(w * 0.5, 0.1, 0.06), fc, true)
		mi.mesh = Models.mesh_from({WorldMaterials.get_role("glass" if kind == "glass" else "matte"): b, WorldMaterials.get_role("metal" if kind == "glass" else "wood"): f})
		n.add_child(mi)
		n.set_meta("base", n.position)
		n.set_meta("dir", d * k * w * 0.46)
		_doors.append([n, "slide" if kind == "glass" else "shoji", 0.0, k])
	if kind == "paper":
		return
	var cs := Models.box_shape(body, Vector3(w, h, 0.1), Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), c + Vector3(0, h * 0.5, 0)))
	cs.disabled = true
	_closed.append(cs)


## Local cerrado o vivienda con llave.
func set_locked(on: bool) -> void:
	for c in _closed:
		if c.disabled == on:
			c.set_deferred("disabled", not on)
	set_meta("locked", on)


## Puertas de ascensor con marco e indicador.
func _lift(get: Callable, p: Vector3, yaw: float) -> void: lift_mesh(get.call("metal"), get.call("emit"), p, yaw)


static func lift_mesh(m: MeshBuffer, e: MeshBuffer, p: Vector3, yaw: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var dark := Color(0.05, 0.05, 0.055)
	for k in [-1, 1]:
		m.box(Transform3D(bs, p + bs * Vector3(k * 0.46, 1.1, 0.03)), Vector3(0.9, 2.2, 0.05), Color(0.42, 0.43, 0.45))
		m.box(Transform3D(bs, p + bs * Vector3(k * 1.0, 1.15, 0.05)), Vector3(0.14, 2.4, 0.12), dark)
	m.box(Transform3D(bs, p + bs * Vector3(0, 2.35, 0.05)), Vector3(2.14, 0.22, 0.12), dark, true)
	e.box(Transform3D(bs, p + bs * Vector3(0, 2.35, 0.12)), Vector3(0.34, 0.12, 0.02), Color(1.0, 0.25, 0.05))
	e.box(Transform3D(bs, p + bs * Vector3(1.2, 1.15, 0.05)), Vector3(0.05, 0.12, 0.02), Color(0.2, 0.8, 1.0))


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

## Muebles, luces y puntos de interaccion. En las viviendas la geometria se calcula en otro hilo y aparece
## de a un ambiente por cuadro (`settle` la completa ya mismo).
func furnish(recs: Array) -> void:
	_flush()
	clear_furniture()
	_live = true
	records = recs
	_furn_root = Node3D.new()
	add_child(_furn_root)
	if grid:
		raise_shell(true)
		_pieces_body()
		var by := _by_layer(recs)
		_data = {}
		_task = WorkerThreadPool.add_task(func() -> void:
			var d := {"in": shell.inside_data(), "packs": {}}
			for k: int in by:
				d.packs[k] = HomePack.mesh(HomePack.gather(by[k]))
			_data = d)
	elif plan.has("zone"):      # local armado en otro hilo: una malla por material en vez de un nodo por mueble
		_pieces_body()
		var all := recs.filter(func(f: Dictionary) -> bool: return Models.has_furn(f.id))
		_data = {}
		var by := {}      # tandas de unos seis metros: lo que queda atras no se dibuja y lo lejano usa su version liviana
		var gx := maxi(1, roundi(float(plan.w) / 6.5))
		var gz := maxi(1, roundi(float(plan.d) / 6.5))
		for f: Dictionary in all:
			var k := (1 << 7) | (clampi(int((f.x / float(plan.w) + 0.5) * gx), 0, gx - 1) + 8 * clampi(int(f.z / float(plan.d) * gz), 0, gz - 1) + (64 if f.y > 4.0 else 0)) << 21
			if not by.has(k):
				by[k] = []
			by[k].append(f)
		_task = WorkerThreadPool.add_task(func() -> void:
			var d := {"packs": {}}
			for k: int in by:
				d.packs[k] = HomePack.mesh_lods(HomePack.gather_lods(by[k]))
			_data = d)
	else:
		var g := {}
		for f: Dictionary in recs:
			if not g.has(f.id):
				g[f.id] = []
			g[f.id].append(xf_of(f))
		for k: String in g:
			var n := Models.multi(Models.furn(k), g[k])
			n.layers = 1 << 7
			if k.begins_with("gd_"):      # la mercaderia no proyecta sombra: alcanza con la de contacto
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_furn_root.add_child(n)
			var a := Models.furn_box(k)
			if a.position.y < 0.9 and a.size.y > 0.12:
				for x: Transform3D in g[k]:
					Models.box_shape(body, a.size, x * Transform3D(Basis.IDENTITY, a.get_center())).set_meta("f", true)
	_shadows(recs)
	for e: Array in plan.get("do", []):
		things.append({"local": Vector3(e[1], 1.0 + (float(e[5]) if e.size() > 5 else 0.0), e[2]), "text": e[3], "act": e[0], "data": (e[4] as Dictionary).duplicate() if e.size() > 4 else {}, "r": 1.7, "f": true})
	_uses()
	for e: Array in plan.get("lights", []):
		var l := OmniLight3D.new()
		l.position = Vector3(e[0], e[1], e[2])
		l.omni_range = e[5] if e.size() > 5 else 6.5
		l.light_energy = float(e[3])
		l.light_color = Color(e[4]) if e.size() > 4 else Color(1.0, 0.86, 0.68)
		l.omni_attenuation = 1.1
		l.light_specular = 0.5
		l.shadow_enabled = false
		if grid:
			l.light_cull_mask = HomeShell.layer(e[6]) | 2 | Mirrors.BODY
			l.omni_attenuation = 0.9
			l.light_specular = 0.35
			l.distance_fade_enabled = true
			l.distance_fade_begin = 18.0
			l.distance_fade_length = 6.0
		_furn_root.add_child(l)
		lights.append(l)
	if plan.get("flat", false):
		var hall := OmniLight3D.new()
		hall.position = Vector3(0, float(plan.h) - 0.7, float(plan.d) + 1.3)
		hall.omni_range = 5.0
		hall.light_energy = 1.2
		hall.light_color = Color(1.0, 0.88, 0.72)
		hall.light_specular = 0.3
		hall.light_cull_mask = (1 << 7) | 2 | Mirrors.BODY
		_furn_root.add_child(hall)
	set_lights(lit)
	if not grid and GraphicsSettings.profile.get("probes", true):
		var r: Array = plan.rooms[0]
		_probe_at(Vector3(r[0] + r[2] * 0.5, float(plan.h) * 0.5, r[1] + r[3] * 0.5), Vector3(float(r[2]) + 0.4, float(plan.h) + 0.6, float(r[3]) + 0.4))


func _probe_at(p: Vector3, size: Vector3, mask := 0xFFFFF) -> void:
	if is_instance_valid(_old_probe):
		_old_probe.queue_free()
	_old_probe = _probe      # sigue hasta que el nuevo termina de capturar
	_probe = ReflectionProbe.new()
	_probe_age = 0
	_probe.intensity = 0.0 if grid else 1.0
	_probe.size = size
	_probe.position = p
	_probe.interior = true
	_probe.box_projection = true
	_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.cull_mask = mask
	_furn_root.add_child(_probe)


## Que se puede usar: cada mueble con su accion, delante de el.
func _uses() -> void:
	things = things.filter(func(t: Dictionary) -> bool: return not t.has("u"))
	for f: Dictionary in records:
		if plan.get("shop", false) and not f.id in ["atm", "vending"]:
			continue
		var n := 0
		for u: Array in uses_of(f.id):
			var a := Models.furn_box(f.id)
			var y := 0.9 if a.position.y < 1.0 else a.position.y - 0.2
			things.append({"local": xf_of(f) * Vector3(a.get_center().x, y, a.end.z + 0.25 + n * 0.04), "text": u[1], "act": u[0], "data": {"piece": f, "home": id}, "r": 1.35, "f": true, "u": true})
			n += 1
	for t: Dictionary in things:
		t.pos = global_transform * (t.local as Vector3)


## Grupo de luz del mueble (0 = al aire libre).
func layer_of(f: Dictionary) -> int:
	if grid == null:
		return 1
	var c := xf_of(f) * Models.furn_box(f.id).get_center()
	var l := clampi(floori(c.y / grid.step), 0, grid.levels() - 1)
	var r := grid.cell(l, floori(c.x - grid.x0), floori(c.z - grid.z0))
	while r == HomeGrid.VOID and l > 0:
		l -= 1
		r = grid.cell(l, floori(c.x - grid.x0), floori(c.z - grid.z0))
	return HomeShell.layer(grid.rooms[r].group) if r >= 0 else 1


func _by_layer(recs: Array) -> Dictionary:
	var by := {}
	for f: Dictionary in recs:
		if Models.has_furn(f.id):
			var k := layer_of(f)
			if not by.has(k):
				by[k] = []
			by[k].append(f)
	return by


func _pieces_body() -> void:
	_fbody = StaticBody3D.new()
	for f: Dictionary in records:
		var a := Models.furn_box(f.id)
		if a.position.y < 0.9 and a.size.y > 0.12:
			Models.box_shape(_fbody, a.size, xf_of(f) * Transform3D(Basis.IDENTITY, a.get_center()))
	_furn_root.add_child(_fbody)


# ---------------------------------------------------------------- armado por partes

func busy() -> bool: return not _first.is_empty() or _task >= 0 or not _queue.is_empty()


func _solidify() -> void:
	while not _first.is_empty():
		(_first.pop_front() as Callable).call()


func _process(_dt: float) -> void:
	if not _first.is_empty():
		(_first.pop_front() as Callable).call()
	elif _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_plan_queue()
	elif not _queue.is_empty():
		(_queue.pop_front() as Callable).call()


func _plan_queue() -> void:
	if _data.has("out"):
		var o: Array = _data.out
		_queue.append(func() -> void: shell.attach_outside(o))
	if _data.has("packs"):
		if _data.has("in"):
			var d: Dictionary = _data["in"]
			for i in grid.rooms.size():
				_queue.append(func() -> void: shell.attach_room(_furn_root, d, i))
			_queue.append(func() -> void: shell.attach_doors(_furn_root, d))
		for k: int in _data.packs:
			var pk: ArrayMesh = _data.packs[k]
			_queue.append(func() -> void: _pack(k, pk))
		_queue.append(func() -> void:
			if windows and windows.mesh.get_surface_count() > 0:
				windows.set_surface_override_material(0, WorldMaterials.get_role("glass"))
			Models.furn_trim())
	_data = {}


func _pack(k: int, m: ArrayMesh) -> void:
	var n := MeshInstance3D.new()
	n.name = "Muebles%d" % k
	n.mesh = m
	n.layers = k & 0xFFFFF
	n.set_meta("zone", k >> 21)
	n.add_to_group("packs_%d" % get_instance_id())
	_furn_root.add_child(n)


## Completa ya mismo lo que falte armar.
func settle() -> void:
	_solidify()
	while busy():
		if _task >= 0:
			Warm.esperar(_task)
			_task = -1
			_plan_queue()
		while not _queue.is_empty():
			(_queue.pop_front() as Callable).call()


## Descarta el armado en curso, salvo la fachada.
func _flush() -> void:
	_solidify()
	if _task >= 0:
		Warm.esperar(_task)
		_task = -1
		if _data.has("out"):
			shell.attach_outside(_data.out)
	elif windows == null and not _queue.is_empty():
		settle()
	_data = {}
	_queue.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		Warm.esperar(_task)
		_task = -1


## Pasa a un nodo por mueble para poder moverlos (decoracion propia o de la otra persona).
func edit() -> void:
	calm = 6.0
	if editing or not _live:
		return
	settle()
	editing = true
	for n in _furn_root.get_children():
		if String(n.name).begins_with("Muebles"):
			n.queue_free()
	if is_instance_valid(_fbody):
		_fbody.queue_free()
	for f: Dictionary in records:
		add_piece(f)


## Vuelve a juntar los muebles.
func pack_up() -> void:
	if not editing:
		return
	editing = false
	for n: Node3D in furniture:
		if is_instance_valid(n):
			n.queue_free()
	furniture.clear()
	_pieces_body()
	var by := _by_layer(records)
	for k: int in by:
		_pack(k, HomePack.mesh(HomePack.gather(by[k])))
	refresh_shadows()
	_uses()


static func xf_of(f: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(f.get("rot", 0.0)))), Vector3(float(f.x), float(f.get("y", 0.0)), float(f.z)))


static func to_records(list: Array) -> Array:
	return list.map(func(e: Array) -> Dictionary: return {"id": e[0], "x": e[1], "z": e[2], "rot": e[3], "y": e[4] if e.size() > 4 else 0.0, "tint": "", "bought": false})


func add_piece(f: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.transform = xf_of(f)
	var mi := MeshInstance3D.new()
	mi.name = "M"
	mi.mesh = Models.furn(f.id)
	mi.layers = layer_of(f)
	n.add_child(mi)
	tint_piece(mi, String(f.get("tint", "")))
	var a := Models.furn_box(f.id)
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
		if src[s] in ["tint", "cortina", "fabric", "leather", "wood", "paint", "emit", "marble"]:
			mi.set_surface_override_material(s, WorldMaterials.get_role(src[s], c))


func _shadows(recs: Array) -> void:
	var xf: Array = []
	for f: Dictionary in recs:
		var a := Models.furn_box(f.id)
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
	_flush()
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
	_doors = _doors.filter(func(d: Array) -> bool: return is_instance_valid(d[0]) and not (d[0] as Node3D).get_parent().is_queued_for_deletion() and not _dies(d[0]))
	if windows and windows.mesh.get_surface_count() > 0:
		windows.set_surface_override_material(0, null)
	_live = false
	editing = false
	_group = -1


func _dies(n: Node) -> bool:
	while n and n != self:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


func is_live() -> bool: return _live


var luz := 1.0                         ## electricidad en ese lugar (src/world/corriente.gd)
func hay_luz() -> void:
	var k := Corriente.en(global_position)
	if is_equal_approx(k, luz): return
	luz = k
	for i in lights.size():
		lights[i].visible = lit and luz > 0.02
		lights[i].light_energy = float(lights[i].get_meta("e", lights[i].light_energy)) * luz


func set_lights(on: bool, tint := "", level := 1.0) -> void:
	lit = on
	luz = Corriente.en(global_position) if is_inside_tree() else 1.0
	for i in lights.size():
		var e: Array = plan.lights[i]
		lights[i].visible = on and luz > 0.02
		var fuerza := float(e[3]) * level * (0.62 if grid else 1.2)
		lights[i].set_meta("e", fuerza)
		lights[i].light_energy = fuerza * luz
		if tint != "":
			lights[i].light_color = Color(tint)


## Puertas automaticas segun la distancia de `p` (mundo) y luces del ambiente donde esta.
func animate(p: Vector3, dt: float) -> void:
	var l := global_transform.affine_inverse() * p
	var locked: bool = get_meta("locked", false)
	for d: Array in _doors:
		var n: Node3D = d[0]
		if not is_instance_valid(n):
			continue
		var fixed: bool = n.has_meta("base")
		var at: Vector3 = n.get_meta("base") if fixed else (n.get_parent() as Node3D).transform * n.position
		var reach: float = {"slide": 3.0, "shoji": 1.7, "tilt": 4.6}.get(d[1], 1.6)
		var near := Vector2(at.x - l.x, at.z - l.z).length() < reach and absf(at.y - l.y - (1.3 if d[1] in ["slide", "shoji"] else 0.0)) < 2.0
		var want := 1.0 if near and not (locked and d[1] in ["slide", "front", "tilt"]) or d[1] == "slide" and has_meta("pasan") else 0.0
		if is_equal_approx(d[2], want):
			continue
		var was: float = d[2]
		d[2] = move_toward(d[2], want, dt * (3.0 if d[1] != "tilt" else 1.1))
		var k := smoothstep(0.0, 1.0, float(d[2]))
		if d[1] == "tilt":
			n.rotation.x = -k * deg_to_rad(88)
		elif fixed:
			n.position = n.get_meta("base") + (n.get_meta("dir") as Vector3) * k
		else:
			n.rotation.y = d[3] * k * deg_to_rad(96)
		if want == 1.0 and was == 0.0:
			AudioManager.at(self, "door", global_transform * at, -8.0)
	if plan.has("mall"):
		ShibMall.roll(self, l)
	if grid == null or not _live:
		return
	if editing and not holding:
		calm -= dt
		if calm <= 0.0:
			pack_up()
	_lt -= dt
	if _lt <= 0.0:
		_lt = 0.25
		_rooms_light(l)


## Solo quedan prendidas las lamparas que pueden verse; la del ambiente actual da sombra en calidad alta.
func _rooms_light(l: Vector3) -> void:
	var r := grid.room_at(l)
	var gr: int = grid.rooms[r].group if r >= 0 else -1
	var inside_ := contains(global_transform * l)
	for i in lights.size():
		var o := lights[i].position - l
		lights[i].visible = lit and (absf(o.y) < 4.6 and Vector2(o.x, o.z).length() < (22.0 if inside_ else 26.0))
		lights[i].shadow_enabled = gr >= 0 and int(plan.lights[i][6]) == gr and GraphicsSettings.profile.get("lamp_shadows", false)
	_probe_age += 1
	if _probe_age == 3 and is_instance_valid(_probe):
		_probe.intensity = 1.0
		if is_instance_valid(_old_probe):
			_old_probe.queue_free()
	if gr != _group and gr >= 0:
		_group = gr
		if GraphicsSettings.profile.get("probes", true):
			var b := AABB()
			for q: Dictionary in grid.rooms:
				if q.group == gr:
					var a := AABB(grid.at(q.rect.position.x, q.rect.position.y, grid.floor_y(q.l)), Vector3(q.rect.size.x, grid.h, q.rect.size.y))
					b = a if b.size == Vector3.ZERO else b.merge(a)
			var c := grid.rooms[r].rect as Rect2i
			_probe_at(b.get_center(), b.size + Vector3.ONE * 0.3, HomeShell.layer(gr) | 1)
			_probe.origin_offset = grid.at(c.position.x + c.size.x * 0.5, c.position.y + c.size.y * 0.5, grid.floor_y(grid.rooms[r].l) + 1.4) - b.get_center()


## Dentro de la propiedad (en departamentos tambien la terraza y el palier).
func contains(p: Vector3, margin := 0.0) -> bool:
	var l := global_transform.affine_inverse() * p
	if grid == null:
		var r: Array = plan.rooms[0]
		return l.x > r[0] - margin and l.x < r[0] + r[2] + margin and l.z > r[1] - margin and l.z < r[1] + r[3] + margin and l.y > -1.0 and l.y < float(plan.h) + 1.0
	if l.y < -1.0 or l.y > grid.step * grid.levels() + 0.6:
		return false
	if grid.flat:
		return l.x > grid.x0 - margin - 0.1 and l.x < grid.x0 + maxf(grid.nx, 7.0) + margin + 0.1 and l.z > grid.z0 - margin and l.z < float(plan.d) + 2.7 + margin
	return grid.room_at(l) >= 0 or margin > 0.0 and l.x > grid.x0 - margin and l.x < grid.x0 + grid.nx + margin and l.z > grid.z0 - margin and l.z < grid.z0 + grid.nz + margin


## Punto para aparecer adentro: un metro despues de la puerta de entrada (o el primer lugar libre).
func door_spot() -> Vector3:
	if grid == null:
		return world(0.0, 0.05, 1.9)
	for r: Dictionary in grid.rooms:
		for q: Dictionary in r.runs:
			for h: Array in q.holes:
				if h[2] == "front":
					var p: Vector3 = q.a + q.d * (float(h[0]) + float(h[1])) * 0.5 + HomeGrid.normal(q.o) * 0.9
					return global_transform * (p + Vector3(0, grid.floor_y(r.l) + 0.05, 0))
	for r: Dictionary in grid.rooms:
		for c: Vector2i in r.cells:
			var p := global_transform * grid.at(c.x + 0.5, c.y + 0.5, grid.floor_y(r.l) + 0.05)
			if stand_ok(p):
				return p
	return world(0, 0.05, 1.0)


## Se puede estar parado ahi: dentro de un ambiente, sobre su piso, lejos de los muros y sin un mueble encima.
func stand_ok(p: Vector3) -> bool:
	if grid == null:
		return contains(p, -0.3)
	var l := global_transform.affine_inverse() * p
	for o: Vector3 in [Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
		if grid.room_at(l + o) < 0:
			return false
	var lv := roundi(l.y / grid.step)
	if absf(l.y - grid.floor_y(lv)) > 0.35:
		return false
	for f: Dictionary in records:
		var a := Models.furn_box(f.id)
		var y: float = float(f.y) + a.position.y - grid.floor_y(lv)
		if a.size.y > 0.12 and y > -0.2 and y < 1.6 and HomeFurnish.rect(f.id, f.x, f.z, f.rot).grow(0.2).has_point(Vector2(l.x, l.z)):
			return false
	return true


## Bajo techo (las terrazas y el jardin no cuentan).
func covered(p: Vector3) -> bool:
	if grid == null:
		return contains(p)
	var l := global_transform.affine_inverse() * p
	return grid.room_at(l) >= 0 or grid.flat and l.z > float(plan.d)


func in_pool(p: Vector3) -> float:      ## profundidad bajo el agua o -1
	if pool.is_empty():
		return -1.0
	var l := global_transform.affine_inverse() * p
	return pool.y - l.y if l.x > pool.x and l.x < pool.x + pool.w and l.z > pool.z and l.z < pool.z + pool.d else -1.0
