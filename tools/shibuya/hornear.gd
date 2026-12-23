extends SceneTree
## Pasa <trabajo>/mallas.bin a assets/shibuya/mallas.res y copia el atlas, la luz y el plano.
## Uso: godot --headless --path . -s tools/shibuya/hornear.gd -- <trabajo>

func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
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
			if e.t == "cartel":
				for i in n:
					c[i].a *= 0.5
			else:
				a[Mesh.ARRAY_TEX_UV2] = b.slice(at, at + n * 8).to_vector2_array()
				at += n * 8
				a[Mesh.ARRAY_CUSTOM0] = b.slice(at, at + n * 4)
				at += n * 4
				flags = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = b.slice(at, at + int(e.i) * 4).to_int32_array()
		tris += int(e.i) / 3
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
		pack.parts[e.n] = m
	var err := ResourceSaver.save(pack, "res://assets/shibuya/mallas.res", ResourceSaver.FLAG_COMPRESS)
	for q in ["carteles.png", "luz.png", "plano.json"]:
		DirAccess.copy_absolute(dir + "/" + q, ProjectSettings.globalize_path("res://assets/shibuya/" + q))
	print("horneado ", pack.parts.size(), " piezas, ", tris, " triangulos, ", error_string(err))
	quit()
