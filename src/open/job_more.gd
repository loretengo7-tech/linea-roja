class_name JobMore
extends RefCounted
## Recorridos de los empleos agregados: bomberos, ambulancia, fotografia, perros, mudanzas, sereno, musica callejera y pesca.
## Usa los objetivos, la marca y el cierre de JobRunner.

const KINDS := ["fire", "ambulance", "photo", "dogs", "move", "patrol", "spots"]
const DOGS := ["Milo", "Nube", "Toto", "Kira", "Simba", "Luna", "Bruno"]
const VIEWS := [["cityhall_0", "la Municipalidad"], ["hospital_0", "el Hospital General"], ["restaurant_0", "el restaurante Fuego Lento"], ["club_0", "la entrada del Club Prisma"], ["dealer_lux_0", "la vidriera de Akai Motors"], ["school_0", "el Instituto Neón"], ["marina_0", "la Marina Coral"], ["arcade_0", "el Arcade Píxel"], ["cafe_0", "el Café Órbita"], ["hotel_1", "el Gran Hotel Núcleo"]]

var r: JobRunner
var _nodes: Array = []            ## lo que hay que sacar al terminar
var _fires: Array = []            ## [{pos, heat, node}]
var _dogs: Array = []             ## [{m, pos, yaw, off}]
var _load := 0
var _look := Vector3.ZERO
var _torch: SpotLight3D
var _thief: Human
var _thief_go := Vector3.ZERO
var _door := Vector3.ZERO


func _init(runner: JobRunner) -> void: r = runner


func start() -> void:
	_load = 0
	match r.kind:
		"fire":
			r._van("pampa_pickup", "b81410")
			_fire_next()
		"ambulance":
			r._van("nido_van", "f0f0ee")
			_patient()
		"photo":
			r._points = VIEWS.filter(func(e: Array) -> bool: return CityPlan.venues.has(e[0]))
			r._points.shuffle()
			_photo_next()
		"dogs": _dogs_start()
		"move":
			r._van("cargo_van", "2f6f9e")
			_move_next()
		"patrol": _patrol_start()
		"spots":
			_spots_start()


func clean() -> void:
	for n: Variant in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes = []
	_fires = []
	_dogs = []
	for n: Variant in [_torch, _thief]:
		if is_instance_valid(n):
			n.queue_free()
	_torch = null
	_thief = null


func use(d: Dictionary) -> void:
	match r.kind:
		"fire": _fire_use()
		"ambulance": _patient_use()
		"photo": _photo_use()
		"dogs": _dogs_use()
		"move": _move_use()
		"patrol": _patrol_use(d)
		"spots": _spots_use()


func arrived() -> void:
	match r.kind:
		"ambulance": _hospital()
		"move": _move_arrived()


func _ok() -> bool: return r.limit <= 0.0 or r.clock <= r.limit


func _step(k: float, tip := 0.0) -> bool:
	r.score += clampf(k, 0.0, 1.0) / r.total
	r.tips += tip
	r.step += 1
	if r.step >= r.total:
		r._finish(r.score)
		return true
	return false


func tick(dt: float) -> void:
	for f: Dictionary in _fires:
		var l: OmniLight3D = f.light
		l.light_energy = f.heat * (0.55 + sin(r.clock * 17.0) * 0.10 + sin(r.clock * 7.3) * 0.08)
	_dogs_tick(dt)
	if is_instance_valid(_torch):
		var w := r.world.walker
		_torch.visible = w.visible and r.world.fleet.driving == null
		_torch.global_transform = Transform3D(Basis(Vector3.UP, w.facing) * Basis(Vector3.RIGHT, -0.16), w.global_position + Vector3(0, 1.25, 0) + Basis(Vector3.UP, w.facing) * Vector3(0.2, 0, -0.3))
	if is_instance_valid(_thief) and _thief_go != Vector3.ZERO:
		var to := _thief_go - _thief.global_position
		to.y = 0.0
		if to.length() < 1.0:
			_thief.queue_free()
			_thief = null
		else:
			_thief.global_position += to.normalized() * 4.6 * dt
			_thief.rotation.y = atan2(-to.x, -to.z)
			_thief.locomote(4.6)


# ------------------------------------------------------------- bomberos

func _fire_next() -> void:
	var d: Vector3 = r._doors(1, 130, 330, r.world.focus())[0]
	var at := r._curb(d)
	at = at.lerp(Vector3(d.x, at.y, d.z), 0.45)
	at.y = 0.15
	var n := Node3D.new()
	r.world.add_child(n)
	n.global_position = at
	_nodes.append(n)
	var bin := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(1.5, 1.05, 0.95)
	bin.mesh = bx
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.10, 0.07)
	m.roughness = 0.85
	bin.material_override = m
	bin.position.y = 0.53
	n.add_child(bin)
	var fl := flames()
	fl.position.y = 1.05
	n.add_child(fl)
	var sm := flames(true)
	sm.position.y = 1.9
	n.add_child(sm)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.14)
	l.omni_range = 9.0
	l.position.y = 1.8
	n.add_child(l)
	_fires = [{"pos": at, "heat": 1.0, "node": n, "fire": fl, "smoke": sm, "light": l}]
	r.set_goal(at, "¡Incendio! Llegá y apagalo", false, 4.2, "Incendio")
	r.goal["do"] = "Usar el matafuego"
	r._time(at, 0.12)
	r.limit += 14.0


static func flames(smoke := false) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0) if smoke else Vector2(0.62, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Doing._soft()
	if not smoke:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	c.mesh = q
	c.layers = 2
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.amount = 10 if smoke else 22
	c.lifetime = 2.4 if smoke else 0.8
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.6, 0.05, 0.35)
	c.direction = Vector3.UP
	c.spread = 12.0
	c.gravity = Vector3(0, 0.8, 0)
	c.initial_velocity_min = 0.9
	c.initial_velocity_max = 1.8
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.1, 0.1, 0.1, 0.0), Color(0.09, 0.09, 0.09, 0.45), Color(0.15, 0.15, 0.16, 0.0)]) if smoke else PackedColorArray([Color(0.95, 0.62, 0.22, 0.75), Color(0.85, 0.22, 0.03, 0.6), Color(0.35, 0.03, 0.0, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	c.color_ramp = g
	var s := Curve.new()
	s.add_point(Vector2(0, 0.6))
	s.add_point(Vector2(1, 1.6 if smoke else 0.25))
	c.scale_amount_curve = s
	return c


func _fire_use() -> void:
	var f: Dictionary = _fires[0]
	var w := r.world.walker
	var d: Vector3 = f.pos - w.global_position
	w.facing = atan2(-d.x, -d.z)
	w.human.rotation.y = w.facing
	var s := Doing._spray("steam")
	s.color = Color(1, 1, 1, 0.45)
	s.amount = 26
	s.lifetime = 0.9
	s.direction = Vector3(0, 0.05, -1)
	s.spread = 12.0
	s.initial_velocity_min = 3.0
	s.initial_velocity_max = 4.5
	s.emission_box_extents = Vector3.ONE * 0.05
	r.world.add_child(s)
	s.global_transform = Transform3D(Basis(Vector3.UP, w.facing), w.global_position + Vector3(0, 1.05, 0) + Basis(Vector3.UP, w.facing) * Vector3(0, 0, -0.5))
	_nodes.append(s)
	AudioManager.at(r.world, "shower", w.global_position, 2.0)
	r.world.actions.perform("water", 1.8, 0.0, func() -> void:
		s.queue_free()
		if not r.active() or _fires.is_empty():
			return
		f.heat = maxf(0.0, f.heat - 0.34)
		f.fire.amount = maxi(4, int(22.0 * f.heat))
		f.fire.scale = Vector3.ONE * maxf(0.3, f.heat)
		if f.heat > 0.05:
			Life.notify("Seguí, todavía arde", "%d %%" % int(f.heat * 100.0), "warn")
			return
		f.fire.emitting = false
		f.light.visible = false
		var ok := _ok()
		_fires = []
		Life.notify("¡Fuego apagado!", "" if ok else "Tardaste: se quemó bastante.", "good" if ok else "warn")
		Life.add_rep(1.0)
		if not _step(1.0 if ok else 0.55, 15.0 if ok else 0.0):
			_fire_next(), "extinguisher")


# ------------------------------------------------------------- ambulancia

func _patient() -> void:
	r._state = "find"
	var d: Vector3 = r._doors(1, 110, 300, r.world.focus())[0]
	r._make_passenger(r._curb(d))
	r.passenger.play("floor")
	r.set_goal(r.passenger.global_position, "Llegá a la emergencia", false, 3.0, "Emergencia")
	r.goal["do"] = "Dar primeros auxilios"
	r._time(d, 0.12)


func _patient_use() -> void:
	if r._state != "find":
		return
	r._state = "aid"
	var late := not _ok()
	var w := r.world.walker
	var d: Vector3 = r.passenger.global_position - w.global_position
	w.facing = atan2(-d.x, -d.z)
	r.world.doing.begin({"a": "kneel", "at": "here", "s": 0.0}, "aid")
	r.world.ui.game("wrench", {"title": "Primeros auxilios", "rounds": 3, "do": "¡Presionar!"}, func(s: float) -> void:
		r.world.doing.stop()
		if s < 0.0:
			r.abort("Dejaste al paciente.")
			return
		r.goal["aid"] = s
		if is_instance_valid(r.passenger):
			r.passenger.queue_free()
		AudioManager.at(r.world, "car_door", r.world.focus(), 0.0)
		r._state = "ride"
		r.world.fleet.smooth = 1.0
		var h: Dictionary = CityPlan.nearest_venue(r.world.focus(), "hospital")
		var at := r._curb(h.out)
		r.set_goal(at, "Llevalo al hospital, rápido y sin golpes", true, 9.0, h.name)
		r.goal["aid"] = s * (0.7 if late else 1.0)
		r._time(at, 0.095)
		Life.notify("Paciente a bordo", "Manejá suave: cada golpe cuenta."))


func _hospital() -> void:
	if r._state != "ride" or r.world.fleet.uid != "job":
		return
	var k: float = (float(r.goal.get("aid", 1.0)) * 0.4 + clampf(r.world.fleet.smooth, 0.0, 1.0) * 0.6) * (1.0 if _ok() else 0.6)
	AudioManager.at(r.world, "car_door", r.world.focus(), 0.0)
	Life.notify("Paciente en buenas manos" if k > 0.5 else "Llegó, pero complicado", "Atención %d %%" % int(k * 100.0), "good" if k > 0.5 else "warn")
	Life.add_rep(1.0)
	if not _step(k, 10.0 * k):
		_patient()


# ------------------------------------------------------------- fotografo

func _photo_next() -> void:
	var e: Array = r._points[r.step % r._points.size()]
	var v: Dictionary = CityPlan.venues[e[0]]
	var n: Vector3 = (v.out - v.front)
	n.y = 0.0
	n = n.normalized()
	_look = v.front + Vector3(0, 3.2, 0)
	var at: Vector3 = v.front + n * 13.0
	at.y = 0.15
	r.set_goal(at, "Fotografiá " + e[1], false, 7.0, "Foto: " + v.name)
	r.goal["do"] = "Sacar la foto"


func _photo_use() -> void:
	var c := r.world.get_viewport().get_camera_3d()
	var a := rad_to_deg((-c.global_basis.z).angle_to(_look - c.global_position))
	if a > 24.0:
		Life.notify("No sale en el cuadro", "Girá la cámara hasta tener el frente en el centro de la pantalla.", "warn")
		return
	var w := r.world.walker
	var d := _look - w.global_position
	w.facing = atan2(-d.x, -d.z)
	w.human.rotation.y = w.facing
	AudioManager.ui("shutter", -2.0)
	r.world.ui.flash() if r.world.ui.has_method("flash") else null
	r.world.actions.perform("camera", 1.4, 6.0, func() -> void:
		var k := clampf(1.15 - a / 24.0, 0.35, 1.0)
		var q := "¡Tapa de revista!" if k > 0.9 else "Buena toma" if k > 0.65 else "Un poco torcida"
		Life.notify(q, "Encuadre %d %%" % int(k * 100.0), "good" if k > 0.6 else "warn")
		Life.gain("style", 2.0 * k)
		if not _step(k, 8.0 if k > 0.9 else 0.0):
			_photo_next(), "camera")


# ------------------------------------------------------------- paseador de perros

func _dogs_start() -> void:
	var kinds: Array = Life.data.pets.keys().filter(func(k: String) -> bool: return Life.data.pets[k].species == "dog")
	kinds.shuffle()
	var names := DOGS.duplicate()
	names.shuffle()
	var p := r.world.walker.global_position
	for i in 3:
		var m := PetModel.create("dog", PetWorld.breed_of(kinds[i % kinds.size()]))
		r.world.add_child(m)
		_nodes.append(m)
		var a := {"m": m, "pos": p + Vector3(0.7 * (i - 1), 0, 1.0), "yaw": 0.0, "off": 0.8 + i * 0.55, "side": [0.0, -0.45, 0.45][i], "name": names[i]}
		m.global_position = a.pos
		_dogs.append(a)
	var v: Dictionary = CityPlan.nearest_venue(p, "petshop")
	var b: Vector2i = v.block
	var c := CityPlan.center(b)
	r._points = []
	if ShibuyaPlan.here(p):
		r._points = r._doors(r.total - 1, 35.0, 90.0, p)
	for i in (r.total - 1 if not ShibuyaPlan.here(p) else 0):                       # vuelta a la manzana, por la vereda
		var o := CityPlan.side_dir((int(v.side) + i + 1) % 4) * 37.7
		r._points.append(c + o + Vector3(0, 0.15, 0))
	r._points.append(v.out)
	Life.notify("Tres amigos para pasear", "%s, %s y %s te siguen. Andá a paso tranquilo." % [_dogs[0].name, _dogs[1].name, _dogs[2].name])
	_dogs_next()


func _dogs_next() -> void:
	var last := r.step == r.total - 1
	var a: Dictionary = _dogs[r.step % 3]
	r.set_goal(r._points[r.step], "Devolvé a los perros a la tienda" if last else "Seguí el paseo", false, 3.4, "Paseo")
	r.goal["do"] = "Entregar a los perros" if last else ["Juntar lo de " + a.name, "Darle agua a " + a.name, "Jugar con " + a.name][r.step % 3]
	r._time(r._points[r.step], 0.62)


func _dogs_use() -> void:
	var far := 0.0
	for a: Dictionary in _dogs:
		far = maxf(far, a.pos.distance_to(r.world.walker.global_position))
	if far > 9.0:
		Life.notify("Esperá a los perros", "Vienen atrás tuyo.", "warn")
		return
	var ok := _ok()
	var a: Dictionary = _dogs[r.step % 3]
	a["hold"] = 2.4
	(a.m as PetModel).state = ["sit", "eat", "play"][r.step % 3]
	r.world.actions.perform(["plant", "kneel", "kneel"][r.step % 3], 2.2, 3.0, func() -> void:
		AudioManager.at(r.world, "dog", a.pos, -4.0)
		Doing.puff(a.m, "heart")
		if not _step(1.0 if ok else 0.65, 3.0 if ok else 0.0):
			_dogs_next(), ["bag", "bowl", "toy"][r.step % 3])


func _dogs_tick(dt: float) -> void:
	var w := r.world.walker
	for a: Dictionary in _dogs:
		var m: PetModel = a.m
		a["hold"] = float(a.get("hold", 0.0)) - dt
		if a.hold > 0.0:
			continue
		var pl := w.global_position
		var d: float = a.pos.distance_to(pl)
		var goal: Vector3 = r.world.trail_next(a.pos, a.off)
		if d > 26.0:
			a.pos = r.world.trail_near(pl, a.off)
		var to := goal - (a.pos as Vector3)
		to.y = 0.0
		var sp := 0.0
		if d > float(a.off) + 0.5 and to.length() > 0.15:
			var side := Vector3(-to.normalized().z, 0, to.normalized().x) * float(a.side)
			to = to + side
			sp = minf(maxf(to.length() * 1.8, (d - float(a.off)) * 2.0), maxf(w.speed * 1.35, 1.6))
			a.pos += to.normalized() * sp * dt
			a.yaw = lerp_angle(a.yaw, atan2(-to.x, -to.z), 1.0 - exp(-dt * 8.0))
		a.pos.y = lerpf(a.pos.y, pl.y, 1.0 - exp(-dt * 6.0))
		m.global_position = a.pos
		m.rotation.y = a.yaw
		m.speed = sp
		m.state = "walk" if sp > 0.15 else "idle"


# ------------------------------------------------------------- mudanzas

func _move_next() -> void:
	r._state = "drive"
	_door = r._doors(1, 120, 320, r.world.focus())[0]
	var at := r._curb(_door)
	r.set_goal(at, "Llevá el camión a la mudanza", true, 7.0, "Mudanza")
	r._time(at, 0.14)
	_load = 0


func _back_of_van() -> Vector3:
	var c: Vehicle = r.world.fleet.cars.get("job")
	if c == null:
		return r.world.focus()
	var p := c.global_position + c.global_basis.z * (c.config.size.z * 0.5 + 0.8)
	p.y = 0.12
	return p


func _move_arrived() -> void:
	if r._state != "drive" or r.world.fleet.uid != "job":
		return
	r._state = "pick"
	r.goal["late"] = not _ok()
	_move_goal()
	Life.notify("Llegaste", "Bajate y descargá las cajas de atrás.")


func _move_goal() -> void:
	var late: bool = r.goal.get("late", false)
	if r._state == "pick":
		r.set_goal(_back_of_van(), "Agarrá una caja del camión (%d/%d)" % [_load + 1, 4], false, 1.9, "Camión")
		r.goal["do"] = "Agarrar la caja"
	else:
		r.set_goal(_door, "Dejá la caja en la puerta (%d/%d)" % [_load + 1, 4], false, 2.2, "Casa")
		r.goal["do"] = "Dejar la caja"
	r.goal["late"] = late


func _move_use() -> void:
	var w := r.world.walker
	if r._state == "pick":
		r.world.actions.perform("plant", 0.9, 0.5, func() -> void:
			r._state = "carry"
			w.loaded = true
			w.human.prop("box")
			_move_goal())
	elif r._state == "carry":
		w.loaded = false
		r.world.actions.perform("plant", 0.9, 1.5, func() -> void:
			_load += 1
			var b := MeshInstance3D.new()
			b.mesh = HandProp.mesh_of("box")
			b.layers = 2
			r.world.add_child(b)
			b.global_position = _door + Vector3(0.5 * ((_load - 1) % 2) - 0.25, 0.03 + 0.27 * int((_load - 1) / 2), 0)
			_nodes.append(b)
			Life.gain("fitness", 1.0)
			if _load < 4:
				r._state = "pick"
				_move_goal()
			elif not _step(clampf(r.world.fleet.smooth, 0.4, 1.0) * (0.75 if r.goal.get("late", false) else 1.0), 12.0):
				Life.notify("Mudanza lista", "Queda otra casa.", "good")
				r.world.fleet.smooth = 1.0
				_move_next(), "box")


# ------------------------------------------------------------- sereno

func _patrol_start() -> void:
	var v: Dictionary = CityPlan.nearest_venue(r.world.focus(), "office")
	var c := CityPlan.center(v.block)
	r._points = []
	var n := r.total
	for i in n:
		var side := (int(v.side) + int(float(i) * 4.0 / n)) % 4
		var o := CityPlan.side_dir(side)
		var along := Vector3(-o.z, 0, o.x)
		r._points.append(c + o * 37.7 + along * (-16.0 if i % 2 == 0 else 16.0) + Vector3(0, 0.15, 0))
	_load = r._seed.randi_range(1, n - 1)          # en cual aparece alguien
	_torch = SpotLight3D.new()
	_torch.spot_range = 17.0
	_torch.spot_angle = 27.0
	_torch.light_energy = 5.0
	_torch.light_color = Color(1.0, 0.95, 0.84)
	r.world.add_child(_torch)
	_patrol_next()


func _patrol_next() -> void:
	var p: Vector3 = r._points[r.step]
	if r.step == _load:
		_thief_go = Vector3.ZERO
		_thief = Human.create(Look.random_look(r._seed), true)
		r.world.add_child(_thief)
		_thief.global_position = p + Vector3(0, 0, 0)
		_thief.play("plant")
		r.set_goal(p, "Algo se mueve en la entrada: acercate", false, 5.0, "Ronda")
		r.goal["do"] = "¡Alto! ¿Quién anda ahí?"
	else:
		r.set_goal(p, "Hacé la ronda", false, 2.6, "Ronda")
		r.goal["do"] = "Revisar la puerta"
	r._time(p, 0.7)


func _patrol_use(_d: Dictionary) -> void:
	var ok := _ok()
	if is_instance_valid(_thief) and _thief_go == Vector3.ZERO:
		var opts := [["Dar la voz de alto y avisar por radio", 1.0], ["Preguntarle si se perdió", 0.75], ["Correr atrás sin avisar", 0.35]]
		opts.shuffle()
		r.world.ui.choose("Hay alguien forzando la puerta", "¿Qué hacés?", opts.map(func(o: Array) -> Array: return [o[0], func() -> void:
			AudioManager.at(r.world, "gasp", _thief.global_position, 0.0)
			var away := _thief.global_position - r.world.walker.global_position
			away.y = 0.0
			var side := CityPlan.side_dir((int(r.step) + 1) % 4)
			_thief_go = _thief.global_position + (side if side.dot(away) > 0.0 else -side) * 32.0
			Life.notify("Salió corriendo" if o[1] < 1.0 else "La patrulla ya viene", "", "good" if o[1] > 0.6 else "warn")
			r.world.actions.perform("point", 1.4, 4.0, func() -> void:
				if not _step(o[1], 18.0 if o[1] >= 1.0 else 0.0):
					_patrol_next())]))
		return
	r.world.actions.perform("door", 1.0, 5.0, func() -> void:
		if not _step(1.0 if ok else 0.7):
			_patrol_next())


# ------------------------------------------------------------- lugares fijos: musica y pesca

func _spots_start() -> void:
	r._points = []
	if r.info().spot == "pier":
		var v: Dictionary = CityPlan.nearest_venue(r.world.focus(), "marina")
		for i in r.total:
			r._points.append(v.out + Vector3(-9.0 + i * 6.0, 0, 1.5))
	else:
		for k: String in ["parks", "cityhall_0", "club_0", "restaurant_0", "cafe_0", "arcade_0"]:
			r._points.append(CityPlan.center(Vector2i(3, 4)) + Vector3(38, 0.15, 6) if k == "parks" else CityPlan.venues[k].out + (CityPlan.venues[k].out - CityPlan.venues[k].front).normalized() * 1.5 if CityPlan.venues.has(k) else CityPlan.venues["cafe_0"].out)
	_spots_next()


func _spots_next() -> void:
	var i := r.info()
	r.set_goal(r._points[r.step % r._points.size()], i.goal, false, 2.6, i.goal)
	r.goal["do"] = i.do


func _spots_use() -> void:
	var i := r.info()
	r.world.doing.begin({"a": i.anim, "p": i.prop, "at": "here", "s": 0.0}, "job")
	r.world.ui.game(i.game, {"title": i.name, "rounds": int(i.get("hits", 4)), "do": i.get("tap", "¡Ahora!")}, func(s: float) -> void:
		r.world.doing.stop()
		if s < 0.0:
			r.abort("Dejaste el puesto.")
			return
		var tip := snappedf(r._seed.randf_range(4.0, 16.0) * s, 0.5)
		if i.spot == "pier":
			var kg := lerpf(0.4, 7.5, s) * r._seed.randf_range(0.8, 1.2)
			Life.notify("¡Picó! Un pescado de %.1f kg" % kg if s > 0.35 else "Se escapó", "", "good" if s > 0.35 else "warn")
			if s > 0.7 and Life.bag.fits("player", "fish"):
				Life.bag.add("player", "fish")
		else:
			Life.notify("La gente aplaude" if s > 0.6 else "Algunos siguieron de largo", "Te dejaron %s." % Life.money(tip), "good" if s > 0.6 else "warn")
			AudioManager.at(r.world, "cash", r.world.focus(), -6.0)
		if not _step(s, tip):
			_spots_next())
