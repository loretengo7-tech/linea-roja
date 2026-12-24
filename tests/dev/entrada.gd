extends Node
## Muebles de cada local que quedan en el paso de la puerta (franja de 1,4 m por 2,2 m adentro).
func _ready() -> void:
	CityPlan.ensure()
	for v: Dictionary in CityPlan.venues.values():
		var pl := InteriorPlans.shop(v)
		for wl: Array in pl.walls:
			if absf(float(wl[1])) < 0.05 and absf(float(wl[3])) < 0.05:
				for o: Array in wl[4]:
					if not o[2] in ["slide", "door", "front", "gap"]: continue
					var x: float = minf(wl[0], wl[2]) + float(o[0]) if wl[0] <= wl[2] else float(wl[0]) - float(o[0])
					var way := Rect2(x - 0.62, 0.05, 1.24, 2.0)
					for f: Dictionary in Interior.to_records(pl.base):
						var a := Models.furn_box(f.id)
						if a.size.y < 0.12 or float(f.get("y", 0.0)) + a.position.y > 1.9: continue
						var r := HomeFurnish.rect(f.id, f.x, f.z, f.rot)
						if r.intersects(way): print(v.id, " ", v.name, " ", f.id, " ", r.position.snapped(Vector2.ONE * 0.01), r.size.snapped(Vector2.ONE * 0.01), " alto ", a.size.y, " puerta ", x)
	get_tree().quit()
