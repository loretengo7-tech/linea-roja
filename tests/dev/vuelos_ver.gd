extends Node
## Altura libre bajo fuselaje y alas en todas las rutas, y en los aviones que salen y llegan de cada aeropuerto.
func _ready() -> void:
	Pais.ensure()
	var ids: Array = [""] + Aeropuerto.lista().map(func(s: Dictionary) -> String: return s.id)
	var malas := 0
	for a: String in ids:
		for b: String in ids:
			if a == b: continue
			var v := AirRide.trazar(a, b)
			var c: Curve3D = v.p
			var y: PackedFloat32Array = v.y
			var peor := INF
			var donde := 0.0
			var ps := Vector3.ZERO
			var s := 520.0
			while s < v.largo - 540.0:
				var p := c.sample_baked(s)
				var d := (c.sample_baked(minf(s + 10.0, v.largo)) - p).normalized()
				var k := clampf(s / 20.0, 0.0, y.size() - 1.001)
				var h := lerpf(y[int(k)], y[int(k) + 1], k - int(k))
				for l: float in [-18.0, 0.0, 18.0]:
					var q := p + Vector3(-d.z, 0, d.x) * l
					if ShibuyaPlan.here(q):
						var x := h - maxf(Pais.height(q.x, q.z), 0.0) - absf(l) * 0.35
						if x < peor:
							peor = x
							donde = s
							ps = q
				s += 10.0
			if peor < 0.0:
				malas += 1
				print("%s>%s %.0f m a %.0f de %.0f  %v" % [a, b, peor, donde, v.largo, ps.round()])
	print("RESULTADO vuelos: %d rutas, %d mal %d" % [ids.size() * (ids.size() - 1), malas])
	for s: Dictionary in Aeropuerto.lista():
		var m := Aeropuerto.marco(s)
		for lado: float in [-1.0, 1.0]:
			var peor := INF
			var en := 0.0
			for i in 200:
				var x := 285.0 + i * 10.0
				var h := m.origin.y + maxf(0.0, (x - 285.0) * 0.12)
				var q: Vector3 = m * Vector3(x * lado, 0, -Aeropuerto.PISTA_V)
				if ShibuyaPlan.here(q) and i > 6 and h - maxf(Pais.height(q.x, q.z), 0.0) < peor:
					peor = h - maxf(Pais.height(q.x, q.z), 0.0)
					en = x
			print("%s lado %d: %.0f m en %.0f" % [s.id, lado, peor, en])
	get_tree().quit(malas)
