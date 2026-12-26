extends Node3D
## Estudio chico para mirar como actua un personaje con su voz, sin cargar el mundo. Con --write-movie sale un video.
## -- quien "comienzo del renglon|comienzo del renglon" [medio|cuerpo|cara]
var e := Escena.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("9fc4e8")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("c8d4f0")
	w.environment.ambient_light_energy = 0.8
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	add_child(l)
	add_child(e)
	var x := Escena.Actor.new()
	x.who = a[0]
	x.h = Human.create(StoryRun.look_of(a[0]), true)
	x.n = x.h
	add_child(x.h)
	x.cara = Rostro.en(x.h)
	x.cuerpo = Cuerpo.en(x.h)
	x.h.play("idle", 1.0, 0.0)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 32.0
	var medio: bool = a.size() < 3 or a[2] == "medio"
	c.position = Vector3(0.9, 1.35, -2.9) if medio else Vector3(1.4, 1.3, -4.6)
	c.look_at(Vector3(0, 1.22 if medio else 0.88, 0))
	if a.size() > 2 and a[2] == "cara":      # solo la boca, para comparar con la pista de labios
		c.fov = 9.0
		var y := x.h.head_height() if x.h.has_method("head_height") else {"ren": 1.62, "farolero": 1.66, "kiku": 1.36}.get(a[0], 1.36) as float
		c.position = Vector3(0.0, y + 0.06, -2.9)
		c.look_at(Vector3(0, y, 0))
	var hist: Array = []
	_busca(Life.data.story, hist)
	for q: String in a[1].split("|"):
		for r: Array in hist:
			if r[0] == a[0] and StoryRun.dicho(r[1]).begins_with(q):
				await _dice(x, r)
				break
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()


func _busca(v: Variant, o: Array) -> void:
	if v is Array and v.size() > 1 and v[0] is String and v[1] is String:
		o.append(v)
	elif v is Array or v is Dictionary:
		for k: Variant in (v if v is Array else v.values()):
			_busca(k, o)


func _dice(x: Escena.Actor, r: Array) -> void:
	x.desde = 0.0
	x.frase = 0
	if r.size() > 2 and r[2] != "":
		e.animo(x, r[2])
	if r.size() > 3 and r[3] != "":
		e.gesto(x, r[3])
	else:
		var g := e._manos(x, x.animo)
		e.gesto(x, g if g != "" else "talk", 0.5)
	var d := StoryRun.dicho(r[1])
	print("DICE ", d, " | ", x.animo, " | ", x.gesto)
	AudioManager.voz(StoryRun.clave_voz(x.who, r[1], x.h._sex))
	var t := 0.0
	while t < 0.4 or AudioManager.hablando():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		x.desde += dt
		var va := AudioManager.voz_va()
		var f := AudioManager.voz_fuerte() if va >= 0.0 else -1.0
		if not x.cara.sigue(AudioManager.voz_clave(), AudioManager.voz_seg()):
			x.cara.decir(d[int(va * (d.length() - 1))] if va >= 0.0 and AudioManager.voz_suena() else ",")
		x.cuerpo.voz = f
		x.cuerpo.brazos = 0.0 if x.gesto in Escena.APOYA or x.gesto in Escena.TOCA else 1.0
		var n := Escena.frase_en(d, va) if va >= 0.0 else 0
		if n > x.frase:
			e._otra_frase(x, d.substr(n))
			print("  frase %d a los %.1f -> " % [n, t], x.gesto)
		x.frase = n
	x.cuerpo.voz = -1.0
	await get_tree().create_timer(0.5).timeout
