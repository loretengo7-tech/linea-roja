extends Node3D
## Taller: mira una sola cosa por vez (un auto, un personaje o un aeropuerto) sin cargar el mundo. Pensado para Xogot en el telefono.
## Abrir taller.tscn y tocar Play en la escena actual. Un dedo gira, dos dedos acercan. Los botones cambian que se ve, la hora y el clima.
## Prueba sola: -- carpeta   guarda una foto de cada tema y cierra.
const TEMAS := ["Autos", "Personajes", "Aeropuerto"]
const HORAS := [12.0, 17.8, 22.0, 7.0]
const CLIMAS := ["clear", "rain", "snow"]
const CLIMA_TXT := ["Despejado", "Lluvia", "Nieve"]
const LUGARES := ["chitose", "haneda", "kansai"]

var tema := 0
var cual := [0, 0, 0]
var hora := 0
var clima := 0
var cosa: Node3D
var cielo := WorldSky.new()
var cam := Camera3D.new()
var piso := MeshInstance3D.new()
var centro := Vector3.ZERO
var giro := PI + 0.5
var alto := 0.22
var lejos := 6.0
var ocupado := false
var _dedos := {}
var _autos: Array = []
var _gente: Array = []
var _letrero := Label.new()
var _botones: Array[Button] = []


func _ready() -> void:
	SaveSystem.data.settings.quality = 0      # el editor ya ocupa memoria: lo mas liviano
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	_autos = VehicleRegistry.ids()
	_gente = Gente.PROTA + ["akari"] + Gente.LISTA.keys().filter(func(i: String) -> bool: return not i in Gente.PROTA)
	add_child(cielo)
	var post := PostFX.new()
	add_child(post)
	post.sun = cielo.sun
	cam.near = 0.05
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	post.camera = cam
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	piso.mesh = pm
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.2, 0.2, 0.21)
	piso.material_override = g
	add_child(piso)
	_arma_botones()
	await _muestra()
	if OS.get_cmdline_user_args().size() > 0:
		await _prueba(OS.get_cmdline_user_args()[0])


func _arma_botones() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: String in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + l, 48)
	capa.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	_letrero.add_theme_font_size_override("font_size", 34)
	_letrero.add_theme_constant_override("outline_size", 10)
	_letrero.add_theme_color_override("font_outline_color", Color.BLACK)
	_letrero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_letrero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_letrero)
	var f := HFlowContainer.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	v.add_child(f)
	for b: Array in [["Anterior", _pasa.bind(-1)], ["Siguiente", _pasa.bind(1)], ["Tema", _tema], ["Hora", _hora], ["Clima", _clima]]:
		var x := Button.new()
		x.text = b[0]
		x.custom_minimum_size = Vector2(170, 76)
		x.focus_mode = Control.FOCUS_NONE
		x.add_theme_font_size_override("font_size", 28)
		x.pressed.connect(b[1])
		f.add_child(x)
		_botones.append(x)


func _lista() -> Array: return [_autos, _gente, LUGARES][tema]


func _pasa(d: int) -> void:
	if ocupado: return
	cual[tema] = posmod(cual[tema] + d, _lista().size())
	await _muestra()


func _tema() -> void:
	if ocupado: return
	tema = (tema + 1) % TEMAS.size()
	await _muestra()


func _hora() -> void:
	hora = (hora + 1) % HORAS.size()
	_cielo()


func _clima() -> void:
	clima = (clima + 1) % CLIMAS.size()
	_cielo()


func _cielo() -> void:
	cielo.frio = 1.0 if CLIMAS[clima] == "snow" else 0.0
	cielo.spot = centro
	cielo.snap(HORAS[hora], CLIMAS[clima])
	_titulo()


func _titulo() -> void:
	var id: String = _lista()[cual[tema]]
	_letrero.text = "%s  %d de %d\n%s\n%d:%02d  %s" % [TEMAS[tema], cual[tema] + 1, _lista().size(), id, int(HORAS[hora]), roundi(fmod(HORAS[hora], 1.0) * 60.0), CLIMA_TXT[clima]]


## Saca lo anterior antes de cargar lo nuevo: nunca hay dos cosas en memoria.
func _muestra() -> void:
	ocupado = true
	for b in _botones: b.disabled = true
	_letrero.text = "Cargando..."
	if cosa: cosa.queue_free()
	cosa = null
	for i in 3: await get_tree().process_frame
	var id: String = _lista()[cual[tema]]
	centro = Vector3.ZERO
	match tema:
		0:
			var v := VehicleVisual.new()
			cosa = v
			add_child(v)
			v.setup(VehicleRegistry.config(id))
			centro = Vector3(0, 0.7, 0)
			lejos = 6.5
		1:
			var h := Human.create(StoryRun.look_of(id).duplicate(true) if id == "akari" else Gente.look(id))
			cosa = h
			add_child(h)
			h.play("idle")
			centro = Vector3(0, 0.95, 0)
			lejos = 3.2
		2:
			Pais.ensure()
			var a := Aeropuerto.new()
			a.sitio = Aeropuerto.de(id)
			cosa = a
			add_child(a)
			await a.armar()
			centro = Aeropuerto.marco(a.sitio) * Vector3(0, 8, 0)
			lejos = 150.0
	piso.position = Vector3(centro.x, 0.0 if tema < 2 else centro.y - 8.6, centro.z)
	_cielo()
	for b in _botones: b.disabled = false
	ocupado = false


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _dedos[e.index] = e.position
		else: _dedos.erase(e.index)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		if _dedos.size() == 2:
			var otro: Vector2 = _dedos[_dedos.keys().filter(func(k: int) -> bool: return k != e.index)[0]]
			_acerca(maxf(otro.distance_to(_dedos[e.index]), 1.0) / maxf(otro.distance_to(e.position), 1.0))
		elif _dedos.size() == 1:
			giro -= e.relative.x * 0.006
			alto = clampf(alto + e.relative.y * 0.004, 0.02, 1.4)
		_dedos[e.index] = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_acerca(0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.08)


func _acerca(k: float) -> void:
	var base: float = [6.5, 3.2, 150.0][tema]
	lejos = clampf(lejos * k, base * 0.25, base * 3.0)


func _process(_d: float) -> void:
	cam.fov = 45.0
	cam.look_at_from_position(centro + Vector3(sin(giro) * cos(alto), sin(alto), cos(giro) * cos(alto)) * lejos, centro)
	cielo.follow(cam.global_transform, Vector3.ZERO, centro)


func _prueba(carpeta: String) -> void:
	var mal := 0
	var solo := int(OS.get_environment("TEMA")) if OS.has_environment("TEMA") else -1      # TEMA=2: solo ese
	for t in TEMAS.size():
		if t > 0: await _tema()
		if solo >= 0 and t != solo: continue
		for i in 12: await get_tree().process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		print("taller ", TEMAS[t], " ", _lista()[cual[t]], " texturas MB ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6))
		if DisplayServer.get_name() != "headless": get_viewport().get_texture().get_image().save_png("%s/taller_%d.png" % [carpeta, t])
		var antes := cosa
		await _pasa(1)
		if cosa == null or cosa == antes: mal += 1
		_hora()
		_clima()
	print("RESULTADO taller: %d bien, %d mal" % [(TEMAS.size() if solo < 0 else 1) - mal, mal])
	get_tree().quit()
