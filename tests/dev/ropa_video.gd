extends Node3D
## Akari camina, trota y frena con un conjunto: a la izquierda la tela pegada al cuerpo, a la derecha con el movimiento de nedo. -- carpeta conjunto [desde hasta]
const FPS := 24
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false      # con --fixed-fps 24; sacarlo si aca hubiera particulas
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.80, 0.62, 0.62)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.74, 0.74, 0.85)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 215, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	add_child(sun)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(60, 60)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type spatial; uniform float z = 0.0; varying vec3 w; void vertex() { w = VERTEX; } void fragment() { vec2 p = vec2(w.x, w.z + z) / 0.6; vec2 f = abs(fract(p) - 0.5); float j = smoothstep(0.49, 0.475, max(f.x, f.y)); ALBEDO = mix(vec3(0.30, 0.25, 0.27), vec3(0.52, 0.45, 0.46) * (0.94 + 0.12 * fract(sin(dot(floor(p), vec2(12.9, 78.2))) * 43758.0)), j); ROUGHNESS = 1.0; SPECULAR = 0.0; }"
	piso.material_override = sm
	add_child(piso)
	var gente: Array[Human] = []
	for k in 2:
		var l: Dictionary = Gente.look(Gente.PROTA[k]) if a[1] == "prota" else StoryRun.look_of("akari").duplicate(true)      # "prota": Ella y Él, los dos con tela suelta
		if a[1] != "prota": l.merge({"a_body": a[1], "a_de": l.get("outfit", ""), "top": "", "acc": []}, true)
		var h := Human.create(l)
		add_child(h)
		h.position.x = 0.72 - 1.44 * k
		Vuelo.en(h)
		gente.append(h)
	for z in 3: await get_tree().process_frame
	var p := gente[0].get_node_or_null("Prenda")
	if p and a[1] != "prota": p.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 25
	add_child(cam)
	for k in 2:
		var t := Label3D.new()
		t.text = (["ELLA", "ÉL"] if a[1] == "prota" else ["SIN NEDO", "CON NEDO"])[k]
		t.font_size = 40
		t.pixel_size = 0.0022
		t.outline_size = 10
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.position = Vector3(gente[k].position.x, 1.86, 0)
		add_child(t)
	var desde := int(a[2]) if a.size() > 2 else 0
	var hasta := int(a[3]) if a.size() > 3 else 288
	var v := 0.0
	var z_ := 0.0
	for q in hasta:
		var t := float(q) / FPS
		var meta := 0.0 if t < 1.0 else 1.4 if t < 5.5 else 3.4 if t < 9.0 else 1.4 if t < 10.3 else 0.0
		v = move_toward(v, meta, 2.6 / FPS)
		z_ -= v / FPS
		sm.set_shader_parameter("z", z_)
		var g := PI + sin(t * 0.62) * 0.62
		cam.position = Vector3(sin(g) * 5.2, 1.05, cos(g) * 5.2)
		cam.look_at(Vector3(0, 0.95, 0))
		for h in gente: h.locomote(v)
		var ver := q >= desde
		RenderingServer.render_loop_enabled = ver
		await get_tree().process_frame
		if ver:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [a[0], q], 0.93)
	get_tree().quit()
