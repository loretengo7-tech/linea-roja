class_name LifeUI
extends CanvasLayer
## Interfaz del modo vida: HUD, controles, pantallas, dialogos y minijuegos.
## Cada pantalla es una funcion de uno de los modulos de `_mods`; `open("banco")` busca la funcion por nombre.

## El clima de ahora, con el tifon por su nombre.
static func clima() -> String: return "Tifón" if Life.tifon() > 0.15 else WEATHER_NAMES[Life.weather()]
const WEATHER_NAMES := {"clear": "Despejado", "partly": "Algo nublado", "cloudy": "Nublado", "drizzle": "Llovizna", "rain": "Lluvia fuerte", "storm": "Tormenta", "fog": "Niebla", "wind": "Ventoso", "snow": "Nieve"}

var world: OpenWorld
var root: Control
var hud: LifeHUD
var foot: FootControls
var car: TouchControls
var input: PlayerInput
var icons: IconMaker
var page := ""
var args := {}
var mode := "foot"
var decor: DecorMode
var builder: BuildMode
var _mods: Array = []
var _screen: Control
var _dialog: Control
var _game: MiniGame
var _veil: ColorRect
var _scroll := 0
var _scroller: ScrollContainer
var _money: Label
var _photo := false
var _compu := false             ## se esta usando una computadora: todo se abre en su ventana
var _handset := false              ## lo que se ve esta adentro del telefono
var _back := Callable()


func setup(w: OpenWorld) -> void:
	world = w
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UITheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	icons = IconMaker.new()
	add_child(icons)
	foot = FootControls.new()
	foot.world = w
	root.add_child(foot)
	var wheel := ArmsWheel.new()
	wheel.world = w
	root.add_child(wheel)
	foot.wheel = wheel
	car = TouchControls.new()
	root.add_child(car)
	car.visible = false
	input = PlayerInput.new()
	add_child(input)
	input.touch = car
	input.enabled = false
	var way := Waypoint.new()
	root.add_child(way)
	way.setup(w)
	hud = LifeHUD.new()
	hud.ui = self
	root.add_child(hud)
	hud.setup(w)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	for m: LifePages in [PagesShop.new(), PagesHome.new(), PagesCity.new(), PagesPhone.new(), PagesFun.new(), PagesFamily.new(), PagesTele.new(), PagesManga.new(), PagesRed.new(), PagesMado.new(), PagesRuedas.new(), PagesPC.new(), PagesGuia.new()]:
		m.ui = self
		m.world = w
		_mods.append(m)
	for s: Signal in [car.pause_pressed, input.pause_pressed]:
		s.connect(func() -> void: _pause())
	for s: Signal in [car.camera_pressed, input.camera_pressed]:
		s.connect(func() -> void:
			if world.fleet.driving:
				world.car_cam.next()
				SaveSystem.set_setting("camera", world.car_cam.mode))
	for s: Signal in [car.reset_pressed, input.reset_pressed]:
		s.connect(func() -> void:
			if world.fleet.driving:
				world.fleet.upright())
	set_mode("foot")


func _pause() -> void:
	if _dialog == null and page != "":
		close()
	elif blocked():
		Game.press_closer()
	else:
		open("menu")


func blocked() -> bool: return page != "" or _dialog != null or _game != null or decor != null or builder != null or _photo or (world.story != null and world.story.holds())


## Montos para mandarle dinero a alguien conectado (lo usan varias pantallas).
func pay_box(b: VBoxContainer, id: int) -> void:
	for m: LifePages in _mods:
		if m is PagesPhone:
			m.pay_box(b, id)


func set_mode(m: String) -> void:
	mode = m
	_apply()


func _apply() -> void:
	var b := blocked()
	var see := builder != null and builder.showing()
	foot.mode = "free" if decor or _photo or see else ("foot" if mode == "foot" else "craft")
	foot.visible = (mode != "car" and not b) or decor != null or _photo or see
	foot.pad = 196.0 if decor else 0.0
	foot.layout()
	car.visible = mode == "car" and not b
	car.release_all()
	input.vehicle = world.fleet.driving
	input.enabled = mode == "car" and not b
	if mode == "car" and b and world.fleet.driving:
		world.fleet.driving.throttle = 0.0
		world.fleet.driving.steer = 0.0
		world.fleet.driving.brake = 0.6
	world.walker.locked = b
	hud.visible = not _photo and decor == null and builder == null and not (world.story != null and world.story.holds())
	hud.set_mode(mode, b)


# ------------------------------------------------------------- pantallas

func open(id: String, a := {}) -> void:
	if world.walker.busy() and id != "job_result":
		world.walker.finish_act()
	if page != id:
		_scroll = 0
	_compu = id == "compu" or a.get("pc", false) or _compu and page != ""
	_handset = not _compu and (id == "phone" or _handset and page != "")
	page = id
	args = a
	world.cam.pan = 0.0
	if id == "phone" and not _compu and world.walker.mode == Walker.Mode.FOOT and not world.walker.loaded:
		world.walker.stance = "phone"
		world.walker.human.prop("phone")
	refresh()
	_apply()


func refresh() -> void:
	if page == "":
		return
	if is_instance_valid(_scroller):
		_scroll = _scroller.scroll_vertical
	_clear()
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_screen)
	AkaiPhone.current = null
	# Un acceso al inicio compartido debe conservar el dispositivo en uso.
	var pantalla := "compu" if _compu and page == "phone" and args.get("app", "home") == "home" else page
	for m: LifePages in _mods:
		if m.has_method(pantalla):
			m.call(pantalla, args)
			if AkaiPhone.current == null:
				AkaiPhone.view = ""
			if is_instance_valid(_scroller):
				var s := _scroller
				var y := _scroll
				(func() -> void:
					await get_tree().process_frame
					if is_instance_valid(s):
						s.scroll_vertical = y).call()
			return
	push_error("Pantalla desconocida: " + page)
	close()


func _clear() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	_screen = null
	_scroller = null
	_money = null


## La mision elegida pasa a ser la que se sigue: su lugar queda en el minimapa, el mapa y la calle.
func track(m: Dictionary) -> void:
	Life.s.missions["track"] = m.id
	var h := Life.missions.where(m, world.focus())
	if world.target.get("kind", "") != "job":
		world.clear_target()
		if not h.is_empty():
			world.set_target(h.name, h.out, "mission")
	close()
	Life.notify("Siguiendo: " + m.name, Life.missions.how(m, world.focus()), "info")


func close() -> void:
	if page == "":
		return
	var was := page
	page = ""
	_handset = false
	_compu = false
	if AkaiPhone.view != "":
		AkaiPhone.leave(root)
	_clear()
	if was == "talk":
		world.cam.back()
		world.cam.talk_with = null
	if world.walker.stance != "" and not world.walker.busy():
		world.walker.stance = ""
		if not world.doing.on():
			world.walker.human.prop("")
	get_tree().paused = false
	Life.touch()
	_apply()
	if not world.walker.busy() and world.walker.mode == Walker.Mode.FOOT:
		world.walker.human.play("idle")


## Panel lateral con titulo, dinero y contenido desplazable. Devuelve la caja donde agregar filas.
func panel(title: String, sub := "", width := 0.6, back := Callable()) -> VBoxContainer:
	var vp := root.size
	var m := UITheme.safe_margins(root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(shade)
	_back = back
	if _compu:
		return _panel_in(PagesPC.ventana(self), title, sub, back if back.is_valid() else inicio)
	if _handset:
		return _panel_in(AkaiPhone.app(self), title, sub, back)
	var p := PanelContainer.new()
	var st := UITheme.box(Color(UITheme.INK, 0.965), 0, 0, UITheme.LINE, Vector2(0, 0))
	st.border_width_left = 3 if width < 0.99 else 0
	st.border_color = UITheme.ACCENT
	st.content_margin_left = 28 if width < 0.99 else m.x + 8
	st.content_margin_right = m.z + 8
	st.content_margin_top = m.y + 10
	st.content_margin_bottom = m.w
	p.add_theme_stylebox_override("panel", st)
	p.position = Vector2(vp.x * (1.0 - width), 0)
	p.size = Vector2(vp.x * width, vp.y)
	_screen.add_child(p)
	return _fill(p, title, sub, back)


func _panel_in(hold: Control, title: String, sub: String, back: Callable) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.size = hold.size
	hold.add_child(p)
	return _fill(p, title, sub, back if back.is_valid() else func() -> void: open("phone", {}))


## Volver desde el borde del telefono.
func phone_back() -> void:
	if _back.is_valid():
		_back.call()
	else:
		inicio()


## Pantalla de inicio del aparato que se esta usando: telefono o computadora.
func inicio() -> void: open("compu" if _compu else "phone", {})


func _fill(p: PanelContainer, title: String, sub: String, back: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if back.is_valid():
		var bb := UITheme.button("‹", back)
		bb.custom_minimum_size = Vector2(58, 56)
		h.add_child(bb)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", -4)
	h.add_child(tv)
	var tl := UITheme.label(title, 34, UITheme.TEXT, true)
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(tl)
	if sub != "":
		var sl := UITheme.label(sub, 19, UITheme.MUTED)
		sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(sl)
	_money = UITheme.label("", 21, UITheme.TEXT)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(_money)
	_money.text = "Efectivo %s\nBanco %s" % [Life.money(Life.s.cash), Life.money(Life.s.bank)]
	var c := UITheme.button("Cerrar", inicio if _compu else close)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	_scroller = ScrollContainer.new()
	_scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroller.scroll_deadzone = 12
	v.add_child(_scroller)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	_scroller.add_child(box)
	box.set_meta("head", v)
	return box


func tabs(box: VBoxContainer, names: Array, cur: String, pick: Callable) -> void:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.custom_minimum_size.y = 54
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	s.add_child(h)
	for n: Variant in names:
		var id: String = n[0] if n is Array else n
		var b := Chip.make(n[1] if n is Array else n, id == cur, pick.bind(id))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		h.add_child(b)
	var head: VBoxContainer = box.get_meta("head")
	head.add_child(s)
	head.move_child(s, 1)


## Fila con icono, texto y botones. `btns`: [[texto, accion, principal?, apagado?]].
func row(box: Container, title: String, sub := "", btns := [], icon: Control = null, right := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(1, 1, 1, 0.045), 6, 0, UITheme.LINE, Vector2(14, 8)))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if icon:
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var t := UITheme.label(title, 23)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if sub != "":
		var l := UITheme.label(sub, 18, UITheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	if right != "":
		var r := UITheme.label(right, 25, UITheme.TEXT, true)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(r)
	for b: Array in btns:
		var q := Chip.make(b[0], b.size() > 2 and b[2], b[1], 0)
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		q.disabled = b.size() > 3 and b[3]
		h.add_child(q)
	return p


func note(box: Container, text: String, color := UITheme.MUTED, size := 20) -> Label:
	var l := UITheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l


func title(box: Container, text: String) -> void:
	var l := UITheme.label(text, 26, UITheme.TEXT, true)
	box.add_child(l)


func buttons(box: Container, list: Array) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	box.add_child(f)
	for b: Array in list:
		var q := Chip.make(b[0], b.size() > 2 and b[2], b[1], 0)
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		f.add_child(q)
	return f


func bar(box: Container, name_: String, v: float, color := UITheme.TEXT) -> void:
	var h := HBoxContainer.new()
	box.add_child(h)
	var l := UITheme.label(name_, 20)
	l.custom_minimum_size.x = 170
	h.add_child(l)
	var b := LifeHUD.Meter.new()
	b.value = clampf(v / 100.0, 0.0, 1.0)
	b.color = color if v > 25.0 else Color(1, 0.35, 0.3)
	b.custom_minimum_size = Vector2(200, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	var n := UITheme.label("%d" % int(round(v)), 20)
	n.custom_minimum_size.x = 44
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)


func field(box: Container, text: String, hint: String, changed: Callable, max_len := 18) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = max_len
	e.custom_minimum_size = Vector2(260, 54)
	e.add_theme_font_size_override("font_size", 24)
	e.add_theme_stylebox_override("normal", UITheme.box(UITheme.RAISED, 6, 1))
	e.text_changed.connect(changed)
	box.add_child(e)
	return e


# ------------------------------------------------------------- dialogos

func choose(title_: String, text: String, opts: Array) -> void:
	_drop_dialog()
	_dialog = Control.new()
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_dialog)
	var s := ColorRect.new()
	s.color = Color(0, 0, 0, 0.5)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.add_child(s)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.98), 8, 0, UITheme.LINE, Vector2(30, 22)))
	p.custom_minimum_size.x = 620
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UITheme.label(title_, 32, UITheme.TEXT, true))
	if text != "":
		note(v, text, UITheme.TEXT, 21)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = minf(opts.size() * 66.0 - 6.0, root.size.y * 0.55)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 6)
	sc.add_child(l)
	for o: Array in opts:
		var b := UITheme.button(o[0], func() -> void:
			_drop_dialog()
			_apply()
			o[1].call())
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.add_child(b)
	v.add_child(UITheme.button("Cancelar", func() -> void:
		_drop_dialog()
		_apply()))
	_apply()


func _drop_dialog() -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null


## `a`: adonde se va, si es un traslado largo; se arma con la pantalla tapada antes de llegar.
func fade(mid: Callable, hold := 0.3, a := Vector3.INF, cartel := "") -> void:
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_veil, "color:a", 1.0, 0.28)
	await t.finished
	if a.is_finite():
		var l := UITheme.label(cartel, 26, Color(1, 1, 1, 0.0))
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_veil.add_child(l)
		l.create_tween().tween_property(l, "modulate:a", 1.0, 0.4).from(0.0)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		await world.prepara(a)
		l.queue_free()
	mid.call()
	await get_tree().create_timer(hold).timeout
	var u := create_tween()
	u.tween_property(_veil, "color:a", 0.0, 0.35)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ------------------------------------------------------------- minijuegos

func game(kind: String, a: Dictionary, done: Callable) -> void:
	if page != "":
		close()
	_game = MiniGame.new()
	_game.kind = kind
	_game.args = a
	_game.icons = icons
	root.add_child(_game)
	_apply()
	_game.finished.connect(func(s: float) -> void:
		_game.queue_free()
		_game = null
		_apply()
		if not world.doing.on():
			world.walker.human.play("idle")
		if s >= 0.0 or a.get("job", false) or Life.work.shift.size() > 0:
			done.call(s))


func job_result(n: String, r: Dictionary) -> void:
	open("job_done", {"name": n, "r": r})


# ------------------------------------------------------------- decoracion y fotos

func decorate() -> void:
	close()
	decor = DecorMode.new()
	decor.ui = self
	decor.world = world
	root.add_child(decor)
	root.move_child(foot, -1)
	if not decor.begin():
		end_decor()
		return
	_apply()


func end_decor() -> void:
	if decor:
		decor.queue_free()
	decor = null
	root.move_child(foot, 0)
	_apply()


## Editor de planos: dibuja la casa propia sobre un terreno.
func build_home(id: String) -> void:
	close()
	builder = BuildMode.new()
	builder.ui = self
	builder.world = world
	builder.pid = id
	root.add_child(builder)
	builder.begin()
	_apply()


func end_build() -> void:
	if builder:
		builder.queue_free()
	builder = null
	_apply()


func photo_mode() -> void:
	close()
	_photo = true
	_apply()
	var p := PhotoMode.new()
	p.ui = self
	p.world = world
	root.add_child(p)
	p.begin()


func end_photo() -> void:
	_photo = false
	_apply()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	if _dialog != null and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:      # elegir una respuesta con los numeros
		var l := _dialog.find_children("*", "Button", true, false)
		var i: int = e.physical_keycode - KEY_1
		if i < l.size() - 1:
			(l[i] as Button).pressed.emit()
		return
	match e.physical_keycode:
		KEY_E, KEY_ENTER: world.use_prompt(0)
		KEY_F: world.use_prompt(1)
		KEY_Y: world.use_prompt(2)
		KEY_J: _toggle("moves")
		KEY_M: _toggle("map")
		KEY_K: _toggle("cuaderno")
		KEY_P: _toggle("phone")
		KEY_I, KEY_TAB: _toggle("inventory")
		KEY_V: world.cam.next()
		KEY_SPACE:
			if mode == "foot" and not blocked():
				world.walker.want_jump = true
		KEY_C:
			if mode == "foot":
				world.walker.crouched = not world.walker.crouched
		KEY_L: world.fleet.toggle_lights()
		KEY_H: world.fleet.horn()
		KEY_G: world.fleet.toggle_engine()
		KEY_Q: world.fleet.set_turn(-1)
		KEY_T: world.fleet.set_turn(1)
		KEY_N: hud.cambia_radio()
		KEY_X when mode == "foot" and not blocked(): world.arsenal.draw(not world.arsenal.out)
		KEY_R when mode == "foot" and not blocked(): world.arsenal.press(2)
		KEY_B when mode == "foot" and not blocked(): world.arsenal.press(3)
		KEY_Z when mode == "foot" and not blocked(): world.arsenal.cycle(1)


func _toggle(p: String) -> void:
	if page == p:
		close()
	elif not blocked():
		open(p)
