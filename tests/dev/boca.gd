extends Node
func _ready() -> void:
	Pais.ensure()
	for i in Pais.nodos.size():
		var n: Array = Pais.nodos[i]
		if n[3] in ["boca/boca", "muelle/muelle"]:
			for t in Pais.tramos:
				if t.a == i or t.b == i:
					var l := []
					for k in 8:
						l.append(Pais.pts[t.i0 + k] if t.a == i else Pais.pts[t.i1 - k])
					print(n, " tramo ", t.n, " largo ", Pais.largo[t.i1], " otro ", Pais.nodos[t.b if t.a == i else t.a], "\n   ", l)
					var f: Vector3 = ((l[4] - l[0]) * Vector3(1, 0, 1)).normalized()
					var s := ""
					for d in range(-40, 45, 5):
						var q: Vector3 = l[0] + f * d * 5.0
						s += "%d:%.1f/%.1f " % [d * 5, Pais.raw(q.x, q.z), Pais.height(q.x, q.z)]
					print("   perfil (- = hacia Neon) ", s)
	var c := [Vector2(2156, 548), Vector2(2350, 0), Vector2(2200, -1500), Vector2(900, -3300), Vector2(320, -4480)]
	var s := ""
	for i in 4:
		for k in 8:
			var q: Vector2 = c[i].lerp(c[i + 1], k / 8.0)
			s += "(%d,%d) %.0f  " % [q.x, q.y, Pais.raw(q.x, q.y) if not Pais.en_neon(q.x, q.y) else Terrain.height(q.x, q.y)]
	print(s)
	c = [Vector2(2180, 670), Vector2(2600, 500), Vector2(2760, -800), Vector2(2600, -2600), Vector2(2304, -4544)]
	s = ""
	for i in 4:
		for k in 8:
			var q: Vector2 = c[i].lerp(c[i + 1], k / 8.0)
			s += "(%d,%d) %.0f  " % [q.x, q.y, Pais.raw(q.x, q.y) if not Pais.en_neon(q.x, q.y) else Terrain.height(q.x, q.y)]
	print(s)
	get_tree().quit()
