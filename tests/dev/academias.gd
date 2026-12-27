extends Node
## Comprueba las acciones de mostrador en todos los barrios que tengan librería.


func _ready() -> void:
	var total := 0
	var mal := 0
	for zona in DirAccess.get_directories_at("res://assets"):
		var path := "res://assets/%s/plano.json" % zona
		if not FileAccess.file_exists(path):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for v: Dictionary in data.get("venues", []):
			if v.get("tema") != "libros":
				continue
			var plan := ShibShops.plan(v)
			var compra := Vector2.INF
			var curso := Vector2.INF
			for a: Array in plan.do:
				if a[0] == "shop" and "book" in a[4].stock:
					compra = Vector2(a[1], a[2])
				if a[0] == "academy" and a[4].sede == v.nombre:
					curso = Vector2(a[1], a[2])
			if not compra.is_finite() or curso != compra:
				printerr("FALLA ", zona, " ", v.nombre)
				mal += 1
			total += 1
	print("RESULTADO academias: %d bien, %d mal" % [total - mal, mal])
	get_tree().quit(1 if mal or total == 0 else 0)
