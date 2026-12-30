extends Node3D
## Agarrarse de bordes, colgar, moverse de costado, subir, soltarse, pasar vallas y caer desde alto. -- [carpeta] [quien] [caso] saca fotos; sin pantalla solo mide.
var out := ""
var solo := ""
var w: Walker
var c: Camera3D
var bien := 0
var mal := 0
const CADA := 2

func ok(si: bool, q: String) -> void:
	if si: bien += 1
	else: mal += 1; printerr("FALLA ", q)
	print("bien  " if si else "MAL   ", q)

func caja(p: Vector3, s: Vector3, col := Color("8d939c")) -> void:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = s
	b.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = s
	m.material_override = StandardMaterial3D.new()
	m.material_override.albedo_color = col
	b.add_child(m)
	b.position = p + Vector3(0, s.y * 0.5, 0)
	add_child(b)

func foto(q: String) -> void:
	if out == "": return
	c.global_position = w.global_position + Vector3(2.9, 1.7, 1.5)
	c.look_at(w.global_position + Vector3(0, 1.05, -0.2))
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, q])

## Corre `s` segundos; devuelve por que estados paso y el peor error de manos.
func corre(s: float, q := "", cada := 0) -> Dictionary:
	var d := {"e": {}, "error": 0.0, "salto": 0.0, "alto": -INF}
	var antes := w.global_position
	for i in int(s * 60.0):
		await get_tree().physics_frame
		await get_tree().process_frame
		d.e[w.borde.estado] = true
		d.alto = maxf(d.alto, w.global_position.y)
		d.salto = maxf(d.salto, w.global_position.distance_to(antes))
		antes = w.global_position
		if w.borde.estado == Borde.E.CUELGA and w.borde._t > 0.3: d.error = maxf(d.error, Agarre.en(w.human).error)
		if cada > 0 and i % cada == 0:
			await foto("%s_%02d" % [q, i / cada])
	return d

func pon(p: Vector3, yaw := 0.0) -> void:
	w.move = Vector2.ZERO
	w.crouched = false
	w.sprint = false
	w.stand()
	w.place(p, yaw)
	for i in 20: await get_tree().physics_frame

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() else ""
	solo = a[2] if a.size() > 2 else ""
	Life.dir = "user://borde_"
	SaveSystem.path = "user://borde.json"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": StoryRun.look_of(a[1]) if a.size() > 1 and a[1] != "-" else Look.default_look()}, "libre")
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("9db4cf")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.6
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 50, 0)
	l.shadow_enabled = true
	add_child(l)
	c = Camera3D.new()
	c.fov = 48
	add_child(c)
	c.current = true
	caja(Vector3(0, -0.2, 0), Vector3(120, 0.2, 60), Color("6f7a72"))
	caja(Vector3(0, 0, -3), Vector3(6, 2.5, 3), Color("b07a5a"))            # muro de 2,5: hay que saltar y colgarse
	caja(Vector3(10, 0, -3), Vector3(4, 1.5, 3), Color("5a7ab0"))           # muro de 1,5: se sube directo
	caja(Vector3(20, 0, -1.6), Vector3(5, 1.0, 0.12), Color("d8d4c8"))      # valla
	caja(Vector3(30, 0, -3), Vector3(0.16, 2.4, 0.16), Color("444444"))     # poste: no
	caja(Vector3(40, 0, -3), Vector3(4, 2.4, 3)); caja(Vector3(40, 2.9, -3), Vector3(4, 0.3, 3))      # arriba no cabe parado
	caja(Vector3(-14, 0, -3), Vector3(5, 7.0, 3), Color("7a5ab0"))          # alto
	caja(Vector3(-26, 0, -3), Vector3(4, 4.2, 3)); caja(Vector3(50, 0, -1.2), Vector3(4, 0.5, 1))
	w = Walker.new()
	add_child(w)
	var d: Dictionary
	if solo in ["", "colgar"]:
		await pon(Vector3(0, 0, -1.0))
		w.want_jump = true
		d = await corre(1.0, "a", 6 if out == "" else CADA)
		ok(w.borde.estado == Borde.E.CUELGA, "salta y queda colgado del muro de 2,5 m")
		ok(d.error < 0.03, "las dos manos llegan al filo (les falta %.1f cm)" % (d.error * 100.0))
		var x := w.global_position.x
		w.move = Vector2(1, 0)
		d = await corre(1.6, "b", 10 if out == "" else CADA)
		ok(w.global_position.x - x > 0.8 and w.borde.estado == Borde.E.CUELGA, "se corre de costado %.2f m" % (w.global_position.x - x))
		ok(d.error < 0.05, "las manos siguen en el filo mientras se corre (%.1f cm)" % (d.error * 100.0))
		w.move = Vector2(1, 0)
		await corre(5.0)
		ok(w.borde.estado == Borde.E.CUELGA and w.global_position.x < 3.0, "frena donde termina el borde (x %.2f)" % w.global_position.x)
		w.move = Vector2.ZERO
		w.want_jump = true
		d = await corre(1.7, "c", 7 if out == "" else CADA)
		ok(w.global_position.y > 2.45 and w.is_on_floor() and not w.busy(), "sube y queda parado arriba (y %.2f)" % w.global_position.y)
		ok(d.salto < 0.16, "sin saltos bruscos (%.2f m en un cuadro)" % d.salto)
	if solo in ["", "soltar"]:
		await pon(Vector3(-1, 0, -1.0))
		w.want_jump = true
		await corre(0.9)
		w.crouched = true
		await corre(0.9)
		ok(not w.borde.on() and w.global_position.y < 0.1 and not w.crouched, "agacharse lo suelta y no se vuelve a agarrar")
		await pon(Vector3(-1, 0, -1.0))
		w.want_jump = true
		await corre(0.9)
		w.move = Vector2(0, -1)
		w.want_jump = true
		await corre(0.05)
		w.move = Vector2(0, -1)
		await corre(0.8)
		ok(not w.borde.on() and w.global_position.z > 0.2, "salta para atras desde la pared (z %.2f)" % w.global_position.z)
	if solo in ["", "muro"]:
		await pon(Vector3(10, 0, -1.0))
		w.want_jump = true
		d = await corre(1.4, "d", 6)
		ok(w.global_position.y > 1.45 and not d.e.has(Borde.E.CUELGA), "un muro de 1,5 m se sube de una (y %.2f)" % w.global_position.y)
		ok(d.salto < 0.16, "sin saltos bruscos (%.2f m)" % d.salto)
	if solo in ["", "valla"]:
		await pon(Vector3(20, 0, 2.4))
		w.move = Vector2(0, 1)
		for i in 200:
			await get_tree().physics_frame
			if w.global_position.z < -0.85: break
		w.want_jump = true
		d = await corre(0.9, "e", 3 if out == "" else CADA)
		ok(d.e.has(Borde.E.VALLA) and w.global_position.z < -2.0 and w.global_position.y < 0.1, "pasa la valla corriendo (z %.2f)" % w.global_position.z)
		ok(w.speed > 2.0, "y sigue corriendo (%.1f m/s)" % w.speed)
		w.move = Vector2.ZERO
	if solo == "":
		for q: Array in [[30.0, -2.4, "de un poste no se cuelga"], [50.0, 0.0, "un cantero de medio metro se salta comun"]]:
			await pon(Vector3(q[0], 0, q[1]))
			w.want_jump = true
			d = await corre(1.0)
			ok(d.e.size() == 1, q[2])
		await pon(Vector3(40, 0, -1.0))
		w.want_jump = true
		await corre(1.0)
		w.want_jump = true
		d = await corre(1.2)
		ok(w.borde.estado == Borde.E.CUELGA, "si arriba no entra parado, sigue colgado")
		w.borde.suelta()
		w.trepa = false
		await pon(Vector3(0, 0, -1.0))
		w.want_jump = true
		d = await corre(1.0)
		ok(d.e.size() == 1, "adentro de una casa no trepa")
		w.trepa = true
	if solo in ["", "bajar"]:
		await pon(Vector3(-26, 4.2, -2.3))
		w.crouched = true
		w.move = Vector2(0, -1)
		d = await corre(1.6, "f", 8 if out == "" else CADA)
		ok(w.borde.estado == Borde.E.CUELGA, "agachado en el filo se descuelga")
		w.borde.suelta()
	if solo in ["", "caer"]:
		await pon(Vector3(-14, 7.0, -2.2))
		w.move = Vector2(0, -1)
		await corre(0.45)
		var fisica := false
		for i in 110:
			if i == 40: w.move = Vector2.ZERO
			await get_tree().physics_frame
			var k := Caida.de(w.human)
			if k and k.suelta: fisica = true
			if out != "" and i % 9 == 0: await foto("g_%02d" % (i / 9))
		ok(fisica, "desde siete metros se desploma con fisica")
		await corre(5.5)
		ok(not w.busy() and Caida.de(w.human) == null and w.global_position.y < 0.1, "y se vuelve a levantar")
	print("RESULTADO borde: %d bien, %d mal" % [bien, mal])
	Life.delete_game(0)
	get_tree().quit(mal)
