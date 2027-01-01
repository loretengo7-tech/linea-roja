extends Node
## Figuras recortadas (con transparencia) para los cuadros del menu y de la pantalla de carga.
##   xvfb-run godot --path . --rendering-method mobile res://tests/dev/figuras.tscn -- <carpeta> akari,ren,halcon...

const W := Vector2i(1600, 738)
## quien -> [animacion, segundo, giro del cuerpo, altura a la que mira la camara, distancia, luz de atras izquierda, derecha]
const WHO := {
	"akari": ["idle", 0.9, -22.0, 1.36, 2.1, "ff5a3a", "ffd9a0"],
	"ren": ["idle", 0.4, 24.0, 1.46, 2.1, "ff2a18", "3a7bff"],
	"yo": ["idle", 1.4, -20.0, 1.42, 2.1, "ffd23a", "2ad4ff"],
	"ella": ["idle", 1.1, 22.0, 1.34, 2.1, "ff4a8a", "2ad4ff"],
	"kiku": ["idle", 0.6, 22.0, 1.26, 2.0, "ffb05a", "ff3a1c"],
	"farolero": ["idle", 0.8, -24.0, 1.50, 2.2, "ffb05a", "8a5cff"],
}
## auto -> [pintura, giro, distancia, altura]
const CARS := {"laferrari": ["laferrari", "a80d12", 32.0, 6.3, 0.62], "halcon": ["halcon_82", "b0120c", 32.0, 6.3, 0.62], "bmw": ["bmw_m4", "1a2f6e", -34.0, 6.3, 0.62]}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	GraphicsSettings.level = 3
	if OS.get_environment("ESTILO") != "": Estilo.set("anime", OS.get_environment("ESTILO") != "realista")
	for k: String in a[1].split(","):
		await _one(k, a[0])
	get_tree().quit()


func _one(k: String, dir: String) -> void:
	var a := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	v.size = W
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.60, 0.80)
	env.ambient_light_energy = 0.42
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.02, 0.02, 0.05)
	pm.sky_horizon_color = Color(0.55, 0.16, 0.22)
	pm.ground_horizon_color = Color(0.40, 0.12, 0.18)
	pm.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky.sky_material = pm
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if Estilo.anime:
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.ambient_light_color = Color(0.74, 0.70, 0.98)
		env.ambient_light_energy = 0.62
		var d := DirectionalLight3D.new()
		d.light_color = Color(1.0, 0.92, 0.82)
		d.light_energy = 1.10
		d.rotation = Vector3(-0.6, 0.6, 0)
		v.add_child(d)
	var we := WorldEnvironment.new()
	we.environment = env
	v.add_child(we)
	var cam := Camera3D.new()
	v.add_child(cam)
	if WHO.has(k):
		var q: Array = WHO[k]
		var look: Dictionary = StoryRun.look_of(k) if not k in ["yo", "ella"] else Gente.look("prota_m" if k == "yo" else "prota_f")
		if a.size() > 2:      # probar otros rasgos: {"face": 3}
			look.merge(JSON.parse_string(a[2]), true)
		var h := Human.create(look)
		v.add_child(h)
		h.rotation.y = PI + deg_to_rad(q[2])
		h.play(q[0], 1.0, 0.0)
		h.process_mode = Node.PROCESS_MODE_ALWAYS
		await get_tree().create_timer(q[1]).timeout
		h.process_mode = Node.PROCESS_MODE_DISABLED
		var mas := Vector3(0, 0.03, -0.45) if Estilo.anime and not look.has("hero") else Vector3.ZERO      # mas bajos y con la cabeza grande
		cam.fov = 27.0
		cam.look_at_from_position(Vector3(0, q[3] - 0.10, q[4]) + mas, Vector3(0, q[3], 0) + Vector3(0, mas.y, 0))
		_lights(v, 1.0, Color(q[5]), Color(q[6]), q[7] if q.size() > 7 else 1.0)
		if q.size() > 7 and not Estilo.anime:      # los personajes de dibujo ya traen la luz pintada
			env.ambient_light_energy = 0.2
	else:
		var q: Array = CARS[k]
		var c := VehicleVisual.new()
		v.add_child(c)
		var cus: Dictionary = SaveSystem.car_custom(q[0]).duplicate()
		cus["paint"] = q[1]
		cus["color"] = q[1]
		c.setup(VehicleRegistry.config(q[0]), cus)
		c.set_headlights(true, false)
		for g in c._glow_sprites:
			g.visible = false
		if c._shadow:
			c._shadow.visible = false
		for i in 2:
			c.pose_wheel(i, 0.0, -0.36 * signf(q[2]), 0.0)
		c.rotation.y = PI + deg_to_rad(q[2])
		cam.fov = 30.0
		cam.look_at_from_position(Vector3(0, 0.95, q[3]), Vector3(0, q[4] + 0.38, 0))
		_lights(v, 2.6, Color("ff3a1c"), Color("3a7bff"))
		env.ambient_light_energy = 0.9 if not Estilo.anime else 0.7
		pm.sky_horizon_color = Color(1.5, 0.55, 0.55)
		pm.sky_curve = 0.05
	cam.current = true
	for i in 6:
		await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.save_png("%s/%s.png" % [dir, k])
	print("figura ", k)
	v.queue_free()


func _lights(v: Node, s: float, left: Color, right: Color, front := 1.0) -> void:
	for e: Array in [[Vector3(-1.5, 2.1, -1.3) * s, left, 5.2], [Vector3(1.6, 1.9, -1.2) * s, right, 5.2], [Vector3(-1.2, 2.3, 2.2) * s, Color(1.0, 0.90, 0.80), 1.5 * front], [Vector3(1.8, 1.2, 2.0) * s, Color(0.55, 0.65, 1.0), 0.55 * front]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2] * (0.35 if Estilo.anime else 1.0)
		l.omni_range = 6.0 * s
		l.omni_attenuation = 0.8
		v.add_child(l)
