extends Node
## Revisa sin pantalla que todas las viviendas queden bien amuebladas: lo imprescindible por ambiente y cuanto queda vacio.
const NEED := {"living": [["sofa", "loveseat", "futon", "divan"]], "bed": [["bed", "futon", "cama"]], "kid": [["bed", "crib", "bunk"]], "kitchen": [["stove", "range", "tall_"], ["fridge"], ["sink"]], "bath": [["toilet"]], "studio": [["bed", "futon", "sofa", "cama"]]}
func _ready() -> void:
	var fails := {}
	var n := 0
	var part := OS.get_environment("PARTE").split("/")      # PARTE=1/4: un cuarto de los planos
	var k_ := -1
	for t: String in HomePlans.P:
		k_ += 1
		if part.size() == 2 and k_ % int(part[1]) != int(part[0]):
			continue
		for st: String in HomeFurnish.SETS.keys():
			for sd in 2:
				var p := HomePlans.plan(t, st, sd + 1)
				var g: HomeGrid = p.grid
				var recs := HomeFurnish.make(g, p.style, p.seed)
				n += 1
				if not recs.any(func(f: Dictionary) -> bool: return 'shower' in f.id or 'bathtub' in f.id or f.id == 'ofuro'):
					_add(fails, t + ' sin ducha', st)
				_tight(g, recs, t, st, fails)
				for r: Dictionary in g.rooms:
					var ids := []
					var used := 0.0
					for f: Dictionary in recs:
						if absf(float(f.y) - g.floor_y(r.l)) < g.h + 0.05 and float(f.y) > g.floor_y(r.l) - 0.05 and Vector2i(floori(f.x - g.x0), floori(f.z - g.z0)) in r.cells:
							ids.append(f.id)
							if Models.furn_box(f.id).position.y < 0.5 and Models.furn_box(f.id).size.y > 0.06:
								used += Models.furn_box(f.id).size.x * Models.furn_box(f.id).size.z
					for alt: Array in NEED.get(r.k, []):
						if not ids.any(func(i: String) -> bool: return alt.any(func(a: String) -> bool: return a in i)):
							_add(fails, "%s/%s sin %s" % [t, r.k, alt[0]], st)
					if r.cells.size() >= 12 and not r.k in ["garage", "hall", "closet", "dojo"] and used / r.cells.size() < 0.13:
						_add(fails, "%s/%s vacio (%d m2, %d%%)" % [t, r.k, r.cells.size(), int(100 * used / r.cells.size())], st)
	var keys := fails.keys()
	keys.sort()
	for k: String in keys: print("#", k, " ", fails[k])
	print("#revisadas ", n, " problemas ", fails.size())
	get_tree().quit()
func _add(f: Dictionary, k: String, st: String) -> void:
	if not f.has(k): f[k] = []
	if not st in f[k]: f[k].append(st)


## Con lo que quedo puesto (sin confiar en el que lo puso): muebles encimados, alfombras pisadas y puertas o muebles a los que no se llega.
func _tight(g: HomeGrid, recs: Array, t: String, st: String, fails: Dictionary) -> void:
	for r: Dictionary in g.rooms:
		var f := HomeFurnish.new()
		f.g = g
		f.s = HomeFurnish.SETS.nordic
		f._begin(r)
		f._body -= 0.002      # las posiciones se guardan redondeadas al milimetro: justo en el borde de una celda daba distinto que al amueblar
		var doors := f.ways.size()
		var mine := []
		for e: Dictionary in recs:
			var a := HomeFurnish.box_of(e.id)
			var lo: float = float(e.y) - f.y + a.position.y
			if lo > -0.1 and lo < g.h and Vector2i(floori(e.x - g.x0), floori(e.z - g.z0)) in r.cells:
				mine.append([e, HomeFurnish.rect(e.id, e.x, e.z, e.rot), lo, lo + a.size.y])
		for i in mine.size():
			var a: Array = mine[i]
			if a[2] < 1.6 and a[3] > 0.12:
				f._mark(f._map, a[1])
			for j in i:
				var b: Array = mine[j]
				if a[2] > 0.02 and not HomeSets.tops(b[0].id).is_empty() and (b[1] as Rect2).grow(0.05).has_point((a[1] as Rect2).get_center()) or b[2] > 0.02 and not HomeSets.tops(a[0].id).is_empty() and (a[1] as Rect2).grow(0.05).has_point((b[1] as Rect2).get_center()):
					continue      # apoyado en ese mueble
				var both: Rect2 = (a[1] as Rect2).intersection(b[1])
				var hit: float = minf(both.size.x, both.size.y)
				var flat_a: bool = a[3] - a[2] < 0.06 and a[2] < 0.05
				var flat_b: bool = b[3] - b[2] < 0.06 and b[2] < 0.05
				if hit > 0.04 and flat_a and flat_b:
					_add(fails, "%s/%s alfombras pisadas %s+%s" % [t, r.k, a[0].id, b[0].id], st)
				elif hit > 0.05 and not flat_a and not flat_b and minf(a[3], b[3]) - maxf(a[2], b[2]) > 0.05:
					_add(fails, "%s/%s encimados %s+%s" % [t, r.k, a[0].id, b[0].id], st)
		if doors > 1 and not f._walkable(f._map):
			_add(fails, "%s/%s piso %d: no se pasa" % [t, r.k, r.l], st)
			if OS.has_environment("VER"):
				print("  ", t, " ", st, " ", r.rect, " ", mine.filter(func(e: Array) -> bool: return e[2] < 1.6 and e[3] > 0.12).map(func(e: Array) -> String: return "%s@%.2f,%.2f,%.2f:%s-%s" % [e[0].id, e[0].x, e[0].y - f.y, e[0].z, (e[1] as Rect2).position, (e[1] as Rect2).end]), " puertas ", f.ways)
