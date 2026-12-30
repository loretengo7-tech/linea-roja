extends SceneTree
## Donde hay cesped en cada barrio, para que crezca pasto de verdad cerca de la camara (src/world/hierba.gd). Lee las mallas horneadas, se queda con los
## triangulos de pasto que miran hacia arriba, los pasa a una grilla de medio metro y la guarda en assets/<barrio>/pasto.bin:
## {casillero de 8 m: 16 x 16 alturas de 16 bits; 0 = nada, negativo = jardin de grava con manchones}.
## Volver a correrlo si cambian las mallas del suelo: godot --headless --path . -s tools/shibuya/pasto.gd -- [barrio ...]
const PASTO := {4: 0, 14: 0, 22: 1}      ## tipo de suelo de shib_ground.gdshaderinc -> cesped parejo, o jardin de grava con manchones de pasto


func _init() -> void:
	ShibuyaPlan.ensure()
	var pide := OS.get_cmdline_user_args()
	for id: String in ShibuyaPlan.wards:
		if pide.size() > 0 and id not in pide or not ResourceLoader.exists("res://assets/%s/mallas.res" % id):
			continue
		var pack: Resource = load("res://assets/%s/mallas.res" % id)
		var c := {}      # casillero -> triangulos sueltos
		var metros := 0.0
		for k: String in pack.parts:
			if not k.begins_with("suelo"):
				continue
			var m: Mesh = pack.parts[k]
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
				for i in range(0, ix.size() - 2, 3):
					if roundi(u[ix[i]].x) in PASTO:
						metros += _corta(c, PASTO[roundi(u[ix[i]].x)], v[ix[i]], v[ix[i + 1]], v[ix[i + 2]])
		if metros < 20.0:
			print(id, " sin cesped")
			continue
		var f := FileAccess.open_compressed("res://assets/%s/pasto.bin" % id, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		f.store_var(c)
		f.close()
		print("%s %d m2 en %d casilleros, %d KB" % [id, metros, c.size(), FileAccess.get_file_as_bytes("res://assets/%s/pasto.bin" % id).size() / 1024])
	quit()


## Marca los puntos de una grilla de medio metro que caen adentro del triangulo, con su altura.
func _corta(c: Dictionary, cual: int, p: Vector3, q: Vector3, r: Vector3) -> float:
	var n := (q - p).cross(r - p)
	if absf(n.y) < n.length() * 0.75 or absf(n.y) < 0.02:      # paredones y astillas, no
		return 0.0
	var a := Vector2(p.x, p.z)
	var b := Vector2(q.x, q.z)
	var d := Vector2(r.x, r.z)
	var lo := a.min(b).min(d)
	var hi := a.max(b).max(d)
	for j in range(ceili(lo.y * 2.0 - 0.5), floori(hi.y * 2.0 - 0.5) + 1):
		for i in range(ceili(lo.x * 2.0 - 0.5), floori(hi.x * 2.0 - 0.5) + 1):
			var w := Vector2(i + 0.5, j + 0.5) * 0.5
			if not Geometry2D.point_is_inside_triangle(w, a, b, d):
				continue
			var k := Vector2i(floori(i / 16.0), floori(j / 16.0))
			if not c.has(k):
				var g := PackedByteArray()
				g.resize(512)
				c[k] = g
			var y := roundi((p.y - (n.x * (w.x - p.x) + n.z * (w.y - p.z)) / n.y) * 50.0)      # de a 2 cm
			c[k].encode_s16((posmod(j, 16) * 16 + posmod(i, 16)) * 2, (clampi(y, -8000, 8000) + 8001) * (1 if cual == 0 else -1))
	return absf(n.y) * 0.5
