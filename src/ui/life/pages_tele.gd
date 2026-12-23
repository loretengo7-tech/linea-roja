class_name PagesTele
extends LifePages
## Control remoto, pantalla completa y carga de GIF propios.

var _link := ""
var _msg := ""
var _bar_t := 0.0


func _tv() -> Tele: return world.tele


func tele(a: Dictionary) -> void:
	var t := _tv()
	var tab: String = a.get("tab", "canales")
	var b := ui.panel("Control remoto", t.title if t.on() else "La tele está apagada", 0.44)
	if t.home == "":
		ui.note(b, "Acercate a una tele de tu casa.")
		return
	ui.tabs(b, [["canales", "Canales"], ["gif", "Mis GIF"]], tab, func(x: String) -> void:
		_msg = ""
		set_arg("tab", x))
	if tab == "gif":
		_mine(b)
		return
	var h := t.home
	var s := t.state(h)
	ui.buttons(b, [
		["Apagar" if s.on else "Prender", act(func() -> void: t.power(h, not s.on)), not s.on],
		["Canal −", act(t.hop.bind(-1))], ["Canal +", act(t.hop.bind(1))]] + ([
		["Siguiente", act(t.skip)]] if s.on and t.channel != "news" else []) + ([
		["Pantalla completa", func() -> void: ui.open("tele_full", {}), true]] if s.on else []))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	b.add_child(r)
	var l := UITheme.label("Volumen", 22)
	l.custom_minimum_size.x = 100
	r.add_child(l)
	var v := HSlider.new()
	v.min_value = 0.0
	v.max_value = 1.0
	v.step = 0.05
	v.value = s.vol
	v.custom_minimum_size = Vector2(240, 48)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.value_changed.connect(t.set_volume)
	r.add_child(v)
	for c: Array in Tele.channels():
		var now: bool = s.on and s.ch == c[0]
		ui.row(b, c[1], ("Ahora: " + t.title if now and t.title != "" else c[2]), [["Viendo" if now else "Ver", act(t.tune.bind(h, c[0])), now, now]])
	if Tele.has_free():
		ui.title(b, "Créditos de los clásicos libres")
		for e: Dictionary in Tele.free_list():
			ui.note(b, "%s — %s" % [e.nombre, e.credito], UITheme.MUTED, 17)


func _mine(b: VBoxContainer) -> void:
	var t := _tv()
	t.refresh()
	if _msg != "":
		ui.note(b, _msg, UITheme.ACCENT if _msg.begins_with("No") else UITheme.GOOD)
	var ios := OS.get_name() == "iOS"
	if Tele.can_pick():
		ui.buttons(b, [["Elegir del teléfono", func() -> void: t.pick(func(ok: bool, bad: String) -> void: _done(bad if ok else "", ok)), true]])
	if ios or not Tele.can_pick():
		ui.note(b, "Desde Fotos o Safari: Compartir → Guardar en Archivos → En mi iPhone → Akai Yoru → tele. Después volvé acá y tocá Actualizar." if ios else "Copiá los archivos en la carpeta: " + ProjectSettings.globalize_path(Tele.folder()), UITheme.TEXT, 20)
		ui.buttons(b, [["Actualizar", func() -> void: ui.refresh(), true]])
	ui.field(b, _link, "Pegá el enlace de un GIF (https://…)", func(x: String) -> void: _link = x, 600)
	ui.buttons(b, [["Pegar", func() -> void:
		_link = DisplayServer.clipboard_get().strip_edges().left(600)
		ui.refresh()], ["Bajar del enlace", func() -> void:
		_msg = "Bajando…"
		t.fetch(_link, func(e: String) -> void: _done(e, true))
		if ui.page == "tele":
			ui.refresh()]])
	var l := Tele.files()
	ui.title(b, "En la tele: %d" % l.size())
	if l.is_empty():
		ui.note(b, "Todavía no hay ninguno. Acepta GIF y fotos de hasta 40 MB, y quedan solo en este teléfono.")
	for f: String in l:
		ui.row(b, f.get_basename(), "Preparando…" if t.busy == f else f.get_extension().to_upper(), [
			["Ver", act(func() -> void: t.tune(t.home, "gif", true, l.find(f))), true],
			["Borrar", func() -> void: ui.choose("Borrar " + f.get_basename(), "Se quita de la tele de este teléfono.", [["Borrar", act(func() -> void: t.erase(f))], ["Cancelar", func() -> void: pass]])]])


func _done(e: String, tried: bool) -> void:
	_msg = e if e != "" else "Listo: ya está en el canal Mis GIF" if tried else ""
	if tried and e == "":
		_link = ""
	if ui.page == "tele":
		ui.refresh()


## Toda la pantalla del telefono. La casa deja de dibujarse mientras tanto.
func tele_full(_a: Dictionary) -> void:
	var t := _tv()
	if not t.on():
		ui.close.call_deferred()
		return
	var root := ui._screen
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var pic := TextureRect.new()
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pic)
	var m := UITheme.safe_margins(ui.root)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.82), 0, 0, UITheme.LINE, Vector2(20, 10)))
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	bar.add_child(h)
	var pad := Control.new()
	pad.custom_minimum_size.x = m.x
	h.add_child(pad)
	var name_ := UITheme.label("", 24, UITheme.TEXT, true)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.clip_text = true
	h.add_child(name_)
	for e: Array in [["Canal −", t.hop.bind(-1)], ["Canal +", t.hop.bind(1)], ["Siguiente", t.skip], ["Salir", func() -> void: ui.close(), true]]:
		h.add_child(Chip.make(e[0], e.size() > 2, func() -> void:
			_bar_t = 4.0
			(e[1] as Callable).call()))
	var pad2 := Control.new()
	pad2.custom_minimum_size.x = m.z
	h.add_child(pad2)
	_bar_t = 4.0
	root.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed or ev is InputEventScreenTouch and ev.pressed:
			_bar_t = 0.0 if _bar_t > 0.3 else 4.0)
	var tick := func() -> void:
		if not t.on():
			ui.close()
			return
		pic.texture = t.texture()
		name_.text = _name(t)
		_bar_t -= ui.get_process_delta_time()
		bar.modulate.a = clampf(_bar_t * 3.0, 0.0, 1.0)
		bar.visible = _bar_t > 0.0
	ui.get_tree().process_frame.connect(tick)
	root.tree_exiting.connect(func() -> void: ui.get_tree().process_frame.disconnect(tick))
	tick.call()


func _name(t: Tele) -> String:
	for c: Array in Tele.CHANNELS:
		if c[0] == t.channel:
			return c[1] + ("   ·   " + t.title if t.title != "" else "")
	return ""
