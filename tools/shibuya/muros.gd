extends SceneTree
## Saca de las mallas de cada barrio todas las paredes, para que tools/shibuya/relieves.py les ponga balcones, toldos y aires.
## Uso: godot --headless --path . -s tools/shibuya/muros.gd -- <carpeta> [barrio ...]
## Por cuadro: 4 vertices (12), 4 UV (8), ancho y alto, semilla (4), color (4), normal (3), foto real (1) = 34 numeros.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for z: String in a.slice(1):
		var p: ShibPack = load("res://assets/%s/mallas.res" % z)
		for extra: String in ["despejado", "rayas"]:
			if ResourceLoader.exists("res://assets/%s/%s.res" % [z, extra]):
				p.parts.merge(load("res://assets/%s/%s.res" % [z, extra]).parts, true)
		var f := PackedFloat32Array()
		var otros := PackedFloat32Array()      # carteles y replicas: solo estorban
		for k: String in p.parts:
			var tipo := k.get_slice("_", 0)
			if not tipo in ["edif", "cartel", "replica", "anim"]:
				continue
			var m: ArrayMesh = p.parts[k]
			for s in m.get_surface_count():
				var r := m.surface_get_arrays(s)
				var v: PackedVector3Array = r[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = r[Mesh.ARRAY_INDEX]
				if tipo != "edif":
					for i in range(0, ix.size(), 3):
						for j in 3: otros.append_array([v[ix[i + j]].x, v[ix[i + j]].y, v[ix[i + j]].z])
					continue
				var n: PackedVector3Array = r[Mesh.ARRAY_NORMAL]
				var uv: PackedVector2Array = r[Mesh.ARRAY_TEX_UV]
				var u2: PackedVector2Array = r[Mesh.ARRAY_TEX_UV2]
				var co: PackedColorArray = r[Mesh.ARRAY_COLOR]
				var c0: Variant = r[Mesh.ARRAY_CUSTOM0]
				var c1: Variant = r[Mesh.ARRAY_CUSTOM1]
				var e := 1.0 / 255.0 if c0 is PackedByteArray else 1.0
				for i in range(0, ix.size() - 5, 6):
					var q := [ix[i], ix[i + 1], ix[i + 2], -1]
					for j in range(i + 3, i + 6):
						if not ix[j] in q: q[3] = ix[j]
					var b: int = q[0]
					if q[3] < 0 or absf(n[b].y) > 0.3: continue
					for w: int in q: f.append_array([v[w].x, v[w].y, v[w].z])
					for w: int in q: f.append_array([uv[w].x, uv[w].y])
					f.append_array([u2[b].x, u2[b].y, c0[b * 4] * e, c0[b * 4 + 1] * e, c0[b * 4 + 2] * e, c0[b * 4 + 3] * e, co[b].r, co[b].g, co[b].b, co[b].a, n[b].x, n[b].y, n[b].z, 0.0 if c1 == null or c1.is_empty() or not c1 is PackedFloat32Array else c1[b * (c1.size() / v.size())]])
		FileAccess.open("%s/%s.muros" % [a[0], z], FileAccess.WRITE).store_buffer(f.to_byte_array())
		FileAccess.open("%s/%s.otros" % [a[0], z], FileAccess.WRITE).store_buffer(otros.to_byte_array())
		print("#", z, " ", f.size() / 34, " paredes, ", otros.size() / 9, " triangulos de carteles")
	quit()
