extends Node
## Revisa que los muebles nombrados en los centros comerciales existan y que cada local tenga plano.
func _ready() -> void:
	var bad := {}
	ShibuyaPlan.ensure()
	var all: Array = ShibuyaPlan.wards["akihabara"].data.venues + ShibuyaPlan.wards["tokio"].data.venues
	for v: Dictionary in all:
		var p := ShibShops.plan(v)
		for q: Array in p.base:
			if not Models.has_furn(q[0]):
				bad[q[0]] = v.nombre
		if v.tema in ["mall", "componentes", "gamer", "kebab", "trenes", "recuerdos", "dagashi"]:
			print("#", v.nombre, " ", v.tema, " muebles ", p.base.size(), " personal ", p.staff.size(), " clientes ", p.guests.size(), " usos ", p["do"].size(), " ", v.x, " ", v.z)
	print("#faltan ", bad)
	get_tree().quit()
