extends Node
func _ready() -> void:
	ShibuyaPlan.ensure()
	var w: Ward = ShibuyaPlan.wards["yotsuya"]
	print("suelo ", w.height(-280, -410), " ", w.height(-280, -418), " org ", w.origin)
	Pais.ensure()
	var o := w.origin
	# contra cada lugar: el suelo del pais pegado al borde no puede saltar respecto de dos metros mas afuera
	for id: String in ShibuyaPlan.wards:
		var q: Variant = null
		var wo: Ward = ShibuyaPlan.wards[id]
		for pl in (Pais.placas.values() if Pais.placas is Dictionary else Pais.placas):
			if pl.r.has_point(Vector2(wo.origin.x, wo.origin.z)): q = pl
		if q == null: print(id, " sin placa"); continue
		var r: Rect2 = q.r
		var mal := 0
		var peor := 0.0
		var donde := Vector2.ZERO
		for i in int((r.size.x + r.size.y) * 2.0 / 4.0):
			var u := i * 4.0
			var pt: Vector2; var f: Vector2
			if u < r.size.x: pt = Vector2(r.position.x + u, r.position.y); f = Vector2(0, -1)
			elif u < r.size.x * 2: pt = Vector2(r.position.x + u - r.size.x, r.end.y); f = Vector2(0, 1)
			elif u < r.size.x * 2 + r.size.y: pt = Vector2(r.position.x, r.position.y + u - r.size.x * 2); f = Vector2(-1, 0)
			else: pt = Vector2(r.end.x, r.position.y + u - r.size.x * 2 - r.size.y); f = Vector2(1, 0)
			var h0 := Pais.height(pt.x, pt.y)
			var h1 := Pais.height(pt.x + f.x * 2, pt.y + f.y * 2)
			if absf(h0 - h1) > 1.3:
				mal += 1
				if absf(h0 - h1) > absf(peor): peor = h0 - h1; donde = pt - Vector2(wo.origin.x, wo.origin.z)
		print("BORDE ", id, " saltos ", mal, " peor ", snappedf(peor, 0.01), " en ", donde)
	get_tree().quit()
