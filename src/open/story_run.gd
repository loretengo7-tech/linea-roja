class_name StoryRun
extends Node3D
## Lleva la historia al mundo: reparto en la calle, busquedas, luces que escapan, seguimientos, viajes con charla, fotos y peleas.
## Las escenas con actores y camara las hace Escena; Akari acompaña con Compania.
## De a dos: quien invita guia (`boss`) y los dos ven lo mismo. Cada uno hace su parte y el paso avanza para ambos.

const NEAR := 3.4                 ## para hablar
const SEE := 170.0                ## desde aca se arma lo que hay en un lugar

var world: OpenWorld
var panel: StoryPanel
var on := false:
	set(v):
		on = v
		Life.historia = v
var ch := {}
var st := 0
var step := {}
var goal := Vector3.ZERO          ## a donde manda el GPS
var mate := 0
var boss := true
var found: Array = []
var shot: Camera3D
var _dof: DepthOfField                ## fondo desenfocado en los planos cortos, desde Alto
var _key: OmniLight3D
var _asked := {}
var _replay := false
var _spots: Array = []            ## {pos, line, node}
var _cast: Dictionary = {}        ## quien -> {node, car, pos, dir}
var esc: Escena
var comp: Compania
var puesta: Node3D                ## muebles y cosas del lugar de la escena
var con_akari := false            ## Akari va con quien juega en este tramo
var _orbe: Node3D                 ## lo que se persigue o guia (luz o gato)
var _orbe_v := 0.0
var _para := 0.0
var _marker: Node3D
var _ring: MeshInstance3D
var _busy := ""                   ## "talk", "cine", "game", "race", "tail", "dash"
var _t := 0.0
var _n := 0
var _from := Vector3.ZERO
var _scene := 0                   ## numero de escena: corta las que quedaron colgadas
var _net_t := 0.0
# seguimiento
var _path := PackedVector3Array()
var _u := 0.0
var _seen := 0.0
var _lost := 0.0
var _look := 0.0
var _limit := 0.0


func setup(w: OpenWorld) -> void:
	if not Life.s.has("clima_guion"):      # partidas viejas: un episodio podia dejar el mismo clima para siempre
		Life.s.clima_guion = false
		Life.s.weather = ""
	world = w
	panel = StoryPanel.new()
	panel.run = self
	w.ui.root.add_child(panel)
	shot = Camera3D.new()
	shot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	shot.far = 7000.0
	shot.near = 0.08
	add_child(shot)
	_key = OmniLight3D.new()      # luz de relleno en la cara de quien habla
	_key.omni_range = 3.4
	_key.omni_attenuation = 1.4
	_key.light_specular = 0.25
	_key.light_color = Color(1.0, 0.90, 0.80)
	_key.shadow_enabled = false
	_key.visible = false
	add_child(_key)
	esc = Escena.new()
	add_child(esc)
	esc.setup(self)
	comp = Compania.new()
	add_child(comp)
	comp.setup(self)
	_marker = Node3D.new()
	add_child(_marker)
	_ring = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 4.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 24
	_ring.mesh = c
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/marker.gdshader")
	m.set_shader_parameter("tint", Color(1.0, 0.12, 0.10))
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.layers = 4
	_ring.position.y = 2.0
	_marker.add_child(_ring)
	_marker.visible = false
	Life.deed.connect(_on_deed)
	w.actions.ran.connect(_on_act)
	w.road.ended.connect(_on_race)
	var r := Life.story.rec()
	w.sky.omen = 1.0 if r.red else 0.0
	w.sky.omen_to = w.sky.omen
	if r.id != "" and not Life.story.find(r.id).is_empty():      # quedo un capitulo por la mitad
		_begin.call_deferred(Life.story.find(r.id), int(r.st), true)
	else:
		r.id = ""
	w.echoes.cleared.connect(_won)
	w.echoes.fallen.connect(fell)


func holds() -> bool: return _busy in ["talk", "cine"]
func text() -> String: return step.get("text", "") + ("  %d/%d" % [_n, int(step.get("n", 1))] if step.get("t", "") == "deed" and int(step.get("n", 1)) > 1 else "  %d/%d" % [found.size(), _spots.size()] if step.get("t", "") == "find" else "")


## Segundo renglon del objetivo: con quien falta encontrarse, tiempo, distancia al que se sigue.
func detail() -> String:
	if _busy == "tail":
		return "¡Te va a ver! Alejate" if _seen > 0.35 else "Lo estás perdiendo" if _lost > 0.3 else "Bien, sin que te vea"
	if _busy == "dash":
		var l := maxf(_limit - _t, 0.0)
		return "Quedan %d:%02d" % [int(l) / 60, int(l) % 60]
	if _busy in ["luz", "guia"] and is_instance_valid(_orbe):
		var lejos := _orbe.global_position.distance_to(world.focus())
		return "A %d m%s" % [lejos, "" if lejos < 26.0 else "  ·  te espera"]
	if step.get("t", "") == "race" and _busy == "" and world.fleet.driving == null:
		return "Subite a tu auto para largar"
	if _busy == "fight":
		return (speaker(step.boss) + "  " if step.has("boss") else "") + "▮".repeat(ceili(world.echoes.health() * 10.0)) if step.has("boss") else "Faltan %d" % world.echoes.left
	return ("Con " + mate_name()) if mate else ""


func mate_name() -> String: return world.net.friends[mate].name if world.net.friends.has(mate) else "tu compañía"


## Nombre que se muestra al hablar. "yo" es quien guia la historia; "yo2" la otra persona, si hay.
func speaker(who: String) -> String:
	if who == "yo" or who == "yo2":
		var mine := (who == "yo") == boss or mate == 0
		return Life.s.name if mine else mate_name().get_slice(" ", 0)
	if who in ["narra", "voz"]:
		return ""
	return "Número desconocido" if who == "?" else String(Life.story.cast(who).get("name", who))


## El guion nombra a quien juega con {yo}.
static func dicho(t: String) -> String: return t.replace("*", "").replace("{yo}", String(Life.s.name))      # los asteriscos del guion son para la voz


static func look_of(who: String) -> Dictionary:
	if who == "yo":
		return Life.s.look
	var c := Life.story.cast(who)
	if c.has("hero"):
		var h: String = c.hero
		if Look.hero(Life.s.look) == h or not ResourceLoader.exists("res://assets/heroes/%s.glb" % h):      # que no haya dos iguales
			h = c.alt
		var l := Look.hero_look(h)
		l["h_hair"] = c.get("h_hair", "")
		return l
	var l := Look.default_look(c.get("sex", "m"))
	for k: String in ["face", "skin", "hair", "hair_style", "eyes", "mecha"]:
		if c.has(k):
			l[k] = int(c[k])
	for k: String in ["beard", "build", "height", "top", "bottom", "shoes", "acc", "outfit", "age", "a_body", "a_de", "a_hair", "a_cara", "a_tex", "mechon"]:
		if c.has(k):
			l[k] = c[k]
	l.merge(Life.story.ropa(who), true)      # la que se le eligio en el telefono
	l.a_de = l.outfit      # la ropa del reparto manda sobre la que daria el conjunto
	return l


# ---------------------------------------------------------------- empezar, seguir, dejar

## Capitulos y cronicas que se pueden empezar aca.
func offer_near(p: Vector3, r: float) -> Dictionary:
	for c: Dictionary in Life.story.offers():
		if LifeStory.place(c.at).distance_to(p) < r:
			return c
	return {}


## Para el mapa: [nombre, lugar, si es la principal].
func marks() -> Array:
	var o := []
	if on:
		if step.get("t", "") == "find":
			for i in _spots.size():
				if not i in found:
					o.append([ch.name, _spots[i].pos, true])
		elif step.get("t", "") in ["luz", "guia"]:
			o.append([ch.name, _orbe.global_position if is_instance_valid(_orbe) else _from, true])
		elif goal != Vector3.ZERO and _busy != "tail":
			o.append([ch.name, goal, true])
		return o
	for c: Dictionary in Life.story.offers():
		o.append([c.name, LifeStory.place(c.at), c.has("n")])
	return o


func ask_start(c: Dictionary) -> void:
	var o := [["Empezar" if mate_ready() == 0 else "Jugar en solitario", start.bind(c, 0)]]
	var f := mate_ready()
	if f:
		o.push_front(["Jugar de a dos con " + world.net.friends[f].name, invite.bind(c, f)])
	world.ui.choose(("Episodio %d · %s" % [int(c.n), c.name]) if c.has("n") else c.name, c.text, o)


## Ren lleva hasta donde empieza el episodio: el viaje largo se puede saltear.
func con_ren(c: Dictionary, luego := Callable()) -> void:
	world.ui.close()
	await world.ui.fade(func() -> void:
		if world.fleet.driving:
			world.leave_car(true)
		world.teleport(_floor(LifeStory.place(c.at)) + Vector3(0, 0.15, 0) + _abierto(c.at) * 2.5, 0.0)
		Life.advance(60.0), 0.8, LifeStory.place(c.at), "En el último tren, con Ren…")
	Life.notify("Ren te llevó en el último tren", c.zone, "good")
	if luego.is_valid():
		luego.call()


func _abierto(k: String) -> Vector3:
	var f := LifeStory.facing(k)
	return f if f != Vector3.ZERO else _open_dir(LifeStory.place(k), 5.0)


func mate_ready() -> int:
	var p := world.net.duo.partner()
	if p == 0 and not world.net.friends.is_empty():
		p = world.net.friends.keys()[0]
	return p


func start(c: Dictionary, with := 0) -> void:
	if on:
		quit(false)
	mate = with
	boss = true
	_begin(c, 0)
	if mate:
		_sync.rpc_id(mate, c.id, 0)


func _begin(c: Dictionary, at: int, resume := false) -> void:
	if world.heat.on():      # la escena empieza tranquila
		world.heat.clear()
	_drop()
	on = true
	ch = c
	_replay = Life.story.done(c.id)
	if resume and world.zone_of(world.focus()) == "" and at == 0:
		at = 0
	_enter(mini(at, c.steps.size() - 1))
	if resume:
		Life.notify("Historia: " + c.name, text(), "info")


## `tell`: avisa a la otra persona.
func quit(tell := true) -> void:
	if not on:
		return
	if tell and mate:
		_bye.rpc_id(mate)
	_drop()
	on = false
	AudioManager.callar()
	var r := Life.story.rec()
	r.id = ""
	r.st = 0
	mate = 0
	boss = true
	ch = {}
	step = {}
	world.clear_target()
	world._auto_target()
	Life.touch()
	Life.story.changed.emit()


func _drop() -> void:
	if Life.s.get("clima_guion", false):
		clima("no")
	_scene += 1
	if _busy == "race" and world.road.on:
		_busy = ""
		world.road.quit()
	_free_cam()
	_busy = ""
	panel.bars(false)
	panel.clear()
	_clear_spots()
	esc.terminar()
	_clear_cast([])
	_clear_orbe()
	_marker.visible = false
	world.echoes.stop()
	AudioManager.play_story("")


func _clear_spots() -> void:
	for s: Dictionary in _spots:
		if is_instance_valid(s.node):
			s.node.queue_free()
	_spots = []
	found = []


# ---------------------------------------------------------------- pasos

func _enter(i: int) -> void:
	_scene += 1
	st = i
	step = ch.steps[i]
	_busy = ""
	_t = 0.0
	_n = 0
	_clear_spots()
	var keep: Array = []
	for w: String in _cast:
		if w == step.get("who", "") and step.get("at", "") == _cast[w].at:
			keep.append(w)
	_clear_cast(keep)
	_clear_orbe()
	world.echoes.stop()
	con_akari = bool(step.get("akari", true))
	var r := Life.story.rec()
	r.id = ch.id
	r.st = i
	Life.touch()
	if world.target.get("kind", "") in ["user", "mission"]:      # paso nuevo, objetivo nuevo
		world.clear_target()
	goal = Vector3.ZERO
	if step.has("at"):
		goal = LifeStory.place(step.at)
	elif step.has("to"):
		goal = LifeStory.place(step.to)
	match step.t:
		"cine": _cine()
		"phone": _phone()
		"find":
			for e: Array in step.spots:
				_spots.append({"pos": LifeStory.place(e[0]), "line": e[1], "node": null, "key": e[0]})
		"race":
			_from = world.focus()
			goal = _from
		"dash":
			_from = world.focus()
			_limit = float(step.secs)
			_busy = "dash"
		"tail":
			_from = LifeStory.place(step.from)
			_tail_start()
		"sky":
			_omen(step.on)
			_complete()
		"luz", "guia": _from = LifeStory.place(step.from)
		"ve":
			_after(2.5, _charla.bind(step.get("lines", [])))
	_target()
	PagesGuia.tarjeta(world.ui, step.t)
	Life.story.changed.emit()


## El GPS apunta al proximo lugar: el objetivo, o lo mas cercano que falte encontrar.
func _target() -> void:
	if not on or world.jobs.active() or world.road.on:
		return
	var p := world.focus()
	var to := goal
	if step.t == "find":
		var bd := INF
		for i in _spots.size():
			if not i in found and _spots[i].pos.distance_to(p) < bd:
				bd = _spots[i].pos.distance_to(p)
				to = _spots[i].pos
	elif _busy == "tail" and _cast.has(step.who):
		to = Vector3.ZERO
	elif step.t in ["luz", "guia"]:
		to = _orbe.global_position if is_instance_valid(_orbe) else _from
	if to == Vector3.ZERO or step.t in ["race", "cine", "phone"]:
		_marker.visible = false
		if world.target.get("kind", "") == "story":
			world.clear_target()
		return
	_marker.visible = step.t in ["find", "talk", "game", "dash", "fight", "ve", "foto"] and not holds() and not world.echoes.fighting
	_marker.global_position = to
	_ring.scale = Vector3.ONE * (6.0 if step.t == "dash" or step.t == "ve" and float(step.get("r", 9)) > 6.0 else 1.1)
	_ring.scale.y = 1.0
	if world.target.is_empty() or world.target.kind != "user" and (world.target.kind != "story" or world.target.pos.distance_to(to) > 0.5):
		world.set_target(step.get("text", ch.name), to, "story")


## Este telefono termino el paso. De a dos, el que guia decide cuando sigue.
func _complete() -> void:
	if not on:
		return
	if mate and not boss:
		_done.rpc_id(mate, st)
		return
	_advance()


func _advance() -> void:
	_free_cam()
	_busy = ""
	panel.clear()
	if st + 1 >= ch.steps.size():
		if mate:
			_finish_mate.rpc_id(mate, ch.id)
		_finish()
		return
	if mate:
		_sync.rpc_id(mate, ch.id, st + 1)
	_enter(st + 1)


func _finish() -> void:
	var c := ch
	var first := not Life.story.done(c.id)
	_drop()
	on = false
	Life.story.finish(c, first)
	AudioManager.ui("checkpoint", 0.0)
	var n := Life.story.next()
	panel.big("EPISODIO %d COMPLETO" % int(c.n) if c.has("n") else "CRÓNICA COMPLETA", c.name, c.jp, ("+ " + Life.money(float(c.reward)) if first else "Ya lo habías jugado") + ("" if n.is_empty() or not c.has("n") else "   ·   Sigue: " + n.name))
	_preview(c)
	if n.is_empty() and first and c.has("n"):
		Life.story.rec().llamada = true
		_omen(false)
		Life.message("Akari", "¡Hola! Ren me regaló un teléfono. ¿Se escribe así? Llamame cuando quieras: ahora sí me ven, y tengo una lista larguísima.")
		Life.message("Historia", "Terminaste Las luces de Akari. Desde el teléfono, en Historia, podés llamarla para que te acompañe, ver las 32 fotos, la escena final y volver a jugar cualquier episodio.")
		if mate == 0 and world.net.friends.is_empty():      # con alguien conectado no se lo saca de la partida: queda en el telefono
			get_tree().create_timer(6.0).timeout.connect(func() -> void: if not on and get_tree().current_scene == world: Game.change_scene("res://scenes/final.tscn"))
	elif not n.is_empty() and c.has("n"):
		Life.message("Historia", "Nuevo episodio: %s (%s). %s" % [n.name, n.zone, n.text])
	mate = 0
	boss = true
	ch = {}
	step = {}
	world.clear_target()
	world._auto_target()


func _on_deed(what: String, d: Dictionary) -> void:
	if not on or step.get("t", "") != "deed" or what != step.on or step.has("ids") and not d.get("id", "") in step.ids:
		return
	_count(1)
	if mate:
		_deed.rpc_id(mate, st)


func _count(k: int) -> void:
	_n += k
	if _n >= int(step.get("n", 1)) and _busy == "":
		_busy = "wait"
		_after(1.2, _complete)


func _on_act(act: String, _d: Dictionary) -> void:
	if on and step.get("t", "") == "use" and step.act == act and _busy == "":
		_busy = "wait"
		_after(float(step.wait), _complete)


func _after(s: float, f: Callable) -> void:
	var k := _scene
	get_tree().create_timer(s).timeout.connect(func() -> void:
		if on and _scene == k:
			f.call())


## Adelanta el reloj hasta esa hora.
func hora(h: float) -> void:
	if mate == 0 or boss:
		Life.s.minutes += fposmod(h * 60.0 - Life.s.minutes, 1440.0)
	world.sky.snap(Life.hour(), Life.weather())


## Clima de la escena: "" vuelve al del dia. Lo que puso el guion se va cuando termina o se deja el episodio.
func clima(k: String) -> void:
	Life.s.weather = "" if k in ["no", "normal"] else k
	Life.s.clima_guion = Life.s.weather != ""
	world.sky.snap(Life.hour(), Life.weather())


func _omen(yes: bool) -> void:
	if yes and Life.story.rec().get("red", false):      # si ya venia roja, no vuelve a teñirse de a poco
		world.sky.omen = 1.0
	Life.story.rec().red = yes
	world.sky.omen_to = 1.0 if yes else 0.0
	if yes and not world.sky.dark() and (mate == 0 or boss):      # la noche roja es de noche
		Life.s.minutes += fposmod(21.0 * 60.0 - Life.s.minutes, 1440.0)
		world.sky.snap(Life.hour(), Life.weather())


# ---------------------------------------------------------------- peleas

func _fight() -> void:
	_busy = "fight"
	_marker.visible = false
	world.ui._apply()
	world.clear_target()
	var k := _scene
	world.echoes.begin(world.focus() if goal.distance_to(world.focus()) < 6.0 else goal, int(step.n), step.get("boss", ""), float(step.get("hp", 0.0)))
	AudioManager.ui("magia_carga", -6.0)
	if not world.arsenal.out:
		world.arsenal.draw(true)
	for e: Array in _pick_lines(step.get("lines", [])):
		var s := maxf(1.4 + String(e[1]).length() * 0.045, _voice(e[0], e[1]) + 0.3)
		panel.caption(speaker(e[0]), dicho(e[1]), s)
		await get_tree().create_timer(s).timeout
		if _scene != k or not on:
			return


func _won() -> void:
	if on and _busy == "fight":
		_busy = "wait"
		AudioManager.ui("checkpoint", -4.0)
		world.arsenal.draw(false)
		_complete()


## Se cayo peleando (o se fue lejos): se recupera y la pelea vuelve a empezar. Sin hospital ni gastos.
func fell() -> void:
	if not on or _busy != "fight":
		return
	_busy = "wait"
	world.echoes.stop()
	var k := _scene
	var away := world.focus().distance_to(goal) > 60.0
	await world.ui.fade(func() -> void:
		if on and _scene == k:
			world._pain = 0.0
			if Life.needs.on():
				Life.needs.add("health", 100.0)
			world.walker.stand()
			world.safe_t = 3.0
			if not away:
				world.walker.place(_floor(goal + Vector3(0, 0, 12.0)) + Vector3.UP * 0.1, 0.0), 0.5)
	if on and _scene == k:
		Life.notify("El hilo no se cortó", "Respirá y volvé a intentarlo. Los poderes y las armas también sirven.", "warn")
		_after(2.0, func() -> void: _busy = "")


## Adelanto del proximo episodio, como al final de un capitulo de anime.
func _preview(c: Dictionary) -> void:
	var l: Array = c.get("next", [])
	if l.is_empty():
		return
	await get_tree().create_timer(5.4).timeout
	for e: Array in l:
		if on:
			return
		var s := maxf(6.0, _voice(e[0], e[1]) + 0.6)
		panel.caption(speaker(e[0]), dicho(e[1]), s)
		await get_tree().create_timer(s + 0.2).timeout


# ---------------------------------------------------------------- reparto

## Nodo de un personaje de la historia (Yoru es un gato).
func crear(who: String) -> Node3D:
	var n: Node3D
	if Life.story.cast(who).get("gato", false):
		n = Yoru.new()
	else:
		var aspecto := look_of(who)
		if on:      # la ropa que cuenta el relato de ese episodio
			aspecto.merge(ch.get("viste", {}).get(who, {}), true)
		if who == "akari" and step.get("puesta", "") == "mar_sola":
			aspecto.top = "465498"      # índigo para separarlo de la piel al atardecer
		n = Human.create(aspecto, true)
		if GraphicsSettings.level > 1: Pies.en.call_deferred(n)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	world.add_child(n)
	if who == "akari" and not con_sombra():      # nadie mas la ve: no hace sombra
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func con_sombra() -> bool: return Life.story.over() and not on or step.get("sombra", false)


func _spawn(who: String, at: String, model := "", side := 0.0) -> void:
	if _cast.has(who):
		return
	var p := _floor(LifeStory.place(at))
	var h := crear(who)
	var d := LifeStory.facing(at)
	if d == Vector3.ZERO:
		d = (world.focus() - p) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	h.global_position = p + Vector3(-d.z, 0, d.x) * side
	h.rotation.y = atan2(-d.x, -d.z)      # el frente de Human es -Z
	if h is Human:
		h.play(step.get("pose", "idle"))
	var e := {"node": h, "car": null, "pos": h.global_position, "dir": d, "at": at}
	if model != "":
		var v := VehicleVisual.new()
		v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		world.add_child(v)
		v.setup(VehicleRegistry.config(model), {})
		var r := Vector3(-d.z, 0, d.x)
		var q := _floor(p + r * (1.9 if "moto" in model else 3.0) - d * 0.2)
		v.global_transform = Transform3D(Basis.looking_at((d + r * 0.35).normalized(), Vector3.UP), q)
		v.set_headlights(world.sky.dark(), false)
		e.car = v
	_cast[who] = e


## Arma los muebles y las cosas de la escena en su lugar.
func montar(o: Vector3, f: Vector3) -> void:
	if is_instance_valid(puesta):
		puesta.queue_free()
	puesta = Utileria.montar(step.puesta, o, f, piso)
	puesta.set_meta("f", f)
	puesta.set_meta("que", step.puesta + step.at)
	world.add_child(puesta)
	for n: Node in puesta.get_children():
		if n.name.begins_with("x_nieve"):
			_estatua(n, n.name == "x_nieve")


## La chica de nieve de Yukiko: Akari corriendo, quieta y blanca. `lisa`: todavia sin cara.
func _estatua(donde: Node3D, lisa: bool) -> void:
	var h: Human = crear("akari")
	h.reparent(donde, false)
	h.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.12, 0))
	h.play("run")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.96, 1.0) if lisa else Color(0.93, 0.96, 1.0, 0.80)
	m.roughness = 0.95
	if not lisa:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for n: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if lisa:
			n.material_override = m
		else:
			n.material_overlay = m
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.42
	c.bottom_radius = 0.62
	c.height = 0.24
	c.material = StandardMaterial3D.new()
	(c.material as StandardMaterial3D).albedo_color = Color(0.93, 0.96, 1.0)
	b.mesh = c
	b.position.y = 0.04
	donde.add_child(b)
	await get_tree().create_timer(0.45).timeout      # se la congela a mitad del paso
	if is_instance_valid(h):
		h.process_mode = Node.PROCESS_MODE_DISABLED


## El suelo sin contar los muebles de la escena.
func piso(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0, 1)
	if is_instance_valid(puesta):
		var fuera: Array[RID] = []
		for s: StaticBody3D in puesta.find_children("*", "StaticBody3D", true, false):
			fuera.append(s.get_rid())
		q.exclude = fuera
	var h := world.get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if h else p


func _floor(p: Vector3) -> Vector3:
	var h := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0, 1))
	return h.position if h else p


func _clear_cast(keep: Array) -> void:
	for w: String in _cast.keys():
		if w in keep:
			continue
		if w == "akari" and is_instance_valid(_cast[w].node):      # la que esperaba es la que despues acompaña
			comp.desde = _cast[w].node.global_position
		for n: Variant in [_cast[w].node, _cast[w].car]:
			if is_instance_valid(n):
				n.queue_free()
		_cast.erase(w)


# ---------------------------------------------------------------- bucle

func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	var p := world.focus()
	if not on:
		_t -= dt
		if _t <= 0.0:      # marca del capitulo que se puede empezar cerca
			_t = 0.5
			var c := offer_near(p, 90.0)
			_marker.visible = not c.is_empty() and not world.jobs.active() and not world.road.on
			if _marker.visible:
				_marker.global_position = LifeStory.place(c.at)
				_ring.scale = Vector3(1.3, 1.0, 1.3)
		return
	if mate and not world.net.friends.has(mate):
		Life.notify("Seguís por tu cuenta", "La historia continúa donde estaban.", "info")
		mate = 0
		boss = true
		if _busy == "ready":
			_busy = ""
	_net_t -= dt
	if _net_t <= 0.0:
		_net_t = 0.5
		if mate and boss and _busy == "tail":
			_tail_at.rpc_id(mate, st, _u)
		_target()
		_stage(p)
	match _busy:
		"luz": _luz_va(dt, p)
		"guia": _guia_va(dt, p)
		"tail": _tail(dt)
		"dash": _dash(dt, p)
	if step.t == "ve" and _busy == "" and goal.distance_to(p) < float(step.get("r", 9.0)) and _t2 <= 0.0:
		_busy = "wait"
		AudioManager.ui("checkpoint", -8.0)
		_after(0.3, _complete)
	_t2 -= dt
	for w: String in _cast:      # miran a quien se acerca
		var e: Dictionary = _cast[w]
		if is_instance_valid(e.node) and _busy != "tail" and not esc.on and not e.has("sentado"):
			var d := (p - (e.node as Node3D).global_position) * Vector3(1, 0, 1)
			var f: Vector3 = d.normalized() if d.length() < 9.0 and d.length() > 0.3 else e.dir
			e.node.rotation.y = lerp_angle(e.node.rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-dt * 4.0))


## En un paso con who=yo no espera nadie: es quien juega quien llega.
## Si Akari ya viene al lado tampoco: se habla con la que acompaña, no con otra igual.
func _hay_quien() -> bool: return step.get("who", "yo") != "yo" and not (con_akari and step.get("who", "") == "akari")


## Arma lo que hay en el lugar cuando ya esta cargado y cerca.
func _stage(p: Vector3) -> void:
	if is_instance_valid(puesta) and puesta.get_meta("que") != step.get("puesta", "") + step.get("at", "") and puesta.global_position.distance_to(p) > 45.0:
		puesta.queue_free()
		puesta = null
	if step.has("puesta") and not esc.on and goal.distance_to(p) < SEE and _loaded(goal) and (not is_instance_valid(puesta) or puesta.get_meta("que") != step.puesta + step.at):
		var o := _floor(goal)
		var f := LifeStory.facing(step.at)
		if f == Vector3.ZERO and Utileria.PUESTAS[step.puesta].has("vista"):
			f = _long_dir(o, 6.0)
		montar(o, ((f if f != Vector3.ZERO else _open_dir(o, 7.0)) * Vector3(1, 0, 1)).normalized())
	if goal != Vector3.ZERO and _hay_quien() and step.t in ["talk", "game"] and goal.distance_to(p) < SEE and _loaded(goal):
		var solo: String = step.at
		_spawn(step.who, solo, step.get("car", ""))
		var k := 1
		for l: Array in step.get("con", []):      # los que esperan junto a quien hay que ver
			if not l[0] in ["yo", "yo2", "akari", step.who] and not _cast.has(l[0]) and not (l.size() > 5 and l[5] == "despues"):
				_spawn(l[0], solo, "", 1.3 * (k if k % 2 == 1 else -k))
				k += 1
		for w: String in _cast:      # ya esperan sentados
			var s := Utileria.asiento(step.get("puesta", ""), w)
			if not s.is_empty() and is_instance_valid(puesta) and _cast[w].node is Human and not _cast[w].has("sentado"):
				var n: Human = _cast[w].node
				var f: Vector3 = puesta.get_meta("f")
				var q := puesta.global_position + Vector3(-f.z, 0, f.x) * float(s[0]) + f * float(s[1])
				q.y = piso(q).y + (float(s[3]) - Doing.SEAT_Y * n.skeleton.global_basis.get_scale().y if float(s[3]) > 0.0 else 0.0)
				n.global_position = q
				_cast[w].dir = f.rotated(Vector3.UP, -deg_to_rad(float(s[2])))
				n.rotation.y = atan2(-_cast[w].dir.x, -_cast[w].dir.z)
				_cast[w].sentado = true
				n.play(s[4])
	if step.t in ["luz", "guia"] and _busy == "" and _from.distance_to(p) < 60.0 and _loaded(_from) and _loaded(LifeStory.place(step.to)):
		_orbe_sale()
	if step.t == "fight" and _busy == "" and goal.distance_to(p) < 90.0:
		world.echoes.boss = step.get("boss", "")
		if not world.echoes.grow() and goal.distance_to(p) < 16.0 and _loaded(goal) and world.fleet.driving == null and world.walker.mode == Walker.Mode.FOOT and not world.ui.blocked():
			_fight()
	for i in _spots.size():
		var s: Dictionary = _spots[i]
		if s.node == null and not i in found and s.pos.distance_to(p) < SEE and _loaded(s.pos):
			var n := StoryProps.make(step.what)
			world.add_child(n)
			n.global_position = _floor(s.pos)
			var d := LifeStory.facing(s.key)
			if d != Vector3.ZERO:
				n.rotation.y = atan2(d.x, d.z)
			s.node = n


func _loaded(p: Vector3) -> bool:
	var z := world.zone_of(p)
	return z == world.zone and world.solid_at(p) and (z == "" or world.ward_ready(z))


func prompts(o: Array, p: Vector3, driving: bool) -> void:
	if not driving and comp.con(p) and _busy == "" and comp.frase_lista():
		o.append({"text": "Hablar con Akari", "act": "story", "data": {"do": "akari"}, "pos": comp.h.global_position, "d": 2.4, "pri": 3})
	if not on:
		var c := offer_near(p, 9.0 if driving else 4.0)
		if not c.is_empty() and not world.jobs.active() and not world.road.on:
			o.append({"text": "Historia: " + c.name, "act": "story", "data": {"do": "offer", "id": c.id}, "pos": p, "d": -2.0, "pri": 0})
		return
	if world.jobs.active():
		return
	match String(step.t):
		"foto":
			if _busy == "" and not driving and goal.distance_to(p) < 4.0:
				o.append({"text": step.get("act", "Sacar la foto"), "act": "story", "data": {"do": "foto"}, "pos": goal, "d": -2.0, "pri": 0})
		"talk", "game":
			if _busy == "" and not driving and _cast.has(step.get("who", "")) and _cast[step.who].node.global_position.distance_to(p) < NEAR:
				o.append({"text": (step.get("act", "Hablar con " + speaker(step.who))) if step.t == "talk" else step.act, "act": "story", "data": {"do": "go"}, "pos": _cast[step.who].node.global_position, "d": -2.0, "pri": 0})
			elif _busy == "" and not driving and not _hay_quien() and goal.distance_to(p) < NEAR:
				o.append({"text": step.get("act", "Seguir"), "act": "story", "data": {"do": "go"}, "pos": goal, "d": -2.0, "pri": 0})
		"find":
			if not driving:
				for i in _spots.size():
					if not i in found and _spots[i].pos.distance_to(p) < 2.9:
						o.append({"text": step.act, "act": "story", "data": {"do": "find", "i": i}, "pos": _spots[i].pos, "d": -2.0, "pri": 0})
						return
		"race":
			if _busy == "" and not world.road.on and driving and absf(world.fleet.driving.speed) < 6.0 and (mate == 0 or boss):
				o.append({"text": "Largar la carrera", "act": "story", "data": {"do": "race"}, "pos": p, "d": -2.0, "pri": 0})


func use(d: Dictionary) -> void:
	match d.get("do", ""):
		"offer": ask_start(Life.story.find(d.id))
		"find":
			var i: int = d.i
			world.actions.perform(step.anim, 1.5, 2.0, func() -> void:
				if on and step.t == "find" and not i in found:
					_got(i)
					if mate:
						_found.rpc_id(mate, st, i))
		"race": _race_start()
		"foto": _foto()
		"akari": comp.dice(comp.frase())
		"go":
			if mate and _far_mate():
				world.ui.choose("Falta " + mate_name(), "La escena es para los dos.", [["Llamar para que venga", func() -> void: world.net.share.call_over(mate)], ["Empezar igual", _go]])
			else:
				_go()


func _far_mate() -> bool:
	var f: Dictionary = world.net.friends.get(mate, {})
	return f.is_empty() or f.to == Vector3.INF or f.to.distance_to(world.focus()) > 30.0


func _go() -> void:
	if not on or _busy != "":
		return
	if step.t == "talk":
		if mate:
			_scene_on.rpc_id(mate, st)
		_talk()
	elif step.t == "game":
		var a: Dictionary = step.args.duplicate()
		a["title"] = step.text
		world.ui.game(step.kind, a, func(s: float) -> void:
			if on and step.t == "game":
				if s >= float(step.min):
					_after(0.4, _complete)
				else:
					Life.notify("Casi", "Probá otra vez.", "warn"))


func _got(i: int) -> void:
	found.append(i)
	var s: Dictionary = _spots[i]
	if is_instance_valid(s.node):
		StoryProps.taken(s.node, step.what)
	AudioManager.ui("checkpoint", -8.0)
	var r := String(s.line).split(": ", true, 1)
	var dura := 0.0
	if r.size() > 1 and (r[0] in ["yo", "akari"] or not Life.story.cast(r[0]).is_empty()):
		dura = _voice(r[0], r[1])
		panel.caption(speaker(r[0]), dicho(r[1]), maxf(4.8, dura + 0.5))
	else:
		dura = _voice("narra", s.line)
		panel.caption("", s.line, maxf(4.8, dura + 0.5))
	_target()
	if found.size() >= _spots.size():
		_after(maxf(3.4, dura + 0.3), _complete)


# ---------------------------------------------------------------- carreras y contrarreloj

func _race_start() -> void:
	if mate:
		_race_on.rpc_id(mate, st)
	_race_go()


func _race_go() -> void:
	_busy = "race"
	_from = world.focus()
	var l: Array = step.rivals
	world.road.mate = mate
	world.road.begin("", step.get("name", "Contra " + speaker(l[0][0])), LifeStory.place(step.to), l)


func _on_race(place: int, won: bool) -> void:
	if not on or _busy != "race":
		return
	_busy = ""
	if won or place <= int(step.need):
		if mate and not boss:
			_done.rpc_id(mate, st)
		else:
			_after(1.6, _complete)
		return
	_again("Llegaste en el puesto %d" % place)


func _again(why: String) -> void:
	world.ui.choose(why, "La historia sigue cuando lo logres.", [["Reintentar desde la largada", _warp.bind(_from)], ["Seguir recorriendo", func() -> void: goal = _from]])


## Vuelve al punto de largada, con el auto.
func _warp(p: Vector3) -> void:
	world.ui.fade(func() -> void:
		var v := world.fleet.driving
		if v == null:
			world.teleport(p, 0.0)
		else:
			world._load_around(p)
			world.fleet.place(v, Transform3D(Basis(Vector3.UP, v.global_rotation.y), p + Vector3.UP * 0.4) if ViaPlan.on_isle(p) else world.fleet.street_spot(p))
			world.car_cam.attach(v)
			world.traffic.clear_near(p, 30.0)
		if step.get("t", "") == "dash":
			_t = 0.0
			_busy = "dash", 0.6)


func _dash(dt: float, p: Vector3) -> void:
	_t += dt
	if goal.distance_to(p) < 14.0:
		_busy = "wait"
		AudioManager.ui("checkpoint", -4.0)
		_complete()
	elif _t > _limit:
		_busy = ""
		_again("Se acabó el tiempo")


# ---------------------------------------------------------------- seguir a alguien

func _tail_start() -> void:
	var w := ShibuyaPlan.of(_from)
	var g: ShibGraph = ShibGraph.of(w)
	_path = StoryProps.walk(g, _from, LifeStory.place(step.to))
	_u = 14.0      # ya va caminando, un poco adelante
	_seen = 0.0
	_lost = 0.0
	_look = 11.0
	_t = 0.0
	goal = _from


func _tail(dt: float) -> void:
	if not _cast.has(step.who):
		return
	var h: Human = _cast[step.who].node
	var l := StreetGraph.length(_path)
	var p := world.focus()
	var d := (p - h.global_position) * Vector3(1, 0, 1)
	_look -= dt
	_t += dt
	var turn := _look < 2.6      # se da vuelta a mirar
	if _look < 0.0:
		_look = 9.0 + 5.0 * absf(sin(_u))
	var sp := 0.0 if turn else 1.62
	_u += sp * dt
	var q := StoryProps.at(_path, _u)
	var f := (StoryProps.at(_path, _u + 1.0) - q) * Vector3(1, 0, 1)
	f = f.normalized() if f.length() > 0.05 else -h.global_basis.z
	if turn:
		f = -f
	q.y = ShibuyaPlan.of(q).height(q.x, q.z) + 0.02
	h.global_position = q
	h.rotation.y = lerp_angle(h.rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-dt * 6.0))
	h.locomote(sp)
	var dist := d.length()
	var facing := -h.global_basis.z.dot(d.normalized()) if dist > 0.1 else 1.0
	var bad := dist < 4.0 or facing > 0.55 and dist < 17.0 and (turn or dist < 8.0) or world.fleet.driving != null and dist < 25.0
	if bad and dist > 4.0:      # detras de una esquina, un auto o un cartel no lo ve
		bad = _ray(h.global_position + Vector3.UP * 1.6, p + Vector3.UP * 1.3).is_empty()
	bad = bad and _t > 4.0
	_seen = clampf(_seen + (dt * (0.75 if dist > 8.0 else 1.3) if bad else -dt * 0.35), 0.0, 1.0)
	_lost = clampf(_lost + (dt * 0.12 if dist > 48.0 else -dt * 0.4), 0.0, 1.0)
	if _seen >= 1.0 or _lost >= 1.0:
		var why := "Te vio" if _seen >= 1.0 else "Lo perdiste"
		if mate:
			_tail_fail.rpc_id(mate, st, why)
		_tail_again(why)
	elif _u >= l - 1.0:
		_busy = "wait"
		_complete()


## Si sale mal se vuelve a un punto del camino, no al principio.
func _tail_again(why: String) -> void:
	var u := maxf(floorf((_u - 10.0) / 60.0) * 60.0, 0.0)
	Life.notify(why, "Probá otra vez, con más distancia." if why == "Te vio" else "Probá otra vez, más cerca.", "bad")
	_busy = "wait"
	var k := _scene
	world.ui.fade(func() -> void:
		if not on or _scene != k:
			return
		_u = u + 20.0
		_seen = 0.0
		_lost = 0.0
		_look = 11.0
		_t = 0.0
		if world.fleet.driving:
			world.leave_car(true)
		var q := StoryProps.at(_path, u)
		world.walker.place(q + Vector3.UP * 0.3, atan2(-(StoryProps.at(_path, u + 3.0) - q).x, -(StoryProps.at(_path, u + 3.0) - q).z))
		_busy = "tail")


## Quien guia dice por donde va el que siguen, para que los dos lo vean en el mismo lugar.
@rpc("any_peer", "unreliable")
func _tail_at(i: int, u: float) -> void:
	if on and _peer(mate) and not boss and i == st and _busy == "tail" and is_finite(u) and absf(u - _u) > 2.0:
		_u = lerpf(_u, clampf(u, 0.0, 2000.0), 0.5)


## La persecucion arranca al acercarse al que hay que seguir.
func _physics_process(_dt: float) -> void:
	if on and step.get("t", "") == "tail" and _busy == "" and world.ready_ok:
		var p := world.focus()
		if _from.distance_to(p) < 60.0 and _loaded(_from) and world.fleet.driving == null:
			if _path.size() < 2:
				_complete()
				return
			if not _cast.has(step.who):
				_spawn(step.who, step.from)
				_cast[step.who].node.global_position = _path[0]
			_busy = "tail"
			world.clear_target()


# ---------------------------------------------------------------- la luz que escapa, el gato que guia, el viaje con charla y la foto

var _t2 := 0.0

func _clear_orbe() -> void:
	if is_instance_valid(_orbe):
		_orbe.queue_free()
	_orbe = null


func _orbe_sale() -> void:
	_path = StoryProps.walk(ShibGraph.of(ShibuyaPlan.of(_from)), _from, LifeStory.place(step.to))
	if _path.size() < 2:
		_complete()
		return
	_busy = step.t
	_orbe = StoryProps.make("luz") if step.t == "luz" else crear("yoru")
	if step.t == "luz":
		world.add_child(_orbe)
	_orbe.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_orbe.global_position = _path[0]
	_u = 0.0
	_orbe_v = 0.0
	_para = 1.0
	_charla(step.get("lines", []))


## Se deja alcanzar de a poco: huye si uno se acerca, descansa cada tanto y espera si uno se atrasa.
func _luz_va(dt: float, p: Vector3) -> void:
	var l := StreetGraph.length(_path)
	var d := _orbe.global_position.distance_to(p)
	_para -= dt
	var quiere := 0.0 if d > 26.0 or _para > 0.0 and d > 5.0 else 5.4 if d < 9.0 else 3.0
	if _u > l * 0.72:      # se cansa
		quiere *= 0.62
	var antes := int(_u / 48.0)
	_orbe_v = move_toward(_orbe_v, quiere, dt * 7.0)
	_u = minf(_u + _orbe_v * dt, l)
	if int(_u / 48.0) != antes:
		_para = 2.4
	var q := StoryProps.at(_path, _u)
	_orbe.global_position = Vector3(q.x, _piso(q), q.z) + Vector3.UP * (0.18 * sin(_t * 2.6))
	_t += dt
	if d < 1.9 and world.fleet.driving == null and _t > 1.5:
		_busy = "wait"
		AudioManager.ui("magia_luz", -6.0)
		var c := StoryProps.chispas()
		world.add_child(c)
		c.global_position = _orbe.global_position + Vector3.UP * 1.1
		c.emitting = true
		get_tree().create_timer(3.0).timeout.connect(c.queue_free)
		_clear_orbe()
		if mate:
			_done.rpc_id(mate, st)
		_after(0.9, _complete)


func _guia_va(dt: float, p: Vector3) -> void:
	var l := StreetGraph.length(_path)
	var d := _orbe.global_position.distance_to(p)
	var quiere := 0.0 if d > 14.0 else 4.2 if d < 4.0 else 2.4
	if _u >= l - 0.3:
		quiere = 0.0
	_orbe_v = move_toward(_orbe_v, quiere, dt * 6.0)
	_u = minf(_u + _orbe_v * dt, l)
	var q := StoryProps.at(_path, _u)
	var f := (StoryProps.at(_path, _u + 0.8) - q) * Vector3(1, 0, 1)
	if _orbe_v < 0.2:
		f = (p - q) * Vector3(1, 0, 1)      # se da vuelta a ver si uno viene
	_orbe.global_position = Vector3(q.x, _piso(q), q.z)
	if f.length() > 0.05:
		_orbe.rotation.y = lerp_angle(_orbe.rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-dt * 6.0))
	if _orbe is Yoru:
		(_orbe as Yoru).anda(_orbe_v)
	if _u >= l - 0.3 and d < 5.0:
		_busy = "wait"
		AudioManager.ui("cat", -8.0)
		if mate:
			_done.rpc_id(mate, st)
		_after(1.2, _complete)


func _piso(q: Vector3) -> float:
	var h := _ray(q + Vector3.UP * 1.4, q + Vector3.DOWN * 2.5)
	return h.position.y if h else q.y


## Conversacion mientras se camina o se maneja: los renglones van saliendo solos.
func _charla(l: Array) -> void:
	var k := _scene
	for e: Variant in l:
		if e is Dictionary:
			if e.has("si"):
				if Life.story.marca(e.si) == bool(e.get("no", false)):
					continue
				e = e.l
			else:
				continue
		while on and _scene == k and (world.ui.blocked() or world.focus().distance_to(goal) > 1500.0 and _busy == "" and step.t != "ve"):
			await get_tree().create_timer(0.4).timeout
		if _scene != k or not on:
			return
		var s := maxf(2.0 + String(e[1]).length() * 0.056, _voice(e[0], e[1]) + 0.2)
		panel.caption(speaker(e[0]), dicho(e[1]), s)
		await get_tree().create_timer(s + 0.7).timeout
		if _scene != k or not on:
			return


## Akari posa, quien juega saca la foto y queda en el album.
func _foto() -> void:
	if _busy != "":
		return
	step = step.duplicate()
	step["who"] = step.get("who", "akari")
	if mate and boss:
		_scene_on.rpc_id(mate, st)
	step["lines"] = step.get("lines", []) + [{"do": ["foto", step.get("pie", "")]}] + step.get("tras", [])
	_talk()


## Guarda en el telefono lo que se ve en la escena.
func album(pie: String) -> void:
	var r := Life.story.rec()
	for f: Dictionary in r.fotos:
		if f.id == ch.id:
			return
	r.fotos.append({"id": ch.id, "pie": pie if pie != "" else ch.zone, "n": int(ch.get("n", 0))})
	var im: Image = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if im:
		var h := int(im.get_width() * 0.5)
		im = im.get_region(Rect2i(0, maxi((im.get_height() - h) / 2, 0), im.get_width(), mini(h, im.get_height())))
		im.resize(640, 320, Image.INTERPOLATE_BILINEAR)
		im.save_jpg(foto_de(ch.id), 0.82)
	Life.touch()


static func foto_de(id: String) -> String: return Life.dir + "luz_%d_%s.jpg" % [Life.slot, id]


# ---------------------------------------------------------------- escenas

func titulo() -> void:
	panel.big("EPISODIO %d" % int(ch.n) if ch.has("n") else "CRÓNICA", ch.name, ch.jp, ch.zone, 4.4)

func _take_cam() -> void:
	_marker.visible = false
	world.car_cam.current = false
	shot.current = true
	world.post.camera = shot


## Desenfoca lo que queda detras de lo que se filma, a `d` metros. 0 = todo nitido.
func enfoca(d: float) -> void:
	if d <= 0.0 or d > 4.5 or not shot.current or GraphicsSettings.look < 2:
		if _dof: _dof.queue_free()
		_dof = null
		return
	if _dof == null: _dof = DepthOfField.attach(shot)
	_dof.focus(d + 0.45 + d * 0.25, 2.0 + d * 3.0, clampf(0.0075 - d * 0.0011, 0.003, 0.0065))


func _free_cam() -> void:
	enfoca(0.0)
	if world == null or not shot.current:
		return
	shot.current = false
	_key.visible = false
	var c: Camera3D = world.car_cam if world.fleet.driving else world.cam
	c.current = true
	world.post.camera = c
	world.cam.snap()


func _cine() -> void:
	_busy = "cine"
	world.ui._apply()
	var k := _scene
	panel.bars(true)
	if step.get("title", false):
		_after(0.5, titulo)
	var c := _center()
	for s: Array in step.shots:
		await _film(s, c, k)
		if _scene != k or not on:
			return
	_cine_end()


func _cine_end() -> void:
	if not on or _busy != "cine":
		return
	_busy = "ready"
	_free_cam()
	panel.bars(false)
	panel.clear()
	world.ui._apply()
	_complete()


## Cada uno puede saltar su escena; de a dos, el paso avanza cuando termina quien guia.
func skip() -> void:
	AudioManager.callar()
	if _busy == "cine":
		_scene += 1
		_cine_end()
	elif _busy == "talk":
		if mate:
			_salta.rpc_id(mate, st)
		esc.saltar()


func _center() -> Vector3:
	var p := world.focus()
	var c := p
	if ch.has("at") and LifeStory.place(ch.at).distance_to(p) < 60.0:
		c = LifeStory.place(ch.at)
	return c if c.distance_to(p) < 120.0 else p


## Una toma. rise: sube desde la calle; orbit: rodea; push: se acerca despacio.
func _film(s: Array, c: Vector3, k: int) -> void:
	enfoca(0.0)
	var secs := maxf(float(s[1]), _voice("narra", s[2]) + 0.7)
	panel.caption(speaker(s[3]) if s.size() > 3 else "", s[2], secs - 0.4, true)
	_take_cam()
	var dir := _open_dir(c, 15.0 if s[0] != "orbit" else 10.0)
	var side := Vector3(-dir.z, 0, dir.x)
	var base := c + dir * minf(_reach(c, dir, 9.0) * 0.6, 6.0)
	var top := minf(_headroom(base), 24.0)
	var away := _long_dir(base, top) if s[0] == "rise" else dir
	var t := 0.0
	shot.fov = 42.0
	while t < secs and _scene == k and on and _busy == "cine":
		var u := smoothstep(0.0, 1.0, t / secs)
		match String(s[0]):
			"rise":
				shot.global_position = base + Vector3.UP * lerpf(1.3, top, u)
				shot.look_at(base + away * 60.0 + Vector3.UP * lerpf(9.0, top * 0.82, u), Vector3.UP)
			"push":
				var far := _reach(c, dir, 15.0)
				shot.global_position = c + dir * lerpf(far, far * 0.42, u) + Vector3.UP * lerpf(2.6, 1.6, u) + side * lerpf(0.8, -0.3, u)
				_clear_shot(c)
				shot.look_at(c + Vector3.UP * 1.9, Vector3.UP)
			_:
				var a := lerpf(-0.42, 0.42, u)
				var d := dir.rotated(Vector3.UP, a)
				shot.global_position = c + d * _reach(c, d, 9.5) + Vector3.UP * lerpf(2.2, 4.2, u)
				_clear_shot(c)
				shot.look_at(c + Vector3.UP * 2.6, Vector3.UP)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()


## Si entre lo que se mira y la camara hay algo (el techo de un porton, un toldo), la acerca hasta quedar de este lado.
func _clear_shot(c: Vector3) -> void:
	var a := c + Vector3.UP * 1.9
	var to := shot.global_position - a
	var h := _ray(a, shot.global_position + to.normalized() * 0.6)
	if h:
		shot.global_position = a + to.normalized() * maxf(a.distance_to(h.position) - 0.6, 1.2)


func _ray(a: Vector3, b: Vector3) -> Dictionary: return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


## Direccion con mas lugar para poner la camara.
func _open_dir(c: Vector3, r: float) -> Vector3:
	var best := Vector3.BACK
	var bs := -1.0
	for i in 16:
		var d := Vector3.BACK.rotated(Vector3.UP, i * TAU / 16.0)
		var s := minf(_reach(c, d, r), r) + 0.5 * minf(_reach(c, d.rotated(Vector3.UP, 0.4), r), r) + 0.5 * minf(_reach(c, d.rotated(Vector3.UP, -0.4), r), r)
		s += 2.0 * _reach(c, -d, 40.0) / 40.0 * 4.0      # que del otro lado se vea lejos
		for m: float in [1.0, 2.2]:      # nunca del lado del agua o de un barranco
			if _ray(c + d * m + Vector3.UP * 1.2, c + d * m + Vector3.DOWN * 1.2).is_empty():
				s -= 20.0
		if s > bs:
			bs = s
			best = d
	return best


## Hacia donde se ve mas lejos desde el suelo y desde lo alto de la toma: la que sube mira a lo largo de la calle, no a una pared,
## y si puede, hacia el centro de la zona, que es donde estan las luces.
func _long_dir(p: Vector3, top: float) -> Vector3:
	var best := Vector3.BACK
	var bs := -1.0
	if ShibuyaPlan.zone(p) == "fuji":      # ahi lo que se viene a ver es la montaña
		var f := (Vector3(Pais.datos.fuji[0], 0, Pais.datos.fuji[1]) - p * Vector3(1, 0, 1)).normalized()
		for q: float in [0.0, 0.12, -0.12, 0.24, -0.24]:
			var r := _reach(p + Vector3.UP * maxf(top * 0.6, 1.6), f.rotated(Vector3.UP, q), 160.0) * (1.0 - absf(q))
			if r > bs:
				bs = r
				best = f.rotated(Vector3.UP, q)
		return best
	var mid := ((p if ShibuyaPlan.zone(p) == "pais" else ShibuyaPlan.of(p).origin if ShibuyaPlan.here(p) else Vector3.ZERO) - p) * Vector3(1, 0, 1)
	var pull := 0.5 * smoothstep(40.0, 200.0, mid.length())
	for i in 24:
		var d := Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.0)
		var s := 0.0
		for a: float in [-0.35, 0.0, 0.35]:
			for y: float in [0.2, maxf(top * 0.6, 2.0) - 1.9]:
				s += _reach(p + Vector3.UP * y, d.rotated(Vector3.UP, a), 160.0) * (1.0 if a == 0.0 else 0.4)
		s *= 1.0 + pull * d.dot(mid.normalized())
		if s > bs:
			bs = s
			best = d
	return best


func _reach(c: Vector3, d: Vector3, r: float) -> float:
	var a := c + Vector3.UP * 1.9
	var h := _ray(a, a + d * r)
	return maxf(a.distance_to(h.position) - 0.5, 1.4) if h else r


func _headroom(p: Vector3) -> float:
	var h := _ray(p + Vector3.UP * 1.5, p + Vector3.UP * 40.0)
	return maxf(h.position.y - p.y - 1.0, 2.0) if h else 40.0


# ---------------------------------------------------------------- dialogos

func _pick_lines(l: Array) -> Array:
	var o := []
	for e: Variant in l:
		if e is Array:
			o.append(e)
		elif e.has("duo") and mate:
			o.append(e.duo)
		elif e.has("solo") and not mate:
			o.append(e.solo)
	return o


func _phone() -> void:
	_busy = "phone"
	var k := _scene
	for e: Array in _pick_lines(step.lines):
		if not (e[0] in ["yo", "yo2"]):
			AudioManager.ui("phone", -14.0)
		var s := maxf(1.7 + String(e[1]).length() * 0.052, _voice(e[0], e[1]) + 0.35)
		panel.caption(speaker(e[0]), dicho(e[1]), s)
		await get_tree().create_timer(s).timeout
		if _scene != k or not on:
			return
	_busy = "ready"
	_complete()


func _talk() -> void:
	_busy = "talk"
	_marker.visible = false
	esc.empezar(step)


## Avanza el dialogo. De a dos, cualquiera de los dos lo hace pasar.
func tap() -> void:
	if _busy != "talk" or panel.choosing():
		return
	if mate and not boss and not panel.typing():      # de a dos, los renglones los pasa quien guia y el otro lo sigue
		_say.rpc_id(mate, st, esc.i + 1)
		return
	esc.tap()


func pick(i: int) -> void:
	if _busy != "talk":
		return
	if mate:
		_choice.rpc_id(mate, st, i)
		if not boss:
			return
	esc.elegir(i)


func _talk_end() -> void:
	AudioManager.callar()
	_busy = "ready"
	esc.terminar()
	_free_cam()
	panel.bars(false)
	panel.clear()
	world.ui._apply()
	_complete()


## Clave de la voz grabada: personaje + texto tal como esta en el guion (tools/voces/lineas.py hace la misma cuenta).
static func clave_voz(who: String, t: String, sex := "m") -> String:
	return ("%s|%s" % [who, t.strip_edges()]).md5_text().left(10) + ("f" if who == "yo" and sex == "f" else "")


func _sexo(who: String) -> String:
	if who == "yo" or who == "yo2":
		if (who == "yo") == boss or mate == 0:
			return Life.s.look.get("sex", "m")
		return world.net.friends[mate].node.look.get("sex", "f") if world.net.friends.has(mate) and is_instance_valid(world.net.friends[mate].node) else "f"
	return Life.story.cast(who).get("sex", "f")


## Dice el renglon con su voz en japones y devuelve cuanto dura. Sin grabacion queda el sonido corto de siempre.
func _voice(who: String, t := "") -> float:
	var sex := _sexo(who)
	var dura := AudioManager.voz(clave_voz(who, t, sex)) if t != "" else 0.0
	if dura > 0.0 or who in ["narra", "voz"]:
		return dura
	var c := Life.story.cast(who)
	var at: Vector3 = _cast[who].node.global_position if _cast.has(who) and is_instance_valid(_cast[who].node) else world.focus()
	AudioManager.at(world, "voice_" + sex, at, -6.0, float(c.get("pitch", 1.0)), 60.0)
	return 0.0


# ---------------------------------------------------------------- de a dos

func invite(c: Dictionary, f: int) -> void:
	_ask.rpc_id(f, c.id)
	Life.notify("Invitación enviada", "Empieza cuando %s acepte." % world.net.friends[f].name)


func _peer(ok_id := 0) -> int:
	var f := multiplayer.get_remote_sender_id()
	return f if world.net.friends.has(f) and (ok_id == 0 or f == ok_id) else 0


@rpc("any_peer", "reliable")
func _ask(id: String) -> void:
	var f := _peer()
	var c := Life.story.find(id)
	if f == 0 or c.is_empty():
		return
	_asked = {"id": id, "f": f}
	world.ui.choose("%s te invita a la historia" % world.net.friends[f].name, "%s. %s Se juega de a dos y les cuenta a los dos." % [c.name, c.text], [["Acepto", func() -> void:
		if _asked.get("f", 0) == f and world.net.friends.has(f):
			_yes.rpc_id(f, id)]])


@rpc("any_peer", "reliable")
func _yes(id: String) -> void:
	var f := _peer()
	var c := Life.story.find(id)
	if f and not c.is_empty():
		start(c, f)


## Quien guia dice en que paso estan.
@rpc("any_peer", "reliable")
func _sync(id: String, i: int) -> void:
	var f := _peer()
	var c := Life.story.find(id)
	if f == 0 or c.is_empty() or i < 0 or i >= c.steps.size():
		return
	if on and mate == f and not boss and ch.id == id:
		esc.terminar()      # quien guia puede terminar la escena un instante antes
		_free_cam()
		panel.bars(false)
		panel.clear()
		_busy = ""
		_enter(i)
		world.ui._apply()
		return
	if _asked.get("f", 0) != f or _asked.id != id:      # solo si acepte
		return
	if on:
		quit(false)
	mate = f
	boss = false
	_begin(c, i)


@rpc("any_peer", "reliable")
func _done(i: int) -> void:
	if on and boss and _peer(mate) and i == st and step.t not in ["cine", "phone", "talk"]:
		if step.t == "race" and world.road.on:
			world.road._clear()
			Life.notify("¡Ganó " + mate_name() + "!", "Con uno alcanza.", "good")
		_busy = "wait"
		_after(0.6, _complete)


@rpc("any_peer", "reliable")
func _found(i: int, k: int) -> void:
	if on and _peer(mate) and i == st and step.t == "find" and k >= 0 and k < _spots.size() and not k in found:
		_got(k)


@rpc("any_peer", "reliable")
func _deed(i: int) -> void:
	if on and _peer(mate) and i == st and step.t == "deed":
		_count(1)


@rpc("any_peer", "reliable")
func _scene_on(i: int) -> void:
	if on and _peer(mate) and i == st and step.t == "foto" and _busy == "":
		_foto()
	if on and _peer(mate) and i == st and step.t == "talk" and _busy == "":
		_talk()


@rpc("any_peer", "reliable")
func _say(i: int, n: int) -> void:
	if not on or not _peer(mate) or i != st or _busy != "talk":
		return
	if not boss:
		esc.hasta = maxi(esc.hasta, n)
	elif n > esc.i and not esc._ocupada and esc.ops.is_empty():
		esc.seguir()


@rpc("any_peer", "reliable")
func _salta(i: int) -> void:
	if on and _peer(mate) and i == st and _busy == "talk":
		esc.saltar()


@rpc("any_peer", "reliable")
func _choice(i: int, k: int) -> void:
	if not on or not _peer(mate) or i != st or _busy != "talk":
		return
	if not boss:
		esc.elegidas.append(k)
	elif k >= 0 and k < esc.ops.size():
		pick(k)


@rpc("any_peer", "reliable")
func _race_on(i: int) -> void:
	if on and _peer(mate) and i == st and step.t == "race" and not world.road.on:
		if world.fleet.driving or world.net.duo.riding or world.ride.on:
			_race_go()


@rpc("any_peer", "reliable")
func _tail_fail(i: int, why: String) -> void:
	if on and _peer(mate) and i == st and step.t == "tail":
		_tail_again(why.left(24))


@rpc("any_peer", "reliable")
func _finish_mate(id: String) -> void:
	if on and _peer(mate) and not boss and ch.id == id:
		panel.bars(false)
		_free_cam()
		_finish()
		world.ui._apply()


@rpc("any_peer", "reliable")
func _bye() -> void:
	if on and _peer(mate):
		Life.notify(mate_name() + " dejó la historia", "Podés seguir por tu cuenta.", "info")
		mate = 0
		boss = true
