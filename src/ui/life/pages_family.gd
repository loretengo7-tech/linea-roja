class_name PagesFamily
extends LifePages
## Familia (hijos), contactos de otros jugadores y mensajes entre telefonos.


## Vista previa de una persona girando despacio.
class Preview extends SubViewportContainer:
	var node: Node3D
	var cam: Camera3D
	func _init(n: Node3D, h: float, tall: float) -> void:
		node = n
		stretch = true
		custom_minimum_size = Vector2(h * 0.8, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := SubViewport.new()
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_2X
		add_child(v)
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color(0.09, 0.10, 0.12)
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color(0.75, 0.80, 0.9)
		e.environment.ambient_light_energy = 0.75
		e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		v.add_child(e)
		var l := DirectionalLight3D.new()
		l.rotation_degrees = Vector3(-35, 205, 0)
		l.light_energy = 1.5
		v.add_child(l)
		v.add_child(n)
		n.rotation.y = PI + 0.3
		var c := Camera3D.new()
		c.fov = 26.0
		v.add_child(c)
		c.position = Vector3(0, tall * 0.54, tall * 2.55)
		cam = c
	## Encuadra a esta altura y distancia.
	func encuadra(alto: float, lejos: float) -> Preview:
		cam.position = Vector3(0, alto, lejos)
		return self
	func _process(dt: float) -> void: node.rotation.y += dt * 0.5


func _portrait(k: Dictionary, h: float) -> Preview:
	if Life.kids.baby(k):
		var n := MeshInstance3D.new()
		n.mesh = HandProp.mesh_of("baby")
		n.add_child(HandProp.baby_head(int(k.skin), int(k.hair), int(k.eyes)))
		var p := Node3D.new()
		n.rotation_degrees = Vector3(0, 0, 90)
		n.position.y = 0.2
		p.add_child(n)
		var pv := Preview.new(p, h, 0.46)
		n.rotation_degrees = Vector3(0, 180, 90)
		return pv
	return Preview.new(Human.create(Life.kids.look(k)), h, 1.15 if Life.kids.age(k) < 7.0 else 1.45)


# ---------------------------------------------------------------- familia

func family(_a: Dictionary) -> void:
	var b := ui.panel("Familia", "Hogar Semillas acompaña cada adopción", 0.6, func() -> void: ui.inicio())
	var l := Life.kids.all()
	if l.is_empty():
		ui.note(b, "Todavía son pocos en casa. Podés adoptar un bebé o un chico más grande, criarlo, jugar, ayudarlo con la tarea y verlo crecer.")
	for k: Dictionary in l:
		if Life.kids.coming(k):
			ui.row(b, k.name, "Llega a casa cerca de las " + Life.time_text(float(k.ready)))
			continue
		ui.row(b, "%s, %s" % [k.name, Life.kids.age_text(k)], "%s · %s" % [Life.kids.mood_text(k), "con vos" if world.kids.leading(k) or world.kids.held == k.id else "con " + Life.duo.d().get("name", "") if k.lead != "" else "en la escuela" if Life.kids.at_school(k) else "en casa"],
			[["Cuidar", func() -> void: ui.open("kid", {"id": k.id}), true], ["Editar", func() -> void: ui.open("kid_edit", {"id": k.id})]], _portrait(k, 110))
	if l.size() < LifeKids.MAX:
		ui.buttons(b, [["Agrandar la familia", func() -> void: ui.open("adopt_kid", {}), true]])
	else:
		ui.note(b, "La familia ya está completa.")


func adopt_kid(a: Dictionary) -> void:
	if not a.has("f"):
		a["f"] = LifeKids.fresh()
	var f: Dictionary = a.f
	var b := ui.panel("Agrandar la familia", "Adopción por el hogar Semillas · trámite " + Life.money(LifeKids.FEE), 0.6, func() -> void: ui.open("family", {}))
	var k := f.duplicate()
	k.merge({"born": Life.s.minutes / 1440.0})
	_form(b, f, k, true)
	ui.field(b, f.name, "Nombre", func(t: String) -> void: f.name = t.strip_edges(), 16)
	var u := world.net.duo.partner()
	if Life.duo.on() and u == 0:
		ui.note(b, "%s no está conectad@: si adoptás ahora, el chico queda solo en tu partida. Conéctense para adoptar juntos." % Life.duo.d().name)
	ui.buttons(b, [["Adoptar con " + Life.duo.d().name if u else "Adoptar", func() -> void:
		if Life.kids.all().size() >= LifeKids.MAX or not Life.bank.can(LifeKids.FEE):
			Life.notify("No se puede todavía", "Hace falta %s y lugar en la familia." % Life.money(LifeKids.FEE), "bad")
			return
		ui.close()
		if u:
			world.net.duo.propose_kid(f)
		else:
			Life.kids.adopt(f), true], ["Al azar", func() -> void:
		var n: String = f.name
		ui.args["f"] = LifeKids.fresh()
		ui.args.f.name = n
		ui.args.f.base = f.base
		ui.refresh()]])


func kid_edit(a: Dictionary) -> void:
	var k := Life.kids.rec(a.id)
	if k.is_empty():
		ui.close()
		return
	var b := ui.panel(k.name, "Nombre, ropa y peinado", 0.6, func() -> void: ui.open("family", {}))
	_form(b, k, k, false)
	ui.field(b, k.name, "Nombre", func(t: String) -> void:
		if t.strip_edges() != "":
			k.name = t.strip_edges()
			_changed(k), 16)


func _changed(k: Dictionary) -> void:
	k["t"] = LifeDuo.now()
	world.kids.refresh(k.id)
	Life.touch()


## Opciones de aspecto sobre la ficha `f`; `shown` es la misma con lo que falte para dibujarla.
func _form(b: VBoxContainer, f: Dictionary, shown: Dictionary, fresh: bool) -> void:
	var c := CenterContainer.new()
	c.add_child(_portrait(shown, 260))
	b.add_child(c)
	var put := func(k: String, v: Variant) -> Callable: return func() -> void:
		f[k] = v
		if not fresh:
			_changed(f)
		ui.refresh()
	if fresh:
		ui.buttons(b, [["Bebé", 0.3], ["4 años", 4.0], ["7 años", 7.0], ["10 años", 10.0]].map(func(e: Array) -> Array: return [e[0], put.call("base", e[1]), is_equal_approx(f.base, e[1])]) + [["Nena", put.call("sex", "f"), f.sex == "f"], ["Nene", put.call("sex", "m"), f.sex == "m"]])
		ui.note(b, "Piel")
		_colors(b, Look.SKINS, int(f.skin), func(i: int) -> void: put.call("skin", i).call())
		ui.note(b, "Ojos")
		_colors(b, Look.EYES.slice(0, 6), int(f.eyes), func(i: int) -> void: put.call("eyes", i).call())
	ui.note(b, "Pelo")
	_colors(b, Look.HAIRS, int(f.hair), func(i: int) -> void: put.call("hair", i).call())
	if not Life.kids.baby(shown):
		var hs := []
		for i in KidHead.HAIRS.size():
			hs.append([KidHead.HAIRS[i], put.call("hair_style", i), int(f.hair_style) == i])
		ui.buttons(b, hs)
		ui.note(b, "Ropa")
		ui.buttons(b, LifeKids.CLOTHES.map(func(e: Array) -> Array: return [e[1], put.call("outfit", e[0]), f.outfit == e[0]]))
		var tops := ["", "c8443a", "e0b030", "3f9a5a", "2f6fb0", "8a5ac0", "e07aa0", "e8e4dc", "2a2b30"]
		_colors(b, tops.map(func(t: String) -> Color: return Color(0.5, 0.5, 0.5).srgb_to_linear() if t == "" else Color(t).srgb_to_linear()), maxi(tops.find(f.top), 0), func(i: int) -> void: put.call("top", tops[i]).call())


func _colors(b: VBoxContainer, l: Array, cur: int, pick: Callable) -> void:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 10)
	b.add_child(h)
	for i in l.size():
		var q := Button.new()
		q.custom_minimum_size = Vector2(52, 52)
		q.focus_mode = Control.FOCUS_NONE
		q.mouse_filter = Control.MOUSE_FILTER_PASS
		var col: Color = (l[i] as Color).linear_to_srgb()
		for s: String in ["normal", "hover", "pressed"]:
			q.add_theme_stylebox_override(s, UITheme.box(col, 26, 4 if i == cur else 0, UITheme.ACCENT, Vector2.ZERO))
		q.pressed.connect(func() -> void:
			AudioManager.ui()
			pick.call(i))
		h.add_child(q)


func kid(a: Dictionary) -> void:
	var k := Life.kids.rec(a.id)
	if k.is_empty() or Life.kids.coming(k):
		ui.close()
		return
	var baby := Life.kids.baby(k)
	var b := ui.panel(k.name, "%s · %s · %s" % [Life.kids.age_text(k), k.trait, Life.kids.mood_text(k)], 0.5)
	for n: String in LifeKids.NEEDS:
		ui.bar(b, LifeKids.NEEDS[n], float(k[n]))
	if not baby:
		ui.note(b, "Escuela: nivel %d%s" % [int(float(k.study) / 40.0) + 1, "  ·  tiene tarea pendiente" if k.get("homework", false) else ""])
	var here: bool = world.kids.held == k.id or world.kids.live.has(k.id)
	if not here:
		ui.note(b, "%s está %s. Para cuidarl@ tenés que estar cerca." % [k.name, "en la escuela hasta las 13" if Life.kids.at_school(k) else "con " + String(Life.duo.d().get("name", "su familia")) if k.lead != "" else "en casa"])
		return
	var c := func(w: String) -> Callable: return func() -> void:
		ui.close()
		world.kids.care(k.id, w)
	var l := []
	var set_: Dictionary = KidWorld.BABY if baby else KidWorld.KID
	for w: String in set_:
		if w != "homework" or k.get("homework", false) and Life.kids.age(k) >= 4.0:
			l.append([set_[w][0], c.call(w), w in ["hug", "bottle"]])
	if baby:
		l.push_front(["Dejar en la cuna" if world.kids.held == k.id else "Alzar", func() -> void:
			ui.close()
			if world.kids.held == k.id:
				world.kids.put_down()
			else:
				world.kids.pick_up(k.id), true])
	else:
		l.append(["Quedate en casa" if world.kids.leading(k) else "Vení conmigo", func() -> void:
			ui.close()
			world.kids.follow(k.id, not world.kids.leading(k))])
		var fd := []
		for e: Dictionary in Life.bag.box("player"):
			var it: Dictionary = Life.data.items[e.id]
			if float(it.get("hunger", 0.0)) > 8.0 and not it.get("alcohol", false) and fd.size() < 4:
				fd.append(["Darle " + it.name.to_lower(), func() -> void:
					if Life.bag.remove("player", e.id):
						ui.close()
						world.kids.give(k.id, e.id)])
		l.append_array(fd)
	ui.buttons(b, l)


# ---------------------------------------------------------------- otros jugadores

func _seen(c: Dictionary) -> String:
	var t := Time.get_unix_time_from_system() - float(c.get("seen", 0))
	return "hace un rato" if t < 3600.0 else "hace %d h" % int(t / 3600.0) if t < 86400.0 else "hace %d día%s" % [int(t / 86400.0), "s" if t >= 172800.0 else ""]


## Filas de la agenda.
func players(b: VBoxContainer) -> void:
	var n := world.net
	var l := n.share.book()
	if l.is_empty():
		ui.note(b, "Cuando alguien entre a tu ciudad (o vos a la suya) queda guardad@ acá: vas a poder escribirle, mandarle dinero y ver dónde anda.")
	for uid: String in l:
		var c: Dictionary = l[uid]
		var id := n.share.peer_of(uid)
		var who := " · tu pareja" if Life.duo.couple() and Life.duo.d().id == uid else " · viven juntos" if Life.duo.on() and Life.duo.d().id == uid else ""
		ui.row(b, c.name + ("  ●" if int(c.get("new", 0)) else ""), ("En la ciudad ahora" if id else "Desconectad@ · " + _seen(c)) + who, [["Abrir", func() -> void: ui.open("player", {"uid": uid}), true]])


func player(a: Dictionary) -> void:
	var n := world.net
	var uid: String = a.uid
	var c: Dictionary = n.share.book().get(uid, {})
	if c.is_empty():
		ui.close()
		return
	for sg: Signal in [n.changed, n.share.changed]:
		if not sg.is_connected(_net):
			sg.connect(_net)
	c["new"] = 0
	var id := n.share.peer_of(uid)
	var b := ui.panel(c.name, "En la ciudad ahora" if id else "Desconectad@ · vista por última vez " + _seen(c), 0.6, func() -> void: ui.open("phone", {"app": "contacts"}))
	var f: Dictionary = n.friends.get(id, {})
	if id:
		ui.buttons(b, [["Ver en el mapa", func() -> void:
			if f.to != Vector3.INF:
				go(c.name, f.to), true], ["Pedirle que venga", func() -> void: n.share.call_over(id)], ["Mandar dinero", func() -> void: set_arg("pay", not a.get("pay", false)), a.get("pay", false)]])
		if a.get("pay", false):
			ui.pay_box(b, id)
	else:
		ui.note(b, "Lo que le escribas le llega cuando vuelvan a encontrarse en la misma red.")
	ui.title(b, "Mensajes")
	for m: Dictionary in c.chat.slice(-14):
		var h := HBoxContainer.new()
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.ACCENT, 0.85) if m.me else Color(1, 1, 1, 0.09), 14, 0, UITheme.LINE, Vector2(16, 8)))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		var t := UITheme.label("%s\n" % m.t + Life.time_text(float(m.at)), 21)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = clampf(m.t.length() * 11.0, 90.0, 420.0)
		p.add_child(t)
		p.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND if m.me else Control.SIZE_SHRINK_BEGIN
		h.add_child(p)
		b.add_child(h)
	if c.chat.is_empty():
		ui.note(b, "Todavía no se escribieron.")
	var e := ui.field(b, String(a.get("draft", "")), "Escribir un mensaje", func(t: String) -> void: ui.args["draft"] = t, NetShare.MAX_TEXT)
	var send := func() -> void:
		var t := String(ui.args.get("draft", ""))
		ui.args["draft"] = ""
		n.share.write(uid, t)
		ui.refresh()
	e.text_submitted.connect(func(_t: String) -> void: send.call())
	ui.buttons(b, [["Enviar", send, true]] + ["¿Dónde estás?", "¡Voy para allá!", "Te espero en casa", "¿Vamos a comer algo?"].map(func(t: String) -> Array: return [t, func() -> void:
		n.share.write(uid, t)
		ui.refresh()]))


func _net() -> void:
	if ui.page == "player":
		ui.refresh()
