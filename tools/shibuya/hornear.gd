extends SceneTree
## Pasa <trabajo>/mallas.bin a assets/shibuya/mallas.res y copia el atlas, la luz y el plano.
## Uso: godot --headless --path . -s tools/shibuya/hornear.gd -- <salida> [zona]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0]
	var to := "res://assets/%s/" % (args[1] if args.size() > 1 else "shibuya")
	DirAccess.make_dir_recursive_absolute(to)
	var f := FileAccess.open(dir + "/mallas.bin", FileAccess.READ)
	var index: Array = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var pack: Resource = load("res://src/shibuya/shib_pack.gd").new()
	var tris := 0
	for e: Dictionary in index:
		var b := f.get_buffer(int(e.z)).decompress(int(e.r), FileAccess.COMPRESSION_DEFLATE)
		var n := int(e.v)
		if e.t == "solido":
			var s := ConcavePolygonShape3D.new()
			s.backface_collision = true      # las caras miran como las de dibujo: sin esto se atraviesa el piso
			s.set_faces(b.to_vector3_array())
			pack.parts[e.n] = s
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(0, n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = b.slice(n * 12, n * 24).to_vector3_array()
		var at := n * 24
		var flags := 0
		if e.t == "suelo":
			var k := b.slice(at, at + n * 4).to_float32_array()
			var uv := PackedVector2Array()
			uv.resize(n)
			for i in n:
				uv[i] = Vector2(k[i], 0)
			a[Mesh.ARRAY_TEX_UV] = uv
			at += n * 4
		else:
			a[Mesh.ARRAY_TEX_UV] = b.slice(at, at + n * 8).to_vector2_array()
			at += n * 8
			var c := b.slice(at, at + n * 16).to_color_array()
			at += n * 16
			if e.t in ["cartel", "replica", "anim"]:
				for i in n:
					c[i].a *= 0.5
			else:
				a[Mesh.ARRAY_TEX_UV2] = b.slice(at, at + n * 8).to_vector2_array()
				at += n * 8
				a[Mesh.ARRAY_CUSTOM0] = b.slice(at, at + n * 4)
				at += n * 4
				flags = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
				if e.has("f"):      # donde esta el dibujo de su fachada real
					a[Mesh.ARRAY_CUSTOM1] = b.slice(at, at + n * 8).to_float32_array()
					at += n * 8
					flags |= Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
			a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = b.slice(at, at + int(e.i) * 4).to_int32_array()
		tris += int(e.i) / 3
		var m := ArrayMesh.new()
		if e.t != "suelo":      # el suelo no se comprime: entre celdas quedarian rendijas de milimetros
			flags |= Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
			a[Mesh.ARRAY_TANGENT] = _tangents(a[Mesh.ARRAY_NORMAL])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
		pack.parts[e.n] = m
		if String(e.n).begins_with("edif"):
			pack.parts["sombra" + String(e.n).trim_prefix("edif")] = _shade(a)
	if FileAccess.file_exists(dir + "/vista.json"):
		var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/vista.json"))
		v.bits = Marshalls.base64_to_raw(v.bits)
		pack.parts["vista"] = v
	var err := ResourceSaver.save(pack, to + "mallas.res", ResourceSaver.FLAG_COMPRESS)
	for q in ["carteles.png", "luz.png", "plano.json", "fachadas.webp", "replicas.webp"]:
		if FileAccess.file_exists(dir + "/" + q):
			DirAccess.copy_absolute(dir + "/" + q, ProjectSettings.globalize_path(to + q))
	print("horneado ", pack.parts.size(), " piezas, ", tris, " triangulos, ", error_string(err))
	quit()


## Las mallas comprimidas guardan normal y tangente juntas: hace falta una tangente cualquiera, perpendicular.
static func _tangents(n: PackedVector3Array) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(n.size() * 4)
	for i in n.size():
		var t := Vector3(n[i].z, 0, -n[i].x)
		t = t.normalized() if t.length_squared() > 1e-6 else Vector3.RIGHT
		o[i * 4] = t.x; o[i * 4 + 1] = t.y; o[i * 4 + 2] = t.z; o[i * 4 + 3] = 1.0
	return o


## Lo que hace sombra: solo paredes, solo posiciones y soldadas. Se dibujan las caras de atras, asi que los techos no aportan.
static func _shade(a: Array) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var seen := {}
	var p := PackedVector3Array()
	var q := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if absf(n[ix[t]].y) > 0.35:
			continue
		for k in 3:
			var key := Vector3i((v[ix[t + k]] * 100.0).round())
			if not seen.has(key):
				seen[key] = p.size()
				p.append(v[ix[t + k]])
			q.append(seen[key])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_INDEX] = q
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return m
