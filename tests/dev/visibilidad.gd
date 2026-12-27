extends Node3D
## Mide sólo la selección de celdas y materiales, sin contar el dibujo.
func _ready() -> void:
	CityPlan.ensure()
	ShibuyaPlan.use("shibuya")
	var barrio := Shibuya.new()
	add_child(barrio)
	barrio.build()
	var puntos := PackedVector3Array()
	for i in 100:
		puntos.append(ShibuyaPlan.at(i * 4 - 200, 0, 2))
	var muestras: Array[int] = []
	for vuelta in 31:
		var inicio := Time.get_ticks_usec()
		for p in puntos:
			barrio.sight(p)
		if vuelta > 0:
			muestras.append(Time.get_ticks_usec() - inicio)
	muestras.sort()
	print("100 posiciones, microsegundos: mediana ", muestras[15], ", máximo ", muestras[-1])
	get_tree().quit()
