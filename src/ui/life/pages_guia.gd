class_name PagesGuia
extends LifePages
## El cuaderno de misiones: a la izquierda los episodios y las cronicas, a la derecha los pasos atados con el hilo rojo, como se hace
## el paso de ahora y como llegar. Y las tarjetas de ayuda que salen la primera vez que aparece cada tipo de mision.

const PAPEL := Color("#fff1e2")
## tipo de paso: [titulo, como se hace]
const GUIAS := {
	"talk": ["Hablar con alguien", "Acercate a la columna de luz y tocá el botón con el nombre de la persona. En la escena, tocá la pantalla para pasar de renglón. «Auto» la deja correr sola."],
	"find": ["Buscar por la zona", "Hay varios lugares marcados en el minimapa. Andá a cada uno en el orden que quieras y tocá el botón al llegar. El GPS siempre apunta al más cercano."],
	"luz": ["Seguir la luz", "Una lucecita se escapa por la vereda. Corré atrás de ella hasta que se canse. Si la perdés de vista no pasa nada: te espera."],
	"guia": ["Alumbrar el camino", "La luz avanza con vos. Caminá al lado sin alejarte: si te vas lejos, frena y te espera."],
	"tail": ["Seguir sin que te vean", "Mantené distancia. Si se da vuelta, quedate atrás o agachate. Si te acercás mucho te descubre, y si te alejás demasiado lo perdés."],
	"dash": ["Contrarreloj", "Llegá al círculo antes de que se acabe el tiempo. Podés correr o ir en cualquier vehículo. Si no llegás, se prueba de nuevo."],
	"race": ["Carrera", "Subite a un auto tuyo, quedate quieto y tocá «Largar la carrera». Seguí la línea del GPS."],
	"fight": ["Pelear con los ecos", "Tocá el botón de golpe cuando los tengas cerca. Las armas y los poderes también sirven. Si te caés, la pelea vuelve a empezar."],
	"game": ["Un juego corto", "Tocá el botón al lado de la persona. Las reglas aparecen arriba. Si no alcanzás el puntaje, se juega otra vez."],
	"foto": ["Sacar la foto", "Parate donde indica la luz y tocá el botón. La foto queda guardada en el Álbum de Akari."],
	"ve": ["Ir juntos hasta un lugar", "Seguí la línea del GPS hasta el círculo. A pie van charlando; también podés ir en auto."],
	"use": ["Usar algo", "Andá al lugar marcado y tocá el botón que aparece."],
	"deed": ["Algo de todos los días", "Se cumple haciendo lo que dice el objetivo en cualquier lugar donde se pueda."],
}

var _abierto := ""      ## episodio que se esta mirando


func cuaderno(a: Dictionary) -> void:
	var run := world.story
	var st := Life.story
	if a.has("id"): _abierto = a.id
	if _abierto == "" or st.find(_abierto).is_empty() or not st.open(st.find(_abierto)):
		_abierto = run.ch.id if run.on else (st.next().id if not st.next().is_empty() else st.chapters()[-1].id)
	var c := st.find(_abierto)
	var vp := ui.root.size
	var m := UITheme.safe_margins(ui.root)
	var fondo := ColorRect.new()
	fondo.color = Color("#160a12", 0.97)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._screen.add_child(fondo)
	var kanji := UITheme.label(c.jp, mini(210, int(vp.x * 0.62 / maxf(1.0, String(c.jp).length()))), Color(1.0, 0.18, 0.12, 0.055))
	kanji.add_theme_font_override("font", load("res://assets/fonts/noto-sans-jp-rotulos.otf"))
	kanji.position = Vector2(vp.x * 0.36, vp.y * 0.42)
	kanji.clip_contents = false
	ui._screen.add_child(kanji)
	# ---- izquierda: la lista
	var ancho := vp.x * 0.33
	var izq := VBoxContainer.new()
	izq.position = Vector2(m.x + 10, m.y + 10)
	izq.size = Vector2(ancho - m.x, vp.y - m.y - m.w - 14)
	izq.add_theme_constant_override("separation", 8)
	ui._screen.add_child(izq)
	izq.add_child(HiloMenu.serif(38, "Cuaderno de misiones"))
	var hechos := 0
	for q: Dictionary in st.chapters(): hechos += int(st.done(q.id))
	var cr := 0
	for q: Dictionary in st.side(): cr += int(st.done(q.id))
	izq.add_child(UITheme.label("%d de %d episodios  ·  %d de %d crónicas" % [hechos, st.chapters().size(), cr, st.side().size()], 19, Color(PAPEL, 0.6)))
	var ver: String = a.get("ver", "side" if not c.has("n") else "main")
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	izq.add_child(chips)
	for e: Array in [["main", "Las luces de Akari"], ["side", "Crónicas del hilo"]]:
		chips.add_child(Chip.make(e[1], ver == e[0], set_arg.bind("ver", e[0])))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	izq.add_child(sc)
	ui._scroller = sc
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	sc.add_child(v)
	for q: Dictionary in st.chapters() if ver == "main" else st.side():
		for s: Array in PagesPhone.ACTOS:
			if q.has("n") and int(s[0]) == int(q.n): v.add_child(UITheme.label(s[1], 19, HiloMenu.ROJO.lightened(0.25)))
		if st.open(q):
			v.add_child(_renglon(q, a))
		elif q.has("n"):
			v.add_child(UITheme.label("   Episodio %d · se abre al terminar el anterior" % int(q.n), 19, Color(PAPEL, 0.35)))
			break
		else:
			v.add_child(UITheme.label("   ??? · se abre con el episodio %d" % int(st.find(q.after).n), 19, Color(PAPEL, 0.35)))
	# ---- derecha: el episodio
	var x := m.x + ancho + 26.0
	var der := VBoxContainer.new()
	der.position = Vector2(x, m.y + 10)
	der.size = Vector2(vp.x - x - m.z - 10, vp.y - m.y - m.w - 14)
	der.add_theme_constant_override("separation", 8)
	ui._screen.add_child(der)
	var h := HBoxContainer.new()
	der.add_child(h)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", -2)
	h.add_child(tv)
	tv.add_child(UITheme.label(("EPISODIO %d  ·  " % int(c.n) if c.has("n") else "CRÓNICA  ·  ") + String(c.zone).to_upper(), 20, HiloMenu.ROJO.lightened(0.2)))
	tv.add_child(HiloMenu.serif(44 if String(c.name).length() < 30 else 34, c.name))
	var x_ := UITheme.button("Cerrar", ui.close)
	x_.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x_)
	var sd := ScrollContainer.new()
	sd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sd.scroll_deadzone = 12
	der.add_child(sd)
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_theme_constant_override("separation", 12)
	sd.add_child(d)
	d.add_child(_texto(c.text, 23, Color(PAPEL, 0.85)))
	var ahora: bool = run.on and run.ch.id == c.id
	var fin := st.done(c.id) and not ahora
	var p := Pasos.new()
	p.lista = _pasos(c, run.st if ahora else (999 if fin else -1), run)
	d.add_child(p)
	var pos := LifeStory.place(c.at)
	if ahora:
		var g: Array = GUIAS.get(run.step.get("t", ""), [])
		if not g.is_empty(): d.add_child(_caja("Cómo se hace: " + g[0], g[1]))
		var mk := run.marks()
		pos = mk[0][1] if not mk.is_empty() else Vector3.ZERO
	if pos != Vector3.ZERO and not fin:
		d.add_child(_caja("Cómo llegar", _llegar(pos)))
	# ---- botones
	var bt := HBoxContainer.new()
	bt.add_theme_constant_override("separation", 10)
	der.add_child(bt)
	if ahora:
		if pos != Vector3.ZERO: bt.add_child(UITheme.button("Marcar en el mapa", func() -> void: go(run.ch.name, pos), true))
		bt.add_child(UITheme.button("Dejar para después", func() -> void:
			run.quit()
			ui.refresh()))
	else:
		bt.add_child(UITheme.button("Jugar otra vez" if fin else "Empezar", func() -> void:
			ui.close()
			run.start(c, 0), true))
		var f := run.mate_ready()
		if f: bt.add_child(UITheme.button("De a dos", func() -> void:
			ui.close()
			run.invite(c, f)))
		if pos.distance_to(world.focus()) > 250.0 and not run.on: bt.add_child(UITheme.button("Ir con Ren", func() -> void: run.con_ren(c)))
		bt.add_child(UITheme.button("Marcar", func() -> void: go(c.name, pos)))
	if pos != Vector3.ZERO and pos.distance_to(world.focus()) > 900.0:
		bt.add_child(UITheme.button("Trenes", func() -> void: ui.open("travel", {})))
	var pr := UITheme.label("Recompensa  " + Life.money(float(c.reward)) if not fin else "✓ Terminado", 21, Color("#ffd9a0"))
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bt.add_child(pr)


func _renglon(q: Dictionary, a: Dictionary) -> Button:
	var st := Life.story
	var run := world.story
	var este: bool = q.id == _abierto
	var act_: bool = run.on and run.ch.id == q.id
	var b := UITheme.button(("%d  " % int(q.n) if q.has("n") else "") + q.name + ("   ✓" if st.done(q.id) else ""), func() -> void:
		_abierto = q.id
		a.erase("id")
		ui.refresh())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size.y = 52
	b.add_theme_font_size_override("font_size", 22)
	var c := Color(1.0, 0.23, 0.2, 0.30) if este else Color(1, 1, 1, 0.045)
	for k: String in ["normal", "hover"]: b.add_theme_stylebox_override(k, UITheme.box(c, 8, 1 if act_ else 0, HiloMenu.ROJO, Vector2(16, 6)))
	b.add_theme_color_override("font_color", PAPEL if este or not st.done(q.id) else Color(PAPEL, 0.55))
	return b


## Los pasos que se muestran: los hechos, el de ahora y nada de lo que viene, para no contar la historia antes.
func _pasos(c: Dictionary, en: int, run: StoryRun) -> Array:
	var o := []
	var faltan := 0
	for i in c.steps.size():
		var s: Dictionary = c.steps[i]
		if String(s.get("text", "")) == "": continue
		if i < en: o.append([s.text, 2])
		elif i == en: o.append([run.text(), 1])
		elif en < 0 and o.is_empty(): o.append([s.text, 1])
		else: faltan += 1
	if faltan: o.append(["%d paso%s más" % [faltan, "" if faltan == 1 else "s"], 0])
	return o


func _llegar(p: Vector3) -> String:
	var f := world.focus()
	var d := Vector2(p.x - f.x, p.z - f.z).length()
	if d < 12.0: return "Ya estás ahí."
	var donde := world.zone_of(p)
	var aca := world.zone_of(f)
	if d < 450.0: return "Está a %d m. Caminando llegás en un ratito: seguí la línea del minimapa." % int(d)
	if donde == aca or d < 1800.0: return "Está a %.1f km, en esta misma zona. Conviene ir en tu auto, en taxi (desde el mapa) o corriendo por la línea del GPS." % (d / 1000.0)
	var t := "Está en otra ciudad, a %.1f km en línea recta. En tren llegás enseguida desde cualquier estación" % (d / 1000.0)
	for s: Dictionary in Pais.sitios:
		if Aeropuerto.es(s) and Vector2(s.o[0] - p.x, s.o[2] - p.z).length() < 2600.0:
			t += "; también hay vuelos al aeropuerto de al lado, con vista por la ventanilla"
			break
	return t + ". Y por la ruta se llega manejando de punta a punta."


func _texto(t: String, tam: int, c: Color) -> Label:
	var l := UITheme.label(t, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _caja(titulo: String, t: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UITheme.box(Color(1, 1, 1, 0.05), 10, 0, UITheme.LINE, Vector2(20, 12))
	s.border_width_left = 3
	s.border_color = HiloMenu.ROJO
	p.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(UITheme.label(titulo, 22, Color("#ffd9a0")))
	v.add_child(_texto(t, 21, Color(PAPEL, 0.82)))
	return p


## La primera vez que toca un tipo de mision, una tarjeta arriba explica como se hace. No frena el juego y se va sola.
static func tarjeta(ui_: LifeUI, tipo: String) -> void:
	if not GUIAS.has(tipo): return
	var vistas: Array = Life.s.get_or_add("guias", [])
	if tipo in vistas: return
	vistas.append(tipo)
	var vieja := ui_.hud.get_node_or_null("Guia")
	if vieja: vieja.free()
	var t := Tarjeta.new()
	t.name = "Guia"
	t.armar(GUIAS[tipo][0], GUIAS[tipo][1])
	ui_.hud.add_child(t)


class Pasos extends Control:
	var lista := []      ## [texto, 0 falta / 1 ahora / 2 hecho]
	var _t := 0.0
	var _alto: Array[float] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for e: Array in lista:
			var l := UITheme.label(e[0], 23, Color(PAPEL, [0.45, 1.0, 0.6][e[1]]))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			add_child(l)
		resized.connect(_acomodar)
		_acomodar()

	func _acomodar() -> void:
		var y := 2.0
		_alto.clear()
		for l: Label in get_children():
			l.size.x = maxf(size.x - 46.0, 100.0)
			var h := l.get_line_count() * (l.get_line_height() + 2.0)
			l.position = Vector2(46, y)
			l.size.y = h
			_alto.append(y + l.get_line_height() * 0.5)
			y += h + 12.0
		if absf(custom_minimum_size.y - y) > 0.5: custom_minimum_size.y = y
		queue_redraw()

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		for i in _alto.size() - 1:
			var a := Vector2(18, _alto[i])
			var b := Vector2(18, _alto[i + 1])
			var pts := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				pts.append(a.lerp(b, u) + Vector2(sin(u * PI) * 5.0 * sin(_t * 1.1 + i), 0))
			draw_polyline(pts, Color(HiloMenu.ROJO, 0.9 if lista[i][1] == 2 else 0.28), 2.4, true)
		for i in _alto.size():
			var p := Vector2(18, _alto[i])
			match int(lista[i][1]):
				2: draw_circle(p, 6.0, HiloMenu.ROJO)
				1: HiloMenu.monito(self, p, 6.5, 0.5 + 0.5 * sin(_t * 3.0))
				0: draw_arc(p, 5.0, 0, TAU, 20, Color(PAPEL, 0.35), 2.0, true)


class Tarjeta extends PanelContainer:
	func armar(titulo: String, t: String) -> void:
		var s := UITheme.box(Color("#1b0c14", 0.93), 12, 1, Color(1.0, 0.25, 0.22, 0.45), Vector2(22, 12))
		add_theme_stylebox_override("panel", s)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		add_child(h)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		v.add_child(HiloMenu.serif(27, titulo))
		var l := UITheme.label(t, 20, Color(PAPEL, 0.86))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 560
		v.add_child(l)
		var b := UITheme.button("Entendido", irse)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		offset_top = 96.0 + UITheme.safe_margins(self).y
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.9)
		tw.tween_property(self, "modulate:a", 1.0, 0.35)
		tw.tween_interval(14.0)
		tw.tween_callback(irse)

	func irse() -> void:
		if is_queued_for_deletion(): return
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(queue_free)
