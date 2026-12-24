extends Node
## Puntos de la autopista para sacar capturas: boca, medio y salida de cada tubo.
func _ready() -> void:
	ViaPlan.ensure()
	ShibuyaPlan.ensure()
	for id: String in ViaPlan.roads:
		var r: Dictionary = ViaPlan.roads[id]
		var o := []
		for u: float in [80.0, 170.0, 640.0, 700.0, r.len - 104.0, r.len - 70.0, r.len - 30.0]:
			var x := Expressway._at(r, clampf(u, 0.0, r.len))
			o.append("%d:(%.0f %.1f %.0f)" % [u, x[0].x, x[0].y, x[0].z])
		print(id, " ", r.len, " ", " ".join(o))
	get_tree().quit()
