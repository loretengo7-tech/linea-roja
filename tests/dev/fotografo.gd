extends Node3D
## Saca las fotos que la gente sube a las redes, como las sacaria una persona ahi parada con el celular: a la altura de los ojos, torcidas, selfies, el plato, la moto.
## ZONA=<lugar>, una sola por vez:  -- <carpeta> <archivo.json>
## El archivo trae una lista de {n, tipo: "suelta" | "amigo" | "selfie" | "plato" | "auto", i: cual de los puntos del lugar (0 la plaza, los demas los miradores), dx, dz, rumbo, hora, clima,
## quien, pose, animo, cabeceo, torcida, fov, cosa, modelo}. Sin archivo ("-") prueba ocho rumbos desde cada mirador del lugar, para elegir.

var z: ShibZone
var s: WorldSky
var cam: Camera3D
var reloj := 4.0
var extra: Array = []


func _ready() -> void:
	RenderingServer.render_loop_enabled = false      # va con --fixed-fps
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	Estilo.set("anime", true)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	CityPlan.ensure()
	var id := OS.get_environment("ZONA")
	ShibuyaPlan.use(id)
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	Life.running = false
	z = ShibZone.new(); add_child(z); z.build(self, false)
	s = WorldSky.new(); add_child(s)
	s.env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var post := PostFX.new(); add_child(post); post.sun = s.sun
	cam = Camera3D.new(); cam.far = 4500.0; cam.near = 0.05; add_child(cam); post.camera = cam
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	z.paseadores = Paseadores.new(); z.add_child(z.paseadores); z.paseadores.setup(z.ward, z.graph)
	if a[1] == "-":
		var l := _lugares(id)
		for i in l.size():
			for k in 8: await _saca(a[0] + "/%s_%d_%d.jpg" % [id, i, k], {"tipo": "suelta", "rumbo": k * 45.0, "hora": 15.0}, l[i])
	else:
		for f: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(a[1])):
			if f.zona == id: await _saca(a[0] + "/" + f.n + ".jpg", f, _lugares(id)[int(f.get("i", 0))])
	get_tree().quit()


func _quien(w: String, mas := {}) -> Human:
	var l: Dictionary = Insides.npc_look(w) if Life.data.npcs.has(w) else StoryRun.look_of(w) if not Life.story.cast(w).is_empty() else Gente.look(w)
	l = l.duplicate(true); l.merge(mas, true)
	var h := Human.create(l, false); add_child(h); extra.append(h)
	return h


func _saca(ruta: String, f: Dictionary, p: Vector3) -> void:
	for n: Node in extra: n.queue_free()
	extra.clear()
	var g := deg_to_rad(float(f.get("rumbo", 0.0)))
	var va := Vector3(sin(g), 0, -cos(g)); var lado := Vector3(cos(g), 0, sin(g))      # hacia donde apunta el celular
	p += Vector3(float(f.get("dx", 0.0)), 0, float(f.get("dz", 0.0)))
	p.y = _piso(p)
	s.snap(float(f.get("hora", 15.0)), f.get("clima", "clear"))
	z.wet(s.wetness); z.world_hour(float(f.get("hora", 15.0))); z.noche = s.night
	Life.s.minutes = float(f.get("hora", 15.0)) * 60.0
	var tipo: String = f.tipo
	var ojo := p + Vector3.UP * float(f.get("alto", 1.52)); var giro := deg_to_rad(float(f.get("torcida", 0.0))); var cab := deg_to_rad(float(f.get("cabeceo", -2.0)))
	cam.fov = float(f.get("fov", {"selfie": 58.0, "amigo": 50.0, "plato": 50.0, "auto": 48.0}.get(tipo, 62.0)))
	var h: Human
	if tipo in ["selfie", "amigo"]:
		h = _quien(f.quien)
		var lejos: float = f.get("lejos", 0.62 if tipo == "selfie" else 1.9)
		var q := p + va * lejos + lado * float(f.get("corre", 0.10 if tipo == "selfie" else 0.25)); q.y = _piso(q)
		h.global_position = q; h.rotation.y = atan2(va.x, va.z) + deg_to_rad(float(f.get("perfil", -7.0)))
		h.play(f.get("pose", "idle"), 1.0, 0.0)
		var r := Rostro.en(h)
		if r: r.poner(f.get("animo", "feliz"), 1.0, 0.1)
	elif tipo == "plato":
		var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.42; c.bottom_radius = 0.42; c.height = 0.04; m.mesh = c
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color(f.get("mesa", "7a5234")); mt.roughness = 0.55; m.material_override = mt; add_child(m); extra.append(m)
		m.global_position = p + va * 0.55 + Vector3.UP * 0.98
		var x := 0.0
		for it: String in f.cosas:
			var d := MeshInstance3D.new(); d.mesh = Models.item(Life.data.items[it].get("mesh", it)); add_child(d); extra.append(d)
			var bx := d.mesh.get_aabb(); var esc := 0.19 / maxf(bx.size.x, maxf(bx.size.y, bx.size.z)); d.scale = Vector3.ONE * esc
			d.global_position = m.global_position + Vector3.UP * (0.02 - bx.position.y * esc) + lado * (x - 0.05) + va * (absf(x) * -0.3); d.rotation.y = -g + x; x += 0.2
	elif tipo == "auto":
		var v := VehicleVisual.new(); add_child(v); extra.append(v); v.setup(VehicleRegistry.config(f.modelo), {"paint": f.color} if f.has("color") else {})
		var q := p + va * float(f.get("lejos", 4.6)); q.y = _piso(q) + float(f.get("sube", 0.0)); v.global_position = q; v.rotation.y = -g + PI + deg_to_rad(float(f.get("perfil", 35.0)))
	z.load_around(p)
	if f.get("gente", tipo != "auto"):
		z.folk.prime(p, float(s.state.rain)); z.paseadores.llena(p, float(s.state.rain))
	for i in 22 if f.has("n") else 6:
		reloj += 0.02
		z.tick(0.05, reloj, p, float(s.state.rain))
		await get_tree().process_frame
	if h:      # apunta a la cara, esté como esté parada
		var c := h.skeleton.global_transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 Head")).origin + Vector3.UP * 0.07
		ojo.y = c.y + (0.10 if tipo == "selfie" else -0.02)
		if tipo == "amigo": c.y -= float(f.get("baja", 0.30))
		var mira := c - lado * float(f.get("corre", 0.10 if tipo == "selfie" else 0.25))
		cab = atan2(mira.y - ojo.y, Vector2(mira.x - ojo.x, mira.z - ojo.z).length()) + deg_to_rad(float(f.get("cabeceo", 0.0)))
	elif tipo == "plato":
		ojo = p + va * 0.12 + Vector3.UP * 1.34; cab = deg_to_rad(float(f.get("cabeceo", -40.0)))
	elif tipo == "auto": cab = deg_to_rad(float(f.get("cabeceo", -8.0)))
	cam.global_transform = Transform3D(Basis(Vector3.UP, -g) * Basis(Vector3.RIGHT, cab) * Basis(Vector3.BACK, giro), ojo)
	s.spot = ojo
	RenderingServer.render_loop_enabled = true
	for i in 4:
		reloj += 0.02
		z.tick(0.02, reloj, p, float(s.state.rain))
		s.follow(cam.global_transform, Vector3.ZERO, p)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ruta, 0.95)
	RenderingServer.render_loop_enabled = false
	print("#foto ", ruta)


func _piso(p: Vector3) -> float: return z.ward.height(p.x, p.z) + 0.02


func _lugares(id: String) -> Array:
	var l := [LifeStory.place("k:" + id)]
	for q: Array in ShibMarks.spots(z.ward):
		if q[2] == "mark_photo" and l.size() < (3 if OS.get_environment("TRES") == "" else 2): l.append(q[0] - Vector3.UP * 1.05)
	return l
