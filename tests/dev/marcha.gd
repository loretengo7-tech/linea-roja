extends Node3D
## Marchas al lado, vistas de costado y de atras, a la velocidad del juego. -- quien carpeta velocidad[:cerca|:lado|:atras] anim[:metros por segundo] ...   Imprime cuanto patina el pie apoyado (cm/s).
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("8fa6c2")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("dfe4f5")
	w.environment.ambient_light_energy = 0.7
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 50, 0)
	add_child(l)
	var cerca := a[2].ends_with(":cerca")      # solo cadera y piernas, de atras y de costado
	var pasea := a[2].get_slice(":", 1) if a[2].contains(":") and not cerca else ""      # avanzan de verdad sobre un piso y la camara las sigue
	var v := float(a[2].get_slice(":", 0))
	var hs := []
	var n := a.size() - 3
	for i in n * 2:
		var p := (a[3 + i / 2] as String).split(":")
		var h := Human.create(StoryRun.look_of(a[0]).duplicate(true), false)
		add_child(h)
		Cuerpo.en(h)
		Rostro.en(h)
		if OS.get_environment("VUELO") != "0": Vuelo.en(h)
		h.position = Vector3((i / 2 - (n - 1) * 0.5) * 2.1, 0 if i % 2 == 0 else -2.35, 0)
		if cerca: h.position = Vector3((i - (n * 2 - 1) * 0.5) * 0.66, 0, 0)
		h.rotation.y = -PI * 0.5 if i % 2 == 0 else (0.0 if cerca else 0.35)
		if pasea != "":
			h.rotation.y = -PI * 0.5
			h.position = Vector3((i / 2 - (n - 1) * 0.5) * 1.9 if pasea == "lado" else 0.0, 0, 0 if pasea == "lado" else (i / 2 - (n - 1) * 0.5) * 1.5)
			h.visible = i % 2 == 0
		var g: float = float(p[1]) if p.size() > 1 else float(h.gait.get(p[0], 1.0))
		h.play(p[0], v / g, 0.0)
		hs.append(h)
	var c := Camera3D.new()
	add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 4.7
	c.position = Vector3(0, -0.30, 5.0)
	if cerca:
		c.size = 1.5
		c.position = Vector3(0, 0.72, 2.5)
	if pasea != "":
		c.projection = Camera3D.PROJECTION_PERSPECTIVE
		c.fov = 28.0
		var pi := MeshInstance3D.new()
		pi.mesh = PlaneMesh.new()
		pi.mesh.size = Vector2(80, 12)
		pi.position.x = 25
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial; varying vec3 p; void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=step(0.97,fract(p.xz*2.0)); ALBEDO=mix(vec3(0.33,0.35,0.40),vec3(0.62,0.65,0.72),max(g.x,g.y));ROUGHNESS=1.0;}"
		pi.material_override = m
		add_child(pi)
		l.shadow_enabled = true
	c.current = true
	var antes := {}
	var pat := {}
	for f in 190:
		await get_tree().process_frame
		if pasea != "":
			for h: Human in hs: h.position.x += v / 60.0
			var x := v / 60.0 * (f + 1)
			c.position = Vector3(x, 1.0, 6.2) if pasea == "lado" else Vector3(x - 5.6, 1.7, 0.9)
			c.look_at(Vector3(x, 0.80, 0))
		for i in n:
			var h: Human = hs[i * 2]
			for q: String in ["L", "R"]:      # lo que toca el piso: talon o punta, el que este mas abajo
				var k := "%d%s" % [i, q]
				var ya := []
				for z: Array in [["Foot", -0.045, "Foot"], ["Toe0", 0.02, "Toe0"]]:
					var b := h.skeleton.find_bone("Bip01 %s %s" % [q, z[0]])
					var r := h.skeleton.get_bone_global_rest(b)
					ya.append(h.to_local(h.skeleton.global_transform * h.skeleton.get_bone_global_pose(b) * (r.affine_inverse() * Vector3(r.origin.x, 0, r.origin.z + z[1]))))
				if antes.has(k) and f > 30:
					var cu := 0 if ya[0].y + antes[k][0].y < ya[1].y + antes[k][1].y else 1
					pat.get_or_add(i, []).append([ya[cu].y, (ya[cu].z - antes[k][cu].z) * 60.0 - v, k])
				antes[k] = ya
		if a[1] != "-" and f % 2 == 0 and f > 9:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/m%04d.jpg" % [a[1], (f - 10) / 2], 0.92)
	for i in n:
		var lo := INF
		for e: Array in pat[i]: lo = minf(lo, e[0])
		var s := 0.0
		var m := 0
		for e: Array in pat[i]:
			if e[0] < lo + 0.025 and e[1] > -v * 0.8:      # si va para adelante esta en el aire
				s += absf(e[1])
				m += 1
		print("MARCHA %s a %.1f m/s: ritmo %.2f, patina %.0f cm/s" % [a[3 + i], v, hs[i * 2].anim.speed_scale, s / maxf(m, 1) * 100.0])
	Life.delete_game(3)
	get_tree().quit()
