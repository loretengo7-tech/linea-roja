extends Node
## Mide el contorno de cada cuerpo anime (torso y falda, sin brazos) para que las manos no lo atraviesen -> data/life/perfiles.json
## cuerpo -> por altura, cada 6 cm desde 12 cm arriba de Spine2 hacia abajo: [medio ancho, adelante, atras], en metros de un cuerpo de escala 1
func _ready() -> void:
	var out := {}
	for f in DirAccess.get_files_at("res://assets/anime"):
		if not f.begins_with("cara_") or not f.ends_with(".glb"):
			continue
		var b := f.trim_prefix("cara_").trim_suffix(".glb")
		var l := Look.default_look(b.left(1))
		l["a_body"] = b
		l["a_de"] = l.outfit
		var h := Human.create(l)
		add_child(h)
		var sk := h.skeleton
		var o := sk.get_bone_global_rest(sk.find_bone("Bip01 Spine2")).origin
		var k := sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).origin.y / 1.45
		var p := []
		for i in 12:
			p.append([0.0, 0.0, 0.0])
		var n := 0
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null:
				continue
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				if a[Mesh.ARRAY_BONES] == null:
					continue
				var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var q := bo.size() / v.size()
				for i in v.size():
					var best := 0
					for j in q:
						if w[i * q + j] > w[i * q + best]:
							best = j
					var nb := bo[i * q + best]
					var nom := mi.skin.get_bind_name(nb)
					var hueso := sk.find_bone(nom) if nom != &"" else mi.skin.get_bind_bone(nb)
					var nn := sk.get_bone_name(hueso)
					if nn.contains("Arm") or nn.contains("arm") or nn.contains("Hand") or nn.contains("Finger") or nn.contains("Clavicle") or nn.contains("Head") or nn.contains("Neck"):
						continue
					var x := sk.get_bone_global_rest(hueso) * (mi.skin.get_bind_pose(nb) * v[i]) - o
					var fila := int(floorf((0.12 * k - x.y) / (0.06 * k)))
					if fila < 0 or fila > 11:
						continue
					n += 1
					p[fila][0] = snappedf(maxf(p[fila][0], absf(x.x) / k), 0.001)
					p[fila][1] = snappedf(maxf(p[fila][1], x.z / k), 0.001)
					p[fila][2] = snappedf(maxf(p[fila][2], -x.z / k), 0.001)
		out[b] = p
		print(b, " ", n, " ", p)
		h.queue_free()
	FileAccess.open("res://data/life/perfiles.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()
