extends Node
## Revisa sin pantalla que todas las viviendas queden bien amuebladas: lo imprescindible por ambiente y cuanto queda vacio.
const NEED := {"living": [["sofa", "loveseat", "futon"]], "bed": [["bed", "futon"]], "kid": [["bed", "crib", "bunk"]], "kitchen": [["stove", "range", "tall_"], ["fridge"], ["sink"]], "bath": [["toilet"]], "studio": [["bed", "futon", "sofa"]]}
func _ready() -> void:
	var fails := {}
	var n := 0
	for t: String in HomePlans.P:
		for st: String in ["nordic", "japandi", "industrial", "luxe", "classic", "neon", "coastal", "cabin", "boho"]:
			for sd in 2:
				var p := HomePlans.plan(t, st, sd + 1)
				var g: HomeGrid = p.grid
				var recs := HomeFurnish.make(g, p.style, p.seed)
				n += 1
				if not recs.any(func(f: Dictionary) -> bool: return 'shower' in f.id or 'bathtub' in f.id or f.id == 'ofuro'):
					_add(fails, t + ' sin ducha', st)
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
					if r.cells.size() >= 12 and not r.k in ["garage", "hall", "closet"] and used / r.cells.size() < 0.13:
						_add(fails, "%s/%s vacio (%d m2, %d%%)" % [t, r.k, r.cells.size(), int(100 * used / r.cells.size())], st)
	var keys := fails.keys()
	keys.sort()
	for k: String in keys: print("#", k, " ", fails[k])
	print("#revisadas ", n, " problemas ", fails.size())
	get_tree().quit()
func _add(f: Dictionary, k: String, st: String) -> void:
	if not f.has(k): f[k] = []
	if not st in f[k]: f[k].append(st)
