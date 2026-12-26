class_name Final
extends Apertura
## La escena final, al terminar el ultimo episodio: el espejo de la apertura. Ahora a Akari la ven todos y quien se olvido es la otra persona.
## Las frases son las que ella dijo durante la historia, con su misma grabacion. Las fotos son las que saco quien juega. Despues, los creditos.

const DICE := [
	["d3ba396f9e", "Hacemos un trato. Todas las noches te pregunto mi nombre. Y vos me lo decís.", 2.0, 6.6],
	["53449b6ae0", "Gracias por caminar tan rápido. Gracias por el helado que me debés. Gracias por la escalera.", 11.4, 9.8],
	["413f1ef01d", "Dos. Shibuya. Bailamos delante de mil personas. Vos bailás espantoso.", 25.0, 7.2],
	["7a6db70633", "Cinco vale. Seis, Yokohama, una grulla torcida. Siete, el Fuji. «¡Ahora!».", 34.0, 9.6],
	["6556d12524", "Dieciocho, yuzu. Diecinueve, las cartas. Veinte, un farol con mi nombre. Veintiuno, el pulpo.", 45.4, 10.5],
	["52af1f3390", "Porque tenía ocho motivos.", 57.4, 3.7],
	["44c5d97df7", "Prefiero que nadie me vea. Prefiero que nadie me vea nunca… si vos te acordás de mí.", 65.0, 9.9],
	["699ef0a248", "{yo}. Si algún día no te acordás de mí… ¿te voy a quedar en las manos?", 85.4, 7.2],
	["d139e4c15b", "Estás llorando.", 109.0, 1.0],
	["dd2021244b", "Me llamo Akari.", 124.2, 4.0],
]
const ESCENAS := [
	[0.0, "", ""], [7.8, "muelle", "sola"], [15.6, "muelle", "muneca"], [23.0, "muelle", "fotos"], [63.4, "muelle", "llora"], [76.4, "muelle", "apagado"],
	[83.4, "escalera", "dos"], [93.4, "escalera", "pulso"], [99.8, "escalera", "nosabe"], [107.6, "escalera", "ella"], [114.4, "escalera", "arriba"], [122.0, "", ""],
	[CREDITOS, "muelle", "creditos"], [1e6, "", "fin"],
]
const CREDITOS := 130.4
## [episodio, cuando entra, donde (0..1 de la pantalla), giro]. Al irse se lleva una luz del agua.
const FOTOS := [["a02", 25.0, Vector2(0.24, 0.37), -0.07], ["a05", 32.4, Vector2(0.76, 0.35), 0.06], ["a06", 36.4, Vector2(0.25, 0.42), 0.05], ["a07", 40.6, Vector2(0.75, 0.40), -0.05],
	["a18", 45.6, Vector2(0.24, 0.36), 0.06], ["a19", 48.4, Vector2(0.76, 0.42), -0.06], ["a20", 51.2, Vector2(0.27, 0.40), -0.04], ["a21", 54.2, Vector2(0.74, 0.37), 0.05]]
const DURAN := 6.2
const TIRONES := [95.6, 96.7]
const VELOCIDAD := 62.0                  ## de los creditos, en puntos por segundo

const ARRIBA := 43.0                     ## escalon donde se paran: casi arriba, contra el cielo

var _otra: Human
var _rollo: Control
var _lista: VBoxContainer
var _album: Array[Control] = []          ## las que pasan durante la escena
var _recuerdos: Array[Control] = []      ## las que vuelven en los creditos
var _y := 0.0
var _fin := -1.0
var _tiro2 := 0


func _init() -> void:
	planos = ESCENAS
	voces = DICE.map(func(v: Array) -> Array: return [v[0], StoryRun.dicho(v[1]) if Life.active else String(v[1]).replace("{yo}. ", ""), v[2]])
	duras = DICE.map(func(v: Array) -> float: return v[3])
	negros = [[0.0, 7.8, 1.6], [82.2, 83.4, 1.4], [121.6, CREDITOS, 1.8]]
	blancos = []
	cuando_titulo = 1e6
	musica = "triste"


## Solo hacen falta la escalera y el muelle.
func _lugares() -> void:
	_escalera()
	_orilla()
	_otra = _set.escalera.get_node("Arriba")
	_otra.position = _peld(ARRIBA, 0.72)
	_otra.rotation.y = 0.0
	_yo.position = _peld(ARRIBA, 1.62)
	_hilo("par", _set.escalera, 0.0042, func() -> PackedVector3Array:
		var a := _mano_de(_yo)
		var z := _mano_de(_otra)
		return PackedVector3Array([a + Vector3(0.013, 0.004, 0.0), a + Vector3(-0.16, -0.09, 0.02), a.lerp(z, 0.5) + Vector3(0.0, -0.32, 0.22), z + Vector3(0.04, -0.12, 0.20), z]))


func _interfaz() -> void:
	super()
	for q: Array in FOTOS:
		var f := _foto_de(q[0], Vector2(420, 210))
		if f:
			f.set_meta("q", q)
			_album.append(f)
			_pantalla.add_child(f)
			_pantalla.move_child(f, 0)
	_creditos()
	_pantalla.move_child(_rollo, 0)


## Una foto del album de esta partida, como copia en papel. Null si no la saco.
func _foto_de(id: String, tam: Vector2) -> Control:
	var pie := ""
	for f: Dictionary in Life.story.rec().fotos if Life.active else []:
		if f.id == id:
			pie = f.pie
	var ruta := StoryRun.foto_de(id)
	if pie == "" or not FileAccess.file_exists(ruta):
		return null
	var im := Image.load_from_file(ruta)
	if im == null:
		return null
	im.generate_mipmaps()
	var p := Panel.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.97, 0.94, 0.89)
	e.set_corner_radius_all(3)
	e.shadow_color = Color(0.02, 0.01, 0.06, 0.35)
	e.shadow_size = 14
	e.anti_aliasing_size = 1.6
	p.add_theme_stylebox_override("panel", e)
	p.size = tam + Vector2(28, 62)
	p.pivot_offset = p.size * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.0
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(im)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.position = Vector2(14, 14)
	t.size = tam
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/foto_recuerdo.gdshader")
	t.material = m
	p.add_child(t)
	var l := HiloMenu.serif(20, pie, Color(0.25, 0.16, 0.18))
	l.position = Vector2(14, tam.y + 18)
	l.size = Vector2(tam.x, 36)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	p.add_child(l)
	p.set_meta("m", m)
	return p


# ---------------------------------------------------------------- creditos

func _creditos() -> void:
	_rollo = ColorRect.new()
	(_rollo as ColorRect).color = Color(0.02, 0.01, 0.05, 0.58)
	_rollo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rollo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rollo.visible = false
	_pantalla.add_child(_rollo)
	for c: Dictionary in Life.story.rec().fotos if Life.active else []:
		if _recuerdos.size() < 34:
			var f := _foto_de(c.id, Vector2(520, 260))
			if f:
				_recuerdos.append(f)
				_rollo.add_child(f)
	_lista = VBoxContainer.new()
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_theme_constant_override("separation", 10)
	var x := 0.70 if not _recuerdos.is_empty() else 0.5
	_lista.anchor_left = x
	_lista.anchor_right = x
	_lista.offset_left = -400.0 if x == 0.5 else -350.0
	_lista.offset_right = -_lista.offset_left
	_rollo.add_child(_lista)
	var t := HiloMenu.titulo(120)
	for l: Label in t.find_children("*", "Label", true, false):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lista.add_child(t)
	_aire(40)
	_parrafo("Las luces de Akari", 34)
	_parrafo("Una historia de treinta y dos lugares", 20, UITheme.MUTED)
	_aire(70)
	var gente := {}
	var b := Life.story.book()
	for k: String in b.cast:
		gente[k] = b.cast[k].name
	if Life.active:
		_rubro("Quien se olvidó para que ella volviera", [String(Life.s.name)])
	_rubro("La chica que nadie veía", ["Akari"])
	_rubro("La esperaron", ["Ren", "Kiku", "El Farolero", "Yoru"])
	for k: String in ["akari", "ren", "kiku", "farolero", "yoru"]:
		gente.erase(k)
	_rubro("Guardaron una luz", [" · ".join(PackedStringArray(gente.values()))])
	_aire(50)
	for q: Array in Credits.LIST:
		_rubro(q[0], q[1], 17)
	_aire(60)
	_parrafo("Un juego personal, sin fines de lucro, hecho con mucho cariño.", 22)
	_parrafo("Gracias por acompañar a Akari hasta el final.", 22)
	_aire(60)
	_parrafo("Si alguna vez tira dos veces… soy yo.", 30, Color("#ffd9c6"))


func _aire(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(c)


func _parrafo(s: String, tam: int, c := HiloMenu.PAPEL) -> void:
	var l := HiloMenu.serif(tam, s, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.add_child(l)


func _rubro(titulo: String, renglones: Array, tam := 25) -> void:
	_parrafo(titulo, 21, HiloMenu.ROJO.lightened(0.25))
	for r: String in renglones:
		_parrafo(r, tam)
	_aire(30)


## Pasa los creditos: suben solos, y con el dedo apoyado van mas rapido.
func _rodar(dt: float) -> void:
	var alto := _pantalla.size.y
	var largo := _lista.get_combined_minimum_size().y      # no `size`: antes de tener ancho, los renglones partidos la estiran y no se achica sola
	var fin := largo - alto * 0.45      # el ultimo renglon queda a la altura de los ojos
	var rapido := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _saltar.is_hovered()
	_y = minf(_y + dt * VELOCIDAD * (6.0 if rapido else 1.0), fin + alto)
	_lista.position.y = alto - _y
	if not _recuerdos.is_empty():
		var cada := maxf((fin + alto) / VELOCIDAD / _recuerdos.size(), 3.0)
		var s := _y / VELOCIDAD
		for i in _recuerdos.size():
			var x := s - i * cada
			var f := _recuerdos[i]
			f.visible = x > 0.0 and x < cada + 0.9
			if f.visible:
				f.modulate.a = _su(x, 0.0, 0.9) * (1.0 - _su(x, cada, cada + 0.9))
				f.rotation = 0.03 if i % 2 == 0 else -0.03
				f.position = Vector2(_pantalla.size.x * 0.25, alto * 0.5) - f.size * 0.5 + Vector2(0, 14.0 - 6.0 * x)
				(f.get_meta("m") as ShaderMaterial).set_shader_parameter("olvido", 1.0 - _su(x, 0.3, minf(2.6, cada * 0.6)))      # vuelven
	if _y >= fin + alto and _fin < 0.0:
		_fin = 0.0
	if _fin >= 0.0:
		_fin += dt
		_tela.color.a = _su(_fin, 5.0, 7.0)
		if _fin > 7.4:
			_salir()


# ---------------------------------------------------------------- planos

func _process(dt: float) -> void:
	super(dt)
	if _listo and not quieta and t >= CREDITOS:
		_rodar(minf(dt, 0.1))


func _a(s: float) -> void:
	super(s)
	for f: Control in _album:
		var q: Array = f.get_meta("q")
		var x := t - float(q[1])
		f.visible = x > 0.0 and x < DURAN
		if f.visible:
			var u := x / DURAN
			f.modulate.a = _su(x, 0.0, 0.8) * (1.0 - _su(x, DURAN - 1.3, DURAN))
			f.rotation = float(q[3]) * (1.0 + 0.5 * u)
			f.scale = Vector2.ONE * (1.05 - 0.05 * _su(u))
			f.position = _pantalla.size * (q[2] as Vector2) - f.size * 0.5 + Vector2(0, 26.0 - 40.0 * u)
			(f.get_meta("m") as ShaderMaterial).set_shader_parameter("olvido", _su(x, 1.9, DURAN - 1.0))
	if t >= 23.0 and t < 63.4:      # con cada recuerdo se apaga un tramo del agua
		var k := 0.0
		for q: Array in FOTOS:
			k += _su(t, float(q[1]) + 2.6, float(q[1]) + DURAN) / FOTOS.size()
		_muelle.apagar(k)


func _empieza(n: String, que: String) -> void:
	match que:
		"sola", "fotos":
			_muelle.roja(0.0)
			_aka.visible = true
			_aka.rotation.y = 0.0
			_aka.play("idle", 1.0, 0.0)
			_ojos(_aka, null)
			_viento(_aka, Vector3(-3.4, 0.2, 1.1), 1.4)
			if que == "sola": _muelle.apagar(0.0)
			_hilos.muelle.c = null
		"muneca":
			_aka.play("mira_muneca", 1.0, 0.0)
			_ojos(_aka, null)
			_cara(_aka, "melancolia", 1.0, 0.01)
		"llora":
			_muelle.apagar(1.0)
			_aka.play("idle", 1.0, 0.0)
			_aka.rotation.y = PI * 0.62
			_cara(_aka, "vidriosos", 1.0, 0.01)
			_cuerpo(_aka, "melancolia")
			_ojos(_aka, null)
		"apagado":
			_aka.rotation.y = 0.0
			_ojos(_aka, null)
			_hilos.muelle.c = null
		"dos", "arriba":
			for h: Human in [_yo, _otra]:
				h.play("idle", 1.0, 0.0)
				_ojos(h, null)
			_yo.rotation.y = 0.0
			_otra.rotation.y = 0.0
			_cara(_otra, "dulce", 1.0, 0.01)
			_cara(_yo, "sereno", 1.0, 0.01)
			_hilos.par.c = null
			if que == "arriba":
				_ojos(_yo, _yo.global_position + Vector3(-0.6, 6.0, -9.0))
				_ojos(_otra, _yo.global_position + Vector3(-0.6, 6.0, -9.0))
		"pulso":
			_yo.play("mira_muneca", 1.0, 0.0)
			_cara(_yo, "duda", 0.8, 0.01)
			_ojos(_yo, null)
		"nosabe":
			_cara(_yo, "duda", 0.8, 0.01)
			_cuerpo(_yo, "melancolia")
		"ella":
			_yo.play("idle", 1.0, 0.3)
			_cara(_otra, "vidriosos", 1.0, 0.01)
			_otra.rotation.y = -0.20
			_ojos(_otra, _yo.global_position + Vector3(0, 1.45, 0))
		"creditos":
			_muelle.roja(0.0)
			_muelle.apagar(0.0)
			_aka.visible = true
			_aka.rotation.y = 0.0
			_aka.play("idle", 1.0, 0.0)
			_ojos(_aka, null)
			_rollo.visible = true
			_y = 0.0
			AudioManager.play_story("final")
	if n == "escalera":
		_hilos.escalera.i.visible = false
		_hilos.escalera.punta.visible = false
	if n == "muelle":
		_hilos.suelto.i.visible = false
		_hilos.suelto.punta.visible = false
		_brillo.visible = false
	_hilos.par.i.visible = n == "escalera"
	_hilos.par.punta.visible = false


func _encuadre(n: String, que: String, x: float, d: float) -> void:
	var u := clampf(x / d, 0.0, 1.0)
	var luna := Vector3(MenuStage.EJE + 0.115 * 8.0, 1.90, -9.05)
	match que:
		"sola":
			if x < 0.12: _tender("muelle")
			_mira(Vector3(MenuStage.EJE - 0.115 * (3.6 - 1.4 * _su(u)), 1.70 - 0.30 * _su(u), 3.6 - 1.4 * _su(u)), luna, 46.0 - 3.0 * u)
			_corre("muelle", 1.0, 0.05)
		"muneca":
			if x < 0.12: _tender("muelle")
			var m := _mano_de(_aka)
			_mira(m + Vector3(0.66 - 0.12 * u, 0.34, 0.62 - 0.1 * u), m + Vector3(-0.10, 0.10, -0.22), 40.0)
			_corre("muelle", 1.0, 0.015)
		"fotos":      # todo en el eje: torii, luna y ella; las fotos van a los costados
			if x < 0.12: _tender("muelle")
			_mira(Vector3(MenuStage.EJE - 0.115 * (1.9 - 2.4 * u), 1.35 - 0.2 * u, 1.9 - 2.4 * u), luna, 44.0 - 2.0 * u)
			_corre("muelle", 1.0, 0.04)
		"llora":
			_cara(_aka, "llanto" if x > 5.6 else "vidriosos", 1.0, 1.4)
			var c := _aka.position + Vector3(0, 1.44, 0)
			var f := Basis(Vector3.UP, _aka.rotation.y) * Vector3(0, 0, -1)
			_mira(c + f.rotated(Vector3.UP, 0.30) * (1.05 - 0.17 * _su(u)), c + Vector3(0, -0.02, 0) + f.cross(Vector3.UP) * 0.06, 30.0)
			_corre("muelle", 0.0)
		"apagado":      # se aleja: quedan la luna y ella
			if x < 0.12: _tender("muelle")
			_mira(Vector3(MenuStage.EJE - 0.115 * (1.4 + 2.6 * _su(u)), 1.3 + 0.5 * u, 1.4 + 2.6 * _su(u)), luna, 44.0)
			_corre("muelle", 1.0, 0.03)
		"dos":
			_tender("par")
			var p := (_yo.position + _otra.position) * 0.5
			_mira(p + Vector3(0.7 - 0.6 * u, -0.75 + 0.35 * _su(u), 5.6 - 1.2 * _su(u)), p + Vector3(-0.25, 1.95, -1.5), 44.0)
			_corre("par", 1.0, 0.012)
		"pulso":
			_tender("par")
			var tira := 0.0
			for i in 2:
				var q: float = t - TIRONES[i]
				if q > 0.0 and q < 0.6:
					tira = maxf(tira, exp(-q * 6.0) * _su(q, 0.0, 0.05))
				if q > 0.0 and q < 0.4 and _tiro2 == i:
					_tiro2 = i + 1
					AudioManager.ui("note_%d" % (2 + i * 2), -4.0)
					Haptics.pulse(60 + 40 * i, 0.8)
					_cara(_yo, "sorpresa", 0.6, 0.15)
			var m := _mano_de(_yo)
			_mira(m + Vector3(-0.26 - 0.05 * u, 0.16, -0.50) + Vector3(-0.02, 0.014, 0.0) * tira, m + Vector3(-0.03, -0.01, 0.04), 33.0)
			_corre("par", 1.0, 0.012 + 0.05 * tira)
		"nosabe":
			_tender("par")
			_cara(_yo, "vidriosos" if x < 3.0 else "llanto", 0.9, 1.6)
			var c := _yo.position + Vector3(0, _alto(_yo), 0)
			_mira(c + Vector3(-0.38 + 0.08 * u, -0.10, -0.92 + 0.10 * u), c + Vector3(-0.04, -0.03, 0), 32.0)
			_corre("par", 1.0, 0.012)
		"ella":
			_tender("par")
			_cara(_otra, "vidriosos" if x < 2.6 else "sonrisa_llorosa", 1.0, 1.2)
			var c := _otra.position + Vector3(0, _alto(_otra), 0)
			_mira(c + Vector3(0.44 - 0.06 * u, 0.03, -0.90), c + Vector3(-0.03, -0.03, 0), 33.0)
			_corre("par", 1.0, 0.012)
		"arriba":      # se quedan ahi, y la camara sube
			_tender("par")
			var p := (_yo.position + _otra.position) * 0.5
			var k := _su(u)
			_mira(p + Vector3(0.0, 0.2 + 1.2 * k, 3.4 + 1.8 * k), p + Vector3(-0.20, 1.9 + 4.4 * k, -4.0), 46.0)
			_corre("par", 1.0, 0.012)
		"creditos":
			if x < 0.12: _tender("muelle")
			_mira(Vector3(MenuStage.EJE - 0.115 * (3.4 + 0.5 * sin(x * 0.05)), 1.6, 3.4 + 0.5 * sin(x * 0.05)), luna, 46.0)
			_corre("muelle", 1.0, 0.05)
		_: super(n, que, x, d)


## Altura de los ojos, para que el encuadre sirva con cualquier estatura.
static func _alto(h: Human) -> float:
	var sk := h.skeleton
	var i := sk.find_bone("Bip01 Head")
	return (sk.global_transform * sk.get_bone_global_pose(i)).origin.y - h.global_position.y + 0.06 if i >= 0 else 1.42


## El primer toque pasa a los creditos; el segundo sale.
func saltar() -> void:
	if t < CREDITOS and _listo:
		AudioManager.callar()
		_voz = voces.size()
		_sub.text = ""
		_a(CREDITOS)
		return
	_salir()


func _salir() -> void:
	if _saliendo:
		return
	_saliendo = true
	_listo = false
	AudioManager.callar()
	_tela.color.a = 1.0
	_saltar.visible = false
	if Life.active:
		Life.s.final = true
		Life.save_game()
	termino.emit()
	if get_tree().current_scene == self:
		Game.change_scene("res://scenes/open_world.tscn" if Life.active else "res://scenes/menu.tscn")
