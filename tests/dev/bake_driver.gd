extends Node
## Hornea conductores livianos (sentados al volante) para el transito: malla fija y la lamina de cada persona.
## Uso: godot --headless --path . tests/dev/bake_driver.tscn    Sale en assets/models/conductor_N.res
const WHO := [1, 3, 7, 10]

func _ready() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/shibuya/gente/gente.json"))
	for n in WHO.size():
		var e: Dictionary = list[WHO[n]]
		var l := Look.default_look(e.sex)
		l.outfit = e.outfit
		l.face = Look.faces(e.sex).find(e.face)
		var h := Human.create(l)
		add_child(h)
		var sk := h.skeleton
		h.anim.play("drive", 0.0)
		h.anim.seek(0.4, true)
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var uvs := PackedVector2Array()
		var ix := PackedInt32Array()
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			var kind := String(mi.name).get_slice("_", 0)
			if not (String(mi.name).ends_with("LOD1") or kind == "Hair" and e.hair != ""):
				continue
			var uv: Array = {"Body": [Vector2(0, 0), Vector2(2.0 / 3.0, 1)], "Head": [Vector2(2.0 / 3.0, 0), Vector2(1.0 / 3.0, 0.5)], "Hair": [Vector2(2.0 / 3.0, 0.5), Vector2(1.0 / 3.0, 0.5)]}[kind]
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var o := v.size()
				var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
				for k in a[Mesh.ARRAY_VERTEX].size():
					var p := Vector3.ZERO
					var q := Vector3.ZERO
					for b in per:
						var w: float = a[Mesh.ARRAY_WEIGHTS][k * per + b]
						if w <= 0.0:
							continue
						var bi: int = a[Mesh.ARRAY_BONES][k * per + b]
						var bone := sk.find_bone(mi.skin.get_bind_name(bi)) if mi.skin.get_bind_name(bi) != &"" else mi.skin.get_bind_bone(bi)
						var t := sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(bi)
						p += t * (a[Mesh.ARRAY_VERTEX][k] as Vector3) * w
						q += t.basis * (a[Mesh.ARRAY_NORMAL][k] as Vector3) * w
					var g := h.global_transform.affine_inverse() * sk.global_transform
					v.append(g * p)
					nn.append((g.basis * q).normalized())
					uvs.append(uv[0] + (a[Mesh.ARRAY_TEX_UV][k] as Vector2).clamp(Vector2(0.004, 0.004), Vector2(0.996, 0.996)) * uv[1])
				for k: int in a[Mesh.ARRAY_INDEX]:
					ix.append(o + k)
		var at := func(b: String) -> Vector3: return h.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Bip01 " + b)).origin
		print("#", n, " ", e.outfit, " pelvis ", at.call("Pelvis"), " cabeza ", at.call("Head"), " mano izq ", at.call("L Hand"), " der ", at.call("R Hand"), " pie ", at.call("L Foot"), " rodilla ", at.call("L Calf"))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = ix
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60.0, 25.0, [])
		var m := im.get_mesh()
		m.resource_name = str(WHO[n])
		var lo := v[0]
		var hi := v[0]
		for p in v:
			lo = lo.min(p)
			hi = hi.max(p)
		print("#   caja ", lo, " ", hi, " tri ", ix.size() / 3, " niveles ", im.get_surface_lod_count(0))
		ResourceSaver.save(m, "res://assets/models/conductor_%d.res" % n, ResourceSaver.FLAG_COMPRESS)
		h.queue_free()
	get_tree().quit()
