extends Node
## Hornea la multitud liviana: malla unica por persona (cuerpo, cara y pelo) y los huesos de cada accion en una textura.
## Uso: godot --headless --path . tests/dev/bake_people.tscn

const CLIPS := [["walk", 24], ["walk_fast", 24], ["idle", 24], ["phone", 24], ["walk+umbrella", 24], ["photo", 24], ["idle+umbrella", 24], ["talk", 24], ["u_knock", 24], ["u_up", 24], ["u_sprint", 24], ["walk+valija", 24], ["idle+valija", 24]]
## GENTE=anime hornea la del estilo anime (tools/gente_anime.py); sin eso, la realista (correr con ESTILO=realista).
static var OUT := "res://assets/anime/gente/" if OS.get_environment("GENTE") == "anime" else "res://assets/shibuya/gente/"

func _ready() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(OUT + "gente.json"))
	var res := ShibPack.new()
	var rows: Array = []                 # filas de la textura: una por persona, accion y cuadro
	var info: Array = []
	var bones := 0
	for i in list.size():
		var e: Dictionary = list[i]
		var h := Human.create(look_of(e))
		add_child(h)
		var sk := h.skeleton
		var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "b": PackedFloat32Array(), "w": PackedFloat32Array()}
		var near := PackedInt32Array()
		var hair0 := 0
		var used: Array = []             # huesos que de verdad mueven algo
		var binds: Dictionary = {}
		var cut: Array = []              # triangulos que de lejos no van (pestanas, brillo de los ojos)
		for z: Array in pieces(h, e):
			var kind: String = z[0]
			if true:
				var a: Array = z[1]
				var uv: Array = z[4]
				var o: int = st.v.size()
				var per: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
				for k in a[Mesh.ARRAY_VERTEX].size():
					st.v.append(a[Mesh.ARRAY_VERTEX][k])
					st.n.append(a[Mesh.ARRAY_NORMAL][k])
					st.u.append(uv[0] + (a[Mesh.ARRAY_TEX_UV][k] as Vector2).clamp(Vector2(0.004, 0.004), Vector2(0.996, 0.996)) * uv[1])
					var bw: Array = []
					for q in per:
						bw.append([a[Mesh.ARRAY_WEIGHTS][k * per + q], a[Mesh.ARRAY_BONES][k * per + q]])
					bw.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
					var tot: float = bw[0][0] + bw[1][0]
					for q in 2:
						var bi: int = bw[q][1]
						var nm: String = z[2][bi]
						if not nm in used:
							used.append(nm)
							binds[nm] = z[3][bi]
						st.b.append(used.find(nm))
						st.w.append(bw[q][0] / tot)
				if kind == "Hair":
					hair0 = near.size()
				for k: int in a[Mesh.ARRAY_INDEX]:
					near.append(o + k)
				if e.has("body") and kind == "Body":
					for k: int in a[Mesh.ARRAY_INDEX]:
						if roundi(a[Mesh.ARRAY_COLOR][k].r * 8.0) in [6, 8]:
							cut.append(o + k)
		bones = maxi(bones, used.size())
		# Cuadros de cada accion
		var base := rows.size()
		var hand: Array = []
		var agarra: Array = [Vector3.INF, Vector3.INF]
		for c: Array in CLIPS:
			var nm0: String = c[0].get_slice("+", 0)
			var arm := {}
			var lleva: bool = c[0].ends_with("+valija")      # la mano izquierda va en la manija de la valija, atras al andar y al costado parado
			var dedos := {}
			if lleva:
				h.anim.play("umbrella", 0.0)
				h.anim.seek(0.4, true)
				for b in sk.get_bone_count():
					if sk.get_bone_name(b).begins_with("Bip01 L Finger"): dedos[b] = sk.get_bone_pose_rotation(b)
			elif "+" in c[0]:                      # camina con una accion y lleva el brazo de otra
				h.anim.play(c[0].get_slice("+", 1), 0.0)
				h.anim.seek(0.4, true)
				for b in sk.get_bone_count():
					if sk.get_bone_name(b).begins_with("Bip01 L ") and not sk.get_bone_name(b).contains("Thigh") and not sk.get_bone_name(b).contains("Calf") and not sk.get_bone_name(b).contains("Foot") and not sk.get_bone_name(b).contains("Toe"):
						arm[b] = sk.get_bone_pose_rotation(b)
			var an := h.anim.get_animation(nm0)
			h.anim.play(nm0, 0.0)
			for f in int(c[1]) + 1:            # el ultimo repite al primero: la placa interpola entre filas
				h.anim.seek(an.length * (minf(f / float(c[1]), 0.999) if nm0 in ["u_knock", "u_up"] else (f % int(c[1])) / float(c[1])), true)      # las de una sola vez terminan en su ultima pose
				for b: int in arm:
					sk.set_bone_pose_rotation(b, arm[b])
				if lleva:
					for b: int in dedos: sk.set_bone_pose_rotation(b, dedos[b])
					agarra[1 if nm0 == "idle" else 0] = _agarra(sk, nm0 == "idle", agarra[1 if nm0 == "idle" else 0])
				if c[0] == "walk+umbrella" and f == 0:
					var q := sk.get_bone_global_pose(sk.find_bone("Bip01 L Hand")).origin
					hand = [-q.x, q.y, -q.z]
				var row := PackedFloat32Array()
				for nm: String in used:
					var t: Transform3D = sk.get_bone_global_pose(sk.find_bone(nm)) * (binds[nm] as Transform3D)
					for r in 3:
						row.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])
				rows.append(row)
		# Malla cercana y su version de lejos
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = st.v
		arr[Mesh.ARRAY_NORMAL] = st.n
		arr[Mesh.ARRAY_TEX_UV] = st.u
		var cus := PackedFloat32Array()
		for k in st.v.size():
			cus.append_array([st.b[k * 2], st.b[k * 2 + 1], st.w[k * 2], st.w[k * 2 + 1]])
		arr[Mesh.ARRAY_CUSTOM0] = cus
		arr[Mesh.ARRAY_INDEX] = near
		var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		var im := ImporterMesh.new()
		var body := arr.duplicate()
		body[Mesh.ARRAY_INDEX] = near.slice(0, hair0) if hair0 > 0 else near
		if e.has("body"):
			var no := {}
			for k: int in cut: no[k] = true
			var keep := PackedInt32Array()
			for q in range(0, near.size(), 3):
				if not no.has(near[q]): keep.append_array(near.slice(q, q + 3))
			body[Mesh.ARRAY_INDEX] = keep
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, body, [], {}, null, "", fmt)
		im.generate_lods(60.0, 25.0, [])
		var far: PackedInt32Array = body[Mesh.ARRAY_INDEX]
		for q in im.get_surface_lod_count(0):
			var ix := im.get_surface_lod_indices(0, q)
			if ix.size() / 3 >= (520 if e.has("body") else 260):
				far = ix
		var hair := near.slice(hair0) if hair0 > 0 and not e.has("body") else PackedInt32Array()
		# De lejos el pelo largo se nota en la silueta: queda uno de cada tres mechones
		for q in range(0, hair.size() - 5, 18):
			for r in 6:
				far.append(hair[q + r])
		var map := {}
		var sm := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedFloat32Array(), "i": PackedInt32Array()}
		for k: int in far:
			if not map.has(k):
				map[k] = sm.v.size()
				sm.v.append(st.v[k]); sm.n.append(st.n[k]); sm.u.append(st.u[k]); sm.c.append_array(cus.slice(k * 4, k * 4 + 4))
			sm.i.append(map[k])
		var fa := []
		fa.resize(Mesh.ARRAY_MAX)
		fa[Mesh.ARRAY_VERTEX] = sm.v; fa[Mesh.ARRAY_NORMAL] = sm.n; fa[Mesh.ARRAY_TEX_UV] = sm.u; fa[Mesh.ARRAY_CUSTOM0] = sm.c; fa[Mesh.ARRAY_INDEX] = sm.i
		var mf := ArrayMesh.new()
		mf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa, [], {}, fmt)
		res.parts["cerca_%d" % i] = m
		res.parts["lejos_%d" % i] = mf
		info.append({"base": base, "sex": e.sex, "walk": h.gait.walk, "walk_fast": h.gait.walk_fast, "stride": h.anim.get_animation("walk").length * h.gait.walk, "stride_fast": h.anim.get_animation("walk_fast").length * h.gait.walk_fast, "hand": hand, "valija": agarra.map(func(q: Vector3) -> Array: return [-q.x, q.y, -q.z]), "k": (h.get_node("Pivot") as Node3D).scale.y})
		print(i, " ", e.outfit, " tri ", near.size() / 3, " / ", far.size() / 3, " verts ", st.v.size(), " / ", sm.v.size(), " huesos ", used.size(), " paso ", info[i].stride)
		h.queue_free()
	var w := bones * 3
	var img := Image.create_empty(w, rows.size(), false, Image.FORMAT_RGBAH)
	for y in rows.size():
		for x in rows[y].size() / 4:
			img.set_pixel(x, y, Color(rows[y][x * 4], rows[y][x * 4 + 1], rows[y][x * 4 + 2], rows[y][x * 4 + 3]))
	res.parts["huesos"] = ImageTexture.create_from_image(img)
	print("huesos ", img.get_size(), " ", img.get_data().size() / 1024, " KB")
	ResourceSaver.save(res, OUT + "gente.res", ResourceSaver.FLAG_COMPRESS)
	var f := FileAccess.open(OUT + "acciones.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"clips": CLIPS, "gente": info}, " "))
	print("listo")
	get_tree().quit()


## Lleva el brazo izquierdo hasta la manija y la deja quieta en `fijo` durante toda la accion (INF: la elige). Devuelve donde agarra.
static func _agarra(sk: Skeleton3D, parado: bool, fijo: Vector3) -> Vector3:
	var iu := sk.find_bone("Bip01 L UpperArm")
	var ifo := sk.find_bone("Bip01 L Forearm")
	var ih := sk.find_bone("Bip01 L Hand")
	var u := sk.get_bone_global_pose(iu)
	var fo := sk.get_bone_global_pose(ifo)
	var ha := sk.get_bone_global_pose(ih)
	var l1 := u.origin.distance_to(fo.origin)
	var l2 := fo.origin.distance_to(ha.origin)
	var palma := 0.085                # de la muñeca al hueco de la mano cerrada
	var dir := (Vector3(0.30, -0.90, 0.22) if parado else Vector3(0.16, -0.80, -0.50)).normalized()
	if not fijo.is_finite(): fijo = u.origin + dir * ((l1 + l2) * (0.90 if parado else 0.96) + palma)
	var at := fijo - (fijo - u.origin).normalized() * palma
	var d := at - u.origin
	var l := clampf(d.length(), 0.1, (l1 + l2) * 0.995)
	d = d.normalized()
	var ca := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var polo := Vector3(0.25, 0.0, -1.0)      # el codo apunta para atras
	polo = (polo - d * polo.dot(d)).normalized()
	var codo := u.origin + (d * ca + polo * sqrt(1.0 - ca * ca)) * l1
	var q1 := Quaternion((fo.origin - u.origin).normalized(), (codo - u.origin).normalized())
	sk.set_bone_global_pose(iu, Transform3D(Basis(q1) * u.basis, u.origin))
	var q2 := Quaternion((ha.origin - fo.origin).normalized(), (at - codo).normalized())
	sk.set_bone_global_pose(ifo, Transform3D(Basis(q2) * fo.basis, codo))
	# la mano sigue al antebrazo y gira para que la palma mire hacia atras y los dedos cierren sobre la barra
	var b := Basis(q2) * ha.basis
	var eje := (fijo - at).normalized()
	b = Basis(Quaternion((b * (ha.basis.inverse() * (ha.origin - fo.origin).normalized())).normalized(), eje)) * b
	b = Basis(eje, float(OS.get_environment("GIRO")) if OS.has_environment("GIRO") else -1.35) * b
	sk.set_bone_global_pose(ih, Transform3D(b, at))
	return fijo


## Piezas de la persona listas para hornear: [arreglos, huesos (nombre), poses de enlace, UV]. El pelo anime va rigido con la cabeza.
static func pieces(h: Human, e: Dictionary) -> Array:
	var o := []
	var sk := h.skeleton
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		var kind := String(mi.name).get_slice("_", 0)
		var far := String(mi.name).ends_with("LOD1")
		if not far and (e.has("body") or kind != "Hair" or e.hair == ""):
			continue
		var uv: Array = {"Body": [Vector2(0, 0), Vector2(2.0 / 3.0, 1)], "Head": [Vector2(2.0 / 3.0, 0), Vector2(1.0 / 3.0, 0.5)], "Hair": [Vector2(2.0 / 3.0, 0.5), Vector2(1.0 / 3.0, 0.5)]}[kind]
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var names: Array[String] = []
			var bind: Array[Transform3D] = []
			if mi.skin:
				for bi in mi.skin.get_bind_count():
					names.append(String(mi.skin.get_bind_name(bi)) if mi.skin.get_bind_name(bi) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(bi)))
					bind.append(mi.skin.get_bind_pose(bi))
			else:
				names = ["Bip01 Head"]
				bind = [sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).affine_inverse()]
				var t := sk.get_bone_global_rest(sk.find_bone("Bip01 Head")) * mi.transform
				var b := PackedInt32Array()
				var w := PackedFloat32Array()
				for k in a[Mesh.ARRAY_VERTEX].size():
					a[Mesh.ARRAY_VERTEX][k] = t * a[Mesh.ARRAY_VERTEX][k]
					a[Mesh.ARRAY_NORMAL][k] = (t.basis * a[Mesh.ARRAY_NORMAL][k]).normalized()
					b.append_array([0, 0, 0, 0])
					w.append_array([1.0, 0.0, 0.0, 0.0])
				a[Mesh.ARRAY_BONES] = b
				a[Mesh.ARRAY_WEIGHTS] = w
			o.append([kind, a, names, bind, uv])
	return o


static func look_of(e: Dictionary) -> Dictionary:
	var l := Look.default_look(e.sex)
	if e.has("body"):
		l.merge({"a_body": e.body, "a_hair": e.hair, "a_de": l.outfit}, true)
	else:
		l.outfit = e.outfit
		l.face = Look.faces(e.sex).find(e.face)
	return l
