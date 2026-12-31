class_name HomeFurnish
extends RefCounted
## Amuebla una vivienda por celdas: apoya cada cosa contra una pared libre (sin tapar puertas ni ventanas), arma los
## conjuntos de cada ambiente segun el estilo y comprueba que se pueda caminar entre todas las puertas.
## Mismo plano + mismo estilo + misma semilla = mismos muebles en los dos telefonos.

const Q := 0.25      ## paso de la grilla de circulacion
const SETS := HomeSets.S

var g: HomeGrid
var s: Dictionary
var rng := RandomNumberGenerator.new()
var out: Array = []
var cur: Dictionary               ## ambiente en curso
var boxes: Array = []             ## [Rect2, altura desde, altura hasta, bloquea paso]
var keep: Array = []              ## zonas de puertas que no se tapan
var rugs: Array = []              ## alfombras ya puestas: no se pisan entre ellas
var ways: Array = []              ## lo que tiene que quedar comunicado: [puntos alternativos, distancia maxima]. Puertas y el frente de cada mueble que se usa
var gap := 0.0                    ## aire que se le pide a lo que se apoya suelto
var _map := PackedByteArray()     ## por donde pasa el cuerpo del jugador con lo ya puesto (celdas de Q)
var _body := 0.29                 ## medio paso: en los pasillos se deja mas
var y := 0.0
var loose := false                ## ultimo recurso para lo imprescindible: no exige lugar comodo adelante
var lamps: Array = []             ## luces de techo del ambiente
static var _size: Dictionary = {}


static func make(grid: HomeGrid, style: String, seed_: int) -> Array:
	var f := HomeFurnish.new()
	f.g = grid
	f.s = SETS.get(style, SETS.nordic)
	f.rng.seed = seed_ * 7919 + 13
	grid.prepare()
	for r: Dictionary in grid.rooms:
		f._begin(r)
		var from := f.out.size()
		f.call("_" + String(r.k)) if f.has_method("_" + String(r.k)) else f._hall()
		f._completa(from)
		f._dress(from)
	f._outdoors()
	for e: Dictionary in f.out:
		e.erase("_k")
	for e: Array in grid.spec.get("fix", []):
		f.out.append({"id": e[0], "x": e[1], "z": e[2], "rot": e[3], "y": e[4] if e.size() > 4 else 0.0, "tint": "", "bought": false})
	return f.out


## Primer lugar libre para un mueble nuevo entre los que ya hay (vacio si no entra). `prefer`: ambiente donde probar antes.
static func spot(grid: HomeGrid, recs: Array, id: String, prefer := -1) -> Dictionary:
	var f := HomeFurnish.new()
	f.g = grid
	f.s = SETS.nordic
	f.rng.seed = recs.size() * 31 + id.hash()
	grid.prepare()
	var order := range(grid.rooms.size())
	var kinds: Array = {"Cocina": ["kitchen", "studio"], "Baño": ["bath"], "Dormitorio": ["bed", "kid", "studio"], "Estudio": ["study", "bed", "studio"], "Ocio": ["game", "gym", "music", "lounge", "living"]}.get(Life.data.furniture.get(id, {}).get("cat", ""), ["living", "lounge", "studio"])
	order.sort_custom(func(a: int, b: int) -> bool: return _rank(grid, a, kinds, prefer) < _rank(grid, b, kinds, prefer))
	var a := box_of(id)
	for i: int in order:
		f.out = []
		f._begin(grid.rooms[i])
		for e: Dictionary in recs:
			var q := box_of(e.id)
			var lo: float = float(e.get("y", 0.0)) - f.y + q.position.y
			if lo > -0.6 and lo < grid.h and q.size.y > 0.06:
				f.boxes.append([rect(e.id, e.x, e.z, e.rot), lo, lo + q.size.y, lo < 1.2])
				if lo < 1.2 and q.size.y > 0.12:
					f._mark(f._map, rect(e.id, e.x, e.z, e.rot))
			elif q.size.y <= 0.06 and absf(lo) < 0.1:
				f.rugs.append(rect(e.id, e.x, e.z, e.rot))
		# Lo que el jugador ya dejo trabado no impide seguir decorando
		f.ways = f.ways.filter(func(w: Array) -> bool:
			var all: Array = f.ways
			f.ways = [w]
			var ok := f._walkable(f._map)
			f.ways = all
			return ok)
		if not f._walkable(f._map):
			f.ways = []
		var ok := false
		if a.position.y < -0.1:      # cuelga del techo
			var m := f._mid()
			f._ceil(id, m)
			ok = not f.out.is_empty()
		elif a.size.y < 0.06:
			var m := f._mid()
			ok = f._put(id, m.x, m.y, 0.0, 0.0, "", false)
		else:
			ok = not f._wall(id, "any", {"glass": a.end.y < 1.0}).is_empty()
			if not ok:
				for c: Vector2i in grid.rooms[i].cells:
					if not ok:
						ok = f._put(id, grid.x0 + c.x + 0.5, grid.z0 + c.y + 0.5, 0.0)
		if ok:
			return f.out[-1]
	return {}


static func _rank(grid: HomeGrid, i: int, kinds: Array, prefer: int) -> int:
	return -1 if i == prefer else kinds.find(grid.rooms[i].k) if grid.rooms[i].k in kinds else 40 + i


static func box_of(id: String) -> AABB:
	if not _size.has(id):
		_size[id] = Models.furn_box(id)
	return _size[id]


func pick(k: String) -> String:
	var a: Variant = s[k]
	return a if a is String else a[rng.randi() % a.size()]


# ---------------------------------------------------------------- lugar libre

func _begin(r: Dictionary) -> void:
	cur = r
	y = g.floor_y(r.l)
	boxes = []
	_laid = []
	keep = []
	rugs = []
	lamps = []
	gap = 0.0
	_body = 0.40 if r.k == "hall" and mini(r.rect.size.x, r.rect.size.y) > 1 else 0.33 if r.k == "hall" else 0.29
	var doors: Array = []
	for q: Dictionary in r.runs:
		for h: Array in q.holes:
			if h[2] in HomeGrid.WALKS:
				var n := HomeGrid.normal(q.o)
				var a: Vector3 = q.a + q.d * float(h[0])
				var b: Vector3 = q.a + q.d * float(h[1]) + n * (1.0 if h[2] != "garage" else 0.4)
				keep.append(Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).grow_individual(0.02, 0.02, 0.02, 0.02))
				var w: Vector3 = q.a + q.d * (float(h[0]) + float(h[1])) * 0.5 + n * 0.55
				doors.append(Vector2(w.x, w.z))
	# Pasos sin muro hacia otro ambiente y llegada de escaleras
	for c: Vector2i in r.cells:
		for o in 4:
			var nb: Vector2i = c + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
			if g.cell(r.l, nb.x, nb.y) != g.cell(r.l, c.x, c.y) and g.edge(r.l, 0 if o % 2 == 0 else 1, c.x + int(o == 1), c.y + int(o == 2)) == "none":
				var p: Vector3 = g.at(c.x + 0.5, c.y + 0.5) + [Vector3(0, 0, -0.3), Vector3(0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(-0.3, 0, 0)][o]
				if not doors.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(p.x, p.z)) < 2.6):
					doors.append(Vector2(p.x, p.z))
	for st: Array in g.spec.get("stairs", []):
		var rc := HomeGrid.stair_rect(st)
		var a := g.at(rc.position.x, rc.position.y)
		var up: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}[String(st[3])]
		var area := Rect2(a.x, a.z, rc.size.x, rc.size.y)
		if int(st[0]) == r.l:
			boxes.append([area, 0.0, 9.0, true])
			var foot := area.get_center() - up * (float(st[4]) * 0.5 + 0.55)
			keep.append(Rect2(foot, Vector2.ZERO).grow(0.55))
			if _inside(Rect2(foot, Vector2.ZERO).grow(0.1)):
				doors.append(foot)
		elif int(st[0]) + 1 == r.l:
			var top := area.get_center() + up * (float(st[4]) * 0.5 + 0.55)
			keep.append(Rect2(top, Vector2.ZERO).grow(0.55))
			if _inside(Rect2(top, Vector2.ZERO).grow(0.1)):
				doors.append(top)
	_map = _floor_map()
	for b: Array in boxes:
		_mark(_map, b[0])
	# Un punto que ya de entrada no se alcanza (rincon mas angosto que una persona) no puede frenar todo lo demas
	ways = []
	for d: Vector2 in doors:
		ways.append([[d], 0.75])
		if not _walkable(_map):
			ways.pop_back()


static func rect(id: String, x: float, z: float, rot: float) -> Rect2:
	var a := box_of(id)
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3(x, 0, z)) * AABB(Vector3(a.position.x, 0, a.position.z), Vector3(a.size.x, 0.01, a.size.z))
	return Rect2(t.position.x, t.position.z, t.size.x, t.size.z)


func _inside(r: Rect2) -> bool:
	var e := 0.005
	for z in range(floori(r.position.y + e - g.z0), floori(r.end.y - e - g.z0) + 1):
		for x in range(floori(r.position.x + e - g.x0), floori(r.end.x - e - g.x0) + 1):
			if g.cell(cur.l, x, z) < 0 or g.rooms[g.cell(cur.l, x, z)] != cur:
				return false
	return true


## Prueba y coloca. `at`: altura sobre el piso. `flat`: alfombra. `free`: no bloquea el paso.
func _put(id: String, x: float, z: float, rot: float, at := 0.0, tint := "", check := true, over := false) -> bool:
	var a := box_of(id)
	var r := rect(id, x, z, rot)
	var lo := at + a.position.y
	var hi := at + a.end.y
	var rug := a.size.y < 0.06 and at == 0.0
	var solid := not rug and lo < 1.9 and hi > 0.12 and not over
	if check:
		if not _inside(r):
			return false
		if rug:
			for k: Rect2 in rugs:
				if k.intersects(r):
					return false
		else:
			var in_ := (r.size * 0.25).min(Vector2(0.01, 0.01))
			var mine := r.grow(gap) if gap > 0.0 else Rect2(r.position + in_, r.size - in_ * 2.0)
			for b: Array in boxes:
				if b[1] < hi - 0.01 and b[2] > lo + 0.01 and (b[0] as Rect2).intersects(mine):
					return false
			if lo < 1.9:
				for k: Rect2 in keep:
					if k.intersects(r):
						return false
	if solid and a.size.x > 0.1:
		if lo < 1.6:
			var m := _map.duplicate()
			_mark(m, r)
			var use := _access(id, x, z, rot) if check and not loose else []
			if not use.is_empty():
				ways.append(use)
			if check and not _walkable(m):
				if not use.is_empty():
					ways.pop_back()
				return false
			_map = m
		boxes.append([r, lo, hi, true])
	elif rug:
		rugs.append(r)
	else:
		boxes.append([r, lo, hi, false])
	out.append({"id": id, "x": snappedf(x, 0.001), "z": snappedf(z, 0.001), "rot": rot, "y": snappedf(y + at, 0.001), "tint": tint, "bought": false})
	return true


## Muebles que se usan de frente (o de costado, las camas): donde hay que poder pararse.
const USED := ["sofa", "loveseat", "toilet", "sink", "vanity", "shower", "bathtub", "ofuro", "fridge", "stove", "range", "wardrobe", "washer", "dryer", "piano", "arcade", "treadmill", "bike", "bench_press", "aquarium", "record_player", "ph_sofa", "ph_cocina", "jp_karaoke", "kn_"]
func _access(id: String, x: float, z: float, rot: float) -> Array:
	var bed: bool = "bed" in id or id in ["futon", "jp_cama_otaku", "ph_cama_gotica", "ph_cama_hierro", "ph_divan"]
	if id == "bench_bed" or not bed and not USED.any(func(u: String) -> bool: return id.begins_with(u)):
		return []
	var a := box_of(id)
	var b := Basis(Vector3.UP, deg_to_rad(rot))
	var pts := []
	var list := [Vector3(a.get_center().x, 0, a.end.z + 0.38), Vector3(a.position.x + 0.3, 0, a.end.z + 0.38), Vector3(a.end.x - 0.3, 0, a.end.z + 0.38)]
	if bed:
		list = [Vector3(a.position.x - 0.36, 0, a.get_center().z + 0.2), Vector3(a.end.x + 0.36, 0, a.get_center().z + 0.2)]
	for v: Vector3 in list:
		var q := b * v
		pts.append(Vector2(x + q.x, z + q.z))
	return [pts, 0.36]


## Celdas del ambiente donde entra el cuerpo: ni pegado a una pared ni del otro lado.
func _floor_map() -> PackedByteArray:
	var rc: Rect2i = cur.rect
	var nx := int(rc.size.x / Q)
	var nz := int(rc.size.y / Q)
	var map := PackedByteArray()
	map.resize(nx * nz)
	var id := g.rooms.find(cur)
	for cell: Vector2i in cur.cells:
		var side := [true, true, true, true]      # N E S O: libre de pared
		for o in 4:
			var nb: Vector2i = cell + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
			side[o] = g.cell(cur.l, nb.x, nb.y) == id or g.edge(cur.l, 0 if o % 2 == 0 else 1, cell.x + int(o == 1), cell.y + int(o == 2)) == "none"
		for j in 4:
			for i in 4:
				if (j > 0 or side[0]) and (i < 3 or side[1]) and (j < 3 or side[2]) and (i > 0 or side[3]):
					map[((cell.y - rc.position.y) * 4 + j) * nx + (cell.x - rc.position.x) * 4 + i] = 1
	return map


func _mark(map: PackedByteArray, box: Rect2) -> void:
	var rc: Rect2i = cur.rect
	var nx := int(rc.size.x / Q)
	var nz := int(rc.size.y / Q)
	var o := Vector2(g.x0 + rc.position.x, g.z0 + rc.position.y)
	var r := box.grow(_body)
	for z in range(maxi(0, ceili((r.position.y - o.y) / Q - 0.5)), mini(nz, floori((r.end.y - o.y) / Q - 0.5) + 1)):
		for x in range(maxi(0, ceili((r.position.x - o.x) / Q - 0.5)), mini(nx, floori((r.end.x - o.x) / Q - 0.5) + 1)):
			map[z * nx + x] = 0


## Todas las puertas y todo lo que se usa siguen comunicados por un paso donde entra una persona.
func _walkable(from: PackedByteArray) -> bool:
	if ways.is_empty():
		return true
	var map := from.duplicate()
	var rc: Rect2i = cur.rect
	var nx := int(rc.size.x / Q)
	var nz := int(rc.size.y / Q)
	var o := Vector2(g.x0 + rc.position.x, g.z0 + rc.position.y)
	var goals := []
	for w: Array in ways:
		var opts := []
		var far: float = w[1]
		var k := ceili(far / Q)
		for p: Vector2 in w[0]:
			var c := (p - o) / Q
			var best := -1
			var bd := far
			for z in range(maxi(0, int(c.y) - k), mini(nz, int(c.y) + k + 1)):
				for x in range(maxi(0, int(c.x) - k), mini(nx, int(c.x) + k + 1)):
					if map[z * nx + x] == 1:
						var d := p.distance_to(o + Vector2(x + 0.5, z + 0.5) * Q)
						if d < bd:
							bd = d
							best = z * nx + x
			if best >= 0:
				opts.append(best)
		if opts.is_empty():
			return false
		goals.append(opts)
	# Se parte de cualquiera de los puntos del primero: con una puerta es uno solo
	for start: int in goals[0]:
		var m := map.duplicate()
		var stack := PackedInt32Array([start])
		m[start] = 2
		while not stack.is_empty():
			var c := stack[-1]
			stack.resize(stack.size() - 1)
			var cx := c % nx
			if cx > 0 and m[c - 1] == 1:
				m[c - 1] = 2
				stack.append(c - 1)
			if cx < nx - 1 and m[c + 1] == 1:
				m[c + 1] = 2
				stack.append(c + 1)
			if c >= nx and m[c - nx] == 1:
				m[c - nx] = 2
				stack.append(c - nx)
			if c + nx < nx * nz and m[c + nx] == 1:
				m[c + nx] = 2
				stack.append(c + nx)
		if goals.all(func(q: Array) -> bool: return q.any(func(p: int) -> bool: return m[p] == 2)):
			return true
	return false


## Contra una pared. mode: "mid" centrado en el mejor tramo, "corner" en una punta, "any" donde entre.
## opt: walls (orientaciones permitidas), avoid (a evitar), tall (tapa ventanas: no va delante), y (altura), side (cosas a los lados en metros)
func _wall(id: String, mode := "any", opt: Dictionary = {}) -> Dictionary:
	var a := box_of(id)
	var hi: float = a.end.y + float(opt.get("y", 0.0))
	var lo: float = a.position.y + float(opt.get("y", 0.0))
	var pad: float = opt.get("side", 0.0)
	var half := a.size.x * 0.5
	var cand := []
	for q: Dictionary in cur.runs:
		if opt.has("walls") and not q.o in opt.walls or q.o in opt.get("avoid", []):
			continue
		var bl := []
		for h: Array in q.holes:
			var hk: String = h[2]
			if hk in ["win", "high", "pass"]:
				if hi > HomeGrid.HOLES[hk][1] + 0.02 and lo < HomeGrid.HOLES[hk][2]:
					bl.append([h[0], h[1]])
			elif not (opt.get("glass", false) and hk == "glass"):
				bl.append([h[0], h[1]])
		var u := HomeGrid.T * 0.5
		var segs := []
		for b: Array in bl + [[float(q.len) - HomeGrid.T * 0.5, 0.0]]:
			if float(b[0]) - u > a.size.x + 0.02:
				segs.append([u, float(b[0])])
			u = b[1]
		for sg: Array in segs:
			var ln: float = sg[1] - sg[0]
			var us := []
			if mode == "mid":
				us = [(sg[0] + sg[1]) * 0.5]
				for k in range(1, int((ln - a.size.x) * 0.5 / 0.25) + 1):
					us.append(us[0] + 0.25 * k)
					us.append(us[0] - 0.25 * k)
			elif mode == "corner":
				us = [sg[0] + half + 0.03 + pad, sg[1] - half - 0.03 - pad]
				if rng.randf() < 0.5:
					us.reverse()
				for k in range(1, int((ln - a.size.x) / 0.3) + 1):
					us.append(sg[0] + half + 0.03 + pad + k * 0.3)
			else:
				us = [sg[0] + half + 0.03 + (ln - a.size.x - 0.06) * rng.randf()]
				for k in int((ln - a.size.x) / 0.3) + 1:
					us.append(sg[0] + half + 0.03 + k * 0.3)
			var score := ln + (0.8 if q.o == cur.side else 0.0) + rng.randf() * 0.8 + float(opt.get("prefer", {}).get(q.o, 0.0))
			cand.append([score, q, us, sg])
	cand.sort_custom(func(p: Array, w: Array) -> bool: return p[0] > w[0])
	for c: Array in cand:
		var q: Dictionary = c[1]
		var n := HomeGrid.normal(q.o)
		var rot := rad_to_deg(atan2(n.x, n.z))
		for u: float in c[2]:
			if u - half < c[3][0] - 0.001 or u + half > c[3][1] + 0.001:
				continue
			var p: Vector3 = q.a + q.d * (u - a.get_center().x) + n * (HomeGrid.T * 0.5 + 0.012 - a.position.z)
			if _put(id, p.x, p.z, rot, float(opt.get("y", 0.0)), String(opt.get("tint", "")), true, opt.get("over", false)):
				return {"p": p, "n": n, "d": q.d, "o": q.o, "rot": rot, "u": u, "run": q, "id": id, "w": a.size.x, "dep": a.size.z}
	return {}


## Punto relativo a algo ya colocado: `side` a lo largo de la pared, `out_` hacia el ambiente.
func _by(b: Dictionary, id: String, side: float, out_: float, turn := 0.0, at := 0.0, tint := "", over := false) -> bool:
	if b.is_empty():
		return false
	var a := box_of(id)
	var c := a.get_center()
	var rot: float = wrapf(b.rot + turn, -180.0, 180.0)
	var o: Vector3 = Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(c.x, 0, c.z)
	var p: Vector3 = b.p + b.d * side + b.n * out_ - o
	return _put(id, p.x, p.z, rot, at, tint, true, over)


## Al costado de un mueble, apoyado en la misma pared.
func _beside(b: Dictionary, id: String, sgn: float, gap := 0.05, at := 0.0) -> bool:
	if b.is_empty():
		return false
	var a := box_of(id)
	return _by(b, id, sgn * (b.w * 0.5 + a.size.x * 0.5 + gap), a.size.z * 0.5 - (b.dep * 0.5 if b.get("mid", false) else _back(b)), 0.0, at)


func _back(b: Dictionary) -> float: return -box_of(b.id).position.z


## Encima de un mueble (altura h).
func _on(b: Dictionary, id: String, side: float, h: float, out_ := 0.0, turn := 0.0) -> void:
	if b.is_empty():
		return
	var p: Vector3 = b.p + b.d * side + b.n * out_
	out.append({"id": id, "x": snappedf(p.x, 0.001), "z": snappedf(p.z, 0.001), "rot": wrapf(b.rot + turn, -180.0, 180.0), "y": snappedf(y + h, 0.001), "tint": "", "bought": false})


## Cuadro en la pared, sobre un mueble o en el mejor hueco.
func _hang(id: String, b: Dictionary = {}, dy := 0.0) -> bool:
	if not b.is_empty():
		var a := box_of(id)
		var u: float = b.u
		for h: Array in b.run.holes:
			if h[0] < u + a.size.x * 0.5 and h[1] > u - a.size.x * 0.5:
				return _hang(id)
		if u - a.size.x * 0.5 < 0.1 or u + a.size.x * 0.5 > float(b.run.len) - 0.1:
			return false
		var p: Vector3 = b.run.a + b.d * u + b.n * (HomeGrid.T * 0.5 + 0.004 - a.position.z)
		return _put(id, p.x, p.z, b.rot, dy)
	return not _wall(id, "mid", {"y": dy}).is_empty()


func _mid() -> Vector2:
	var c := Vector2.ZERO
	for q: Vector2i in cur.cells:
		c += Vector2(q) + Vector2(0.5, 0.5)
	c = c / cur.cells.size() + Vector2(g.x0, g.z0)
	if not _inside(Rect2(c, Vector2.ZERO).grow(0.1)):
		var q: Vector2i = cur.cells[cur.cells.size() / 2]
		c = Vector2(q) + Vector2(0.5 + g.x0, 0.5 + g.z0)
	return c


func _ceil(id: String, p := Vector2.INF, table := false) -> void:
	if not table and g.h + box_of(id).position.y < 1.78:      # tan larga que se la lleva puesta la cabeza: solo sobre una mesa
		id = "lamp_ceiling"
	if not p.is_finite():
		p = _mid()
	if box_of(id).position.y > -0.1:
		return
	var c := Vector2i(floori(p.x - g.x0), floori(p.y - g.z0))
	if g.cell(cur.l + 1, c.x, c.y) == HomeGrid.VOID:
		return
	# Ni pegada a otra luz ni metida en un dosel o un ropero: se corre un poco, y si no hay donde, no va
	var a := box_of(id)
	for off: Vector2 in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6), Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
		var q := p + off
		var rc := rect(id, q.x, q.y, 0.0)
		if off != Vector2.ZERO and not _inside(rc) or lamps.any(func(o: Vector2) -> bool: return o.distance_to(q) < 1.7) or boxes.any(func(b: Array) -> bool: return b[2] > g.h + a.position.y - 0.05 and (b[0] as Rect2).intersects(rc)):
			continue
		lamps.append(q)
		boxes.append([rc, g.h + a.position.y, g.h, false])
		out.append({"id": id, "x": snappedf(q.x, 0.001), "z": snappedf(q.y, 0.001), "rot": 0.0, "y": snappedf(y + g.h, 0.001), "tint": "", "bought": false})
		return


## Marca para que va a servir lo ultimo que se puso (decide que se le apoya encima).
func _tag(k: String, ok := true) -> bool:
	if ok and not out.is_empty():
		out[-1]["_k"] = k
	return ok


# ---------------------------------------------------------------- objetos sueltos

const LOOSE_MAX := 40        ## por ambiente
const LOOSE_TRIS := 42000

## Viste las superficies de lo que se puso en el ambiente: estantes, mesas, comodas, mesadas y escritorios.
func _dress(from: int) -> void:
	var used := {}
	var left := [LOOSE_MAX, LOOSE_TRIS]
	var deco: Array = HomeSets.DECO[s.deco]
	if cur.k == "kid":
		deco = HomeSets.DECO.chicos
	elif cur.k in ["bath", "laundry"]:
		deco = HomeSets.DECO.limpieza
	elif cur.k == "garage":
		deco = HomeSets.DECO.taller
	var list := out.slice(from)
	for e: Dictionary in list:
		var t := HomeSets.tops(e.id)
		if t.is_empty() or float(e.y) - y > 0.4:
			continue
		match String(e.get("_k", "")):
			"none": pass
			"night":
				_row(e, t[-1], ["lamp_table"], 1, used, left, true)
				_row(e, t[-1], HomeSets.DECO.noche, 1, used, left)
			"coffee": _row(e, t[-1], HomeSets.DECO.ratona, 1 + rng.randi() % 3, used, left)
			"table": _row(e, t[-1], HomeSets.DECO.comedor, 1, used, left)
			"counter":
				_row(e, t[-1], HomeSets.DECO.aparato, 1, used, left, true)
				_row(e, t[-1], HomeSets.DECO.mesada, 1 + rng.randi() % 2, used, left)
			"pc":      # la computadora ocupa el centro
				var m := (float(t[-1][1]) + float(t[-1][2])) * 0.5
				_row(e, [t[-1][0], t[-1][1], m - 0.47, t[-1][3], t[-1][4], t[-1][5]], ["lamp_desk"], 1, used, left)
				_row(e, [t[-1][0], m + 0.47, t[-1][2], t[-1][3], t[-1][4], t[-1][5]], HomeSets.DECO.escritorio, 1, used, left)
			"desk":
				_row(e, t[-1], ["lamp_desk"], 1, used, left, true)
				_row(e, t[-1], HomeSets.DECO.escritorio, 2, used, left)
			"side": _row(e, t[-1], HomeSets.DECO.ratona, 1, used, left)
			_:
				if t.size() > 1:      # estanteria: casi llena, con aire de a ratos
					for k in t.size():
						if float(t[k][0]) > 1.85 and rng.randf() < 0.5:
							continue
						_row(e, t[k], deco, 1 + int((float(t[k][2]) - float(t[k][1])) / rng.randf_range(0.26, 0.42)), used, left)
				elif float(t[0][0]) < 1.5:
					_row(e, t[-1], deco, clampi(int((float(t[-1][2]) - float(t[-1][1])) / 0.42), 1, 4), used, left)


## Una hilera de objetos distintos sobre una superficie, sin que se toquen ni sobresalgan.
var _full: Dictionary = {}        ## [id, x, z, altura] -> tramos ya ocupados
var _laid: Array = []           ## lo apoyado hasta ahora: [rect, desde, hasta]
func _row(e: Dictionary, t: Array, pool: Array, n: int, used: Dictionary, left: Array, side := false) -> void:
	var key := [e.x, e.z, t[0], t[1]]
	var a0: float = t[1]
	var a1: float = t[2]
	if _full.has(key):      # lo que ya esta quedo en una punta
		a0 = _full[key][0]
		a1 = _full[key][1]
	var room := a1 - a0
	var deep: float = float(t[4]) - float(t[3])
	var got: Array = []
	var w := 0.0
	for k in mini(n * 5, 24):
		if got.size() >= n or left[0] <= got.size() or left[1] <= 0:
			break
		var id: String = pool[rng.randi() % pool.size()]
		var a := box_of(id)
		var row := id.begins_with("libros_") and not id.begins_with("libros_pila") or id == "ph_enciclopedia"
		var turn := 0.0 if row or side else rng.randf_range(-18.0, 18.0)
		var c := absf(cos(deg_to_rad(turn)))
		var i := absf(sin(deg_to_rad(turn)))
		var ex := a.size.x * c + a.size.z * i
		var ez := a.size.z * c + a.size.x * i
		if a.size.y > float(t[5]) - 0.015 or ez > deep + 0.06 or w + ex + 0.03 > room or used.has(id) and (not row or got.any(func(q: Array) -> bool: return q[0] == id)):
			continue
		got.append([id, turn, ex, ez, row])
		used[id] = true
		w += ex + 0.03
		left[1] -= Models.furn_tris(id)
	if got.is_empty():
		return
	left[0] -= got.size()
	var air := (room - w) / (got.size() + 1)
	var x := a0 + (0.02 if side else air * rng.randf_range(0.4, 1.4))
	if side and rng.randf() < 0.5:      # a la otra punta
		x = a1 - w - 0.02
		_full[key] = [a0, x - 0.04]
	elif side:
		_full[key] = [x + w + 0.02, a1]
	for q: Array in got:
		var z := lerpf(float(t[3]) + float(q[3]) * 0.5, float(t[4]) - float(q[3]) * 0.5, 0.42 if q[4] or q[3] > deep else rng.randf_range(0.3, 0.7))
		_atop(e, q[0], x + float(q[2]) * 0.5, z, t[0], q[1])
		x += float(q[2]) + 0.03 + (0.0 if side else air)


## Apoya algo con su centro en el punto (x, z) del mueble `e`, salvo que choque con algo colgado.
func _atop(e: Dictionary, id: String, x: float, z: float, h: float, turn := 0.0) -> bool:
	var a := box_of(id)
	var bs := Basis(Vector3.UP, deg_to_rad(float(e.rot)))
	var c := Basis(Vector3.UP, deg_to_rad(turn)) * a.get_center()
	var p := bs * Vector3(x - c.x, 0, z - c.z)
	var px := snappedf(float(e.x) + p.x, 0.001)
	var pz := snappedf(float(e.z) + p.z, 0.001)
	var rot := snappedf(wrapf(float(e.rot) + turn, -180.0, 180.0), 0.1)
	var rc := rect(id, px, pz, rot)
	var lo := float(e.y) + h - y
	var mine := rect(e.id, e.x, e.z, e.rot)
	for b: Array in boxes:
		if b[1] < lo + a.size.y and b[2] > lo + 0.02 and (b[0] as Rect2).intersects(rc) and (b[0] as Rect2).position.distance_to(mine.position) > 0.02:
			return false
	for b: Array in _laid:
		if b[1] < lo + a.size.y - 0.01 and b[2] > lo + 0.01:
			var q := (b[0] as Rect2).intersection(rc)
			if q.size.x > 0.008 and q.size.y > 0.008:
				return false
	_laid.append([rc, lo, lo + a.size.y])
	out.append({"id": id, "x": px, "z": pz, "rot": rot, "y": snappedf(float(e.y) + h, 0.001), "tint": "", "bought": false})
	return true


func _curtains() -> void:
	if s.get("kit") in ["b"] and rng.randf() < 0.3:
		return
	for q: Dictionary in cur.runs:
		for h: Array in q.holes:
			var w: float = h[1] - h[0]
			if h[2] in ["win", "glass"] and w >= 2.0 and w <= 3.0 and q.left != null:
				var n := HomeGrid.normal(q.o)
				var u := (float(h[0]) + float(h[1])) * 0.5
				if u < 1.55 or u > float(q.len) - 1.55:
					continue
				var p: Vector3 = q.a + q.d * u + n * (HomeGrid.T * 0.5 + 0.06)
				_put("curtain_open", p.x, p.z, rad_to_deg(atan2(n.x, n.z)), 0.0, "", true, true)


func _corners(n := 1) -> void:
	for i in n:
		_wall(pick("plant"), "corner", {"glass": true})


func _arts(n := 1) -> void:
	for i in n:
		var id: String = pick("art")
		if not out.any(func(e: Dictionary) -> bool: return e.id == id):
			_hang(id)


const MINIMO := 0.16      ## parte del piso con muebles por debajo de la cual un ambiente grande se ve vacio

## Los estilos de muebles chicos dejaban peladas las habitaciones grandes: se suma de a una pieza de su propio estilo contra la pared hasta el minimo.
## Usa su propio azar: no cambia nada de lo que ya estaba ni de los ambientes que siguen.
func _completa(from: int) -> void:
	if not cur.k in ["living", "lounge", "dining"] or cur.cells.size() < 16 or cur.get("irori", false):
		return
	var area := float(cur.cells.size())
	var hay := func() -> float:
		var t := 0.0
		for e: Dictionary in out.slice(from):
			var b := box_of(e.id)
			if b.position.y < 0.5 and b.size.y > 0.06: t += b.size.x * b.size.z
		return t / area
	if hay.call() >= MINIMO:
		return
	var antes := rng.state
	var de: Array = {"dining": ["shelf", "chest", "console", "arm", "plant", "floor", "buffet"], "lounge": ["chest", "shelf", "arm", "console", "plant", "small"]}.get(cur.k, ["shelf", "chest", "console", "arm", "small", "plant", "floor", "shelf"])
	for k: String in de:
		var id := pick(k)
		var c := _wall(id, "corner" if k in ["plant", "floor", "arm"] else "any", {"glass": box_of(id).end.y < 1.0} if k in ["arm", "chest", "console", "small"] else {"tall": true})
		if c.is_empty(): continue
		if k in ["chest", "console"]: _hang(pick("art"), c)
		elif k == "arm": _tag("side", _beside(c, pick("side"), 1.0, 0.08) or _beside(c, pick("side"), -1.0, 0.08))
		if hay.call() >= MINIMO: break
	# Casi todo vidrio y sin paredes donde apoyar: sillones que miran afuera, con su mesita y su lampara
	var c0 := _mid()
	for k: String in ["arm", "small", "arm", "arm"]:
		if hay.call() >= MINIMO: break
		var c := _island(pick(k), {}, {"p": Vector3(c0.x, 0, c0.y)})
		if c.is_empty(): continue
		_tag("side", _beside(c, pick("side"), 1.0, 0.08) or _beside(c, pick("side"), -1.0, 0.08))
		_beside(c, pick("floor" if k == "small" else "plant"), -1.0, 0.1) or _beside(c, pick("plant"), 1.0, 0.1)
	rng.state = antes


# ---------------------------------------------------------------- ambientes

func _living() -> void:
	var area: int = cur.cells.size()
	var tv := _wall(pick("tv"), "mid", {"tall": true})
	if tv.is_empty():
		tv = _wall("tv_small", "mid")
	if tv.is_empty():
		tv = _wall("tv_wall", "mid")
	var sofa := {}
	var id: String = pick("sofa" if area >= 16 else "small")
	if not tv.is_empty():
		for d: float in [3.3, 3.0, 2.7, 2.4, 3.7]:
			for sh: float in [0.0, 0.4, -0.4]:
				for sid: String in [id, pick("small")]:
					if sofa.is_empty() and _by(tv, sid, sh, d, 180.0):
						var e: Dictionary = out[-1]
						sofa = {"p": Vector3(e.x, 0, e.z), "n": -(tv.n as Vector3), "d": -(tv.d as Vector3), "rot": e.rot, "id": sid, "w": box_of(sid).size.x, "dep": 0.95, "mid": true}
	if sofa.is_empty():
		sofa = _wall(id, "mid", {"glass": true})
	if sofa.is_empty():
		sofa = _wall(pick("small"), "mid", {"glass": true})
	if sofa.is_empty():
		sofa = _island(id, tv)
	if sofa.is_empty():
		sofa = _island(pick("small"), tv)
	if not sofa.is_empty():
		_around(sofa, area)
		if sofa.has("run"):
			_hang(pick("art"), sofa)
	_corners(2 if area > 18 else 1)
	if area > 14:
		_wall(pick("shelf"), "corner", {"tall": true})
	if area > 20:
		var c := _wall(pick("chest" if rng.randf() < 0.5 else "console"), "any", {"glass": true})
		_hang(pick("art"), c)
	if area > 30:
		_wall(pick("shelf"), "any", {"tall": true})
	var ex: Array = s.extra
	var k := rng.randi() % ex.size()
	for i in (5 if area > 40 else 3 if area > 28 else 2 if area > 18 else 1):
		var e: String = ex[(k + i) % ex.size()]
		if box_of(e).size.y < 0.62 and box_of(e).size.x < 0.6 and e != "pouf":
			continue
		if box_of(e).position.y > 0.5:
			_hang(e)
		else:
			_wall(e, "any", {"glass": box_of(e).end.y < 1.0})
	if area > 38:      # segundo juego de sillones en los ambientes muy grandes
		var two := _island(pick("small"), {}, sofa)
		if not two.is_empty():
			_around(two, 30)
			_beside(two, pick("plant"), 1.0, 0.1)
	if area > 30:      # living grande: rincon de lectura
		var a := _wall(pick("arm"), "corner", {"glass": true})
		_tag("side", _beside(a, pick("side"), 1.0, 0.08) or _beside(a, pick("side"), -1.0, 0.08))
		_beside(a, pick("floor"), -1.0, 0.1) or _beside(a, pick("floor"), 1.0, 0.1)
	_arts(1 + area / 14)
	_curtains()
	_ceil(pick("hang"))
	if rng.randf() < 0.5:
		_wall("smart_hub", "any", {"y": 1.3})


## Arma el juego de living alrededor de un sillon: alfombra, mesa ratona al alcance de la mano, sillones enfrentados a la mesa,
## mesita y lampara a los costados.
func _around(sofa: Dictionary, area: int) -> void:
	var sb := box_of(sofa.id)
	var deep := sb.size.z > 1.3                       # esquinero: la mesa va dentro de la L
	var front := (1.0 if deep else sb.end.z)
	var side: float = -0.35 if deep else 0.0
	var cid: String = pick("coffee")
	var cb := box_of(cid)
	for e: Array in [[pick("rug"), 0.75], [pick("rug"), 0.5], ["rug_geo", 0.6], ["rug", 0.55], ["rug", 0.8]]:
		if _by(sofa, e[0], side, front + float(e[1])):
			break
	var cz := front + 0.40 + cb.size.z * 0.5
	if not _tag("coffee", _by(sofa, cid, side, cz)):
		for o: String in s.coffee + ["ph_mesa_te"]:
			if _tag("coffee", _by(sofa, o, side, front + 0.36 + box_of(o).size.z * 0.5)):
				cb = box_of(o)
				break
	gap = 0.07
	var arm: String = pick("arm")
	var ab := box_of(arm)
	var n := 0
	var most := 2 if area > 22 else 1
	for sg: float in ([1.0, -1.0] if rng.randf() < 0.5 else [-1.0, 1.0]):
		var ok := false
		for t: float in [68.0, 80.0, 52.0]:
			for o: float in [cz, cz + 0.35, cz + 0.7]:
				var x := maxf(cb.size.x * 0.5 + 0.42 + ab.size.z * 0.5, float(sofa.w) * 0.5 - 0.1)
				if not ok and n < most:
					ok = _by(sofa, arm, side + sg * x, o, -sg * t)
		n += int(ok)
	if n == 0 and not sofa.has("mid"):      # sin lugar a los costados: uno enfrente
		_by(sofa, arm, side, cz + cb.size.z * 0.5 + 0.45 + ab.size.z * 0.5, 180.0)
	var back := sb.position.z
	for sg: float in [1.0, -1.0]:
		var sid: String = pick("side")
		_tag("side", _by(sofa, sid, sg * (float(sofa.w) * 0.5 + box_of(sid).size.x * 0.5 + 0.06), back + 0.12 + box_of(sid).size.z * 0.5))
		if area < 18:
			break
	var fl: String = pick("floor")
	gap = 0.03
	if not _by(sofa, fl, -(float(sofa.w) * 0.5 + box_of(fl).size.x * 0.5 + 0.08), back + box_of(fl).size.z * 0.5) and not _by(sofa, fl, float(sofa.w) * 0.5 + box_of(fl).size.x * 0.5 + 0.08, back + box_of(fl).size.z * 0.5):
		_wall(fl, "corner", {"glass": true})
	gap = 0.0


## Sillon en medio del ambiente (sin pared libre): mira a la tele si hay, y si no al ventanal mas grande.
func _island(id: String, tv: Dictionary, far: Dictionary = {}) -> Dictionary:
	var c := _mid()
	var look: Array = []
	if not tv.is_empty():
		look.append(-(tv.n as Vector3))
	var runs: Array = cur.runs.duplicate()
	runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _glass(a) > _glass(b))
	for q: Dictionary in runs:
		if not -HomeGrid.normal(q.o) in look:
			look.append(-HomeGrid.normal(q.o))
	var pts := []
	for q: Vector2i in cur.cells:
		for k: Vector2 in [Vector2(0.5, 0.5), Vector2(0.0, 0.5), Vector2(0.5, 0.0)]:
			var v := Vector2(q) + k + Vector2(g.x0, g.z0)
			var d := v.distance_to(c) if far.is_empty() else absf(v.distance_to(Vector2(far.p.x, far.p.z)) - 4.6)
			pts.append([d, v])
	pts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n: Vector3 in look.slice(0, 2):
		var rot := rad_to_deg(atan2(n.x, n.z))
		for e: Array in pts:
			var v: Vector2 = e[1]
			# adelante tienen que entrar la mesa y las piernas
			var f := Rect2(v + Vector2(n.x, n.z) * 1.2, Vector2.ZERO).grow(0.7)
			if _inside(f) and not boxes.any(func(b: Array) -> bool: return b[3] and b[1] < 1.2 and (b[0] as Rect2).intersects(f)) and _put(id, v.x, v.y, rot):
				return {"p": Vector3(v.x, 0, v.y), "n": n, "d": Vector3(n.z, 0, -n.x), "rot": rot, "id": id, "w": box_of(id).size.x, "dep": 0.95, "mid": true}
	return {}


func _glass(q: Dictionary) -> float:
	var t := 0.0
	for h: Array in q.holes:
		if h[2] in ["glass", "patio", "win"]:
			t += float(h[1]) - float(h[0])
	return t


func _studio() -> void:
	var small: bool = cur.cells.size() < 22
	var bid: String = "bed_single" if small else pick("bed")
	if box_of(bid).size.x > 2.3:
		bid = "bed_double"
	var bed := _wall(bid, "corner", {"tall": true, "side": 0.5})
	var nt: String = pick("night")
	_tag("night", _beside(bed, nt, 1.0) or _beside(bed, nt, -1.0))
	if not bed.is_empty():
		_hang(pick("art"), bed)
	if small:      # todo en un ambiente: kitchenette
		var k := _wall("sink_" + s.kit, "corner")
		_beside(k, "stove", 1.0, 0.0) or _beside(k, "stove", -1.0, 0.0)
		if _wall("fridge_small", "corner").is_empty():
			_wall("fridge_small")
	var tv := _wall("tv_small", "mid", {})
	var sofa := {}
	if not tv.is_empty() and not small:
		for d: float in [2.5, 2.2, 2.8, 3.1]:
			if sofa.is_empty() and _by(tv, pick("small"), 0.0, d, 180.0):
				var e: Dictionary = out[-1]
				sofa = {"p": Vector3(e.x, 0, e.z), "n": -(tv.n as Vector3), "d": -(tv.d as Vector3), "rot": e.rot, "id": e.id, "w": box_of(e.id).size.x, "dep": 0.95, "mid": true}
	if sofa.is_empty() and not small:
		sofa = _wall(pick("small"), "mid", {"glass": true})
	_by(sofa, pick("rug"), 0.0, 1.05)
	for o: String in [pick("coffee"), "ph_mesa_te"]:
		if _tag("coffee", _by(sofa, o, 0.0, 0.85 + box_of(o).size.z * 0.5)):
			break
	_wall(pick("ward") if not small else "wardrobe", "corner", {"tall": true})
	var t := _wall("table_small", "corner", {"glass": true})
	_by(t, pick("chair"), 0.0, 0.62, 180.0)
	if small:
		_beside(t, pick("chair"), 1.0, 0.02)
	_corners(1)
	_wall(pick("floor"), "corner", {"glass": true})
	_wall(pick("shelf"), "any", {"tall": true})
	_wall("shelf_wall", "any")
	_desk(_wall(pick("desk"), "any"))
	_arts(2)
	_curtains()
	_ceil(pick("hang"))


## Silla, computadora y lampara de un escritorio.
func _desk(d: Dictionary) -> void:
	if d.is_empty():
		return
	if d.id != "setup_gamer":
		var t := HomeSets.tops(d.id)
		var pc: bool = not t.is_empty() and float(t[-1][2]) - float(t[-1][1]) > 1.0
		_tag("pc" if pc else "desk")
		if pc:
			_tag("none", _atop(out[-1], "computer", (float(t[-1][1]) + float(t[-1][2])) * 0.5, (float(t[-1][3]) + float(t[-1][4])) * 0.5 - 0.02, t[-1][0]))
	var ch := "chair_gamer" if d.id == "setup_gamer" else "chair_task"
	_by(d, ch, 0.0, box_of(d.id).end.z + 0.16 + box_of(ch).size.z * 0.5 - 0.12, 180.0)


func _bed() -> void:
	var area: int = cur.cells.size()
	var bid: String = pick("bed")
	if cur.get("floor", "") == "tatami":
		bid = "bed_platform" if area > 14 and not "futon" in s.bed else "futon"
	if area < 12 and box_of(bid).size.x > 2.3 or minf(cur.rect.size.x, cur.rect.size.y) < 3.5 and box_of(bid).size.x > 2.0:
		bid = "bed_double"
	var bed := _wall(bid, "mid", {"tall": true, "side": 0.5})
	if bed.is_empty():
		bed = _wall("bed_double", "mid", {"tall": true})
	if bed.is_empty():
		bed = _wall("bed_single", "corner")
	if not bed.is_empty():
		var nt: String = pick("night")
		_tag("night", _beside(bed, nt, 1.0))
		_tag("night", _beside(bed, nt, -1.0))
		if bid != "futon":
			_by(bed, pick("rug"), 0.0, float(bed.dep) * 0.42)
		if area > 13 and bid != "futon":
			_by(bed, "bench_bed", 0.0, float(bed.dep) * 0.5 + 0.3)
		_hang(pick("art"), bed, 0.12)
	_wall(pick("ward"), "corner", {"tall": true})
	if area >= 14:
		if rng.randf() < 0.55:
			_wall("vanity", "any")
		else:
			var d := _wall(pick("chest"), "any")
			_hang("ph_espejo" if rng.randf() < 0.5 else pick("art"), d, 0.1)
	if area >= 17:
		var a := _wall(pick("arm"), "corner", {"glass": true})
		_beside(a, pick("floor"), 1.0, 0.1) or _beside(a, pick("floor"), -1.0, 0.1)
		_tag("side", _beside(a, pick("side"), 1.0, 0.1) or _beside(a, pick("side"), -1.0, 0.1))
	if area >= 20:
		_wall(pick("shelf"), "any", {"tall": true})
	_wall("mirror_full", "any")
	_corners(1)
	_arts(1)
	_curtains()
	_ceil(pick("hang"))


func _kid() -> void:
	var v := rng.randi() % 3
	var bed := _wall(["bed_kid", "bed_bunk", "bed_kid"][v], "corner", {"tall": true})
	_tag("night", _beside(bed, "nightstand", 1.0) or _beside(bed, "nightstand", -1.0))
	var m := _mid()
	_put("rug_kids", m.x, m.y, 0.0)
	_put("kid_table", m.x, m.y, 90.0 * (rng.randi() % 2))
	_wall("toy_chest", "any")
	_wall("wardrobe", "corner", {"tall": true})
	_wall("play_tent", "corner", {"glass": true})
	_desk(_wall("desk", "any", {}))
	_wall("ph_exhibidor", "corner", {"tall": true})
	_wall("teddy", "corner", {"glass": true})
	_hang("art_cat")
	_hang("art_stars")
	_hang("string_lights")
	_curtains()
	_ceil("lamp_paper")


## Cocina: hilera sobre la pared mas larga, alacenas donde no hay ventana, isla o mesa si entra.
func _kitchen() -> void:
	var k: String = s.kit
	var area: int = cur.cells.size()
	var best := {}
	var span := []
	for q: Dictionary in cur.runs:
		var u := HomeGrid.T * 0.5
		for h: Array in q.holes.filter(func(h: Array) -> bool: return not h[2] in ["win", "high", "pass"]) + [[float(q.len) - HomeGrid.T * 0.5, 0.0]]:
			var free: float = float(h[0]) - u
			if h[2] in HomeGrid.WALKS if h.size() > 2 else false:
				free -= 0.05
			var sc := free + (0.5 if q.holes.any(func(w: Array) -> bool: return w[2] == "win") else 0.0)
			if free > 1.7 and (best.is_empty() or sc > best.sc):
				best = {"sc": sc, "q": q, "a": u, "b": float(h[0])}
			u = h[1]
	if not best.is_empty():
		var q: Dictionary = best.q
		var n := HomeGrid.normal(q.o)
		var rot := rad_to_deg(atan2(n.x, n.z))
		var ln: float = best.b - best.a
		var fr: String = s.fridge
		var seq := [fr]
		var left := ln - box_of(fr).size.x - 0.03
		# Lo indispensable y despues lo que entre
		for it: Array in [["sink_" + k, 0.9], ["stove" if ln < 4.2 else "range_pro", 0.6 if ln < 4.2 else 0.92], ["counter_" + k, 0.9], ["tall_" + k, 0.62], ["drawers_" + k, 0.9], ["counter_" + k, 0.9]]:
			if left >= it[1]:
				seq.append(it[0])
				left -= it[1]
		var order := []
		for want: String in ["tall_" + k, fr, "drawers_" + k, "sink_" + k, "counter_" + k, "stove", "range_pro"]:
			for e: String in seq:
				if e == want and (want != "counter_" + k or not order.has(want)):
					order.append(e)
		if seq.count("counter_" + k) > 1:
			order.append("counter_" + k)
		if rng.randf() < 0.5:
			order.reverse()
		var u: float = best.a + 0.02 + left * 0.5
		for id: String in order:
			var a := box_of(id)
			var w: float = {"stove": 0.6, "range_pro": 0.92}.get(id, a.size.x)
			w = 0.9 if id.begins_with("counter") or id.begins_with("sink") or id.begins_with("drawers") else w
			var c := u + w * 0.5
			var p: Vector3 = q.a + q.d * (c - a.get_center().x) + n * (HomeGrid.T * 0.5 + 0.012 - a.position.z)
			if _put(id, p.x, p.z, rot, 0.0, "", true) and id.begins_with("counter"):
				_tag("counter")
			var clear: bool = not q.holes.any(func(h: Array) -> bool: return h[0] < c + w * 0.5 and h[1] > c - w * 0.5)
			if clear and w > 0.55:
				var up := ""
				if id == "stove": up = "hood"
				elif id == "range_pro": up = "hood_box"
				elif w == 0.9: up = "upper_" + k
				if up != "" and g.h > 2.55:
					var b := box_of(up)
					var pp: Vector3 = q.a + q.d * (c - b.get_center().x) + n * (HomeGrid.T * 0.5 + 0.012 - b.position.z)
					_put(up, pp.x, pp.z, rot, 0.0, "", true, true)
			u += w
			span.append(c)
	var alone: bool = not g.rooms.any(func(r: Dictionary) -> bool: return r.k == "dining" and r.l == cur.l)
	var m := _mid()
	if not best.is_empty() and area >= 20:
		# Isla paralela a la hilera
		var q: Dictionary = best.q
		var n := HomeGrid.normal(q.o)
		var b := {"p": q.a + q.d * clampf((best.a + best.b) * 0.5, 1.2, float(q.len) - 1.2) + n * 0.4, "d": q.d, "n": n, "rot": rad_to_deg(atan2(n.x, n.z))}
		for d: float in [1.75, 1.6, 1.9]:
			if _by(b, "island_" + k, 0.0, d, 180.0):
				for sd: float in [-0.55, 0.05, 0.62]:
					_by(b, s.stool, sd, d + 0.78, 180.0)
				_ceil("pendant_trio", Vector2(b.p.x + n.x * d, b.p.z + n.z * d), true)
				break
	if alone:
		_table(area >= 26)
	_wall("wine_rack" if rng.randf() < 0.5 else "bar_cart", "any")
	_wall("trash_bin", "corner")
	_wall("clock_wall", "any")
	_wall("plant_hanging", "corner", {"y": g.h - 0.02, "over": true}) if g.h > 3.0 and rng.randf() < 0.4 else _hang("art_leaf")
	_ceil("lamp_ceiling" if g.h < 2.8 else "pendant_trio", m)


func _table(big: bool) -> bool:
	var ids := [pick("table"), "table_round", "ph_mesa_redonda_g", "table_small"] if big else ["ph_mesa_redonda_g" if "ph_mesa_redonda_g" in s.table else "table_round", "table_small"]
	var m := _mid()
	for id: String in ids:
		var a := box_of(id)
		for rot: float in ([0.0, 90.0] if cur.rect.size.x >= cur.rect.size.y else [90.0, 0.0]):
			for off: Vector2 in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6), Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
				var p := m + off
				if not _inside(rect(id, p.x, p.y, rot).grow(0.55)) or not _put(id, p.x, p.y, rot):
					continue
				_tag("table")
				var bs := Basis(Vector3.UP, deg_to_rad(rot))
				var ch: String = pick("chair")
				var fr := box_of(ch).end.z - 0.045      # cuanto se corre la silla para que el asiento apenas entre
				var caja: Array = []      # la silla entra un poco debajo de la mesa: contra ella no se prueba, contra todo lo demas si
				for b: Array in boxes:
					if (b[0] as Rect2).is_equal_approx(rect(id, p.x, p.y, rot)): caja = b
				boxes.erase(caja)
				var van := out.size()
				var seat := func(x: float, z: float, t: float) -> void:
					var q := bs * Vector3(x, 0, z)
					_put(ch, p.x + q.x, p.y + q.z, wrapf(rot + t, -180.0, 180.0))
				if id in ["table_round", "table_small", "ph_mesa_redonda_g"]:
					var q := a.size.x * 0.5 + fr
					seat.call(0.0, -q, 0.0); seat.call(0.0, q, 180.0); seat.call(-q, 0.0, 90.0); seat.call(q, 0.0, -90.0)
				else:
					var n := 3 if a.size.x > 2.1 else 2 if a.size.x > 1.3 else 1
					for i in n:
						var x := (i - (n - 1) * 0.5) * a.size.x * 0.3
						seat.call(x, -(a.size.z * 0.5 + fr), 0.0)
						seat.call(x, a.size.z * 0.5 + fr, 180.0)
					if a.size.x > 2.1 or out.size() - van < 2:
						seat.call(-(a.size.x * 0.5 + fr), 0.0, 90.0); seat.call(a.size.x * 0.5 + fr, 0.0, -90.0)
				if not caja.is_empty(): boxes.append(caja)
				_ceil(s.dine, p, true)
				return true
	return false


func _dining() -> void:
	var m := _mid()
	if cur.get("irori", false):      # fogon hundido con almohadones alrededor, como en las casas de campo
		for k in 10:
			var c: Vector2i = cur.cells[rng.randi() % cur.cells.size()]
			var p := m if k == 0 else Vector2(g.x0 + c.x + 0.5, g.z0 + c.y + 0.5)
			if _put("jp_irori", p.x, p.y, 0.0):
				for e: Array in [[0.0, 1.0, 180.0], [0.0, -1.0, 0.0], [1.0, 0.0, -90.0], [-1.0, 0.0, 90.0]]:
					_put("jp_zabuton", p.x + e[0], p.y + e[1], e[2])
				break
		_table(false)
		_wall("jp_tansu", "mid", {"glass": true})
		_wall(pick("buffet"), "any", {"tall": true})
		_wall("ph_mueble_chino", "any", {"tall": true})
		_wall("jp_barriles_sake", "corner", {"glass": true})
		_wall("jp_lampara_shoji", "corner", {"glass": true})
		_corners(2)
		_arts(3)
		_hang("jp_noren%d" % (rng.randi() % 8))
		_curtains()
		return
	if cur.cells.size() >= 16:
		_put(pick("rug"), m.x, m.y, 0.0 if cur.rect.size.x >= cur.rect.size.y else 90.0)
	_table(true)
	var c := _wall(pick("buffet"), "mid", {"tall": true})
	if c.is_empty():
		c = _wall(pick("console"), "mid")
	if not c.is_empty() and box_of(c.id).size.y < 1.25:
		_hang(pick("art"), c, 0.1)
	if cur.cells.size() >= 16:
		_wall(pick("shelf"), "any", {"tall": true})
	_wall("wine_rack", "any")
	_wall("bar_cart", "any")
	_corners(2 if cur.cells.size() > 14 else 1)
	_arts(2)
	_curtains()


func _bath() -> void:
	var from := out.size()
	var was := [boxes.duplicate(), ways.duplicate(), _map]
	var best := []
	for k in 12:
		var ok := _bath_try()
		if best.is_empty() or ok > int(best[0]):
			best = [ok, out.slice(from), boxes.duplicate(), ways.duplicate(), _map]
		if ok >= 3:
			break
		out.resize(from)
		boxes = was[0].duplicate()
		ways = was[1].duplicate()
		_map = was[2]
	out.resize(from)
	out.append_array(best[1])
	boxes = best[2]
	ways = best[3]
	_map = best[4]
	var area: int = cur.cells.size()
	var has := func(l: Array) -> bool: return out.slice(from).any(func(e: Dictionary) -> bool: return l.any(func(q: String) -> bool: return q in String(e.id)))
	if not has.call(["toilet"]):
		_need(["toilet"])
	if not has.call(["shower", "bathtub", "ofuro"]):
		_need(["shower"])
	if not has.call(["sink", "vanity"]):
		_need(["sink_bath"])
	_wall("towel_rack", "any")
	if area >= 6:
		_wall("laundry_basket", "corner")
		_wall("bath_cabinet", "corner")
		_wall("plant_snake", "corner")
	var m := _mid()
	_put("bath_mat", m.x, m.y, 0.0)
	_ceil("lamp_ceiling")


## Una distribucion posible. Devuelve cuantas de las tres cosas basicas entraron.
func _bath_try() -> int:
	var area: int = cur.cells.size()
	var wash := 0
	if area >= 9 or cur.get("onsen", false):
		wash = int(not _wall("ofuro" if cur.get("onsen", false) else s.tub, "mid", {"glass": true}).is_empty() or not _wall("bathtub", "corner").is_empty())
	if area >= 5 or wash == 0:
		if not _wall("shower_glass" if area >= 8 else "shower", "corner").is_empty() or not _wall("shower", "corner").is_empty():
			wash = 1
	var van: String = s.vanity if area >= 9 or box_of(s.vanity).size.x < 1.2 else "vanity_oak"
	var sink := 0
	var wc := 0
	for k: int in ([0, 1] if rng.randf() < 0.5 else [1, 0]):
		if k == 0:
			for e: Array in [[van, "mid"], ["sink_bath", "any"], ["sink_bath", "corner"]]:
				if sink == 0:
					sink = int(not _wall(e[0], e[1]).is_empty())
		else:
			for e: Array in [["toilet_wall" if s.kit in ["b", "n"] else "toilet", "any"], ["toilet", "any"], ["toilet", "corner"]]:
				if wc == 0:
					wc = int(not _wall(e[0], e[1]).is_empty())
	return wash + sink + wc


## Lo imprescindible: prueba en orden y, si no queda comodo en ningun lado, lo pone igual donde entre sin tapar el paso.
func _need(ids: Array) -> Dictionary:
	for tight: bool in [false, true]:
		loose = tight
		for id: String in ids:
			for mode: String in ["any", "corner"]:
				var b := _wall(id, mode)
				if not b.is_empty():
					loose = false
					return b
	loose = false
	return {}


func _hall() -> void:
	var area: int = cur.cells.size()
	var wide := mini(cur.rect.size.x, cur.rect.size.y)
	if wide >= 2:
		var jp: bool = String(s.deco) in ["washitsu", "showa", "japandi"]
		if jp:      # recibidor: zapatero y paraguero
			var gk := _wall("jp_getabako", "any")
			_beside(gk, "jp_paraguero", 1.0) or _beside(gk, "jp_paraguero", -1.0)
		var c := _wall(pick("console"), "mid")
		_hang("ph_espejo" if rng.randf() < 0.5 else pick("art"), c, 0.05)
		if c.is_empty() or area > 10:
			_wall("coat_rack", "corner")
		if not jp:
			_wall("shoe_rack", "any")
		_corners(1 if area < 16 else 2)
		if area >= 20:
			var m := _mid()
			_put(pick("rug"), m.x, m.y, 0.0 if cur.rect.size.x >= cur.rect.size.y else 90.0)
			_wall("statue", "corner")
			_wall(pick("arm"), "any", {"glass": true})
			_wall(pick("shelf"), "any", {"tall": true})
	else:
		_wall("plant_snake", "corner")
	_arts(mini(3, 1 + area / 5))
	var n := 1 + area / 8
	for i in n:
		if n == 1:
			_ceil("lamp_ceiling")
		else:
			var c: Vector2i = cur.cells[int((i + 0.5) * area / n)]
			_ceil("lamp_ceiling" if area < 20 else pick("hang"), Vector2(c) + Vector2(0.5 + g.x0, 0.5 + g.z0))


func _study() -> void:
	var gamer: bool = "setup_gamer" in s.desk or rng.randf() < 0.3
	var d := _wall("setup_gamer" if gamer else pick("desk"), "mid", {})
	if d.is_empty():
		d = _wall("desk", "any")
	_desk(d)
	_by(d, "rug_round", 0.0, 0.85)
	if cur.cells.size() > 11:
		_wall(pick("shelf"), "corner", {"tall": true})
	_wall(pick("shelf"), "corner", {"tall": true})
	_wall(pick("arm"), "corner", {"glass": true})
	_wall("telescope" if rng.randf() < 0.4 else "guitar", "corner", {"glass": true})
	_corners(1)
	_hang("neon_akai" if gamer else pick("art"))
	_arts(1)
	_curtains()
	_ceil(pick("hang"))


func _laundry() -> void:
	var w := _wall("dryer_stack" if cur.cells.size() < 8 else "washer", "corner")
	_beside(w, "counter_" + s.kit, 1.0, 0.02) or _beside(w, "counter_" + s.kit, -1.0, 0.02)
	_wall("laundry_basket", "corner")
	_wall("shelf_wall", "any")
	if cur.cells.size() >= 8:
		_wall("bath_cabinet", "corner")
		_wall("sink_" + s.kit, "any")
		_wall("shoe_rack", "any")
	_ceil("lamp_ceiling")


func _garage() -> void:
	_wall("tool_cabinet", "corner")
	_wall("shelf_wall", "any")
	_wall("tyre_rack", "corner")
	_wall("ph_rack", "any", {"tall": true})
	_wall("ph_caja_herr", "corner")
	_wall("ph_neumatico", "corner")
	_wall("ev_charger", "any")
	_wall("crate", "corner")
	_hang("art_akai")
	_hang("neon_sign")


func _closet() -> void:
	_wall("wardrobe_open", "mid", {"tall": true})
	_wall("wardrobe_large", "mid", {"tall": true})
	_wall("mirror_full", "any")
	_wall("shoe_rack", "any")
	var m := _mid()
	if cur.cells.size() >= 7:
		_put("pouf", m.x, m.y, 0.0)
	_ceil(pick("hang") if cur.cells.size() > 5 else "lamp_ceiling")


func _lounge() -> void:
	var f := _wall("projector" if cur.cells.size() >= 18 else "fireplace", "mid", {"tall": true})
	if f.is_empty():
		f = _wall("fireplace", "mid", {"tall": true})
	for d: float in [3.2, 2.8, 2.5]:
		if _by(f, pick("sofa"), 0.0, d, 180.0):
			break
	_by(f, pick("rug"), 0.0, 1.9)
	_tag("coffee", _by(f, pick("coffee"), 0.0, 1.8))
	_wall("bar_cart", "any")
	_wall(pick("shelf"), "corner", {"tall": true})
	var a := _wall(pick("arm"), "corner", {"glass": true})
	_tag("side", _beside(a, pick("side"), 1.0, 0.08) or _beside(a, pick("side"), -1.0, 0.08))
	_wall(pick("chest"), "any", {"glass": true})
	_wall(pick("extra"), "any", {"glass": true})
	_corners(2)
	_arts(2)
	_curtains()
	_ceil(pick("hang"))


func _game() -> void:
	var m := _mid()
	var rot := 0.0 if cur.rect.size.x >= cur.rect.size.y else 90.0
	if minf(cur.rect.size.x, cur.rect.size.y) >= 4:
		_put("pool_table", m.x, m.y, rot)
		_ceil("pendant_trio", m)
	else:
		_put("foosball", m.x, m.y, rot)
	_wall("arcade", "corner", {"tall": true})
	_wall("arcade", "any", {"tall": true})
	_hang("neon_akai")
	_wall("dartboard", "any")
	_wall("foosball", "corner")
	_wall(pick("small"), "any", {"glass": true})
	_wall("record_player", "any")
	_wall("fridge_small", "corner")
	_hang("art_akai")
	_corners(1)
	_curtains()


func _gym() -> void:
	_wall("treadmill", "any", {"glass": true})
	_wall("bike_static", "corner", {"glass": true})
	_wall("bench_press", "any")
	_wall("dumbbells", "any")
	_wall("punching_bag", "corner", {"tall": true})
	_wall("mirror", "any")
	_wall("mirror", "any")
	var m := _mid()
	_put("yoga_mat", m.x, m.y, 0.0)
	_wall("tv_wall", "any")
	_corners(1)
	_ceil("lamp_ceiling")


func _music() -> void:
	_wall("piano", "corner", {"glass": true})
	_wall("drums", "corner", {"glass": true})
	_wall("guitar", "any")
	_wall("record_player", "any")
	_wall(pick("small"), "mid", {"glass": true})
	_corners(1)
	_arts(2)
	_curtains()
	_ceil(pick("hang"))


## Sala de tatami: mesa baja o kotatsu con almohadones, tele, tokonoma, biombo y lamparas de papel.
func _tatami() -> void:
	var area: int = cur.cells.size()
	var tv := _wall("tv_small" if area < 18 else "tv_unit", "mid", {"tall": true}) if area >= 14 else {}
	var m := _mid()
	var set_ := func(low: String, p: Vector2, rot: float) -> bool:
		if not _put(low, p.x, p.y, rot):
			return false
		var b := box_of(low).size * 0.5
		var n := 0
		for e: Array in [[0.0, b.z + 0.38, 180.0], [0.0, -b.z - 0.38, 0.0], [b.x + 0.38, 0.0, -90.0], [-b.x - 0.38, 0.0, 90.0]]:
			var q := Vector2(e[0], e[1]).rotated(-deg_to_rad(rot))
			n += int(_put("jp_zaisu" if n == 0 and area >= 14 else "jp_zabuton", p.x + q.x, p.y + q.y, rot + float(e[2])))
		return true
	var done := false
	for low: String in (["jp_kotatsu", "jp_chabudai"] if rng.randf() < 0.6 and area > 10 else ["jp_chabudai"]):
		for k in 16:
			if done:
				break
			var c: Vector2i = cur.cells[rng.randi() % area]
			done = set_.call(low, m if k < 2 else Vector2(g.x0 + c.x + 0.5, g.z0 + c.y + 0.5), 90.0 * (k % 2))
	if area >= 12:
		if _wall("jp_tokonoma", "mid", {"tall": true}).is_empty():
			_wall("jp_ikebana", "corner", {"glass": true})
	_wall("screen_byobu" if rng.randf() < 0.5 else "ph_biombo", "corner", {"tall": true})
	_wall("jp_lampara_shoji", "corner", {"glass": true})
	_wall("andon", "corner", {"glass": true})
	var t := _wall("jp_tansu", "any", {"glass": true})
	if tv.is_empty():
		_hang("jp_katanas", t, 0.1)
	if area >= 18:
		_wall("jp_armadura" if rng.randf() < 0.5 else "jp_taiko", "corner", {"glass": true})
		_wall("ph_mueble_chino", "any", {"tall": true})
	if area >= 26:
		_wall("bonsai", "corner", {"glass": true})
		_wall("jp_kimono", "corner", {"tall": true})
	_wall("bamboo", "corner", {"glass": true})
	for a: String in ["jp_rollo%d" % (rng.randi() % 7), "art_fuji", "jp_abanico"]:
		_hang(a)
	_ceil("lamp_paper")


## Cuarto otaku: cama con acolchado de anime, escritorio de tres pantallas, manga, figuras, consolas y neones.
func _otaku() -> void:
	var area: int = cur.cells.size()
	var bed := _wall("jp_cama_otaku" if area >= 14 else "futon", "corner", {"tall": true, "side": 0.4})
	_tag("night", _beside(bed, pick("night"), 1.0) or _beside(bed, pick("night"), -1.0))
	_hang("jp_tapiz", bed, 0.1)
	var d := _wall("jp_escritorio_otaku", "mid", {"tall": true})
	if d.is_empty():
		d = _wall("jp_escritorio_otaku", "any")
	if not d.is_empty():
		_by(d, "jp_silla_rosa", 0.0, box_of(d.id).end.z + 0.04 + box_of("jp_silla_rosa").size.z * 0.5, 180.0)
	_wall("jp_estante_manga", "corner", {"tall": true})
	_wall("jp_vitrina_figuras", "corner", {"tall": true})
	var tv := _wall("tv_small", "mid") if area >= 18 else {}
	var m := _mid()
	if area >= 22:      # kotatsu frente a la tele, o en el medio
		var ok := false
		for q: float in [2.2, 1.9, 2.5]:
			ok = ok or not tv.is_empty() and _by(tv, "jp_kotatsu", 0.0, q)
		if not ok:
			ok = _put("jp_kotatsu", m.x, m.y, 0.0) or _put("jp_kotatsu", m.x + 0.8, m.y, 0.0) or _put("jp_kotatsu", m.x - 0.8, m.y, 0.0)
	var rg := "jp_alfombra%d" % (rng.randi() % 3)
	if not _put(rg, m.x, m.y, 0.0):
		for q: Vector2 in [Vector2(1.8, 0), Vector2(-1.8, 0), Vector2(0, 1.4), Vector2(0, -1.4)]:
			if _put(rg, m.x + q.x, m.y + q.y, 0.0):
				break
	_wall(["jp_candy0", "jp_candy1", "jp_gachas"][rng.randi() % 3], "corner", {"tall": true})
	_wall("jp_mecha_grande", "corner", {"glass": true})
	_wall("jp_estante_cubos", "any", {"tall": true})
	if area >= 20:
		_wall("jp_peluche_gigante", "corner", {"glass": true})
		_wall("jp_estante_manga", "any", {"tall": true})
	if area >= 30:
		_wall("jp_garra%d" % (rng.randi() % 2), "corner", {"tall": true})
		_wall("jp_vitrina_figuras", "any", {"tall": true})
		_wall("wardrobe", "any", {"tall": true})
	elif area >= 14:
		_wall("wardrobe", "corner", {"tall": true})
	_wall("jp_peluches", "corner", {"glass": true})
	for a: String in ["jp_neon_gato", "jp_afiches", "jp_afiche%d" % (rng.randi() % 8), "jp_neon_estrella", "jp_afiche%d" % (rng.randi() % 8)]:
		_hang(a)
	_curtains()
	_ceil(pick("hang"))


## Dojo: piso libre para entrenar, armas en la pared, tambor, armadura y el rollo con el lema.
func _dojo() -> void:
	_wall("jp_tokonoma", "mid", {"tall": true})
	_wall("jp_taiko", "corner", {"glass": true})
	_wall("jp_armadura", "corner", {"glass": true})
	_wall("jp_armadura", "corner", {"glass": true})
	_wall("jp_katanas", "any")
	_wall("katana", "any")
	_wall("punching_bag", "corner", {"tall": true})
	_wall("dumbbells", "any")
	_wall("shelf_ladder", "corner", {"tall": true})
	for i in 4:
		_wall("jp_zabuton", "any", {"glass": true})
	_wall("bonsai", "corner", {"glass": true})
	_wall("andon", "corner", {"glass": true})
	for a: String in ["jp_rollo3", "jp_rollo0", "jp_abanico", "jp_rollo2"]:
		_hang(a)
	_ceil("lamp_paper")


## Terrazas y decks: mesa, reposeras, plantas y parrilla segun el lugar.
func _outdoors() -> void:
	for l in g.levels():
		var seen := {}
		for z in g.nz:
			for x in g.nx:
				if g.cell(l, x, z) != HomeGrid.TERR or seen.has(Vector2i(x, z)):
					continue
				var cells := []
				var box := Rect2i(x, z, 1, 1)
				var st := [Vector2i(x, z)]
				seen[st[0]] = true
				while not st.is_empty():
					var c: Vector2i = st.pop_back()
					cells.append(c)
					box = box.merge(Rect2i(c, Vector2i.ONE))
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if g.cell(l, c.x + d.x, c.y + d.y) == HomeGrid.TERR and not seen.has(c + d):
							seen[c + d] = true
							st.append(c + d)
				_deck(l, cells, box)


func _deck(l: int, cells: Array, box: Rect2i) -> void:
	var set_ := {}
	for c: Vector2i in cells:
		set_[c] = true
	y = g.floor_y(l) - 0.02
	var used: Array = []
	# Puertas que dan a la terraza: no se tapan
	for c: Vector2i in cells:
		for o in 4:
			var e := g.edge(l, 0 if o % 2 == 0 else 1, c.x + int(o == 1), c.y + int(o == 2))
			if e in HomeGrid.WALKS:
				used.append(Rect2(g.x0 + c.x, g.z0 + c.y, 1, 1).grow(0.1))
	var fit := func(id: String, x: float, z: float, rot: float) -> bool:
		var r := rect(id, x, z, rot)
		for zz in range(floori(r.position.y - g.z0 + 0.01), floori(r.end.y - g.z0 - 0.01) + 1):
			for xx in range(floori(r.position.x - g.x0 + 0.01), floori(r.end.x - g.x0 - 0.01) + 1):
				if not set_.has(Vector2i(xx, zz)):
					return false
		for u: Rect2 in used:
			if u.intersects(r):
				return false
		used.append(r.grow(0.12))
		out.append({"id": id, "x": snappedf(x, 0.001), "z": snappedf(z, 0.001), "rot": rot, "y": snappedf(y, 0.001), "tint": "", "bought": false})
		return true
	var list := ["patio_set", "sofa_out", "bbq", "sunbed", "sunbed", "planter_box", "fire_pit", "hammock", "bamboo", "plant_monstera", "stone_lantern", "plant_ficus", "swing_bench", "jacuzzi" if s.kit == "b" else "planter_box"]
	if cells.size() < 14:
		list = ["armchair_rattan", "armchair_rattan", "table_side", "planter_box", "plant_monstera", "bamboo", "stone_lantern"]
	var area := cells.size()
	var filled := 0.0
	for id: String in list:
		if filled > area * 0.42:
			break
		for t in 26:
			var c: Vector2i = cells[rng.randi() % area]
			var rot: float = [0.0, 90.0, 180.0, -90.0][rng.randi() % 4]
			if fit.call(id, g.x0 + c.x + rng.randf(), g.z0 + c.y + rng.randf(), rot):
				filled += box_of(id).size.x * box_of(id).size.z
				break
	for c: Vector2i in cells:
		if rng.randf() < 0.05:
			fit.call("path_light", g.x0 + c.x + 0.12, g.z0 + c.y + 0.12, 0.0)
