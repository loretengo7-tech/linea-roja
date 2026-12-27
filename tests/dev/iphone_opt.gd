extends Node

func _ready() -> void:
	var pais := PaisMundo.new()
	Pais.ensure()
	var aire := AirRide.new()
	add_child(aire)
	aire._hacer_nubes()
	var cambios := 0
	for paso in 301:
		var p := Vector3(-16000 + paso * 115, 430, 16000 - paso * 123)
		var base := {}
		for j in 9:
			for i in 8:
				pais._elegir(Vector3i(i,j,5), Vector2(p.x, p.z), base)
		if base != pais._pedidos(p):
			return get_tree().quit(1)
		var antes := aire._celdas.duplicate()
		aire._actualizar_nubes(p, 0.5)
		for i in 46:
			var n := aire._nube_at[i]
			var xy := Vector2(n.x, n.z) - aire._celdas[i] * 4400.0 - Vector2.ONE * 2200.0
			var previa := Vector2(p.x + fposmod(n.x - p.x, 4400.0) - 2200.0, p.z + fposmod(n.z - p.z, 4400.0) - 2200.0)
			if previa.distance_to(xy) > 0.01:
				return get_tree().quit(2)
			cambios += int(antes[i] != aire._celdas[i])
	print("OPT OK 301 posiciones, cambios ", cambios, " de ", 301*46)
	pais.free()
	get_tree().quit()
