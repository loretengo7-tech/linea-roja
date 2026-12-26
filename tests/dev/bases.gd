extends Node
## Forma del pie de cada arbol: ancho del tronco en rebanadas desde el origen (un pie en punta o por encima de 0 se ve flotando)
func _ready() -> void:
	for id: String in Models.LEJOS_B.keys() + ["broad_a", "broad_b", "pine_a", "pine_b"]:
		var m: Mesh = Models.tree(id)[0]
		var r := {}
		for s in m.get_surface_count():
			var f := m.surface_get_arrays(s)
			var v: PackedVector3Array = f[0]
			for p in v:
				var k := snappedf(p.y, 0.25)
				if k <= 2.0:
					r[k] = maxf(r.get(k, 0.0), Vector2(p.x, p.z).length())
		var ks := r.keys()
		ks.sort()
		var t := ""
		for k: float in ks: t += " %.2f:%.2f" % [k, r[k]]
		printerr(id, " min ", snappedf(m.get_aabb().position.y, 0.01), " |", t)
	get_tree().quit()
