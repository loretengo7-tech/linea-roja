class_name HomeDesign
extends RefCounted
## Diseño propio de una vivienda (terrenos). Usa el formato de HomeGrid: dibujar, abrir puertas, validar y presupuestar.

const NX := 20
const NZ := 16
const LEVELS := 3
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const ROOFS := {"flat": "Techo plano", "gable": "Dos aguas", "gable_z": "Dos aguas, cumbrera al fondo"}
const COST := {"living": 520, "kitchen": 900, "dining": 520, "bed": 540, "kid": 540, "bath": 1150, "hall": 400, "study": 540, "laundry": 700, "gym": 600, "game": 640, "closet": 500, "tatami": 620, "garage": 380, "lounge": 560, "music": 640, "otaku": 720, "dojo": 660}
const HOLE_COST := {"door": 260, "double": 520, "front": 900, "gap": 90, "arch": 180, "win": 340, "high": 220, "glass": 620, "patio": 1500, "shoji": 380, "garage": 2400, "pass": 160, "none": 60}
const STAIR := 5          ## largo de la escalera en celdas


static func blank(style := "nordic") -> Dictionary:
	var row := ".".repeat(NX)
	var rows := []
	for z in NZ:
		rows.append(row)
	return {"levels": [rows], "rooms": {}, "open": [], "stairs": [], "style": style, "roof": "gable", "pitch": 0.5, "x0": -NX / 2, "z0": 0, "h": 2.8}


## Copia editable de uno de los planos del juego, centrada en el terreno.
static func from_plan(t: String, style := "") -> Dictionary:
	var s := HomePlans.spec(t)
	var d := blank(style if style != "" else s.style)
	d.roof = s.get("roof", "flat")
	d.pitch = s.get("pitch", 0.5)
	d.h = s.get("h", 2.8)
	var w: int = String(s.levels[0][0]).length()
	var dx := clampi(int(s.get("x0", -w / 2)) + NX / 2, 0, NX - mini(w, NX))
	d.levels = []
	for l: Array in s.levels:
		var rows := []
		for z in NZ:
			var r: String = l[z] if z < l.size() else ""
			rows.append((".".repeat(dx) + r).rpad(NX, ".").left(NX))
		d.levels.append(rows)
	for l: Array in d.levels:
		for r: String in l:
			for ch in r:
				if ch in LETTERS and not d.rooms.has(ch):
					d.rooms[ch] = (s.rooms.get(ch, {"k": "living"}) as Dictionary).duplicate(true)
	# Un mismo codigo en dos pisos seria un solo ambiente para el editor: se separan
	var seen := {}
	for i in d.levels.size():
		var swap := {}
		for z in NZ:
			var out := ""
			for ch in d.levels[i][z]:
				if ch in LETTERS:
					if seen.get(ch, i) != i and not swap.has(ch):
						swap[ch] = _free(d)
						d.rooms[swap[ch]] = d.rooms[ch].duplicate(true)
						seen[swap[ch]] = i
					elif not seen.has(ch):
						seen[ch] = i
				out += swap.get(ch, ch)
			d.levels[i][z] = out
	for o: Array in s.open:
		d.open.append([o[0], o[1], int(o[2]) + dx, o[3], o[4], o[5]])
	for st: Array in s.get("stairs", []):
		d.stairs.append([st[0], int(st[1]) + dx, st[2], st[3], st[4], st[5]])
	return clean(d)


static func _free(d: Dictionary) -> String:
	for ch in LETTERS:
		if not d.rooms.has(ch):
			return ch
	return ""


# ---------------------------------------------------------------- dibujo

static func cell(d: Dictionary, l: int, x: int, z: int) -> String:
	return "." if l < 0 or l >= d.levels.size() or x < 0 or z < 0 or x >= NX or z >= NZ else String(d.levels[l][z])[x]


static func _mark(d: Dictionary, l: int, x: int, z: int, ch: String) -> void:
	var r: String = d.levels[l][z]
	d.levels[l][z] = r.left(x) + ch + r.substr(x + 1)


## Pinta un rectangulo. `key`: letra existente (agranda ese ambiente), "" crea uno nuevo del tipo `kind`, "." borra, "_" terraza.
static func paint(d: Dictionary, l: int, r: Rect2i, key: String, kind := "") -> String:
	r = r.intersection(Rect2i(0, 0, NX, NZ))
	if not r.has_area():
		return ""
	if key == "":
		key = _free(d)
		if key == "":
			return ""
		d.rooms[key] = {"k": kind}
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if l > 0 and key == "." and cell(d, l, x, z) == "#":
				continue
			if cell(d, l, x, z) != "#":
				_mark(d, l, x, z, key)
	tidy(d)
	return key


## Saca lo que quedo suelto: ambientes sin celdas, aberturas sin muro y escaleras sin lugar.
static func tidy(d: Dictionary) -> void:
	var used := {}
	for rows: Array in d.levels:
		for r: String in rows:
			for ch in r:
				used[ch] = true
	for k: String in d.rooms.keys():
		if not used.has(k):
			d.rooms.erase(k)
	d.stairs = d.stairs.filter(func(s: Array) -> bool:
		var rc := HomeGrid.stair_rect(s)
		for z in range(rc.position.y, rc.end.y):
			for x in range(rc.position.x, rc.end.x):
				if not cell(d, s[0], x, z) in LETTERS:
					return false
		return int(s[0]) + 1 < d.levels.size())
	# Los huecos de escalera se vuelven a marcar en el piso de arriba
	for l in d.levels.size():
		for z in NZ:
			for x in NX:
				var hole := false
				for s: Array in d.stairs:
					if int(s[0]) + 1 == l and HomeGrid.stair_rect(s).has_point(Vector2i(x, z)):
						hole = true
				if hole:
					_mark(d, l, x, z, "#")
				elif cell(d, l, x, z) == "#":
					_mark(d, l, x, z, ".")
	var o := []
	for e: Array in d.open:
		# Un tramo cortado se conserva en las celdas donde todavia hay algo que separar
		var from := -1
		for k in int(e[4]) + 1:
			var ok := false
			if k < int(e[4]):
				var x: int = int(e[2]) + (k if int(e[1]) == 0 else 0)
				var z: int = int(e[3]) + (k if int(e[1]) == 1 else 0)
				ok = can_open(d, e[0], e[1], x, z, e[5])
			if ok and from < 0:
				from = k
			elif not ok and from >= 0:
				if not (e[5] == "garage" and k - from < 3):
					o.append([e[0], e[1], int(e[2]) + (from if int(e[1]) == 0 else 0), int(e[3]) + (from if int(e[1]) == 1 else 0), k - from, e[5]])
				from = -1
	d.open = o


## Un borde admite una abertura si separa dos cosas distintas y al menos una es un ambiente.
static func can_open(d: Dictionary, l: int, ax: int, x: int, z: int, kind: String) -> bool:
	var a := cell(d, l, x, z)
	var b := cell(d, l, x - (1 if ax == 1 else 0), z - (1 if ax == 0 else 0))
	if a == b or not (a in LETTERS or b in LETTERS) or a == "#" or b == "#":
		return false
	var inner := a in LETTERS and b in LETTERS
	var sky := a == "." or b == "."
	match kind:
		"none", "gap", "arch", "shoji":
			return inner
		"front", "garage":
			return l == 0 and sky or kind == "front" and l == 0 and (a == "_" or b == "_")
		"door", "double", "patio":
			return not (sky and l > 0)
	return true


static func opening_at(d: Dictionary, l: int, ax: int, x: int, z: int) -> int:
	for i in d.open.size():
		var e: Array = d.open[i]
		if int(e[0]) == l and int(e[1]) == ax:
			var u: int = (x - int(e[2])) if ax == 0 else (z - int(e[3]))
			if (z == int(e[3]) if ax == 0 else x == int(e[2])) and u >= 0 and u < int(e[4]):
				return i
	return -1


const LENGTH := {"door": 1, "front": 1, "gap": 1, "double": 2, "arch": 2, "win": 2, "high": 1, "glass": 3, "patio": 3, "shoji": 2, "garage": 5, "pass": 2, "none": 20}

## Pone una abertura centrada en el borde tocado, del largo que entre. Si ya hay una del mismo tipo, la saca.
static func open_at(d: Dictionary, l: int, ax: int, x: int, z: int, kind: String) -> bool:
	var i := opening_at(d, l, ax, x, z)
	if i >= 0:
		var same: bool = d.open[i][5] == kind
		d.open.remove_at(i)
		if same:
			return true
	if not can_open(d, l, ax, x, z, kind):
		return false
	var ok := func(k: int) -> bool:
		var px := x + (k if ax == 0 else 0)
		var pz := z + (k if ax == 1 else 0)
		return can_open(d, l, ax, px, pz, kind) and opening_at(d, l, ax, px, pz) < 0 and _pair(d, l, ax, px, pz) == _pair(d, l, ax, x, z)
	var lo := 0
	var hi := 0
	var want: int = LENGTH[kind]
	while hi - lo + 1 < want:
		var grew := false
		if ok.call(hi + 1):
			hi += 1
			grew = true
		if hi - lo + 1 < want and ok.call(lo - 1):
			lo -= 1
			grew = true
		if not grew:
			break
	if kind == "garage" and hi - lo + 1 < 3:
		return false
	d.open.append([l, ax, x + (lo if ax == 0 else 0), z + (lo if ax == 1 else 0), hi - lo + 1, kind])
	return true


static func _pair(d: Dictionary, l: int, ax: int, x: int, z: int) -> String:
	return cell(d, l, x, z) + cell(d, l, x - (1 if ax == 1 else 0), z - (1 if ax == 0 else 0))


## Escalera de 1 celda de ancho que sube desde (x, z) hacia `dir`. Crea el piso de arriba si no existe.
static func stairs_at(d: Dictionary, l: int, x: int, z: int, dir: String) -> String:
	if l + 1 >= LEVELS:
		return "Ya no hay más pisos."
	var v: Vector2i = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}[dir]
	var a := Vector2i(x, z)
	var b := a + v * (STAIR - 1)
	var rc := Rect2i(a, Vector2i.ONE).merge(Rect2i(b, Vector2i.ONE))
	for q in STAIR:
		var c := a + v * q
		if not cell(d, l, c.x, c.y) in LETTERS or cell(d, l, c.x, c.y) != cell(d, l, a.x, a.y):
			return "La escalera necesita %d metros seguidos dentro del mismo ambiente." % STAIR
	if cell(d, l, a.x - v.x, a.y - v.y) != cell(d, l, a.x, a.y):
		return "Dejá un metro libre antes del primer escalón."
	if l + 1 >= d.levels.size():
		add_level(d)
	var top := b + v
	if not cell(d, l + 1, top.x, top.y) in LETTERS:
		return "Arriba tiene que haber un ambiente donde termina la escalera."
	d.stairs.append([l, rc.position.x, rc.position.y, dir, STAIR, 1])
	tidy(d)
	return ""


## Piso nuevo con la misma planta que el de abajo, listo para dividir.
static func add_level(d: Dictionary) -> bool:
	var n: int = d.levels.size()
	if n >= LEVELS:
		return false
	var key := _free(d)
	d.rooms[key] = {"k": "hall"}
	var rows := []
	for z in NZ:
		var s := ""
		for x in NX:
			s += key if cell(d, n - 1, x, z) in LETTERS and d.rooms[cell(d, n - 1, x, z)].k != "garage" or cell(d, n - 1, x, z) == "#" else "."
		rows.append(s)
	d.levels.append(rows)
	return true


static func drop_level(d: Dictionary) -> void:
	if d.levels.size() > 1:
		d.levels.pop_back()
		var n: int = d.levels.size()
		d.open = d.open.filter(func(e: Array) -> bool: return int(e[0]) < n)
		tidy(d)


# ---------------------------------------------------------------- aberturas automaticas

## Completa lo que falta: entrada, un paso a cada ambiente aislado, portones y ventanas donde no hay ninguna.
static func auto_open(d: Dictionary) -> void:
	for l in d.levels.size():
		var walls := _walls(d, l)
		if l == 0 and not d.open.any(func(e: Array) -> bool: return e[5] == "front"):
			var best := []
			for w: Dictionary in walls:
				if w.sky and w.o == 0:
					var v: float = {"hall": 5.0, "living": 4.0, "lounge": 3.0, "kitchen": 1.0, "dining": 1.0}.get(d.rooms[w.a].k, 0.0) + w.len * 0.1 - w.z * 0.05
					if d.rooms[w.a].k != "garage" and (best.is_empty() or v > best[0]):
						best = [v, w]
			if not best.is_empty():
				_open_on(d, best[1], "front", 1)
		for w: Dictionary in walls:
			if w.sky and w.o == 0 and l == 0 and d.rooms[w.a].k == "garage" and w.len >= 3 and not _has(d, w):
				_open_on(d, w, "garage", mini(5, w.len))
		# Pasos entre ambientes: se unen de a uno hasta que todo se comunica
		while true:
			var reach := connected(d)
			var cand := []
			for w: Dictionary in walls:
				if not w.sky and w.b in LETTERS and reach.has(w.a) != reach.has(w.b):
					var ks: Array = [d.rooms[w.a].k, d.rooms[w.b].k]
					var v := 3.0 * float("hall" in ks) + 2.0 * float("living" in ks) + (4.0 if ks[0] in ["living", "kitchen", "dining"] and ks[1] in ["living", "kitchen", "dining"] else 0.0) - 3.0 * float("bath" in ks) * float(not "hall" in ks and not "bed" in ks) - 2.5 * float("garage" in ks) - 2.0 * float("closet" in ks and not "bed" in ks)
					cand.append([v + minf(w.len, 4) * 0.1, w, ks])
			if cand.is_empty():
				break
			cand.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
			var w: Dictionary = cand[0][1]
			var ks: Array = cand[0][2]
			var social: bool = ks[0] in ["living", "kitchen", "dining", "hall", "lounge"] and ks[1] in ["living", "kitchen", "dining", "hall", "lounge"]
			_open_on(d, w, "none" if social and ks[0] in ["living", "kitchen", "dining"] and ks[1] in ["living", "kitchen", "dining"] else "arch" if social and w.len >= 2 else "door", w.len if social and not "hall" in ks else 2 if social and w.len >= 2 else 1)
			if connected(d).size() == reach.size():
				break
		for w: Dictionary in walls:
			if w.sky and not _has(d, w):
				var k: String = d.rooms[w.a].k
				if k in ["garage", "closet", "laundry"] or k == "hall" and w.len < 3:
					continue
				if k == "bath":
					_open_on(d, w, "high", 1)
				elif w.o == 2 and l == 0 and k in ["living", "dining", "lounge"] and w.len >= 4:
					_open_on(d, w, "patio", 3)
				elif w.len >= 5 and k in ["living", "dining", "lounge", "studio", "gym"]:
					_open_on(d, w, "glass", mini(4, w.len - 2))
				elif w.len >= 2:
					_open_on(d, w, "win", 2 if w.len >= 4 else 1)


static func _has(d: Dictionary, w: Dictionary) -> bool:
	for k in int(w.len):
		if opening_at(d, w.l, w.ax, w.x + (k if w.ax == 0 else 0), w.z + (k if w.ax == 1 else 0)) >= 0:
			return true
	return false


static func _open_on(d: Dictionary, w: Dictionary, kind: String, n: int) -> void:
	n = mini(n, w.len)
	# Los pasos chicos van a una punta para dejar pared util
	var off: int = 0 if n == 1 and kind == "door" else (int(w.len) - n) / 2
	for t in int(w.len) - n + 1:
		var u: int = (off + t) % (int(w.len) - n + 1)
		var free := true
		for k in n:
			var x: int = w.x + (u + k if w.ax == 0 else 0)
			var z: int = w.z + (u + k if w.ax == 1 else 0)
			if opening_at(d, w.l, w.ax, x, z) >= 0 or _stair_side(d, w.l, x, z, w.ax):
				free = false
		if free:
			d.open.append([w.l, w.ax, w.x + (u if w.ax == 0 else 0), w.z + (u if w.ax == 1 else 0), n, kind])
			return


static func _stair_side(d: Dictionary, l: int, x: int, z: int, ax: int) -> bool:
	for s: Array in d.stairs:
		var rc := HomeGrid.stair_rect(s)
		if int(s[0]) in [l, l - 1] and (rc.has_point(Vector2i(x, z)) or rc.has_point(Vector2i(x - int(ax == 1), z - int(ax == 0)))):
			return true
	return false


## Tramos rectos de muro de un piso: a = ambiente de este lado, b = lo que hay del otro, o = lado (0 frente, 1 este, 2 fondo, 3 oeste).
static func _walls(d: Dictionary, l: int) -> Array:
	var out := []
	for ax in 2:
		for i in (NZ if ax == 0 else NX) + 1:
			var cur := {}
			for j in (NX if ax == 0 else NZ) + 1:
				var x := j if ax == 0 else i
				var z := i if ax == 0 else j
				var p := _pair(d, l, ax, x, z)
				var a := p[0]
				var b := p[1]
				var ok: bool = a != b and (a in LETTERS or b in LETTERS) and a != "#" and b != "#" and j < (NX if ax == 0 else NZ)
				if not cur.is_empty() and (not ok or cur.p != p):
					out.append(cur)
					cur = {}
				if ok and cur.is_empty():
					var inv := not a in LETTERS
					cur = {"p": p, "l": l, "ax": ax, "x": x, "z": z, "len": 0, "a": b if inv else a, "b": a if inv else b, "sky": not (a in LETTERS and b in LETTERS), "o": (2 if inv else 0) if ax == 0 else (1 if inv else 3)}
				if ok:
					cur.len += 1
			if not cur.is_empty():
				out.append(cur)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.len > q.len)
	return out


## Ambientes a los que se llega caminando desde la entrada.
static func connected(d: Dictionary) -> Dictionary:
	var link := {}
	var from := []
	for e: Array in d.open:
		if not e[5] in HomeGrid.WALKS:
			continue
		var p := _pair(d, e[0], e[1], e[2], e[3])
		if e[5] == "front":
			from.append(p[0] if p[0] in LETTERS else p[1])
		elif p[0] in LETTERS and p[1] in LETTERS:
			_link(link, p[0], p[1])
	for s: Array in d.stairs:
		var v: Vector2i = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}[String(s[3])]
		var rc := HomeGrid.stair_rect(s)
		var top := (rc.position if v.x + v.y < 0 else rc.end - Vector2i.ONE) + v
		_link(link, cell(d, s[0], rc.position.x, rc.position.y), cell(d, int(s[0]) + 1, top.x, top.y))
	var seen := {}
	while not from.is_empty():
		var c: String = from.pop_back()
		if not seen.has(c):
			seen[c] = true
			from.append_array(link.get(c, []))
	return seen


static func _link(m: Dictionary, a: String, b: String) -> void:
	for p: Array in [[a, b], [b, a]]:
		if not m.has(p[0]):
			m[p[0]] = []
		m[p[0]].append(p[1])


# ---------------------------------------------------------------- control y presupuesto

static func area(d: Dictionary) -> int:
	var n := 0
	for rows: Array in d.levels:
		for r: String in rows:
			for ch in r:
				n += int(ch in LETTERS)
	return n


static func errors(d: Dictionary) -> Array:
	var e := []
	if area(d) < 12:
		return ["Dibujá al menos 12 m² de ambientes."]
	if not d.open.any(func(o: Array) -> bool: return o[5] == "front"):
		e.append("Falta la puerta de entrada.")
	else:
		var seen := connected(d)
		for k: String in d.rooms:
			if not seen.has(k):
				e.append("No se puede llegar a: %s." % String(HomeGrid.KINDS.get(d.rooms[k].k, d.rooms[k].k)).to_lower())
	for l in range(1, d.levels.size()):
		if not d.stairs.any(func(s: Array) -> bool: return int(s[0]) == l - 1):
			e.append("Falta una escalera al piso %d." % (l + 1))
		for z in NZ:
			for x in NX:
				if cell(d, l, x, z) in LETTERS and not _held(d, l, x, z):
					e.append("Hay ambientes del piso %d sin apoyo abajo." % (l + 1))
					return e
	return e


## Se permite un voladizo de hasta 2 m.
static func _held(d: Dictionary, l: int, x: int, z: int) -> bool:
	for r in 3:
		for v: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			var c := cell(d, l - 1, x + v.x, z + v.y)
			if c in LETTERS or c == "#":
				return true
	return false


static func cost(d: Dictionary) -> int:
	var t := 0.0
	for rows: Array in d.levels:
		for r: String in rows:
			for ch in r:
				if ch in LETTERS:
					var m: Dictionary = d.rooms[ch]
					t += float(COST.get(m.k, 500)) + float(HomeStyles.PRICE.get(m.get("floor", ""), 0)) + float(HomeStyles.PRICE.get(m.get("wall", ""), 0)) * 0.8
				elif ch == "_":
					t += 130.0
	for e: Array in d.open:
		t += float(HOLE_COST.get(e[5], 200)) * (float(e[4]) if e[5] in ["win", "glass", "none"] else 1.0)
	t += 3800.0 * d.stairs.size()
	if d.has("pool"):
		t += 18000.0
	return int(snappedf(t, 100.0))


## Deja solo datos validos (lo que llega por la red o de una partida). {} si no sirve.
static func clean(s: Dictionary) -> Dictionary:
	var d := blank(s.style if s.get("style") is String and HomeStyles.S.has(s.style) else "nordic")
	if not s.get("levels") is Array or s.levels.is_empty() or s.levels.size() > LEVELS or not s.get("rooms") is Dictionary or not s.get("open") is Array:
		return {}
	d.levels = []
	for l: Variant in s.levels:
		if not l is Array or l.size() != NZ:
			return {}
		var rows := []
		for r: Variant in l:
			if not r is String or r.length() != NX:
				return {}
			for ch: String in r:
				if not (ch in LETTERS or ch in ".#_"):
					return {}
			rows.append(r)
		d.levels.append(rows)
	for k: Variant in s.rooms:
		var m: Variant = s.rooms[k]
		if not k is String or k.length() != 1 or not m is Dictionary or not HomeGrid.KINDS.has(m.get("k", "")):
			return {}
		var o := {"k": m.k}
		if HomeStyles.FLOORS.has(m.get("floor", "")):
			o["floor"] = m.floor
		if HomeStyles.WALLS.has(m.get("wall", "")):
			o["wall"] = m.wall
		if m.get("tint") is String and Color.html_is_valid(m.tint):
			o["tint"] = m.tint.left(8)
		d.rooms[k] = o
	for rows: Array in d.levels:
		for r: String in rows:
			for ch in r:
				if ch in LETTERS and not d.rooms.has(ch):
					return {}
	for e: Variant in s.open.slice(0, 160):
		if e is Array and e.size() == 6 and e.slice(0, 5).all(func(v: Variant) -> bool: return v is int or v is float) and e[5] is String and HOLE_COST.has(e[5]):
			d.open.append([clampi(int(e[0]), 0, LEVELS - 1), clampi(int(e[1]), 0, 1), clampi(int(e[2]), 0, NX), clampi(int(e[3]), 0, NZ), clampi(int(e[4]), 1, NX), e[5]])
	for e: Variant in s.get("stairs", []).slice(0, 6):
		if e is Array and e.size() == 6 and e[3] is String and e[3] in ["n", "s", "e", "w"] and [e[0], e[1], e[2], e[4], e[5]].all(func(v: Variant) -> bool: return v is int or v is float):
			d.stairs.append([clampi(int(e[0]), 0, 1), clampi(int(e[1]), 0, NX - 1), clampi(int(e[2]), 0, NZ - 1), e[3], clampi(int(e[4]), 4, 7), clampi(int(e[5]), 1, 2)])
	if ROOFS.has(s.get("roof", "")):
		d.roof = s.roof
	d.pitch = clampf(float(s.get("pitch", 0.5)), 0.25, 0.9) if s.get("pitch", 0.5) is float or s.get("pitch", 0.5) is int else 0.5
	d.h = clampf(float(s.get("h", 2.8)), 2.6, 3.2) if s.get("h", 2.8) is float or s.get("h", 2.8) is int else 2.8
	if s.get("pool") is Array and s.pool.size() == 5:
		d["pool"] = pool_for(d)
	for k: String in ["empty", "chimney"]:
		if s.get(k, false) is bool and s.get(k, false):
			d[k] = true
	tidy(d)
	return d


## Pileta al fondo, detras de lo construido.
static func pool_for(d: Dictionary) -> Array:
	var last := 0
	for z in NZ:
		for x in NX:
			if cell(d, 0, x, z) != ".":
				last = z
	return [-5.0, minf(float(last) + 2.4, 17.6), 9.0, 4.0, 0.9]
