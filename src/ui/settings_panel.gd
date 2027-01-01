class_name SettingsPanel
extends Control
## Ajustes. Todos actuan en el momento y se guardan solos.

var _tabs: HBoxContainer
var _body: VBoxContainer
var _tab := 0
var _msg := ""
static var first := 0           ## pestaña con la que abre la proxima vez
const TABS := ["Gráficos", "Controles", "Ayudas", "Mundo", "Sonido", "Actualizar", "Créditos"]


func build(on_close: Callable) -> void:
	_tab = first
	first = 0
	theme = UITheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := UITheme.safe_margins(self)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = m.x + 40
	v.offset_right = -m.z - 40
	v.offset_top = m.y + 16
	v.offset_bottom = -m.w - 12
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_child(UITheme.label("Ajustes", 54, UITheme.TEXT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_tabs = HBoxContainer.new()
	head.add_child(_tabs)
	var sp2 := Control.new()
	sp2.custom_minimum_size.x = 30
	head.add_child(sp2)
	head.add_child(UITheme.button("Listo", on_close))
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	sc.add_child(_body)
	_refresh()


static var _estilo_tocado := false      ## se eligio otro estilo en esta sesion
func _refresh() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for i in TABS.size():
		_tabs.add_child(Chip.make(TABS[i], i == _tab, func() -> void:
			_tab = i
			_refresh()))
	for c in _body.get_children():
		c.queue_free()
	match _tab:
		0:
			var est := _line("Estilo gráfico", "Mundo real: calles, árboles, agua y cielo realistas con personajes animé. Animé: todo pintado a mano, el que menos exige%s" % (". En Android, Mundo real está a prueba: si el juego se cierra, usá Animé" if OS.get_name() == "Android" else ""))
			var gente := bool(SaveSystem.setting("anime")) if _estilo_tocado else Estilo.anime
			var pintado := gente and not bool(SaveSystem.setting("mundo_real")) if _estilo_tocado else Estilo.mundo
			for o: Array in [["Mundo real", true, false], ["Animé", true, true], ["Realista", false, false]]:
				est.add_child(Chip.make(o[0], gente == o[1] and pintado == o[2], func() -> void:
					SaveSystem.set_setting("anime", o[1])
					SaveSystem.set_setting("mundo_real", o[1] != o[2])
					SaveSystem.set_setting("mundo_elegido", true)
					Centinela.perdonar()
					_estilo_tocado = true
					_refresh()))
			if gente != Estilo.anime or pintado != Estilo.mundo:
				_text("El estilo nuevo se aplica cuando cierres el juego del todo y lo vuelvas a abrir.", UITheme.GOOD)
			_choice("Calidad", "quality", [["Automática", -1], ["Bajo", 0], ["Medio", 1], ["Alto", 2], ["Ultra", 3]], "Automática elige según el equipo (acá: %s) y baja sola si no llega" % GraphicsSettings.NAMES[GraphicsSettings.auto_level()])
			_choice("Cuadros por segundo", "fps", [["30", 30], ["60", 60]] + ([["120", 120], ["144", 144], ["Sin límite", 0]] if Pc.on else []), "" if Pc.on else "30 calienta menos el teléfono y gasta menos batería")
			if Pc.on:
				_toggle("Pantalla completa", "fullscreen", "También con F11")
				_toggle("Sincronización vertical", "vsync", "Evita que la imagen se corte; limita los cuadros a los del monitor")
			_choice("Nitidez", "render_scale", [["Automática", 0.0], ["Fluida", 0.6], ["Nítida", 0.9], ["Máxima", 1.0]], "Definición de la imagen 3D. Nítida y Máxima exigen más a la gráfica")
			_toggle("Resolución dinámica", "dynamic_resolution", "Baja la resolución 3D cuando el teléfono no llega o se calienta")
			_toggle("Toma de la técnica definitiva", "power_cut", "Primer plano del personaje antes del ataque; un toque la saltea")
			_toggle("Espejos que reflejan", "mirrors", "Refleja la habitación en el espejo que estás mirando; en Ultra, también la orilla en el agua")
			_toggle("Movimiento de cabeza al manejar", "mov_cabeza", "En la vista interior la cabeza reacciona al freno, las curvas y los pozos. Apagalo si te marea")
			_toggle("Sombra en los rincones", "ao", "Oscurece juntas, esquinas y el pie de las cosas. Solo en calidad Ultra")
			_toggle("Desenfoque de movimiento", "motion_blur", "Solo en calidad Alto y Ultra")
			_toggle("Menos destellos", "menos_destellos", "Relámpagos, disparos y técnicas sin fogonazos ni parpadeos")
			_choice("Tifones", "tifones", [["Nunca", 0], ["A veces", 1], ["Seguido", 2]], "Medio día de temporal, con aviso previo en el teléfono y la tele. Las alertas son del juego, no reales")
			_toggle("Resplandor", "bloom", "Desde calidad Medio")
			_toggle("Mostrar FPS", "show_fps", "Abajo a la izquierda: cuadros, calidad, definición y cuánto tardan el procesador y la gráfica")
			_choice("Velocidad en", "units", [["km/h", "kmh"], ["mph", "mph"]], "")
		1 when Pc.on:
			_slider("Sensibilidad del mouse", "mouse_sens", 0.2, 2.5, "%d %%", 100.0)
			_toggle("Invertir cámara vertical", "invert_look", "")
			_slider("Sensibilidad del volante", "sensitivity", 0.5, 1.6, "%d %%", 100.0)
			for t: Array in [["Teclado y mouse", Pc.HINTS], ["Mando", Pc.PAD]]:
				_body.add_child(UITheme.label(t[0], 26, UITheme.TEXT, true))
				for h: Array in t[1]:
					_text("%s:  %s" % [h[0], h[1]])
		1:
			_choice("Dirección", "steering", [["Botones", "buttons"], ["Volante", "wheel"], ["Inclinación", "tilt"]], "Con inclinación, el centro se toma al largar")
			_slider("Sensibilidad", "sensitivity", 0.5, 1.6, "%d %%", 100.0)
			_slider("Zona muerta de inclinación", "tilt_deadzone", 0.0, 0.12, "%.0f°", 57.3)
			_toggle("Acelerar solo", "auto_accelerate", "El acelerador queda apretado; frenar lo suelta")
			_toggle("Invertir lados", "swap_sides", "Pedales a la izquierda, dirección a la derecha")
			_toggle("Vibración", "haptics", "")
		2:
			_toggle("Asistencia de dirección", "steer_assist", "Contravolante automático y límite de giro según la velocidad")
			_toggle("Control de tracción", "traction_control", "Evita que patinen las ruedas al acelerar")
			_toggle("ABS", "abs", "Evita que se bloqueen las ruedas al frenar")
			_choice("Recarga de nitro", "nitro_recharge", [["Sin recarga", 0.0], ["Lenta", 0.5], ["Normal", 1.0], ["Rápida", 2.0]], "Se recarga sola, con derrapes y a rebufo")
			_body.add_child(UITheme.label("Las ayudas se aplican al empezar la próxima carrera.", 19, UITheme.MUTED))
		3:
			_choice("Duración del día", "time_scale", [["Real x10", 10.0], ["x20", 20.0], ["x40", 40.0]], "Minutos de juego por minuto real")
			_choice("Necesidades", "needs_speed", [["Relajadas", 0.5], ["Normales", 1.0], ["Exigentes", 1.6]], "Velocidad del hambre, la sed y el sueño")
			_choice("Consumo de combustible", "fuel_use", [["Bajo", 3.0], ["Normal", 6.0], ["Alto", 10.0]], "")
			_choice("Tránsito y peatones", "traffic", [["Poco", 0], ["Normal", 1], ["Mucho", 2]], "Más densidad exige más al teléfono")
			_toggle("Multas", "fines", "Choques y accidentes generan facturas")
			_toggle("Policía", "police", "Robar autos, golpear o disparar trae patrulleros. Apagado, nadie te busca")
			_toggle("Choques entre autos", "npc_crashes", "Cada tanto algún conductor se distrae y choca")
			_toggle("Minimapa", "minimap", "")
			_slider("Sensibilidad de la cámara a pie", "look_sens", 0.4, 2.2, "%d %%", 100.0)
			_toggle("Invertir cámara vertical", "invert_look", "")
			_slider("Tamaño de los controles a pie", "touch_scale", 0.75, 1.3, "%d %%", 100.0)
			_slider("Opacidad de los controles a pie", "touch_alpha", 0.2, 1.0, "%d %%", 100.0)
			_toggle("Diagnóstico de rendimiento", "diag", "FPS, dibujos, memoria y entidades en pantalla")
			if Centinela.informe() != "":
				_btn(_line("Último cierre inesperado", Centinela.informe()), "Copiar", func() -> void: DisplayServer.clipboard_set(Centinela.informe()), true)
		4:
			for q: Array in [["General", "vol_master"], ["Motor", "vol_engine"], ["Efectos", "vol_fx"], ["Ambiente", "vol_ambient"], ["Música", "vol_music"], ["Voces", "vol_voice"]]:
				_slider(q[0], q[1], 0.0, 1.0, "%d %%", 100.0)
			_toggle("Música en el menú", "music_menu", "")
			_choice("Tema del menú", "menu_song", [["Van rotando", 0], ["Piano", 1], ["Koto", 2], ["Termas", 3], ["Bosque", 4]], "Oath, Arukas Bloom, Hot Springs Town y Shinrin-Yoku")
			_choice("Radio del vehículo", "radio", [["Apagada", 0], ["Lluvia", 1], ["Neón", 2], ["Sakura", 3], ["Asfalto", 4]], "También con el botón Radio mientras manejás")
			_toggle("Música en la historia", "music_story", "Piano y cuerdas en las escenas")
			_toggle("Música en carrera", "music_race", "")
		5: _update()
		6:
			for e: Array in Credits.LIST:
				_body.add_child(UITheme.label(e[0], 26, UITheme.TEXT, true))
				for t: String in e[1]:
					_text(t)


# ------------------------------------------------------------- actualizar sin reinstalar

func _btn(h: Container, text: String, f: Callable, main := false) -> void:
	h.add_child(Chip.make(text, main, f))


func _text(t: String, c := UITheme.MUTED) -> void:
	var l := UITheme.label(t, 20, c)
	if t.unicode_at(0) > 0x2fff:      # japones
		l.add_theme_font_override("font", load("res://assets/fonts/noto-sans-jp-rotulos.otf"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)


func _update() -> void:
	var u := Updater
	if not u.changed.is_connected(_on_update):
		u.changed.connect(_on_update)
	var h := _line("Versión %s" % u.version(), "Las novedades se bajan desde acá, sin borrar ni reinstalar la app. La partida no se toca.")
	match u.step:
		u.S.FOUND:
			h.add_child(UITheme.label("%s · %.0f MB" % [u.info.v, u.info.bytes / 1.0e6], 24, UITheme.GOOD))
			_btn(h, "Bajar", u.download, true)
		u.S.DOWNLOADING:
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(300, 26)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.value = u.progress * 100.0
			h.add_child(bar)
			_btn(h, "Parar", u.stop)
		u.S.CHECKING: h.add_child(UITheme.label("Buscando…", 24, UITheme.MUTED))
		u.S.VERIFYING: h.add_child(UITheme.label("Comprobando…", 24, UITheme.MUTED))
		u.S.READY: h.add_child(UITheme.label("Lista", 24, UITheme.GOOD))
		_:
			if u.step == u.S.LATEST:
				h.add_child(UITheme.label("Es la última", 24, UITheme.GOOD))
			_btn(h, "Buscar", u.check, true)
	if u.step == u.S.READY:
		_text("Cerrá el juego del todo y volvé a abrirlo: arranca con la versión nueva. Si algo saliera mal, vuelve solo a la anterior.", UITheme.GOOD)
	if u.step == u.S.ERROR:
		_text(u.error, UITheme.ACCENT)
	if u.info.get("notas", "") != "":
		_text("Novedades: " + String(u.info.notas))
	if Boot.failed != "":
		_text("La versión %s no arrancó bien y se volvió a la anterior." % Boot.failed, UITheme.ACCENT)
	if u.better() != 0 and not u.busy() and u.step != u.S.READY:
		var w := _line("Pasarla por Wi-Fi", "El otro teléfono tiene la versión %s. No gasta internet ni pide clave." % u.peers[u.better()].v)
		_btn(w, "Pasármela", u.ask_wifi, true)
	if u.token() == "":
		var k := _line("Clave de lectura", "Solo hace falta cuando el GitHub del juego está en privado. Se pone una vez y queda guardada en este teléfono.")
		_btn(k, "Crearla en GitHub", func() -> void: OS.shell_open("https://github.com/settings/personal-access-tokens/new"))
		_btn(k, "Pegar", func() -> void:
			var e := u.set_token(DisplayServer.clipboard_get())
			_msg = e if e != "" else "" if u.token() != "" else "No hay nada copiado"
			if u.token() != "":
				u.check()
			_refresh(), true)
		_text("En GitHub: dueño loretengo7-tech, solo el repositorio linea-roja, permiso Contents en Read-only. Copiá la clave y tocá Pegar. En el otro teléfono no hace falta: se la pasás por Wi-Fi cuando juegan juntos.")
		if _msg != "":
			_text(_msg, UITheme.ACCENT)
	else:
		var k := _line("Clave de lectura", "Guardada en este teléfono.")
		_btn(k, "Borrar clave", func() -> void: u.set_token(""))
	if Boot.state.has("pck"):
		var r := _line("Volver a la versión de la app", "Quita lo bajado. Se aplica al abrir de nuevo el juego.")
		_btn(r, "Quitar", u.remove)


func _on_update() -> void:
	if _tab == 5 and is_inside_tree() and not is_queued_for_deletion():
		_refresh.call_deferred()


func _line(title: String, hint: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 66
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", -3)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.add_child(UITheme.label(title, 24))
	if hint != "":
		t.add_child(UITheme.label(hint, 18, UITheme.MUTED))
	h.add_child(t)
	_body.add_child(h)
	return h


func _choice(title: String, key: String, opts: Array, hint: String) -> void:
	var h := _line(title, hint)
	for o: Array in opts:
		var cur: Variant = SaveSystem.setting(key)
		var on: bool = str(cur) == str(o[1]) or (o[1] is float and is_equal_approx(float(cur), o[1])) or (o[1] is int and int(cur) == o[1])
		h.add_child(Chip.make(o[0], on, func() -> void:
			SaveSystem.set_setting(key, o[1])
			_refresh()))


func _toggle(title: String, key: String, hint: String) -> void:
	var h := _line(title, hint)
	var s := Switch.new()
	s.on = SaveSystem.setting(key)
	s.toggled.connect(func(v: bool) -> void:
		SaveSystem.set_setting(key, v)
		if key == "music_menu" and get_tree().current_scene.name == "Menu":
			AudioManager.play_music("music_menu" if v else "")
		if key == "music_race" and get_tree().current_scene.name == "Race":
			AudioManager.play_music("music_race" if v else ""))
	h.add_child(s)


func _slider(title: String, key: String, lo: float, hi: float, fmt: String, mul: float) -> void:
	var h := _line(title, "")
	var val := UITheme.label("", 24)
	val.custom_minimum_size.x = 84
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 40.0
	s.value = float(SaveSystem.setting(key))
	s.custom_minimum_size = Vector2(420, 48)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	val.text = fmt % roundf(s.value * mul)
	s.value_changed.connect(func(x: float) -> void:
		val.text = fmt % roundf(x * mul)
		SaveSystem.set_setting(key, x))
	h.add_child(s)
	h.add_child(val)
