class_name CreatorPanel
extends Control
## Protagonista: Ella o Él, los dos modelos del dueño, con su pelo y su ropa a eleccion. Sirve para partida nueva y peluqueria.
## Los demas personajes ya no se eligen (pedido del dueño): siguen existiendo en la ciudad y en la historia, y las partidas viejas conservan el suyo.

signal closed(ok: bool)

var look: Dictionary = Gente.look("prota_m")
var barber := false
var who := {"name": "", "surname": ""}
var mode := "vida"
var starting := false          ## partida nueva: pide nombre y modo
var _human: Human
var _vp: SubViewport
var _cam: Camera3D
var _opts: VBoxContainer
var _tab := "Personaje"
var _drag := false
var _lamps: Array[OmniLight3D] = []
var _own := {}                 ## lo elegido en cada personaje, para ir y volver sin perderlo

const HERO_COLORS := ["e8e4dc", "2a2b30", "b3261a", "d4622a", "d9a93a", "3f8f55", "2a8f98", "2f5fb0", "6a45b8", "c45a94", "8a5f3c", "8b9097"]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if barber:
		_tab = "Pelo"
	var bg := ColorRect.new()
	bg.color = UITheme.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var m := UITheme.safe_margins(self)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 0)
	add_child(h)
	var c := SubViewportContainer.new()
	c.stretch = true
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = 0.72
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			_drag = e.pressed
		elif e is InputEventMouseMotion and _drag:
			_human.rotation.y += e.relative.x * 0.01)
	h.add_child(c)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	c.add_child(_vp)
	_stage()
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := UITheme.box(Color(0.075, 0.082, 0.092), 0, 0, UITheme.LINE, Vector2(26, 14))
	st.content_margin_right = m.z + 6
	st.content_margin_top = m.y + 6
	st.content_margin_bottom = m.w
	p.add_theme_stylebox_override("panel", st)
	h.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UITheme.label("Peluquería · ¥3.750" if barber else "Tu personaje", 34, UITheme.TEXT, true))
	if starting:
		var n := HBoxContainer.new()
		n.add_theme_constant_override("separation", 10)
		v.add_child(n)
		for k: Array in [["name", "Nombre"], ["surname", "Apellido"]]:
			var e := LineEdit.new()
			e.placeholder_text = k[1]
			e.max_length = 16
			e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			e.custom_minimum_size.y = 54
			e.text_changed.connect(func(t: String) -> void: who[k[0]] = t.strip_edges())
			n.add_child(e)
	var tabs := HBoxContainer.new()
	tabs.name = "tabs"
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 12
	v.add_child(s)
	_opts = VBoxContainer.new()
	_opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opts.add_theme_constant_override("separation", 6)
	s.add_child(_opts)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 12)
	v.add_child(f)
	f.add_child(UITheme.button("Volver", func() -> void: closed.emit(false)))
	f.add_child(UITheme.button("Al azar", _random))
	var ok := UITheme.button("Empezar a vivir" if starting else "Listo", func() -> void: closed.emit(true), true)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(ok)
	_fill()


func _stage() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.04, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.68, 0.8)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR if Estilo.anime else Environment.TONE_MAPPER_ACES
	if Estilo.anime:
		e.background_color = Color("8fb4d8")
		e.ambient_light_color = Color(0.72, 0.72, 0.98)
		e.ambient_light_energy = 0.8
		var s := DirectionalLight3D.new()
		s.light_color = Color(1.0, 0.95, 0.86)
		s.light_energy = 1.45
		s.rotation = Vector3(-0.75, PI + 0.55, 0)
		_vp.add_child(s)
	var w := WorldEnvironment.new()
	w.environment = e
	_vp.add_child(w)
	for l: Array in [] if Estilo.anime else [[Vector3(1.6, 2.6, -2.2), Color(1, 0.93, 0.84), 5.0], [Vector3(-2.0, 1.8, -1.0), Color(0.55, 0.75, 1), 2.4], [Vector3(-0.8, 2.4, 2.2), Color(1, 0.35, 0.2), 6.0], [Vector3(1.4, 1.2, 2.0), Color(0.2, 0.7, 1), 3.0]]:
		var o := OmniLight3D.new()
		o.omni_range = 7.0
		o.light_color = l[1]
		o.set_meta("e", l[2])
		_lamps.append(o)
		_vp.add_child(o)
		o.position = l[0]
	var fl := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.1
	cy.bottom_radius = 1.2
	cy.height = 0.1
	fl.mesh = cy
	fl.position.y = -0.05
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.30, 0.34, 0.44) if Estilo.anime else Color(0.05, 0.055, 0.065)
	fm.roughness = 0.35
	fl.material_override = fm
	_vp.add_child(fl)
	_human = Human.create(look)
	_vp.add_child(_human)
	_human.rotation.y = 0.25
	_human.play("idle")
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_frame(true)


func _frame(now := false) -> void:
	for o in _lamps:          # los personajes prediseñados reciben la luz plena: con la misma potencia se queman los blancos
		o.light_energy = float(o.get_meta("e")) * (0.3 if Look.hero(look) != "" else 1.0)
	var eye := _human.skeleton.global_transform * _human.skeleton.get_bone_global_rest(_human.skeleton.find_bone("Bip01 Head")).origin
	var fy: float = eye.y + 0.09 if Look.hero(look) != "" or Estilo.anime else 1.62
	var face := _tab in ["Rostro", "Pelo"]
	var to := Vector3(0, fy, -1.35) if face else Vector3(0, 1.1, -4.4)
	var at := Vector3(0, fy, 0) if face else Vector3(0, 0.92, 0)
	var x := Transform3D(Basis.IDENTITY, to).looking_at(at)
	if now:
		_cam.transform = x
	else:
		create_tween().tween_property(_cam, "transform", x, 0.35).set_trans(Tween.TRANS_CUBIC)


func _apply(redo := true) -> void:
	_human.apply(look)
	_frame(true)
	if redo:
		_fill()


func _random() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var n := Look.random_look(r)
	if Look.hero(look) != "":
		for z: String in Look.HEROES[look.hero].zones:
			if not barber or z == "hair":
				look["h_" + z] = Color.from_hsv(r.randf(), r.randf_range(0.2, 0.75), r.randf_range(0.25, 0.9)).to_html(false)
		_apply()
		return
	if barber:
		for k in ["hair", "hair_style", "beard"]:
			look[k] = n[k]
		look.a_hair = _cortes()[r.randi() % _cortes().size()] if look.sex == "f" or Gente.prota(look) != "" else "corto"
	else:      # siempre uno de los dos: cambia el pelo y la ropa
		look = Gente.look("prota_f" if look.sex == "f" else "prota_m")
		look.hair = n.hair
		var cortes := _cortes()
		look.a_hair = cortes[r.randi() % cortes.size()]
		var ropa := _conjuntos()
		look.a_body = ropa[r.randi() % ropa.size()]
		look.a_de = look.outfit
	_apply()


func _fill() -> void:
	var tabs := find_child("tabs", true, false)
	for c in tabs.get_children():
		c.queue_free()
	var hid := Look.hero(look)
	if hid == "" and barber or not barber and _tab in ["Cuerpo", "Rostro"]:
		_tab = "Pelo" if barber else "Personaje"
	for t: String in (["Pelo"] if barber else ["Personaje"] + ["Pelo", "Ropa"] + (["Modo"] if starting else [])):
		tabs.add_child(Chip.make(t, t == _tab, func() -> void:
			_tab = t
			_frame()
			_fill(), 0))
	for c in _opts.get_children():
		c.queue_free()
	if hid != "" and _tab in ["Pelo", "Ropa"]:
		_hero_page(hid)
		return
	match _tab:
		"Personaje":
			_title("Protagonista de la historia")
			var g := _flow()
			var now := Gente.cual(look)
			if now == "" and hid == "":      # con otro pelo u otra ropa sigue siendo quien es
				now = "prota_f" if look.sex == "f" else "prota_m"
			for k: String in Gente.PROTA:
				g.add_child(_who(Gente.LISTA[k].name, now == k, _be.bind(k)))
			if now != "":
				_note(Gente.LISTA[now].frase)
		"Cuerpo":
			_chips("Cuerpo", [["Masculino", "m"], ["Femenino", "f"]], "sex", func(v: String) -> void:
				look.sex = v
				look.outfit = Look.faces(v)[0]
				look.a_body = ""
				look.a_hair = ""
				look.beard = Look.default_look(v).beard)
			_colors("Tono de piel", Look.ANIME_SKINS if Estilo.anime else Look.SKINS, "skin")
			_age()
			_slide("Altura", "height", 0.92, 1.08)
			if not Estilo.anime:
				_slide("Contextura", "build", 0.0, 1.0)
		"Rostro":
			var o := []
			for i in Look.FACE_NAMES.size():
				o.append([str(i + 1), i])
			if not Estilo.anime:
				_chips("Tipo de rostro", o, "face")
			_colors("Color de ojos", Look.EYES, "eyes")
			if not Estilo.anime:
				_slide("Cejas", "brow", 0.0, 1.0)
		"Pelo":
			if Estilo.anime:
				var now: String = "" if int(look.hair_style) == 3 else Look.anime(look).hair
				_pick("Peinado", _cortes().map(func(k: String) -> Array: return [Look.ANIME_HAIR_NAMES[k], k]) + [["Rapado", ""]], now, func(k: String) -> void:
					look.hair_style = 3 if k == "" else 0
					look.a_hair = k if k != "" else "corto")
				_colors("Color de pelo", Look.ANIME_HAIRS + Look.HAIRS.slice(Look.ANIME_HAIRS.size()), "hair")
				for k: Array in [["mechon", ""], ["mecha", 1]]:      # partidas viejas
					if not look.has(k[0]):
						look[k[0]] = k[1]
				_tints("Segundo color del pelo", "mechon", ["d01424", "f0a8c8", "8fd0f0", "2a50c8", "6a45b8", "2fae8a", "e8b84a", "e8eaf2", "1a1c24"], "Ninguno")
				if look.mechon != "":
					_chips("Dónde", [["Un mechón", 1], ["Las puntas", 2], ["Por dentro", 3]], "mecha")
				return
			var o := []
			for i in Look.HAIR_STYLES.size():
				o.append([Look.HAIR_STYLES[i], i])
			_chips("Peinado", o, "hair_style")
			_colors("Color de pelo", Look.HAIRS, "hair")
			if look.sex == "m":
				_slide("Barba", "beard", 0.0, 1.0)
		"Ropa":
			var o := []
			var f := Look.faces(look.sex)
			for i in 7:
				o.append(["Conjunto %d" % (i + 1), f[i]])
			if Estilo.anime:
				_pick("Conjunto", _conjuntos().map(func(k: String) -> Array: return [Look.ANIME_BODY_NAMES[k], k]), Look.anime(look).body, func(k: String) -> void:
					look.a_body = k
					look.a_de = look.outfit)
			else:
				_chips("Ropa inicial", o, "outfit")
			for k: Array in [["Parte de arriba", "top"], ["Falda o pantalón" if Estilo.anime else "Pantalón", "bottom"], ["Calzado", "shoes"]]:
				_tints(k[0], k[1])
			_accs()
		"Modo":
			for k: Array in [["vida", "Modo vida", "Empezás en una pieza alquilada con ¥75.000: hambre, sueño, trabajo, cuentas y todo por ganar."], ["libre", "Modo libre", "Ciudad abierta: dinero de sobra, vehículos y propiedades a elección, clima y hora a gusto, necesidades apagadas."]]:
				var b := UITheme.button(k[1], func() -> void:
					mode = k[0]
					_fill(), mode == k[0])
				_opts.add_child(b)
				_note(k[2])


func _who(n: String, on: bool, f: Callable) -> Control:
	var c := Chip.make(n, on, f, 0)
	c.custom_minimum_size = Vector2(150, 64)
	return c


## Los cortes y los conjuntos que se ofrecen: primero lo suyo; los peinados hechos para otra cabeza, no.
func _cortes() -> Array:
	var suyo: String = Gente.LISTA.get(Gente.prota(look), {}).get("a_hair", "")
	return ([suyo] if suyo != "" else []) + Look.ANIME_HAIR.filter(func(k: String) -> bool: return not k in Look.PELO_PROPIO)


func _conjuntos() -> Array:
	var suyo: String = Gente.LISTA.get(Gente.prota(look), {}).get("a_body", "")
	return ([suyo] if suyo != "" else []) + (Look.ANIME_F if look.sex == "f" else Look.ANIME_M)


## Toma uno de los personajes listos.
func _be(id: String) -> void:
	look = Gente.look(id)
	_apply()


## Toma un personaje con modelo propio, o vuelve al que se estaba armando ("").
func _hero(id: String) -> void:
	var hid := Look.hero(look)
	if hid == id:
		return
	_own[hid] = look
	look = _own.get(id, Look.hero_look(id) if id != "" else Look.default_look())
	_apply()


func _list(a: Array) -> String:
	return a[0] if a.size() == 1 else ", ".join(a.slice(0, -1)) + " y " + String(a[-1])


func _note(t: String) -> void:
	var l := UITheme.label(t, 20, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opts.add_child(l)


func _hero_page(id: String) -> void:
	var h: Dictionary = Look.HEROES[id]
	for z: String in h.zones:
		if (z == "hair") == (_tab == "Pelo"):
			_tints(h.zones[z], "h_" + z, HERO_COLORS)
	if _tab == "Ropa":
		if not Look.pieces(id).is_empty():
			_title("Piezas")
			var g := _flow()
			for p: Array in Look.pieces(id, look):
				g.add_child(Chip.make(p[1], Look.wears(look, p[0]), func() -> void:
					Look.toggle_piece(look, p[0])
					_apply(), 0))
		_accs()


func _accs() -> void:
	_title("Accesorios")
	var g := _flow()
	for k: Array in [["Gorra", "cap"], ["Gorro", "beanie"], ["Lentes", "glasses"], ["Mochila", "backpack"], ["Reloj", "watch"], ["Hilo rojo", "hilo"]]:
		if Look.hero(look) != "" and k[1] in ["cap", "beanie"]:
			continue          # el peinado del modelo no deja lugar
		g.add_child(Chip.make(k[0], k[1] in look.acc, func() -> void:
			if k[1] in look.acc:
				look.acc.erase(k[1])
			else:
				look.acc.append(k[1])
			_apply(), 0))


func _title(t: String) -> void: _opts.add_child(UITheme.label(t, 20, UITheme.MUTED))


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	_opts.add_child(f)
	return f


func _chips(t: String, o: Array, k: String, f := Callable()) -> void:
	_title(t)
	var g := _flow()
	for e: Array in o:
		var b := Chip.make(e[0], look[k] == e[1] or (e[1] is int and look[k] is float and int(look[k]) == e[1]), func() -> void:
			if f.is_valid():
				f.call(e[1])
			else:
				look[k] = e[1]
			_apply(), 0)
		b.custom_minimum_size.x = 56
		g.add_child(b)


func _pick(t: String, o: Array, now: String, f: Callable) -> void:
	_title(t)
	var g := _flow()
	for e: Array in o:
		g.add_child(Chip.make(e[0], e[1] == now, func() -> void:
			f.call(e[1])
			_apply(), 0))


func _colors(t: String, list: Array, k: String) -> void:
	_title(t)
	var g := _flow()
	for i in list.size():
		var s := Swatch.new()
		s.color = (list[i] as Color).linear_to_srgb()
		s.custom_minimum_size = Vector2(56, 56)
		s.selected = int(look[k]) == i
		s.picked.connect(func(_x: Variant = null) -> void:
			look[k] = i
			_apply())
		g.add_child(s)


func _tints(t: String, k: String, list := ["d9d6cf", "17181b", "8f1d12", "1f3f6e", "2c5a3e", "b08a3a", "6b4a30", "7a7d82"], none := "Original") -> void:
	_title(t)
	var g := _flow()
	g.add_child(Chip.make(none, String(look[k]) == "", func() -> void:
		look[k] = ""
		_apply(), 0))
	for c: String in list:
		var s := Swatch.new()
		s.color = Color(c)
		s.custom_minimum_size = Vector2(50, 50)
		s.selected = String(look[k]) == c
		s.picked.connect(func(_x: Variant = null) -> void:
			look[k] = c
			_apply())
		g.add_child(s)


func _age() -> void:
	_title("Edad: %d años" % Look.years(look))
	var head: Control = _opts.get_child(-1)
	var s := HSlider.new()
	s.min_value = 12
	s.max_value = 80
	s.step = 1
	s.value = Look.years(look)
	s.custom_minimum_size.y = 44
	s.value_changed.connect(func(v: float) -> void:
		look["age"] = int(v)
		for l in [head] + head.find_children("*", "Label", true, false):
			if l is Label:
				l.text = "Edad: %d años" % int(v))
	s.drag_ended.connect(func(_c: bool) -> void: _apply(false))
	_opts.add_child(s)
	_note("Con menos de 18 vas a la escuela en horario de clases, y no hay parejas, hijos, alcohol ni armas de fuego. De 12 a 18 años cambia también la estatura.")


func _slide(t: String, k: String, lo: float, hi: float) -> void:
	_title(t)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = float(look[k])
	s.custom_minimum_size.y = 44
	s.value_changed.connect(func(v: float) -> void:
		look[k] = v
		_apply(false))
	_opts.add_child(s)
