extends Node
## Autos contra gente y cosas en un barrio: caen con fisica, los de uniforme escolar se corren, y despues todo vuelve a su lugar. -- [carpeta para fotos]
var w: OpenWorld
var out := ""
var bien := 0
var mal := 0

func ok(c: bool, t: String) -> void:
	if c: bien += 1
	else: mal += 1
	print("  ok    " if c else "  FALLA ", t)

func foto(n: String, ojo: Vector3, hacia: Vector3) -> void:
	if out == "": return
	$Ojo.look_at_from_position(ojo, hacia); $Ojo.current = true; w.post.camera = $Ojo; w.ui.visible = false
	RenderingServer.render_loop_enabled = true; get_viewport().disable_3d = false      # sin placa, solo se dibuja lo que se guarda; pide --fixed-fps
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	get_viewport().disable_3d = true; RenderingServer.render_loop_enabled = false

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() else ""
	SaveSystem.path = "user://golpes_test.json"
	Life.dir = "user://golpes_"
	SaveSystem.data.settings.quality = 1 if out == "" else 0      # dibujando, en Medio no entra en la memoria de una maquina de 15 GB
	GraphicsSettings.apply()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	if out != "": get_viewport().disable_3d = true; RenderingServer.render_loop_enabled = false
	var e := Camera3D.new(); e.name = "Ojo"; e.fov = 55; e.far = 900; add_child(e)
	w = load("res://scenes/open_world.tscn").instantiate(); add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	GraphicsSettings.adaptive = false
	Life.s.minutes = Life.day() * 1440.0 + 12 * 60.0; Life.s.weather = "clear"; w.sky.snap(12.0, "clear"); w._on_hour(0)
	ShibuyaPlan.ensure()
	var wd: Ward = ShibuyaPlan.wards.shibuya
	w.teleport(wd.at(0, 0, 0.3), 0.0)
	for i in 240: await get_tree().process_frame
	var f := w.shib.folk
	ok(f.folk.size() > 20, "hay gente en la calle (%d)" % f.folk.size())
	var c: Dictionary = Life.garage._own(Life.garage.make("halcon_82"))
	w.fleet.bring(str(int(c.uid)), 0.0, "")
	for i in 60: await get_tree().process_frame
	w.fleet.enter(str(int(c.uid)))
	for i in 60: await get_tree().process_frame
	var v: Vehicle = w.fleet.driving
	ok(v != null, "al volante"); w.safe_t = 0.0; GraphicsSettings.level = 1      # en Bajo no hay fisica de caida
	if v == null: return fin()
	# dos personas quietas en la calzada, delante del auto
	var rumbo := -v.global_basis.z
	var l := f.folk.filter(func(o: ShibFolk.One) -> bool: return o.i >= 0 and not f.escolar(o))
	var es := f.folk.filter(func(o: ShibFolk.One) -> bool: return o.i >= 0 and f.escolar(o))
	l.sort_custom(func(x: ShibFolk.One, y: ShibFolk.One) -> bool: return (x.v in [2, 10, 8]) and not (y.v in [2, 10, 8]))      # uno de pelo claro: se nota si cambia al caer
	var uno: ShibFolk.One = l[0]
	pon(uno, v.global_position + rumbo * 9.0)
	var chico: ShibFolk.One = es[0] if es.size() else null
	var cerca := func() -> Vector3: return uno.a
	f._aviso = 99.0      # sin el susto: se mide el golpe
	var cayo := false; var doble := false; var lejos := 0.0; var ini := uno.a; var n := 0
	v.linear_velocity = rumbo * 9.0
	while n < 420:
		await get_tree().physics_frame
		n += 1
		if n < 50: v.linear_velocity = Vector3(rumbo.x * 9.0, v.linear_velocity.y, rumbo.z * 9.0)
		elif n < 120: v.linear_velocity = v.linear_velocity.move_toward(Vector3(0, v.linear_velocity.y, 0), 0.25)
		if uno.down == 1 and not cayo: cayo = true; ini = uno.a; print("  cae en el cuadro ", n)
		if uno.doble: doble = true; lejos = maxf(lejos, uno.a.distance_to(ini))
		if out != "" and (n in [41, 46, 56, 70, 90, 120, 180, 320] if not OS.has_environment("VIDEO") else n >= 24 and n < 130 and n % 3 == 0 or n > 280 and n % 4 == 0):
			var p: Vector3 = cerca.call()
			await foto("g%03d" % n, p + rumbo * 1.5 + rumbo.cross(Vector3.UP) * 6.5 + Vector3.UP * 2.0, p + Vector3.UP * 0.6)
		if cayo and uno.down == 3: break
	for i in 3: await get_tree().process_frame
	ok(cayo, "el auto lo tira"); ok(doble, "cae con fisica"); ok(lejos > 1.0 and lejos < 14.0, "sale despedido %.1f m" % lejos)
	ok(uno.down == 3 and uno.doble == null and not uno.dead, "se levanta, vuelve a la multitud y se va")
	ok(Caida.vivas.is_empty(), "no quedan piezas sueltas")
	if chico:
		pon(chico, v.global_position)
		v.linear_velocity = rumbo * 9.0
		ok(not chico in f.choca(v, 0.0), "a los de uniforme escolar no los alcanza")
	v.linear_velocity = rumbo * 2.0
	pon(uno, v.global_position); uno.down = 0
	ok(f.choca(v, 0.0).is_empty(), "despacio no atropella: le abren paso")
	fin()

func pon(o: ShibFolk.One, p: Vector3) -> void:
	w.shib.folk._drop_cross(o); o.a = p; o.a.y = ShibuyaPlan.wards.shibuya.height(p.x, p.z); o.b = o.a; o.walking = false; o.down = 0; o.t0 = w.shib.folk.clock; o.t1 = o.t0 + 60.0; o.clip = 3; w.shib.folk._t = 0.0

func fin() -> void:
	print("RESULTADO golpes: %d bien, %d mal" % [bien, mal]); Life.running = false; Life.active = false
	get_tree().quit(1 if mal else 0)
