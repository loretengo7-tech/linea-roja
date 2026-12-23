class_name HomeFurnish
extends RefCounted
## Amuebla una vivienda por celdas: apoya cada cosa contra una pared libre (sin tapar puertas ni ventanas), arma los
## conjuntos de cada ambiente segun el estilo y comprueba que se pueda caminar entre todas las puertas.
## Mismo plano + mismo estilo + misma semilla = mismos muebles en los dos telefonos.

const Q := 0.25      ## paso de la grilla de circulacion
const SETS := {
	"nordic": {"sofa": ["sofa_sage", "sofa_modular", "sofa_boucle"], "small": ["loveseat_velvet", "sofa_2"], "arm": ["armchair_wing", "armchair_rattan"], "coffee": ["table_nest", "table_coffee"], "tv": ["tv_unit", "tv_large"], "rug": ["rug_berber", "rug_geo"], "bed": ["bed_upholstered", "bed_platform"], "night": "nightstand", "ward": ["wardrobe", "wardrobe_open"], "table": ["table_round", "table_dining"], "chair": ["chair_wishbone"], "stool": "stool_back", "kit": "w", "fridge": "fridge_double", "hang": ["lamp_paper", "pendant_trio"], "floor": ["lamp_tripod", "lamp_floor"], "art": ["art_leaf", "art_arcs", "gallery_wall", "art_hills"], "plant": ["plant_ficus", "plant_monstera"], "vanity": "vanity_oak", "tub": "bathtub_free", "desk": "desk", "shelf": ["shelf_ladder", "bookcase_wide"], "dine": "pendant_trio", "extra": ["pouf", "vase_big"], "duvet": ""},
	"japandi": {"sofa": ["sofa_boucle", "sofa_sage"], "small": ["sofa_boucle"], "arm": ["armchair_rattan"], "coffee": ["table_log"], "tv": ["tv_unit"], "rug": ["rug_berber"], "bed": ["bed_platform"], "night": "nightstand", "ward": ["wardrobe"], "table": ["table_farm", "table_round"], "chair": ["chair_wishbone"], "stool": "stool_back", "kit": "n", "fridge": "fridge", "hang": ["lamp_paper"], "floor": ["andon"], "art": ["art_fuji", "art_wave", "art_sakura"], "plant": ["plant_snake", "plant_ficus"], "vanity": "vanity_oak", "tub": "ofuro", "desk": "desk_wood", "shelf": ["shelf_ladder"], "dine": "lamp_paper", "extra": ["bonsai", "screen_byobu", "katana"]},
	"industrial": {"sofa": ["sofa_chester", "sofa_leather"], "small": ["sofa_leather"], "arm": ["armchair"], "coffee": ["table_log", "table_coffee"], "tv": ["tv_unit"], "rug": ["rug_persian"], "bed": ["bed_double", "bed_canopy"], "night": "nightstand_round", "ward": ["wardrobe_open"], "table": ["table_farm"], "chair": ["chair_modern"], "stool": "stool", "kit": "n", "fridge": "fridge_retro", "hang": ["lamp_ceiling", "fan_ceiling"], "floor": ["lamp_arc", "lamp_tripod"], "art": ["art_akai", "art_color", "art_city"], "plant": ["plant_snake", "plant_monstera"], "vanity": "sink_bath", "tub": "bathtub", "desk": "desk_wood", "shelf": ["bookcase_wide"], "dine": "pendant_trio", "extra": ["record_player", "guitar", "bar_cart"]},
	"luxe": {"sofa": ["sofa_modular", "sofa_boucle", "sofa_l"], "small": ["loveseat_velvet"], "arm": ["armchair_egg"], "coffee": ["table_nest"], "tv": ["tv_unit"], "rug": ["rug_shag", "rug_geo"], "bed": ["bed_luxury", "bed_upholstered"], "night": "nightstand_round", "ward": ["wardrobe_large", "wardrobe_open"], "table": ["table_marble", "table_glass"], "chair": ["chair_velvet"], "stool": "stool_back", "kit": "b", "fridge": "fridge_double", "hang": ["pendant_globe"], "floor": ["lamp_arc"], "art": ["art_color", "triptych", "art_arcs"], "plant": ["plant_ficus", "plant_monstera"], "vanity": "vanity_double", "tub": "bathtub_free", "desk": "desk_wood", "shelf": ["trophy_shelf", "bookcase_wide"], "dine": "chandelier_ring", "extra": ["statue", "bar_cart", "vase_big"]},
	"classic": {"sofa": ["sofa_chester", "sofa_3"], "small": ["loveseat_velvet"], "arm": ["armchair_wing"], "coffee": ["table_coffee"], "tv": ["tv_large"], "rug": ["rug_persian", "rug_mandala"], "bed": ["bed_canopy", "bed_upholstered"], "night": "nightstand", "ward": ["wardrobe"], "table": ["table_dining", "table_round"], "chair": ["chair_velvet"], "stool": "stool_back", "kit": "g", "fridge": "fridge_double", "hang": ["chandelier"], "floor": ["lamp_floor", "lamp_tripod"], "art": ["gallery_wall", "art_hills", "art_sakura"], "plant": ["plant_ficus", "plant_large"], "vanity": "vanity_oak", "tub": "bathtub_free", "desk": "desk_wood", "shelf": ["bookcase_wide", "bookcase"], "dine": "chandelier", "extra": ["fireplace", "globe", "bust"]},
	"neon": {"sofa": ["sofa_leather", "sofa_modular"], "small": ["sofa_leather"], "arm": ["armchair_egg"], "coffee": ["table_neon"], "tv": ["tv_unit"], "rug": ["rug_modern", "rug_shag"], "bed": ["bed_luxury", "bed_double"], "night": "nightstand_round", "ward": ["wardrobe_large"], "table": ["table_glass"], "chair": ["chair_modern"], "stool": "stool", "kit": "b", "fridge": "fridge_double", "hang": ["pendant_globe"], "floor": ["lamp_holo"], "art": ["art_city", "art_akai"], "plant": ["plant_neon", "plant_snake"], "vanity": "vanity_double", "tub": "bathtub_free", "desk": "setup_gamer", "shelf": ["trophy_shelf"], "dine": "chandelier_ring", "extra": ["arcade", "neon_akai", "speaker"]},
	"coastal": {"sofa": ["sofa_sage", "sofa_l"], "small": ["sofa_2"], "arm": ["armchair_rattan"], "coffee": ["table_log", "table_nest"], "tv": ["tv_large"], "rug": ["rug_berber", "rug_mandala"], "bed": ["bed_canopy", "bed_platform"], "night": "nightstand", "ward": ["wardrobe", "wardrobe_open"], "table": ["table_farm", "table_round"], "chair": ["chair_wishbone"], "stool": "stool_back", "kit": "w", "fridge": "fridge_retro", "hang": ["lamp_paper", "fan_ceiling"], "floor": ["lamp_tripod"], "art": ["art_wave", "art_leaf", "art_arcs"], "plant": ["plant_monstera", "plant_ficus"], "vanity": "vanity_oak", "tub": "bathtub_free", "desk": "desk", "shelf": ["shelf_ladder"], "dine": "lamp_paper", "extra": ["vase_big", "pouf", "guitar"]},
	"cabin": {"sofa": ["sofa_chester", "sofa_leather"], "small": ["sofa_leather"], "arm": ["rocking_chair", "armchair_wing"], "coffee": ["table_log"], "tv": ["tv_small"], "rug": ["rug_persian", "rug_mandala"], "bed": ["bed_double"], "night": "nightstand", "ward": ["wardrobe"], "table": ["table_farm", "table_round"], "chair": ["chair_wishbone"], "stool": "stool_back", "kit": "g", "fridge": "fridge_retro", "hang": ["lamp_ceiling"], "floor": ["lamp_floor"], "art": ["art_hills", "gallery_wall"], "plant": ["plant_snake"], "vanity": "vanity_oak", "tub": "ofuro", "desk": "desk_wood", "shelf": ["bookcase"], "dine": "lamp_ceiling", "extra": ["stove_wood", "guitar", "telescope"]},
	"boho": {"sofa": ["sofa_boucle", "sofa_3"], "small": ["sofa_2"], "arm": ["armchair_rattan"], "coffee": ["table_log"], "tv": ["tv_large"], "rug": ["rug_mandala", "rug_persian"], "bed": ["bed_canopy", "bed_platform"], "night": "nightstand", "ward": ["wardrobe_open"], "table": ["table_round", "table_farm"], "chair": ["chair_wishbone"], "stool": "stool_back", "kit": "g", "fridge": "fridge_retro", "hang": ["lamp_paper", "pendant_globe"], "floor": ["lamp_tripod"], "art": ["art_stars", "art_arcs", "art_cat", "gallery_wall"], "plant": ["plant_monstera", "plant_ficus"], "vanity": "vanity_oak", "tub": "bathtub_free", "desk": "desk", "shelf": ["shelf_ladder", "bookcase"], "dine": "lamp_paper", "extra": ["record_player", "pouf", "vase_big", "easel"]},
}

var g: HomeGrid
var s: Dictionary
var rng := RandomNumberGenerator.new()
var out: Array = []
var cur: Dictionary               ## ambiente en curso
var boxes: Array = []             ## [Rect2, altura desde, altura hasta, bloquea paso]
var keep: Array = []              ## zonas de puertas que no se tapan
var ways: Array = []              ## puntos que tienen que quedar comunicados
var y := 0.0
static var _size: Dictionary = {}


static func make(grid: HomeGrid, style: String, seed_: int) -> Array:
	var f := HomeFurnish.new()
	f.g = grid
	f.s = SETS.get(style, SETS.nordic)
	f.rng.seed = seed_ * 7919 + 13
	grid.prepare()
	for r: Dictionary in grid.rooms:
		f._begin(r)
		f.call("_" + String(r.k)) if f.has_method("_" + String(r.k)) else f._hall()
	f._outdoors()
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
	keep = []
	ways = []
	for q: Dictionary in r.runs:
		for h: Array in q.holes:
			if h[2] in HomeGrid.WALKS:
				var n := HomeGrid.normal(q.o)
				var a: Vector3 = q.a + q.d * float(h[0])
				var b: Vector3 = q.a + q.d * float(h[1]) + n * (1.0 if h[2] != "garage" else 0.4)
				keep.append(Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).grow_individual(0.02, 0.02, 0.02, 0.02))
				var w: Vector3 = q.a + q.d * (float(h[0]) + float(h[1])) * 0.5 + n * 0.55
				ways.append(Vector2(w.x, w.z))
	# Pasos sin muro hacia otro ambiente y llegada de escaleras
	for c: Vector2i in r.cells:
		for o in 4:
			var nb: Vector2i = c + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][o]
			if g.cell(r.l, nb.x, nb.y) != g.cell(r.l, c.x, c.y) and g.edge(r.l, 0 if o % 2 == 0 else 1, c.x + int(o == 1), c.y + int(o == 2)) == "none":
				var p: Vector3 = g.at(c.x + 0.5, c.y + 0.5) + [Vector3(0, 0, -0.3), Vector3(0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(-0.3, 0, 0)][o]
				if not ways.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(p.x, p.z)) < 2.6):
					ways.append(Vector2(p.x, p.z))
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
				ways.append(foot)
		elif int(st[0]) + 1 == r.l:
			var top := area.get_center() + up * (float(st[4]) * 0.5 + 0.55)
			keep.append(Rect2(top, Vector2.ZERO).grow(0.55))
			if _inside(Rect2(top, Vector2.ZERO).grow(0.1)):
				ways.append(top)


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
		if not rug:
			for b: Array in boxes:
				if b[1] < hi - 0.01 and b[2] > lo + 0.01 and (b[0] as Rect2).intersects(r.grow(-0.01)):
					return false
			if lo < 1.9:
				for k: Rect2 in keep:
					if k.intersects(r):
						return false
	if solid and a.size.x > 0.1:
		boxes.append([r, lo, hi, true])
		if check and lo < 1.2 and not _walkable():
			boxes.pop_back()
			return false
	elif not rug:
		boxes.append([r, lo, hi, false])
	out.append({"id": id, "x": snappedf(x, 0.001), "z": snappedf(z, 0.001), "rot": rot, "y": snappedf(y + at, 0.001), "tint": tint, "bought": false})
	return true


## Todas las puertas del ambiente siguen comunicadas por un paso de 55 cm.
func _walkable() -> bool:
	if ways.size() < 1:
		return true
	var rc: Rect2i = cur.rect
	var nx := int(rc.size.x / Q)
	var nz := int(rc.size.y / Q)
	var o := Vector2(g.x0 + rc.position.x, g.z0 + rc.position.y)
	var map := PackedByteArray()
	map.resize(nx * nz)
	var id := g.rooms.find(cur)
	for z in nz:
		for x in nx:
			map[z * nx + x] = 1 if g.cell(cur.l, rc.position.x + int(x * Q), rc.position.y + int(z * Q)) == id else 0
	for b: Array in boxes:
		if not b[3] or b[1] > 1.6:
			continue
		var r: Rect2 = (b[0] as Rect2).grow(0.20)
		for z in range(maxi(0, ceili((r.position.y - o.y) / Q - 0.5)), mini(nz, floori((r.end.y - o.y) / Q - 0.5) + 1)):
			for x in range(maxi(0, ceili((r.position.x - o.x) / Q - 0.5)), mini(nx, floori((r.end.x - o.x) / Q - 0.5) + 1)):
				map[z * nx + x] = 0
	var pts := []
	for w: Vector2 in ways:
		var best := -1
		var bd := 0.75
		for z in nz:
			for x in nx:
				if map[z * nx + x] == 1:
					var d := w.distance_to(o + Vector2(x + 0.5, z + 0.5) * Q)
					if d < bd:
						bd = d
						best = z * nx + x
		if best < 0:
			return false
		pts.append(best)
	var stack := [pts[0]]
	map[pts[0]] = 2
	while not stack.is_empty():
		var c: int = stack.pop_back()
		var cx := c % nx
		for q: int in [c - 1 if cx > 0 else -1, c + 1 if cx < nx - 1 else -1, c - nx, c + nx]:
			if q >= 0 and q < nx * nz and map[q] == 1:
				map[q] = 2
				stack.append(q)
	return pts.all(func(p: int) -> bool: return map[p] == 2)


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


func _ceil(id: String, p := Vector2.INF) -> void:
	if not p.is_finite():
		p = _mid()
	if box_of(id).position.y > -0.1:
		return
	var c := Vector2i(floori(p.x - g.x0), floori(p.y - g.z0))
	if g.cell(cur.l + 1, c.x, c.y) == HomeGrid.VOID:
		return
	out.append({"id": id, "x": snappedf(p.x, 0.001), "z": snappedf(p.y, 0.001), "rot": 0.0, "y": snappedf(y + g.h, 0.001), "tint": "", "bought": false})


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
		var rug: String = pick("rug")
		_by(sofa, rug, 0.0, 1.25)
		_by(sofa, pick("coffee"), 0.0 if box_of(sofa.id).size.z < 1.3 else -0.35, 1.28)
		var arm: String = pick("arm")
		if not _by(sofa, arm, -(float(sofa.w) * 0.5 + 0.55), 1.45, 62.0):
			_by(sofa, arm, float(sofa.w) * 0.5 + 0.55, 1.45, -62.0)
		elif area > 26:
			_by(sofa, arm, float(sofa.w) * 0.5 + 0.55, 1.45, -62.0)
		if _by(sofa, "table_side", float(sofa.w) * 0.5 + 0.32, 0.0):
			pass
		if not _by(sofa, pick("floor"), -(float(sofa.w) * 0.5 + 0.32), -0.1):
			_wall(pick("floor"), "corner", {"glass": true})
		if sofa.has("run"):
			_hang(pick("art"), sofa)
	_corners(2 if area > 18 else 1)
	if area > 14:
		_wall(pick("shelf"), "corner", {"tall": true})
	var ex: Array = s.extra
	var k := rng.randi() % ex.size()
	for i in (3 if area > 28 else 2 if area > 18 else 1):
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
			_by(two, pick("rug"), 0.0, 1.15)
			_by(two, pick("coffee"), 0.0, 1.2)
			var a2: String = pick("arm")
			_by(two, a2, -0.7, 2.3, 180.0)
			_by(two, a2, 0.7, 2.3, 180.0)
			_beside(two, "plant_ficus", 1.0, 0.1)
	if area > 30:      # living grande: rincon de lectura
		var a := _wall(pick("arm"), "corner", {"glass": true})
		_beside(a, "table_side", 1.0, 0.08)
	_arts(1 + area / 16)
	_curtains()
	_ceil(pick("hang"))
	if rng.randf() < 0.5:
		_wall("smart_hub", "any", {"y": 1.3})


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
	if not _beside(bed, s.night, 1.0):
		_beside(bed, s.night, -1.0)
	if not bed.is_empty():
		_on_night(bed)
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
	_by(sofa, "table_nest", 0.0, 1.05)
	_wall(pick("ward") if not small else "wardrobe", "corner", {"tall": true})
	var t := _wall("table_small", "corner", {"glass": true})
	_by(t, pick("chair"), 0.0, 0.62, 180.0)
	if small:
		_beside(t, pick("chair"), 1.0, 0.02)
	_corners(1)
	_wall(pick("floor"), "corner", {"glass": true})
	_wall("shelf_wall", "any")
	_wall("desk", "any")
	_arts(2)
	_curtains()
	_ceil(pick("hang"))


func _on_night(bed: Dictionary) -> void:
	for e: Dictionary in out:
		if String(e.id).begins_with("nightstand") and absf(float(e.y) - y) < 0.1 and Vector2(e.x - bed.p.x, e.z - bed.p.z).length() < 2.6 and not e.has("_l"):
			e["_l"] = true
			out.append({"id": "lamp_table", "x": e.x, "z": e.z, "rot": e.rot, "y": snappedf(float(e.y) + (0.52 if e.id == "nightstand" else 0.5), 0.001), "tint": "", "bought": false})
	for e: Dictionary in out:
		e.erase("_l")


func _bed() -> void:
	var area: int = cur.cells.size()
	var bid: String = pick("bed")
	if cur.get("floor", "") == "tatami":
		bid = "bed_platform" if area > 14 else "futon"
	if area < 12 and box_of(bid).size.x > 2.3 or minf(cur.rect.size.x, cur.rect.size.y) < 3.5 and box_of(bid).size.x > 2.0:
		bid = "bed_double"
	var bed := _wall(bid, "mid", {"tall": true, "side": 0.5})
	if bed.is_empty():
		bed = _wall("bed_double", "mid", {"tall": true})
	if bed.is_empty():
		bed = _wall("bed_single", "corner")
	if not bed.is_empty():
		_beside(bed, s.night, 1.0)
		_beside(bed, s.night, -1.0)
		_on_night(bed)
		_by(bed, pick("rug"), 0.0, float(bed.dep) * 0.42)
		if area > 13:
			_by(bed, "bench_bed", 0.0, float(bed.dep) * 0.5 + 0.3)
		_hang(pick("art"), bed, 0.12)
	_wall(pick("ward"), "corner", {"tall": true})
	if area >= 14:
		if rng.randf() < 0.55:
			_wall("vanity", "any")
		else:
			var d := _wall("dresser", "any")
			_on(d, "vase_flowers", 0.35, 0.82)
			_hang("tv_wall", d) if rng.randf() < 0.5 else _on(d, "photo_frames", -0.3, 0.82)
	if area >= 17:
		var a := _wall(pick("arm"), "corner", {"glass": true})
		_beside(a, pick("floor"), 1.0, 0.1) or _beside(a, pick("floor"), -1.0, 0.1)
	_wall("mirror_full", "any")
	_corners(1)
	_arts(1)
	_curtains()
	_ceil(pick("hang"))


func _kid() -> void:
	var v := rng.randi() % 3
	var bed := _wall(["bed_kid", "bed_bunk", "bed_kid"][v], "corner", {"tall": true})
	_beside(bed, "nightstand", 1.0) or _beside(bed, "nightstand", -1.0)
	_on_night(bed) if not bed.is_empty() else null
	var m := _mid()
	_put("rug_kids", m.x, m.y, 0.0)
	_put("kid_table", m.x, m.y, 90.0 * (rng.randi() % 2))
	_wall("toy_chest", "any")
	_wall("wardrobe", "corner", {"tall": true})
	_wall("play_tent", "corner", {"glass": true})
	_wall("desk", "any", {})
	_wall("bookcase", "corner", {"tall": true})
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
			_put(id, p.x, p.z, rot, 0.0, "", true)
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
			if id.begins_with("counter"):
				var base := {"p": q.a + q.d * c + n * 0.36, "d": q.d, "n": n, "rot": rot}
				_on(base, "coffee_machine" if rng.randf() < 0.6 else "microwave", -0.2, 0.9)
				_on(base, "toaster", 0.22, 0.9)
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
				_ceil("pendant_trio", Vector2(b.p.x + n.x * d, b.p.z + n.z * d))
				break
	if alone:
		_table(area >= 26)
	_wall("wine_rack" if rng.randf() < 0.5 else "bar_cart", "any")
	_wall("trash_bin", "corner")
	_wall("clock_wall", "any")
	_wall("plant_hanging", "corner", {"y": g.h - 0.02, "over": true}) if rng.randf() < 0.4 else _hang("art_leaf")
	if area < 20 or best.is_empty():
		_ceil("lamp_ceiling" if g.h < 2.8 else "pendant_trio", m)


func _table(big: bool) -> bool:
	var ids := [pick("table"), "table_round", "table_small"] if big else ["table_round", "table_small"]
	var m := _mid()
	for id: String in ids:
		var a := box_of(id)
		for rot: float in ([0.0, 90.0] if cur.rect.size.x >= cur.rect.size.y else [90.0, 0.0]):
			for off: Vector2 in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6), Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
				var p := m + off
				if not _inside(rect(id, p.x, p.y, rot).grow(0.55)) or not _put(id, p.x, p.y, rot):
					continue
				var bs := Basis(Vector3.UP, deg_to_rad(rot))
				var ch: String = pick("chair")
				var seat := func(x: float, z: float, t: float) -> void:
					var q := bs * Vector3(x, 0, z)
					_put(ch, p.x + q.x, p.y + q.z, wrapf(rot + t, -180.0, 180.0))
				if id in ["table_round", "table_small"]:
					var q := a.size.x * 0.5 + 0.12
					seat.call(0.0, -q, 0.0); seat.call(0.0, q, 180.0); seat.call(-q, 0.0, 90.0); seat.call(q, 0.0, -90.0)
				else:
					var n := 3 if a.size.x > 2.1 else 2
					for i in n:
						var x := (i - (n - 1) * 0.5) * a.size.x * 0.3
						seat.call(x, -(a.size.z * 0.5 + 0.13), 0.0)
						seat.call(x, a.size.z * 0.5 + 0.13, 180.0)
					if a.size.x > 2.1:
						seat.call(-(a.size.x * 0.5 + 0.12), 0.0, 90.0); seat.call(a.size.x * 0.5 + 0.12, 0.0, -90.0)
				if id != "table_small" and id != "table_round" and id != "table_farm":
					out.append({"id": "vase_flowers", "x": p.x, "z": p.y, "rot": 0.0, "y": snappedf(y + 0.75, 0.001), "tint": "", "bought": false})
				_ceil(s.dine, p)
				return true
	return false


func _dining() -> void:
	var m := _mid()
	if cur.cells.size() >= 16:
		_put(pick("rug"), m.x, m.y, 0.0 if cur.rect.size.x >= cur.rect.size.y else 90.0)
	_table(true)
	var c := _wall("console_entry" if rng.randf() < 0.4 else "dresser", "mid")
	_on(c, "fruit_bowl", 0.0, 0.82) if not c.is_empty() and c.id == "dresser" else null
	_wall("wine_rack", "any")
	_wall("bar_cart", "any")
	_corners(2 if cur.cells.size() > 14 else 1)
	_arts(2)
	_curtains()


func _bath() -> void:
	var area: int = cur.cells.size()
	var tub: String = "ofuro" if cur.get("onsen", false) else s.tub
	if area >= 9 or cur.get("onsen", false):
		if _wall(tub, "mid", {"glass": true}).is_empty():
			_wall("bathtub", "corner")
	var van: String = s.vanity
	if box_of(van).size.x > 1.2 and area < 9:
		van = "vanity_oak"
	if area >= 5:
		if _wall("shower_glass" if area >= 8 else "shower", "corner").is_empty():
			_wall("shower", "corner")
	if _wall(van, "mid").is_empty():
		if _wall("sink_bath", "any").is_empty():
			_wall("sink_bath", "corner")
	if _wall("toilet_wall" if s.kit in ["b", "n"] else "toilet", "any").is_empty():
		_wall("toilet", "any")
	_wall("towel_rack", "any")
	if area >= 6:
		_wall("laundry_basket", "corner")
		_wall("bath_cabinet", "corner")
		_wall("plant_snake", "corner")
	var m := _mid()
	_put("bath_mat", m.x, m.y, 0.0)
	_ceil("lamp_ceiling")


func _hall() -> void:
	var area: int = cur.cells.size()
	var wide := mini(cur.rect.size.x, cur.rect.size.y)
	if wide >= 2:
		var c := _wall("console_entry", "mid")
		if c.is_empty() or area > 10:
			_wall("coat_rack", "corner")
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
	var gamer: bool = s.desk == "setup_gamer" or rng.randf() < 0.3
	var d := _wall("setup_gamer" if gamer else s.desk, "mid", {})
	if d.is_empty():
		d = _wall("desk", "any")
	if not d.is_empty():
		if d.id != "setup_gamer":
			_on(d, "computer", 0.0, 0.75, -0.05)
			_on(d, "lamp_desk", -0.55, 0.75, -0.15)
		_by(d, "chair_gamer" if gamer else "chair_task", 0.0, 0.85, 180.0)
		_by(d, "rug_round", 0.0, 0.85)
	_wall(pick("shelf"), "corner", {"tall": true})
	_wall(pick("arm"), "corner", {"glass": true})
	_wall("globe", "corner", {}) if false else _wall("telescope" if rng.randf() < 0.4 else "guitar", "corner", {"glass": true})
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
	_by(f, pick("coffee"), 0.0, 1.8)
	_wall("bar_cart", "any")
	_wall(pick("shelf"), "corner", {"tall": true})
	_wall(pick("arm"), "corner", {"glass": true})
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


func _tatami() -> void:
	var m := _mid()
	_put("table_log", m.x, m.y, 0.0 if cur.rect.size.x >= cur.rect.size.y else 90.0)
	for e: Array in [[0.0, -0.85], [0.0, 0.85], [-1.0, 0.0], [1.0, 0.0]]:
		_put("pouf", m.x + e[0], m.y + e[1], 0.0)
	_wall("screen_byobu", "corner", {"tall": true})
	_wall("andon", "corner", {"glass": true})
	_wall("andon", "corner", {"glass": true})
	var c := _wall("tv_unit" if false else "bookcase", "corner", {"tall": true})
	_wall("katana", "any", {"y": 0.0})
	_wall("bonsai", "corner", {"glass": true})
	_hang("art_fuji")
	_hang("art_sakura")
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
