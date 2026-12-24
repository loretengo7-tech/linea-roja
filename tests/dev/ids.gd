extends Node
## Revisa que los muebles nombrados en los centros comerciales existan y que cada local tenga plano.
func _ready() -> void:
	var bad := {}
	ShibuyaPlan.ensure()
	var all: Array = ShibuyaPlan.wards["akihabara"].data.venues + ShibuyaPlan.wards["tokio"].data.venues
	for v: Dictionary in all:
		var p := ShibShops.plan(v)
		var tri := {}
		var sum := 0
		for q: Array in p.base:
			if Models.has_furn(q[0]):
				var c := 0
				for sf: Array in Models.furn_data(q[0]):
					c += (sf[5] as PackedInt32Array).size() / 3
				tri[q[0]] = int(tri.get(q[0], 0)) + c
				sum += c
		if v.tema == "mall" or v.tema == "donki":
			var ks := tri.keys()
			ks.sort_custom(func(a: String, b: String) -> bool: return tri[a] > tri[b])
			print("#TRI ", v.nombre, " ", sum, " ", ks.slice(0, 22).map(func(k: String) -> String: return "%s %dk" % [k, tri[k] / 1000]))
		for q: Array in p.base:
			if not Models.has_furn(q[0]):
				bad[q[0]] = v.nombre
		if v.tema in ["mall", "componentes", "gamer", "kebab", "trenes", "recuerdos", "dagashi"]:
			print("#", v.nombre, " ", v.tema, " muebles ", p.base.size(), " personal ", p.staff.size(), " clientes ", p.guests.size(), " usos ", p["do"].size(), " ", v.x, " ", v.z)
	print("#faltan ", bad)
	get_tree().quit()
