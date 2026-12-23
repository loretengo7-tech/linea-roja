class_name HomeGrid
extends RefCounted
## Vivienda dibujada por celdas de 1 m. Es el mismo formato para las casas en venta, los departamentos y las que diseña el jugador.
##   levels: por piso, filas de texto (z = 0 es el frente). Letra = ambiente, '.' afuera, '_' terraza o deck, '#' hueco abierto al piso de abajo.
##   rooms:  letra -> {k: tipo, floor, wall, tint, acc: [lado, material, color]} (todo opcional menos k)
##   open:   [piso, eje, x, z, largo, tipo]. Eje 0: borde norte de la celda, corre en x. Eje 1: borde oeste, corre en z.
##   stairs: [piso, x, z, sentido (n s e w, hacia donde sube), largo, ancho]

const OUT := -1
const VOID := -2
const TERR := -3
const T := 0.14               ## espesor de muro
const SLAB := 0.22
## Tipos de ambiente: nombre, piso, pared y color por defecto
const KINDS := {"living": "Living", "kitchen": "Cocina", "dining": "Comedor", "bed": "Dormitorio", "kid": "Cuarto infantil", "bath": "Baño", "hall": "Pasillo", "study": "Estudio", "laundry": "Lavadero",
	"gym": "Gimnasio", "game": "Sala de juegos", "closet": "Vestidor", "tatami": "Sala tatami", "garage": "Garaje", "lounge": "Salón", "music": "Sala de música", "otaku": "Cuarto otaku", "dojo": "Dōjō"}
## Aberturas: margen lateral, base y altura (0 = hasta casi el techo)
const HOLES := {"door": [0.06, 0.0, 2.08], "double": [0.14, 0.0, 2.08], "front": [0.03, 0.0, 2.14], "gap": [0.07, 0.0, 2.4], "arch": [0.10, 0.0, 2.45], "win": [0.10, 0.92, 2.32], "high": [0.18, 1.55, 2.2], "glass": [0.04, 0.04, 0.0], "patio": [0.04, 0.0, 0.0],
	"shoji": [0.03, 0.0, 2.08], "garage": [0.10, 0.0, 2.5], "pass": [0.05, 1.06, 2.2]}
const WALKS := ["door", "double", "front", "gap", "arch", "patio", "shoji", "none", "garage"]      ## por donde se pasa

var spec: Dictionary
var nx := 0
var nz := 0
var x0 := 0.0
var z0 := 0.0
var h := 2.8
var step := 3.02                  ## de piso a piso
var flat := false
var cells: Array = []             ## [piso] -> PackedInt32Array
var rooms: Array = []             ## {key, k, l, cells, rect: Rect2i, group, floor, wall, tint, acc}
var _open: Dictionary = {}        ## Vector4i(piso, eje, x, z) -> [tipo, numero]
var _exits: Dictionary = {}


static func make(s: Dictionary) -> HomeGrid:
	var g := HomeGrid.new()
	g._parse(s)
	return g


func _parse(s: Dictionary) -> void:
	spec = s
	h = float(s.get("h", 2.8))
	step = h + SLAB
	flat = s.get("flat", false)
	nz = s.levels[0].size()
	nx = String(s.levels[0][0]).length()
	x0 = float(s.get("x0", -nx * 0.5))
	z0 = float(s.get("z0", 0))
	for l: int in s.levels.size():
		var a := PackedInt32Array()
		a.resize(nx * nz)
		var ids := {}
		for z in nz:
			var row: String = s.levels[l][z] if z < s.levels[l].size() else ""
			for x in nx:
				var ch := row[x] if x < row.length() else "."
				var i := OUT
				if ch == "#":
					i = VOID
				elif ch == "_":
					i = TERR
				elif ch != ".":
					if not ids.has(ch):
						ids[ch] = rooms.size()
						var r: Dictionary = (s.rooms.get(ch, {"k": "living"}) as Dictionary).duplicate()
						r.merge({"key": ch, "l": l, "cells": [], "rect": Rect2i(x, z, 1, 1), "group": rooms.size()}, true)
						rooms.append(r)
					i = ids[ch]
					rooms[i].cells.append(Vector2i(x, z))
					rooms[i].rect = (rooms[i].rect as Rect2i).merge(Rect2i(x, z, 1, 1))
				a[z * nx + x] = i
		cells.append(a)
	var n := 0
	for o: Array in s.get("open", []):
		for k in int(o[4]):
			_open[Vector4i(int(o[0]), int(o[1]), int(o[2]) + (k if int(o[1]) == 0 else 0), int(o[3]) + (k if int(o[1]) == 1 else 0))] = [String(o[5]), n]
		n += 1
	for st: Array in s.get("stairs", []):
		for e: Vector4i in _exit_edges(st):
			_exits[e] = true
	# Ambientes sin muro entre medio comparten la luz
	for l: int in cells.size():
		for z in nz:
			for x in nx:
				for ax in 2:
					if edge(l, ax, x, z) == "none":
						var a := cell(l, x, z)
						var b := cell(l, x - (1 if ax == 1 else 0), z - (1 if ax == 0 else 0))
						if a >= 0 and b >= 0:
							_join(a, b)


func _join(a: int, b: int) -> void:
	var p: int = rooms[a].group
	var q: int = rooms[b].group
	for r: Dictionary in rooms:
		if r.group == q:
			r.group = p


func levels() -> int: return cells.size()
func floor_y(l: int) -> float: return l * step
func at(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x0 + x, y, z0 + z)


func cell(l: int, x: int, z: int) -> int:
	return OUT if l < 0 or l >= cells.size() or x < 0 or z < 0 or x >= nx or z >= nz else cells[l][z * nx + x]


## Que hay en un borde: "" nada, "wall", "rail", "none" (paso libre) o el tipo de abertura.
func edge(l: int, ax: int, x: int, z: int) -> String:
	var a := cell(l, x, z)
	var b := cell(l, x - (1 if ax == 1 else 0), z - (1 if ax == 0 else 0))
	if a == b:
		return ""
	var k := Vector4i(l, ax, x, z)
	if _exits.has(k):
		return "none"
	if a < 0 and b < 0:
		if a == VOID or b == VOID:
			return "rail" if a == TERR or b == TERR else _open[k][0] if _open.has(k) else "wall"
		return "rail" if flat or l > 0 else ""
	if _open.has(k):
		return _open[k][0]
	if a == VOID or b == VOID:
		return "rail"
	return "wall"


func edge_id(l: int, ax: int, x: int, z: int) -> int: return _open.get(Vector4i(l, ax, x, z), ["", -1])[1]
static func solid(e: String) -> bool: return e != "" and e != "none" and e != "rail"


func _exit_edges(s: Array) -> Array:
	var o := []
	var l := int(s[0]) + 1
	var x := int(s[1])
	var z := int(s[2])
	var ln := int(s[4])
	for k in int(s[5]):
		match String(s[3]):
			"s": o.append(Vector4i(l, 0, x + k, z + ln))
			"n": o.append(Vector4i(l, 0, x + k, z))
			"e": o.append(Vector4i(l, 1, x + ln, z + k))
			"w": o.append(Vector4i(l, 1, x, z + k))
	return o


## Celdas que ocupa una escalera.
static func stair_rect(s: Array) -> Rect2i:
	return Rect2i(int(s[1]), int(s[2]), int(s[5]), int(s[4])) if String(s[3]) in ["n", "s"] else Rect2i(int(s[1]), int(s[2]), int(s[4]), int(s[5]))


func in_stair(l: int, x: int, z: int) -> bool:
	for s: Array in spec.get("stairs", []):
		if int(s[0]) == l and stair_rect(s).has_point(Vector2i(x, z)):
			return true
	return false


## Ambiente en un punto local (-1 afuera, -3 terraza).
func room_at(p: Vector3) -> int:
	var l := clampi(floori((p.y + 0.6) / step), 0, cells.size() - 1)
	var x := floori(p.x - x0)
	var z := floori(p.z - z0)
	var r := cell(l, x, z)
	while r == VOID and l > 0:
		l -= 1
		r = cell(l, x, z)
	return r


func area(terraces := false) -> int:
	var n := 0
	for a: PackedInt32Array in cells:
		for c in a:
			n += int(c >= 0 or terraces and c == TERR)
	return n


func count(kinds: Array) -> int:
	return rooms.filter(func(r: Dictionary) -> bool: return r.k in kinds).size()


## Tramos rectos de pared de un ambiente (o del exterior si `r` es OUT) sobre una de sus cuatro orientaciones.
## Cada tramo: {l, o, a (esquina izquierda vista de frente), d, len, left, right, holes: [[u0, u1, tipo, numero]], cells}
## o: 0 pared norte (mira a +z), 1 este (mira a -x), 2 sur (mira a -z), 3 oeste (mira a +x)
func runs(l: int, inside: Callable) -> Array:
	var out := []
	for o in 4:
		var ax := 0 if o % 2 == 0 else 1
		var rev: bool = o in [2, 3]
		var lines := nz + 2 if ax == 0 else nx + 2
		var along := nx + 2 if ax == 0 else nz + 2
		for i in lines:
			var cur := {}
			for j0 in along + 1:
				var j := along - 1 - j0 if rev else j0
				var c := Vector2i(j - 1, i - 1) if ax == 0 else Vector2i(i - 1, j - 1)
				var e := ""
				var ec := c + (Vector2i(0, 1) if o == 2 else Vector2i(1, 0) if o == 1 else Vector2i.ZERO)
				if j0 < along and inside.call(l, c.x, c.y):
					e = edge(l, ax, ec.x, ec.y)
				if not solid(e):
					if not cur.is_empty():
						_close(cur, l, o, inside)
						out.append(cur)
						cur = {}
					continue
				if cur.is_empty():
					var a := at(ec.x, ec.y) if o in [0, 1] else at(ec.x + 1, ec.y) if o == 2 else at(ec.x, ec.y + 1)
					cur = {"l": l, "o": o, "a": a, "d": [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD][o], "len": 0, "holes": [], "cells": []}
				if e != "wall":
					var id := edge_id(l, ax, ec.x, ec.y)
					if not cur.holes.is_empty() and cur.holes[-1][3] == id and is_equal_approx(cur.holes[-1][1], cur.len):
						cur.holes[-1][1] += 1.0
					else:
						cur.holes.append([float(cur.len), float(cur.len) + 1.0, e, id])
				cur.cells.append(c)
				cur.len += 1
	return out


func _close(r: Dictionary, l: int, o: int, inside: Callable) -> void:
	# Esquina entrante si el muro dobla hacia adentro del mismo ambiente
	var f: Vector2i = r.cells[0]
	var b: Vector2i = r.cells[-1]
	var side := func(c: Vector2i, w: int) -> String:      # borde de la celda en la direccion w (0 n, 1 e, 2 s, 3 w)
		return edge(l, 0 if w % 2 == 0 else 1, c.x + int(w == 1), c.y + int(w == 2))
	r["left"] = solid(side.call(f, (o + 3) % 4))
	r["right"] = solid(side.call(b, (o + 1) % 4))
	# Si el muro sigue derecho en el ambiente vecino no hay esquina; si dobla hacia afuera, la cara se estira el espesor
	var dv: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][o]
	r["u0"] = T * 0.5 if r.left else 0.0 if solid(side.call(f - dv, o)) else -T * 0.5
	r["u1"] = float(r.len) - (T * 0.5 if r.right else 0.0 if solid(side.call(b + dv, o)) else -T * 0.5)


## Corta un tramo en paños llenos: [[u0, u1, y0, y1]] mas las aberturas efectivas [[u0, u1, y0, y1, tipo, numero]].
func cut(run: Dictionary, top: float) -> Array:
	var s := []
	var hs := []
	var u := float(run.get("u0", 0.0))
	var ln := float(run.get("u1", run.len))
	for q: Array in run.holes:
		var k: Array = HOLES.get(q[2], HOLES.door)
		var a: float = q[0] + k[0]
		var b: float = q[1] - k[0]
		var lo: float = k[1]
		var hi: float = minf(k[2] if k[2] > 0.0 else h - 0.22, h - 0.12)
		s.append([u, a, 0.0, top])
		if lo > 0.0:
			s.append([a, b, 0.0, lo])
		s.append([a, b, hi, top])
		hs.append([a, b, lo, hi, q[2], q[3]])
		u = b
	s.append([u, ln, 0.0, top])
	return [s, hs]


## Paredes de cada ambiente ya calculadas, con la pared principal (la mas larga sin aberturas) en r.side.
func prepare() -> void:
	if not rooms.is_empty() and rooms[0].has("runs"):
		return
	for i in rooms.size():
		var r: Dictionary = rooms[i]
		r["runs"] = runs(r.l, func(l: int, x: int, z: int) -> bool: return cell(l, x, z) == i)
		var best := -1.0
		var used := {}
		for q: Dictionary in r.runs:
			var free := 0.0
			var u := 0.0
			var win := 0.0
			for hole: Array in q.holes + [[q.len, q.len, "", 0]]:
				free = maxf(free, float(hole[0]) - u)
				u = hole[1]
				win += float(hole[1]) - float(hole[0]) if hole[2] in ["win", "glass", "patio"] else 0.0
			var sc := free - win * 0.6 + (0.4 if q.o == 2 else 0.0)
			used[q.o] = maxf(used.get(q.o, 0.0), sc)
			if sc > best + 0.01:
				best = sc
				r["side"] = q.o
		if not r.has("side"):
			r["side"] = 0


## Hacia donde mira una pared (normal, hacia adentro del ambiente).
static func normal(o: int) -> Vector3: return [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT][o]
