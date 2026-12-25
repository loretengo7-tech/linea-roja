extends Node
## Lista de puntos de cada lugar para escribir la historia: rubros de locales, monumentos con su accion y punto de encuentro.
func _ready() -> void:
	ShibuyaPlan.ensure()
	Life.new_game(3, {"name": "A", "surname": "V", "look": Look.default_look()}, "libre")
	var o := {}
	for k: String in ShibuyaPlan.wards:
		var w: Ward = ShibuyaPlan.wards[k]
		var e := {"name": w.info.get("name", k), "meet": [snappedf(w.info.meet.x, 0.1), snappedf(w.info.meet.z, 0.1)] if w.info.has("meet") else [], "marks": [], "rubros": {}, "yatai": w.data.get("yatai", []).size()}
		for q: Array in ShibMarks.spots(w):
			var l: Vector3 = q[0] - w.origin
			e.marks.append([q[2], q[1], snappedf(l.x, 0.1), snappedf(l.y, 0.1), snappedf(l.z, 0.1)])
		for id: String in CityPlan.venues:
			var v: Dictionary = CityPlan.venues[id]
			if v.get("zone", "") == k:
				var t: String = str(v.raw.get("tema", "?"))
				e.rubros[t] = int(e.rubros.get(t, 0)) + 1
		o[k] = e
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(o))
	get_tree().quit()
