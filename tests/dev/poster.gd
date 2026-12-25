extends Node3D
## Lamina promocional: dos personas de espaldas frente al torii del mar en la noche roja. -- salida.png '{"a":[x,z,alto], ...}'
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var q: Dictionary = {"cam": [-138.0, 161.5, 1.5], "mira": [-313.0, 22.0, 9.0], "fov": 17.0, "yo": [-153.0, 149.0], "ella": [-153.7, 150.1], "luna": 46.0, "ld": 700.0, "lh": 95.0, "alto": 1.0, "hora": 23.0, "omen": 1.0}
	if a.size() > 1:
		q.merge(JSON.parse_string(a[1]), true)
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	ShibuyaPlan.use("miyajima")
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	var z := ShibZone.new()
	add_child(z)
	z.build(self, false)
	var s := WorldSky.new()
	add_child(s)
	s._sky_t = q.get("st", 900.0)
	s.omen = q.omen
	s.omen_to = q.omen
	var post := PostFX.new()
	add_child(post)
	post.sun = s.sun
	var cam := Camera3D.new()
	cam.far = 4500.0
	add_child(cam)
	post.camera = cam
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	s.snap(q.hora, "clear")
	cam.fov = q.fov
	var o := ShibuyaPlan.at(q.cam[0], q.cam[1], q.cam[2])
	var m := ShibuyaPlan.at(q.mira[0], q.mira[1], 0.0)
	m.y = o.y + float(q.mira[2]) - float(q.cam[2])
	cam.look_at_from_position(o, m)
	s.spot = cam.position
	# la luna
	var d := (m - o)
	d.y = 0.0
	d = d.normalized().rotated(Vector3.UP, deg_to_rad(q.get("lg", 0.0)))
	var l := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = q.luna
	sm.height = q.luna * 2.0
	sm.radial_segments = 96
	sm.rings = 48
	l.mesh = sm
	var lm := ShaderMaterial.new()
	lm.shader = Shader.new()
	lm.shader.code = """shader_type spatial; render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D n : repeat_enable; varying vec3 v; void vertex() { v = normalize(VERTEX); }
void fragment() { vec3 k = v; float a = texture(n, k.xy * 0.45 + 0.3).r; float b = texture(n, k.xy * 1.3 + 0.1).r; float h = smoothstep(0.42, 0.62, a) * 0.35 + (b - 0.5) * 0.25;
float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0); ALBEDO = mix(vec3(0.86, 0.035, 0.045), vec3(0.50, 0.0, 0.022), clamp(h, 0.0, 1.0)) * (0.75 + 0.55 * f) * 1.25; }"""
	lm.set_shader_parameter("n", load("res://assets/textures/noise.png") if ResourceLoader.exists("res://assets/textures/noise.png") else NoiseTexture2D.new())
	var nt := NoiseTexture2D.new()
	nt.noise = FastNoiseLite.new()
	nt.seamless = true
	(nt.noise as FastNoiseLite).frequency = 0.012
	(nt.noise as FastNoiseLite).fractal_octaves = 5
	await nt.changed
	lm.set_shader_parameter("n", nt)
	l.material_override = lm
	add_child(l)
	l.position = o + d * float(q.ld) + Vector3.UP * float(q.lh)
	# ellos
	var yo := Look.default_look("m")
	yo.merge({"hair": 0, "a_hair": "revuelto", "a_body": "m_uni", "a_de": "Male_Adult_09", "top": "23283a"}, true)
	var ella := Look.default_look("f")
	ella.merge({"hair": 7, "a_hair": "melena", "a_body": "f_blanco", "a_de": "Female_Adult_08", "top": "f6f2f4", "skin": 0}, true)
	for e: Array in [[yo, q.yo, q.get("gy", 0.0)], [ella, q.ella, q.get("ge", 0.0)]]:
		var h := Human.create(e[0])
		add_child(h)
		h.position = ShibuyaPlan.at(e[1][0], e[1][1], q.alto)
		h.rotation.y = atan2(-d.x, -d.z) + deg_to_rad(e[2])
		h.play("idle", 1.0, 0.0)
	z.load_around(cam.position)
	for i in 14:
		get_viewport().disable_3d = i < 10
		z.tick(0.05, 4.0 + i * 0.05, cam.position, 0.0)
		s.follow(cam.global_transform, Vector3.ZERO, Vector3(cam.position.x, ShibuyaPlan.height(cam.position.x, cam.position.z), cam.position.z))
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
