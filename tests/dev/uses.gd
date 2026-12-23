extends Node3D
## Muestra a una persona usando muebles, uno por celda. -- salida.png "mueble:accion,mueble:accion..." [columnas]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l := a[1].split(",")
	var cols := int(a[2]) if a.size() > 2 else 4
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.28, 0.33)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.88)
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var fl := MeshInstance3D.new()
	fl.mesh = PlaneMesh.new()
	fl.mesh.size = Vector2(9, 9)
	add_child(fl)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 32
	var im: Image = null
	for i in l.size():
		var id := l[i].get_slice(":", 0)
		var key := l[i].substr(id.length() + 1)
		var root := Node3D.new()
		add_child(root)
		var m := MeshInstance3D.new()
		m.mesh = Models.furn(id) if id != "solo" else null
		root.add_child(m)
		var h := Human.create(Look.default_look("m" if i % 2 else "f"))
		root.add_child(h)
		var box := Models.furn_box(id) if id != "solo" else AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.7, 0.8))
		var d: Dictionary = Doing.D.get(key, {})
		if key == "cook":
			h.position.z = box.end.z + 0.3
			h.play("cook")
		elif key == "sit":
			var s: Array = Doing.SEATS[id]
			h.position = Vector3(s[2][0], float(s[0]) - Doing.SEAT_Y, s[1])
			h.rotation.y = PI
			h.play("sit_relax" if id in Doing.SOFT else "sit")
		elif id == "solo":       # pareja: "solo:abrazo/otro/distancia", o una sola pose "solo:anim//objeto"
			var q := key.split("/")
			h.position = Vector3(0, 0, 0)
			h.rotation.y = PI * 0.65
			h.play(q[0])
			if q[1] != "":
				var g2 := Human.create(Look.default_look("f"))
				root.add_child(g2)
				g2.rotation.y = h.rotation.y + PI
				g2.position = Basis(Vector3.UP, h.rotation.y) * Vector3(0, 0, -float(q[2]))
				g2.play(q[1])
				g2.anim.play(g2.current, 0.0)
				g2.anim.seek(g2.anim.get_animation(g2.current).length * 0.45, true)
				g2.anim.pause()
			elif q[2].begins_with("baby"):
				h.carry = true
				h.prop(q[2])
			else:
				h.prop(q[2])
		elif key == "sleep":
			h.position = Vector3(-0.38 if box.size.x > 1.3 else 0.0, Doing.BEDS.get(id, 0.5), 0)
			h.rotation.y = PI
			h.play("sleep")
		else:
			var turn := deg_to_rad(float(d.get("y", 0.0)))
			if d.get("at", "front") in ["on", "path"]:
				h.position = d.get("o", Vector3.ZERO)
				h.rotation.y = PI + turn
			else:
				h.position = Vector3(box.get_center().x, 0, box.end.z + float(d.get("gap", 0.35)))
				h.rotation.y = turn
			h.play(d.a)
			h.prop(d.get("p", ""))
		var r := maxf(1.15, maxf(box.size.x, box.size.z) * 0.62)
		cam.position = Vector3(r * 2.1, r * 1.0 + 0.9, r * 2.3)
		var mid := (h.position + box.get_center()) * 0.5
		cam.position += Vector3(mid.x, 0, mid.z)
		cam.look_at(Vector3(mid.x, 0.85, mid.z))
		var an := h.anim.get_animation(h.current)
		h.anim.play(h.current, 0.0)
		h.anim.seek(an.length * 0.3, true)
		h.anim.pause()
		for k in 3: await get_tree().process_frame
		var g := get_viewport().get_texture().get_image()
		g.resize(420, int(420.0 * g.get_height() / g.get_width()), Image.INTERPOLATE_LANCZOS)
		if im == null:
			im = Image.create(420 * cols, g.get_height() * ((l.size() + cols - 1) / cols), false, g.get_format())
		im.blit_rect(g, Rect2i(0, 0, 420, g.get_height()), Vector2i(420 * (i % cols), g.get_height() * (i / cols)))
		root.queue_free()
	im.save_png(a[0])
	get_tree().quit()
