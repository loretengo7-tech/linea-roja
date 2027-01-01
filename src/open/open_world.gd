class_name OpenWorld
extends Node3D
## Mundo abierto: arma la ciudad, conecta los modulos y reparte lo que ve y hace el jugador.
## La logica de cada tema vive en su modulo (Fleet, Insides, Traffic, Crowd, Jobs, Pets, Craft, Actions, LifeUI).

signal ready_to_show

var is_ready_to_show := false
var ready_ok := false
var ready_t := 0.0
var safe_t := 3.0                 ## al aparecer no se cuentan golpes
var city: CityBuilder
var sectors: CitySectors
var outskirts: Outskirts
var sky: WorldSky
var show: NightShow
var streets: StreetGraph
var insides: Insides
var fleet: Fleet
var traffic: Traffic
var crowd: Crowd
var skyway: Skyway
var shib: ShibZone                ## el barrio de Tokio que esta en memoria: se arma al viajar
var pais: PaisZona                 ## el campo entre las ciudades: siempre armado
var tierra: PaisMundo              ## su terreno, sus rutas y su costa, alrededor de la camara
var via: Expressway
var walker: Walker
var cam: WorldCamera
var car_cam: RaceCamera
var huellas: Huellas
var campo_sonoro: CampoSonoro
var eco := Eco.new()
var ocio := Ocio.new()
var post: PostFX
var aire: Ambiente
var cables: Cables
var bichos: Bichos
var fauna: Fauna
var vaho: Vaho
var haces: Haces
var volcables: Volcables
var aleros: Aleros
var playa_hora: PlayaHora
var hojarasca: Hojarasca
var posado: Posado
var hundido := Hundido.new()
var chapuzon: Chapuzon
var reflejo: ReflejoAgua
var actions: WorldActions
var doing: Doing
var tele: Tele
var jobs: JobRunner
var pets: PetWorld
var kids: KidWorld
var courier: Courier
var craft: CraftWorld
var ride: Ride                     ## taxi y tren, como pasajero
var metro: RailLine                ## via elevada de la ciudad
var net: NetPlay
var ui: LifeUI
var extras: Extras                 ## conductores que se bajan y policias
var fx: ActionFx
var mirrors: Mirrors
var campus: CampusWorld
var combat: Combat
var echoes: Echoes
var arsenal: Arsenal
var powers: Powers
var heat: Heat                     ## estrellas de busqueda
var road: RoadRace                ## carreras de una ciudad a la otra
var story: StoryRun
var prompts: Array = []           ## acciones al alcance, la primera es la principal
var fixtures: Dictionary = {}     ## celda -> [cosas fijas]
var target := {}                  ## destino del GPS {name, pos, kind}
var route := PackedVector3Array()
var _find_t := 0.0
var _env_t := 0.0
var _route_t := 0.0
var _amb := ""
var _place_t := 0.0
var _lights: Array[OmniLight3D] = []
var _busy_faint := false


signal loading(part: float, what: String)      ## para la pantalla de carga

static var log_load := false
var _mark := 0


## Fin de una etapa de la carga: avisa cuanto va y deja dibujar la pantalla de carga.
func _stage(part: float, what: String) -> void:
	if log_load:
		print("ETAPA %5d ms  %s" % [Time.get_ticks_msec() - _mark, what])
	loading.emit(part, what)
	await get_tree().process_frame
	_mark = Time.get_ticks_msec()


func _ready() -> void:
	_mark = Time.get_ticks_msec()
	GraphicsSettings.adaptive = false
	if not Life.active:             # abierta directamente desde el editor
		if not Life.load_game(maxi(Life.latest_slot(), 0)):
			Life.new_game(0, {"name": "Alex", "surname": "Vega", "look": Gente.look(Gente.PROTA[1])}, "vida")
	Life.bag.lugar = ""
	CityPlan.ensure()
	var lee := WorkerThreadPool.add_task(Pais.ensure)      # el relieve del pais se lee en otro hilo
	await _stage(0.04, "plano")
	streets = StreetGraph.new()
	sky = WorldSky.new()
	add_child(sky)
	sky.days = Life.s.minutes / 1440.0
	sky.snap(Life.hour(), Life.weather())
	await _stage(0.08, "cielo")
	city = CityBuilder.new()
	city.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sky.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(city)
	city.build()
	await _stage(0.28, "edificios")
	while not WorkerThreadPool.is_task_completed(lee):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(lee)
	ViaPlan.ensure()
	await _stage(0.33, "autopista")
	var start := _saved_pos()
	var at := start if not ShibuyaPlan.here(start) else Transit.STOPS[3].pos as Vector3      # la ciudad se arma igual; despues se pasa a Shibuya
	sectors = CitySectors.new()
	add_child(sectors)
	sectors.build()
	await _stage(0.42, "calles")
	for e: Array in sectors.parked:
		var i := TrafficKit.info(e[0])
		sectors.field.add("p_" + e[0], TrafficKit.mesh(e[0]), e[1], 1, e[2])
		sectors._solid(Vector3(i.W, float(i.H) * 0.9, i.L), e[1].origin, (e[1] as Transform3D).basis.get_euler().y)
	sectors.build_now(at)
	await _stage(0.50, "mobiliario")
	outskirts = Outskirts.new()
	add_child(outskirts)
	outskirts.build()
	await _stage(0.52, "naturaleza")
	await outskirts.build_smooth(at)
	await _stage(0.58, "afueras")
	show = NightShow.new()
	show.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(show)
	insides = Insides.new()
	add_child(insides)
	await insides.setup(self)
	await _stage(0.62, "interiores")
	fleet = Fleet.new()
	add_child(fleet)
	fleet.setup(self)
	insides.built.connect(fleet.show_room)
	await _stage(0.66, "flota")
	walker = Walker.new()
	add_child(walker)
	walker.set_physics_process(false)      # quieto hasta que haya mundo: si no, cae al vacio durante toda la carga
	walker.ground = self
	cam = WorldCamera.new()
	add_child(cam)
	cam.target = walker
	car_cam = RaceCamera.new()
	add_child(car_cam)
	cam.current = true
	post = PostFX.new()
	add_child(post)
	post.camera = cam
	post.sun = sky.sun
	post.target = walker
	post.car_size = Vector3(0.6, 1.8, 0.6)
	Oclusion.attach(cam)
	Oclusion.attach(car_cam)
	add_child(Barre.new())
	aire = Ambiente.new()
	add_child(aire)
	cables = Cables.new()
	add_child(cables)
	bichos = Bichos.new()
	add_child(bichos)
	fauna = Fauna.new()
	add_child(fauna)
	playa_hora = PlayaHora.de(self)
	vaho = Vaho.new()
	add_child(vaho)
	aleros = Aleros.new()
	add_child(aleros)
	volcables = Volcables.new()
	add_child(volcables)
	haces = Haces.new()
	add_child(haces)
	hojarasca = Hojarasca.new()
	add_child(hojarasca)
	posado = Posado.new()
	add_child(posado)
	chapuzon = Chapuzon.new()
	add_child(chapuzon)
	reflejo = ReflejoAgua.new()
	reflejo.env = sky.env
	reflejo.agua = load("res://assets/materials/water.tres")
	add_child(reflejo)
	await _stage(0.70, "personaje")
	traffic = Traffic.new()
	add_child(traffic)
	traffic.setup(self)
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(self)
	var feet := ContactShadows.new()
	feet.world = self
	add_child(feet)
	await _stage(0.74, "trafico y gente")
	skyway = Skyway.new()
	add_child(skyway)
	skyway.setup(self)
	craft = CraftWorld.new()
	add_child(craft)
	craft.setup(self)
	pets = PetWorld.new()
	add_child(pets)
	pets.setup(self)
	courier = Courier.new()
	add_child(courier)
	courier.setup(self)
	kids = KidWorld.new()
	add_child(kids)
	kids.setup(self)
	metro = RailLine.new()
	add_child(metro)
	metro.setup(Vector3.ZERO, [RailLine.city_rail()], null, RailLine.STATIONS[""])
	ride = Ride.new()
	ride.name = "Ride"
	add_child(ride)
	ride.setup(self)
	await _stage(0.77, "mascotas y barcos")
	fx = ActionFx.new()
	add_child(fx)
	extras = Extras.new()
	extras.name = "Extras"
	add_child(extras)
	Pc._world = self
	extras.setup(self)
	while extras.grow():
		await get_tree().process_frame
	campus = CampusWorld.new()
	campus.name = "Campus"
	add_child(campus)
	campus.setup(self)
	mirrors = Mirrors.new()
	mirrors.name = "Mirrors"
	add_child(mirrors)
	mirrors.setup(self)
	add_child(EspejoCalle.new())
	echoes = Echoes.new()
	echoes.name = "Echoes"
	add_child(echoes)
	echoes.setup(self)
	combat = Combat.new()
	add_child(combat)
	combat.setup(self)
	powers = Powers.new()
	powers.name = "Powers"
	add_child(powers)
	powers.setup(self)
	arsenal = Arsenal.new()
	arsenal.name = "Arsenal"
	add_child(arsenal)
	arsenal.setup(self)
	heat = Heat.new()
	heat.name = "Heat"
	add_child(heat)
	heat.setup(self)
	jobs = JobRunner.new()
	add_child(jobs)
	jobs.setup(self)
	actions = WorldActions.new()
	add_child(actions)
	actions.setup(self)
	doing = Doing.new()
	add_child(doing)
	doing.setup(self)
	tele = Tele.new()
	tele.name = "Tele"
	add_child(tele)
	tele.setup(self)
	net = NetPlay.new()
	net.name = "Net"
	add_child(net)
	net.setup(self)
	_own = [streets, sectors, traffic, crowd]
	tierra = PaisMundo.new()
	add_child(tierra)
	tierra.build()
	await _stage(0.79, "pais")
	pais = PaisZona.new()
	add_child(pais)
	pais.armar(self)
	await _stage(0.80, "rutas")
	via = await Warm.take_via(get_tree())
	if via == null:
		via = Expressway.new()
	add_child(via)
	via.build(self)
	await _stage(0.82, "via")
	_fixtures()
	for i in 6:
		var l := OmniLight3D.new()
		l.light_cull_mask = 2
		l.omni_range = 13.0
		l.shadow_enabled = false
		l.light_color = Color(1.0, 0.82, 0.62)
		add_child(l)
		_lights.append(l)
	await _stage(0.84, "cosas")
	ui = LifeUI.new()
	add_child(ui)
	ui.setup(self)
	await _stage(0.88, "interfaz")
	road = RoadRace.new()
	road.name = "Road"
	add_child(road)
	road.setup(self)
	RoadRace.fixtures(self)
	story = StoryRun.new()
	story.name = "Story"
	add_child(story)
	story.setup(self)
	var faro := Beacon.new()
	add_child(faro)
	faro.setup(self)
	_connect()
	await _stage(0.90, "historia")
	if start != at:
		_load_around(start)
		await _stage(0.94, "barrio")
	_start(start)
	PaisGps._armar()      # el primer camino que se pedia frenaba 50 ms ya jugando
	await _stage(0.96, "inicio")
	while crowd.grow():
		if crowd.folk.size() % 3 == 0:
			await get_tree().process_frame
	await _stage(0.99, "multitud")
	ready_ok = true
	GraphicsSettings.poca_memoria.connect(func() -> void:
		Life.save_game()
		ShibZone.forget())
	walker.set_physics_process(true)
	traffic.prime(focus())
	crowd.prime(focus())
	for i in 10:
		await get_tree().process_frame
	Warm.drop()
	is_ready_to_show = true
	GraphicsSettings.adaptive = true
	GraphicsSettings.settle()
	Life.running = true
	ready_to_show.emit()


func _connect() -> void:
	Life.fainted.connect(_on_fainted)
	Life.saving.connect(func() -> void:
		if ready_ok and is_inside_tree() and walker.is_inside_tree():
			remember())
	Life.look_changed.connect(func() -> void: walker.set_look(Life.s.look))
	Life.hour_passed.connect(_on_hour)
	Life.missions.completed.connect(func(_m: Dictionary) -> void: _auto_target.call_deferred())
	sky.thunder.connect(func(km: float) -> void:
		var t := WorldSky.trueno(km)
		await get_tree().create_timer(t.x, false).timeout
		AudioManager.at(self, "thunder", cam.global_position + Vector3(0, 20, 0), t.y, t.z * randf_range(0.94, 1.06), 500.0))
	fleet.entered.connect(_on_enter)
	fleet.exited.connect(_on_exit)
	var dust := StepFX.new()
	add_child(dust)
	walker.dusty.connect(func(k: float) -> void:
		if not cam.indoor and walker.depth_here() < 0.1:
			dust.puff(walker.global_position, k, walker.surface, sky.wetness))
	walker.atropellado.connect(func(v: Vector3) -> void:
		if safe_t > 0.0: return
		AudioManager.at(self, "crash_0", walker.global_position, -6.0)
		cam.temblor = maxf(cam.temblor, 0.6)
		walker.knock(v * 0.8)
		hurt_me(clampf((v.length() - 4.0) * 3.0, 3.0, 45.0), walker.global_position - v.normalized()))
	walker.landed.connect(func(v: float) -> void: cam.kick = clampf(v * 0.014, 0.0, 0.14))
	for sex in ["m", "f"]:
		Human.warm(sex)
	walker.gente = func(q: Vector3) -> Vector3: return (crowd.aparta(q) if crowd and not in_tokyo() else Vector3.ZERO) + (extras.aparta(q) if extras else Vector3.ZERO)
	campo_sonoro = CampoSonoro.new()
	add_child(campo_sonoro)
	huellas = Huellas.new()
	add_child(huellas)
	walker.stepped.connect(func(surf: String) -> void:
		_step_sound(surf)
		huellas.pisada(walker.global_position, walker.facing, walker.get_floor_normal(), surf, sky.frio, insides.at != "", walker.speed))


## Un paso: la grabacion de esa superficie, nunca dos veces la misma, mas fuerte y mas aguda al correr.
const STEPS := {"asphalt": "asfalto", "curb": "asfalto", "sidewalk": "asfalto", "grass": "pasto", "sand": "arena", "dirt": "tierra", "gravel": "tierra"}
var _last_step := -1
func _step_sound(surf: String) -> void:
	var k: String = STEPS.get(surf, "asfalto")
	if walker.depth_here() > 0.05:
		k = "agua"
	elif cam.indoor:
		var it := insides.current()
		k = "madera" if it and CityPlan.properties.has(it.id) else "piso"
	elif ride.train.on_platform():
		k = "piso"
	var n := 5 if k == "agua" else 4 if k == "madera" else 6
	var i := randi() % n
	if i == _last_step:
		i = (i + 1) % n
	_last_step = i
	AudioManager.at(walker, "paso_%s_%d" % [k, i], walker.global_position, (-22.0 if walker.crouched else -15.0) + walker.speed * 1.3, 0.94 + walker.speed * 0.015, 18.0)


func _exit_tree() -> void:
	Oclusores.prender(get_tree().root, true)      # las carreras traen sus propias paredes
	Life.running = false
	Adelanto.limpia()
	if Life.active:
		Life.save_game()
	AudioManager.set_rain(0.0)
	AudioManager.set_eco(0.0)
	for k in ["wetness", "rain_amount", "night"]:
		RenderingServer.global_shader_parameter_set(k, 0.0)


# ------------------------------------------------------------- posicion

func _saved_pos() -> Vector3:
	if Life.s.inside != "" and CityPlan.properties.has(Life.s.inside):
		return CityPlan.properties[Life.s.inside].entry
	if Life.s.pos.size() == 3:
		return Vector3(Life.s.pos[0], Life.s.pos[1], Life.s.pos[2])
	return CityPlan.properties.room_start.entry


func _start(at: Vector3) -> void:
	var ins: String = Life.s.inside
	var yaw := float(Life.s.yaw)
	if CityPlan.properties.has(ins) and CityPlan.properties[ins].kind == "flat" and Life.estate.has_key(ins):
		var p := insides.enter_flat(ins)
		var it := insides.current()
		if Life.s.pos.size() == 3:
			p = Vector3(Life.s.pos[0], Life.s.pos[1] + 0.05, Life.s.pos[2])
		if Life.s.pos.size() != 3 or not it.stand_ok(p):
			p = it.door_spot()
			yaw = it.global_rotation.y
		walker.place(p, yaw)
	else:
		if CityPlan.properties.has(ins) and CityPlan.properties[ins].kind == "house":
			insides.furnish_home(ins, true)
			var h: Interior = insides.houses.get(ins)
			if Life.s.pos.size() == 3:
				at = Vector3(Life.s.pos[0], Life.s.pos[1], Life.s.pos[2])
			if h and not h.stand_ok(at):      # la casa cambio de distribucion desde que se guardo
				at = h.door_spot()
		walker.place(at + Vector3.UP * 0.1, yaw)
	cam.behind()
	on_place("", insides.at)
	if Life.s.get("estreno", false):      # partida nueva: el primer auto espera en la calle, cerca de la puerta
		Life.s.erase("estreno")
		fleet.bring(Life.s.car, 0.0, "")
	if insides.at == "":
		Life.deed.emit("leave_home", {})      # partidas que quedaron con la primera mision trabada
	_auto_target()


func remember() -> void:
	fleet.store_all()
	var p := walker.global_position
	if fleet.driving:
		p = fleet.driving.global_position + fleet.driving.global_basis.x * -1.9
		p.y = (maxf(p.y, 0.0) if not in_tokyo() else p.y) + 0.1
	elif craft.piloting:
		p = craft.home_spot()
	Life.s.pos = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	Life.s.yaw = walker.facing
	Life.s.inside = insides.at if CityPlan.properties.has(insides.at) else ""


## Camino que fue haciendo el jugador a pie: quien lo sigue pasa por las mismas puertas.
var _trail := PackedVector3Array()

func _track() -> void:
	var p := walker.global_position
	if _trail.is_empty() or p.distance_to(_trail[-1]) > 0.35:
		if not _trail.is_empty() and p.distance_to(_trail[-1]) > 6.0:      # viaje o ascensor
			_trail.clear()
		_trail.append(p)
		if _trail.size() > 90:
			_trail = _trail.slice(30)


## Siguiente punto para alguien que viene en `at`, dejando `gap` metros hasta el jugador.
func trail_next(at: Vector3, gap: float) -> Vector3:
	var p := walker.global_position
	var k := -1
	var bd := 6.0
	for i in _trail.size():
		var d := _trail[i].distance_to(at)
		if d <= bd:
			bd = d
			k = i
	if k < 0:
		return p
	k = mini(k + 2, _trail.size() - 1)
	while k > 0 and _trail[k].distance_to(p) < gap:
		k -= 1
	return _trail[k]


func trail_near(p: Vector3, gap: float) -> Vector3:
	for i in range(_trail.size() - 1, -1, -1):
		if _trail[i].distance_to(p) > gap:
			return _trail[i]
	return p


func focus() -> Vector3:
	if fleet and fleet.driving:
		return fleet.driving.global_position
	if craft and craft.piloting:
		return craft.piloting.global_position
	return walker.global_position if walker else Vector3.ZERO


func heading() -> float:
	if fleet.driving:
		return fleet.driving.global_rotation.y
	if craft.piloting:
		return craft.piloting.global_rotation.y
	return cam.yaw


func in_tokyo() -> bool: return zone != ""                       ## fuera de la isla: un lugar o el campo
func _es_pueblo() -> bool: return in_town() and shib != null and ShibuyaPlan.infos.get(zone, {}).get("clase", "ciudad") == "pueblo"
func in_town() -> bool: return zone != "" and zone != "pais"     ## en una ciudad o un pueblo del pais
func calles() -> CitySectors: return shib.street if in_town() and shib and shib.street else sectors      ## donde estan los autos estacionados
func town() -> Node3D: return shib if in_tokyo() else city      ## quien maneja frentes, fachadas y torres donde se esta
func front_of(id: String) -> Node3D: return via.isle if via.isle.has(id) else town()


## Barrio que corresponde a un punto; "" = ciudad, puente e isla. En la autopista manda por cual de sus manos se va.
func zone_of(p: Vector3) -> String:
	if ride and ride.train.on_rails():      # las vias se van del borde del barrio: hasta bajar se sigue en el de la linea
		return zone
	if ride and ride.air.volando():
		return "pais"
	var t := ViaPlan.ward_at(p)
	return t if t != "?" else ShibuyaPlan.zone(p)


func ward_ready(w: String) -> bool: return w == "pais" or lugar(w) != null


## Un lugar que esta armado (donde se esta o el de al lado); null si no.
func lugar(id: String) -> ShibZone:
	for z: ShibZone in [shib, side]:
		if z and z.done and z.ward.id == id:
			return z
	return null


func tiene(id: String) -> bool: return lugar(id) != null


## Empieza a armar un lugar, escondido, de a poco por cuadro.
func _empieza(w: String) -> ShibZone:
	var z := ShibZone.new()
	z.aside = true
	z.visible = false
	add_child(z)
	var was := ShibuyaPlan.cur
	ShibuyaPlan.cur = ShibuyaPlan.wards[w]
	z.begin(self)
	ShibuyaPlan.cur = was
	return z


## El lugar que viene: se arma al acercarse (por la ruta o por la avenida que lo une con el vecino) y queda a la vista.
var side: ShibZone
const ANTES := 700.0
## Lugar al que se esta yendo en tren: se arma durante el viaje, para llegar sin espera.
var pronto := ""
func _beside(p: Vector3) -> void:
	var want := ""
	if ride.air.volando():      # desde el aire alcanza con las maquetas
		pass
	elif pronto != "":
		want = pronto
	elif zone == "pais":
		var v := fleet.driving.linear_velocity if fleet.driving else craft.velocity() if craft.piloting else Vector3.ZERO
		var c := Pais.cercano(p, (v * Vector3(1, 0, 1)).limit_length(60.0) * 6.0)
		if c[1] < ANTES:
			want = c[0]
		if side and side.ward.id != want:      # no lo suelta por dar una vuelta
			var d := Pais.lejos(Pais.placas[side.ward.id], p.x, p.z)
			if d < ANTES + 150.0 and (want == "" or d < c[1] + 150.0):
				want = side.ward.id
	elif zone != "":
		var b := ShibuyaPlan.border(p, zone)
		if b[0] < 240.0 or side and side.ward.id == b[1] and b[0] < 330.0:
			want = b[1]
	if side and side.ward.id != want:
		Barre.saca(side)
		side = null
		if shib and shib.map:
			shib.map.open_side("")
		_tapas()
	if side == null and want != "" and (pronto != "" or shib and shib.done):
		side = _empieza(want)
	if side == null:
		return
	if not side.done:
		if side.work(6.0 if pronto != "" else 4.0) and pronto == "":
			_show_beside()
	elif pronto == "":
		var cam3 := get_viewport().get_camera_3d()
		side.map.sight(cam3.global_position if cam3 else p)


func _show_beside() -> void:
	side.set_aside()
	side.on_hour()
	if shib.map:
		var south := side.ward.origin.z > shib.ward.origin.z
		shib.map.open_side("S" if south else "N")
		side.map.open_side("N" if south else "S")
	_tapas()


## La maqueta que hace de cada lugar mientras no esta armado se esconde cuando esta el de verdad.
func _tapas() -> void:
	var l := []
	for z: ShibZone in [shib, side]:
		if z and z.done and z.visible:
			l.append(z.ward.id)
	tierra.cargados(l)


## Pasa las calles, el transito, la gente y el mobiliario a la zona `z`. Lo que no se usa queda apagado y escondido.
var zone := ""
var _own: Array = []
func _enter_zone(z: String) -> void:
	if z == zone:
		return
	_suelta(z)
	insides.empty()
	var was := shib
	var de := zone
	var clock := traffic.clock
	var now: ShibZone = null
	if z == "pais":
		now = pais
	elif z != "":
		now = side if side and side.ward.id == z else _empieza(z)
		now.work(INF)
	# El lugar que se deja queda como vecino si se puede volver caminando
	var queda: ShibZone = null
	if was and was != pais and was != now and (z == "pais" or z != "" and not ShibuyaPlan.is_far(z) and not ShibuyaPlan.is_far(de)):
		queda = was
	for q: ShibZone in [was, side]:
		if q and q != now and q != queda and q != pais:
			q.queue_free()
	side = queda
	zone = z
	Life.bag.lugar = z
	if z != "pais": Life.adelanto = Frentes.de(z)
	shib = now
	if z != "":
		ShibuyaPlan.use(z)
	var there := z != ""
	var l: Array = [now.graph, now.street, now.traffic, now.crowd] if there else _own
	crowd.lend(l[3])
	streets = l[0]
	sectors = l[1]
	traffic = l[2]
	crowd = l[3]
	traffic.clock = clock
	if was == pais:
		pais.set_active(false)
	if (de == "") != (z == ""):
		for n: Node3D in [city, _own[1], outskirts, show, skyway, metro, _own[2], _own[3]]:
			n.visible = not there
			n.process_mode = Node.PROCESS_MODE_DISABLED if there else Node.PROCESS_MODE_INHERIT
		via.show_city(not there)
	if there:
		now.set_active(true)
		now.on_hour()
	else:
		CityGlow.town()
	if side:
		_show_beside()
	if in_town():
		ShibActs.fixtures_of(self, z) if ShibuyaPlan.is_far(z) else null
	_lamp_at.clear()
	_tapas()


## Entre dos lugares que no se tocan, primero se suelta el que se deja: los dos juntos en memoria hacian que el telefono cerrara el juego.
func _suelta(z: String) -> void:
	if zone in ["", "pais"] or z in ["", "pais"] or side and side.ward.id == z or not (ShibuyaPlan.is_far(z) or ShibuyaPlan.is_far(zone)):
		return
	_enter_zone("pais")
	if side:
		side.free()
		side = null
	_tapas()
	ShibuyaPlan.tidy([z])
	if ShibuyaPlan.is_far(z):
		ShibZone.forget()


## Con la pantalla tapada, antes de un traslado largo: suelta lo de aca y arma lo de alla repartido en cuadros, sin congelar el juego.
func prepara(p: Vector3) -> void:
	var z := zone_of(p)
	if z == "pais" and tierra and zone in ["", "pais"]:
		await pais_listo(p)
		return
	if z == zone or z in ["", "pais"] or side and side.ward.id == z and side.done:
		return
	var estaba := get_tree().paused
	get_tree().paused = true
	if insides.is_flat():
		insides.leave_flat()
	insides.at = ""
	_suelta(z)
	for i in 4:      # lo soltado se va de la placa recien en los cuadros siguientes
		await get_tree().process_frame
	if side and side.ward.id != z:
		side.free()
		side = null
	if side == null:
		side = _empieza(z)
	var t0 := Time.get_ticks_msec()
	while not side.work(30.0) and Time.get_ticks_msec() - t0 < 45000:
		await get_tree().process_frame
	get_tree().paused = estaba


## El campo alrededor de un punto, en otros hilos y de a poco: subir al avion y bajar congelaban medio segundo.
func pais_listo(p: Vector3) -> void:
	var estaba := get_tree().paused
	get_tree().paused = true
	tierra.build()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		tierra.update(p)
		tierra.sitios.tick(p, 0.2)
		var q0 := Time.get_ticks_usec()
		while tierra.sitios._arma and Time.get_ticks_usec() - q0 < 12000: tierra.sitios.tick(p, 0.0)      # detras del fundido se puede ir mas rapido
		await get_tree().process_frame
		if tierra.quieto() and tierra.sitios._arma == null and Time.get_ticks_msec() - t0 > 80: break
	get_tree().paused = estaba


## Arma lo que rodea a un punto antes de mostrarlo.
func _load_around(p: Vector3) -> void:
	var to := zone_of(p)
	if to == pronto:
		pronto = ""
	_enter_zone(to)
	ShibuyaPlan.tidy([to, side.ward.id if side else ""])
	if ShibuyaPlan.is_far(to):
		ShibZone.forget()
	if in_tokyo():
		tierra.build_now(p)
		shib.load_around(p)
		shib.folk.prime(p, sky.state.get("rain", 0.0))
	else:
		sectors.build_now(p)
		outskirts.build_now(p)


func solid_at(p: Vector3) -> bool: return ViaPlan.on(p) or ViaPlan.on_isle(p) or solid_land(p)
func solid_land(p: Vector3) -> bool:
	var z := ShibuyaPlan.zone(p)
	return tierra.ready_at(p) if z == "pais" else tiene(z) if z != "" else CityPlan.in_city(p) or outskirts.ready_at(p)


func surface_at(p: Vector3) -> String:
	if ViaPlan.side(p) and (ViaPlan.on(p) or ViaPlan.on_isle(p)):
		return "asphalt" if p.y < ViaPlan.IY + 0.08 or not ViaPlan.on_isle(p) else "sidewalk"
	if ShibuyaPlan.here(p):
		return ShibuyaPlan.surface(p)
	if CityPlan.in_city(p) and p.z < 414.0 and p.y < 0.6:
		var x := absf(fposmod(p.x - CityPlan.X0 + 50.0, 100.0) - 50.0)
		var z := absf(fposmod(p.z - CityPlan.Z0 + 50.0, 100.0) - 50.0)
		if x < 9.0 or z < 9.0:
			return "asphalt"
		var b: Dictionary = CityPlan.blocks.get(CityPlan.block_at(p), {})
		return "grass" if b.get("kind", "") in ["park", "houses", "villas", "school"] and x > 13.5 and z > 13.5 else "sidewalk"
	if p.y > 0.6 and CityPlan.in_city(p):
		return "sidewalk"
	return Terrain.surface(p.x, p.z)


func water_at(p: Vector3) -> float:
	if ViaPlan.side(p) and (ViaPlan.on(p) or ViaPlan.on_isle(p)):
		return -1000.0
	if ShibuyaPlan.here(p):
		return Pais.agua_en(p.x, p.z) if zone == "pais" and ShibuyaPlan.zone(p) == "pais" else maxf(insides.water_at(p), Playa.agua(ShibuyaPlan.of(p), p.x, p.z))
	if (p.z > 412.0 or Terrain.isla(p.x, p.z) > 0.85) and Terrain.height(p.x, p.z) < CityPlan.WATER_Y:
		return CityPlan.WATER_Y
	if Vector2(p.x + 420.0, p.z + 900.0).length() < 66.0:
		return 25.4
	return insides.water_at(p) if p.y < 9.0 else -1000.0


## Lo que el trafico debe esquivar: [posicion, medio ancho, medio largo].
func obstacles() -> Array:      ## se arma una vez por paso de fisica: lo piden todos los transitos y los taxis
	var paso := Engine.get_physics_frames()
	if paso == _obst_paso:
		return _obst
	_obst_paso = paso
	var o := []
	_obst = o
	if fleet.driving:
		o.append([fleet.driving.global_position, 1.1, 2.4])
	elif walker.mode != Walker.Mode.HIDDEN:
		o.append([walker.global_position, 0.8, 0.4])
	for id: String in fleet.cars:
		var v: Vehicle = fleet.cars[id]
		if v != fleet.driving:
			o.append([v.global_position, 0.75, 2.3])
	crowd.obstacles(o, focus())
	extras.obstacles(o)
	heat.obstacles(o)
	net.obstacles(o)
	courier.obstacles(o)
	ride.obstacles(o)
	for z: Node in get_tree().get_nodes_in_group("pasos_a_nivel"):
		(z as JapanMarks).blocked(o)
	return o


var _obst: Array = []
var _obst_paso := -1


func crowd_scare(p: Vector3, r: float) -> void: crowd.scare(p, r)


## Quien cae a un canal o por un hueco del suelo vuelve al ultimo lugar firme en vez de caer sin fin.
var _firme := Vector3.INF
var _cae := 0.0
var _firme_t := 0.0
func _rescate(dt: float) -> void:
	var v := fleet.driving
	if v == null and walker.mode != Walker.Mode.FOOT or craft.piloting or insides.is_flat():
		_cae = 0.0
		return
	var p := focus()
	var vy: float = v.linear_velocity.y if v else walker.velocity.y
	if vy > -3.0:
		_cae = 0.0
		_firme_t -= dt
		if _firme_t <= 0.0 and (v != null or walker.is_on_floor()):
			_firme_t = 0.6
			_firme = p
		return
	_cae += dt
	if _cae < 0.5 or walker.water > -900.0 or not solid_at(p) or not _firme.is_finite():
		return
	_cae = 0.1
	if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 80.0, 1)):
		return
	_cae = 0.0
	AudioManager.ui("splash", -8.0)
	if v:
		v.linear_velocity = Vector3.ZERO
		fleet.place(v, fleet.street_spot(_firme, 4.8))
	elif _firme.distance_to(p) < 200.0:
		walker.velocity = Vector3.ZERO
		walker.place(_firme + Vector3.UP * 0.2, walker.rotation.y)
		cam.behind()


# ------------------------------------------------------------- bucle

func _process(dt: float) -> void:
	if not ready_ok:
		return
	ready_t += dt
	safe_t = maxf(0.0, safe_t - dt)
	var p := focus()
	_travel(p, dt)
	_campo(p)
	sectors.update(p)
	if in_tokyo():
		var car := fleet.driving
		shib.folk.part(walker.global_position if car == null else Vector3(p.x, -99, p.z), net.duo.partner_at(), car, car.config.size if car else Vector3.ZERO)
		if car and safe_t <= 0.0:
			for o in shib.folk.choca(car, dt):
				var golpe := car.linear_velocity.length()
				o.hurt += maxf(0.0, golpe - 7.0) * 5.0
				o.dead = o.hurt >= Combat.LIFE.folk
				if o.dead:
					combat.kills += 1
					combat.fade(shib.folk.at(o))
				AudioManager.at(self, "crash_0", shib.folk.at(o), -6.0)
				shib.folk.strike(o, car.linear_velocity.normalized() * minf(golpe * 0.75, 11.0), Combat.REST if o.dead else 4.0)
				on_pedestrian_hit(golpe, o.dead)
		shib.tick(dt, traffic.clock, p, sky.state.get("rain", 0.0))
	else:
		metro.move(traffic.clock, p)
		outskirts.update(p)
		var eye := get_viewport().get_camera_3d()
		city.sight(eye.global_position if eye else p)
	insides.update(walker.global_position if not fleet.driving else p, dt)
	fleet.update(p, dt)
	if walker.mode != Walker.Mode.HIDDEN:
		_track()
	walker.water = water_at(walker.global_position)
	_rescate(dt)
	_env_t -= dt
	if _env_t <= 0.0:
		_env_t = 0.25
		_environment(p)
	_fade_lamps(dt)
	hundido.tick(dt, walker)
	var here := insides.current()
	var ins := here != null and here.covered(focus())
	sky.indoor = ins or tunnel
	sky.sun_inside = not ins and not tunnel or insides.houses.has(insides.at)
	sky.indoor_light = lerpf(sky.indoor_light, 1.0 if sky.indoor else 0.0, 1.0 - exp(-dt * 5.0))
	cam.indoor = ins
	walker.trepa = insides.at == "" and not tunnel
	Oclusores.prender(get_viewport(), insides.at == "" and not tunnel and Oclusores.hay())
	var c := get_viewport().get_camera_3d()
	if c:
		var vel := fleet.driving.linear_velocity if fleet.driving else craft.velocity() if craft.piloting else Vector3.ZERO
		sky.follow(c.global_transform, vel, Vector3(p.x, (minf(p.y, ShibuyaPlan.height(p.x, p.z)) if p.y < ShibuyaPlan.height(p.x, p.z) + 3.0 else p.y) if in_tokyo() else p.y if p.y > 2.0 else 0.0, p.z))
		aire.tick(dt, c.global_transform, sky, zone == "pais" and insides.at == "", walker.global_position, Vector4(p.x, p.y, p.z, clampf(1.6 + vel.length() * 0.07, 1.6, 4.0) if fleet.driving else 0.0), ShibuyaPlan.cur if in_town() and insides.at == "" else null)
		cables.tick(dt, c.global_position, sky)
		bichos.tick(dt, c.global_position, p, sky, zone == "pais" and insides.at == "", _lamp_at)
		var pie := walker.mode == Walker.Mode.FOOT and fleet.driving == null
		fauna.tick(dt, c.global_position, p, (1.25 if fleet.driving else 0.45 if pie else 0.0) if not ins and not tunnel else 0.0, vel.length() if fleet.driving else walker.speed, sky, zone == "pais" and insides.at == "")
		huellas.tick(dt, maxf(float(sky.state.get("rain", 0.0)), sky.nevando) if not ins else 0.0)
		if not ins and not tunnel: huellas.moja(sky.wetness)
		huellas.mojado = sky.wetness * (1.0 - sky.frio)
		if fleet.driving: huellas.ruedas(fleet.driving, sky.frio)
		else: huellas.suelta_ruedas()
		aire.pasa(c.global_position, fleet.driving, traffic.list)
		hojarasca.quietos = calles().parked if calles() else []
		hojarasca.tick(dt, c.global_position, walker.global_position if walker.mode == Walker.Mode.FOOT and fleet.driving == null else Vector3.INF, fleet.driving, not ins and not tunnel, sky.wetness, false, traffic.list)
		campo_sonoro.donde = zone
		Ocio.dia = {"hora": sky.hour, "estacion": Life.season(), "llueve": float(sky.state.get("rain", 0.0)), "sol": float(sky.state.get("sun", 1.0)) * (1.0 - sky.night), "nieve": sky.frio, "adentro": ins or tunnel or vaho._cubierto and float(sky.state.get("rain", 0.0)) > 0.08}
		ocio.tick(dt, walker, pie and walker.stance == "" and not walker.busy() and not walker.loaded and not walker.crouched and not walker.first_person and walker.human.hold == null and not ui.blocked() and (story == null or not story.holds()), vaho.empapado)
		eco.tick(dt, get_world_3d(), c.global_position, tunnel, insides.houses.has(insides.at))
		campo_sonoro.tick(dt, c.global_position, not ins and not tunnel, 0 if zone == "pais" else 1 if _es_pueblo() else 2, Life.season(), sky.hour, float(sky.state.get("rain", 0.0)), sky.wetness, sky.frio)
		vaho.tick(dt, c.global_position, sky, walker.boca(), walker.mode != Walker.Mode.HIDDEN and fleet.driving == null, fleet.driving, p.y - (0.4 if fleet.driving else 0.0))
		var cae := float(sky.state.get("rain", 0.0)) if not ins and not tunnel and fleet.driving == null and sky.nevando < 0.05 else 0.0
		if cae > 0.08 and vaho.cubierto(dt, get_world_3d(), walker.global_position): cae = 0.0
		if not ins and not tunnel and sky.nevando < 0.05:
			vaho.empapado = minf(1.0, vaho.empapado + 0.6 * chapuzon.tick(dt, c.global_position, sky.wetness, traffic.list, fleet.driving, walker.global_position if walker.mode == Walker.Mode.FOOT and fleet.driving == null else Vector3.INF, shib.folk if in_tokyo() and shib else null))
		vaho.moja(dt, cae, walker.global_transform, walker.mode == Walker.Mode.FOOT and fleet.driving == null)
		posado.tick(dt, walker.human if walker.mode == Walker.Mode.FOOT and fleet.driving == null else null, hojarasca.copa(walker.global_position) if not ins and not tunnel else [], 0.0 if ins or tunnel or sky.nevando < 0.05 or vaho.cubierto(dt, get_world_3d(), walker.global_position) else sky.nevando, sky.frio, walker.velocity.length())
		aleros.tick(dt, c.global_position, sky, not ins and not tunnel)
		var piso: Array = []
		if fleet.driving: piso.append([fleet.driving.global_position, fleet.driving.linear_velocity, fleet.driving.config.size.z * 0.5, fleet.driving.config.size.x * 0.5 + 0.1])
		elif walker.mode == Walker.Mode.FOOT: piso.append([walker.global_position, walker.velocity, 0.3, 0.4])
		volcables.tick(dt, shib.street if in_town() and shib and shib.street else null, piso if not ins else [], c.global_position)
		haces.tick(c.global_position, sky, [traffic.list, via.traffic.list] + ([shib.traffic.list] if in_town() and shib and shib.traffic and shib.traffic != traffic else []), fleet.driving)
	_find_t -= dt
	if _find_t <= 0.0:
		_find_t = 0.12
		_find()
	_route_t -= dt
	if _route_t <= 0.0 and not target.is_empty() and not ride.air.volando():
		_route_t = 1.2
		_reroute(p)
	if not in_tokyo():
		SignalKit.material().set_shader_parameter("clock", traffic.clock)
	_rescue(p)


## Cambia de zona al cruzar el borde de un lugar o la mitad de la autopista. El lugar que viene ya esta armado y a la vista.
var tunnel := false
func _travel(p: Vector3, dt: float) -> void:
	tunnel = ViaPlan.side(p) and ViaPlan.covered(p) or ride.train.dark()
	var z := zone_of(p)
	if z != zone and z != "" and zone != "" and ShibuyaPlan.filo(p) < 10.0:
		z = zone      # sobre el limite no va y viene
	if z != zone:
		if z != "" and zone != "" and ward_ready(z):
			_enter_zone(z)
		else:
			_load_around(p)
	if in_tokyo():
		_beside(p)
	via.update(p, dt)


## El terreno del pais acompaña a la camara. Desde el centro de Ciudad Neon no se ve: ni se dibuja.
func _campo(p: Vector3) -> void:
	var v := fleet.driving.linear_velocity if fleet.driving else craft.velocity() if craft.piloting else Vector3.ZERO
	if ride.air.volando():
		v = ride.air.velocidad()
	var c := get_viewport().get_camera_3d()
	var alto := c.global_position.y if c else p.y
	tierra.visible = insides.at == "" and (in_tokyo() or alto > 30.0 or absf(p.x) > 690.0 or p.z > 380.0 or p.z < -480.0) or insides.houses.has(insides.at) or in_tokyo()
	if tierra.visible:
		tierra.update(p, v * Vector3(1, 0, 1))
		tierra.sitios.tick(p, get_process_delta_time())
		tierra.sitios.gente(p, get_process_delta_time(), self)
	if in_town():      # cerca de la salida andan tambien los autos de la ruta
		pais.viva(ShibuyaPlan.filo(p) < PaisZona.CERCA)


## El rumor del arroyo mas cercano, desde donde corre.
var _rumor: AudioStreamPlayer3D
func _arroyo(p: Vector3, afuera: bool) -> void:
	var a := Pais.arroyo(p.x, p.z) if afuera else Vector4(INF, 0, 0, -1)
	if a.w < 0.0:
		if _rumor and _rumor.playing:
			_rumor.stop()
		return
	if _rumor == null:
		_rumor = AudioStreamPlayer3D.new()
		_rumor.stream = AudioManager.sound("arroyo", true)
		_rumor.bus = "Outside"
		_rumor.unit_size = 5.0
		_rumor.max_distance = 34.0
		add_child(_rumor)
	var i := int(a.w) * 4
	_rumor.global_position = Vector3(Pais.ar[i], a.y, Pais.ar[i + 1]).lerp(Vector3(p.x, a.y, p.z), 0.0 if a.x > 12.0 else 1.0 - a.x / 12.0)
	_rumor.volume_db = -9.0 + minf(a.z, 8.0) * 0.6
	if not _rumor.playing:
		_rumor.play(randf() * 8.0)


func _environment(p: Vector3) -> void:
	if zone == "pais": Life.adelanto = Frentes.en(p.x, p.z)
	sky.hour = Life.hour()
	sky.days = Life.s.minutes / 1440.0
	sky.kind = Life.weather()
	sky.frio = float(shib.ward.info.get("nieve", 0.0)) if in_tokyo() and shib else 0.0
	var tf := Life.tifon() if sky.kind in ["storm", "rain", "cloudy"] and sky.frio < 0.3 else 0.0
	sky.tifon = move_toward(sky.tifon, tf, 0.05)
	Viento.brisa = move_toward(Viento.brisa, Viento.ventanas(Life.season(), sky.hour, float(sky.state.get("rain", 0.0)), sky.frio) * float(sky.tifon < 0.05), 0.06)
	if not Riada.fijo: Riada.poner(Life.riada() if sky.frio < 0.3 else 0.0)
	if shib and shib.folk: shib.folk.tifon = sky.tifon
	var rain: float = sky.state.get("rain", 0.0)
	var inside := insides.at != "" or fleet.driving != null
	AudioManager.set_pared(0.0 if not inside else 1.0 if insides.at != "" else 0.35)
	AudioManager.set_techo("chapa" if fleet.driving and not fleet.driving.config.two_wheels and insides.at == "" and not tunnel else "", rain)
	AudioManager.set_rain(rain * (0.25 if inside else 1.0) if rain > 0.1 and not tunnel else 0.0)
	Life.needs.exposed = rain if not inside and p.y < 60.0 else 0.0
	var a := "city"
	if insides.at != "":
		a = "crowd" if CityPlan.venues.has(insides.at) and CityPlan.venues[insides.at].type in ["restaurant", "bar", "club", "fastfood", "supermarket", "arcade", "airport"] else ""
	elif zone == "pais":
		a = "coast" if Pais.hay_agua(p.x + 60.0, p.z) or Pais.hay_agua(p.x - 60.0, p.z) or Pais.hay_agua(p.x, p.z + 60.0) or Pais.hay_agua(p.x, p.z - 60.0) else "forest"
	elif tunnel:
		a = ""
	elif in_tokyo():
		var l := p - shib.ward.origin if shib and shib.ward else Vector3.ZERO
		a = "coast" if shib and shib.ward and Playa.hay(shib.ward.id) and Playa.mar_adentro(shib.ward, l.x, l.z) > -40.0 else "forest" if _es_pueblo() else "city"
	elif p.z > 375.0:
		a = "coast"
	elif p.z < -530.0 or absf(p.x) > 740.0:
		a = "forest"
	if a != _amb:
		_amb = a
		AudioManager.play_ambient(a, -12.0 if a == "city" else -17.0 if a == "forest" and in_tokyo() else -9.0)
	if in_tokyo():
		shib.murmur(p, insides.at == "")
	_arroyo(p, zone == "pais" and insides.at == "")
	var low: bool = CityPlan.blocks.get(CityPlan.block_at(p), {}).get("kind", "") in ["park", "school", "houses", "villas", "plaza"]
	sky.spot = p
	if not in_tokyo():
		show.refresh(sky.hour, sky.state, 0.25)
	town().wet(sky.wetness)
	if in_tokyo(): shib.noche = sky.night
	post.sun_power = clampf(sky.sun.light_energy / 3.0, 0.0, 1.0) * (1.0 - sky.night) * float(sky.sun.shadow_enabled)
	sky.open = move_toward(sky.open, 1.0 if zone == "pais" else 0.15 if in_tokyo() else 1.0 if not CityPlan.in_city(p) or p.z > 375.0 else 0.75 if low else 0.0, 0.05 if ready_t > 1.0 else 1.0)
	_corte()
	_street_lights(p)


## Cortes de luz de algunas tormentas.
func _corte() -> void:
	if Corriente.fijo: return
	var c := Life.corte(ShibuyaPlan.cur.id if in_tokyo() else zone)
	var antes := Corriente.cuanto
	Corriente.poner(c)
	if c.x > 0.005 or antes > 0.005:
		for id: String in insides.live: insides.live[id].hay_luz()
	if not Life.active: return
	if antes < 0.05 and c.x > 0.4:
		sky.relampago()
		Life.notify("Corte de luz", "Un rayo dejó a oscuras parte de la zona. La cuadrilla ya está trabajando.", "bad")
	elif antes > 0.01 and c.x <= 0.01:
		Life.notify("Volvió la luz", "La electricidad está de vuelta en toda la zona.", "good")


## Las farolas iluminan personas y autos cercanos; el piso ya las calcula en su material.
## Los faroles mas cercanos alumbran de verdad. Cada luz se queda con su farol y se apaga de a poco antes de pasar a otro.
var _lamp_at: Array = []             ## [lugar, brillo buscado] de cada luz

func _street_lights(p: Vector3) -> void:
	var n: int = mini(GraphicsSettings.profile.lights, _lights.size())
	if _lamp_at.size() != _lights.size():
		_lamp_at = _lights.map(func(_l: OmniLight3D) -> Array: return [Vector3.INF, 0.0])
	var near: Array = []
	if (sky.dark() or tunnel) and insides.at == "" and n > 0:
		near = via.lamps(p) if ViaPlan.side(p) and (tunnel or ViaPlan.on(p) or ViaPlan.on_isle(p)) else sectors.lamps(p)
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0].distance_squared_to(p) < b[0].distance_squared_to(p))
	# El brillo llega a cero justo a la distancia del primero que se queda sin luz: al cambiar de farol no hay saltos
	var end := minf(near[n][0].distance_to(p) if near.size() > n else 55.0, 55.0)
	var want: Array = []
	for x: Array in near.slice(0, n):
		want.append([x[1], 5.0 * smoothstep(end, end * 0.35, x[0].distance_to(p)) * Corriente.en(x[1])])
	for e: Array in _lamp_at:
		var k := want.find_custom(func(w: Array) -> bool: return (w[0] as Vector3).distance_squared_to(e[0]) < 0.5) if e[0] != Vector3.INF else -1
		e[1] = want[k][1] if k >= 0 else 0.0
		if k >= 0:
			want.remove_at(k)
	for i in _lights.size():
		if want.is_empty():
			break
		if _lamp_at[i][1] == 0.0 and (_lights[i].light_energy < 0.05 or not _lights[i].visible):
			_lamp_at[i] = want.pop_front()
			_lights[i].global_position = _lamp_at[i][0]
			_lights[i].light_energy = 0.0


func _fade_lamps(dt: float) -> void:
	for i in _lamp_at.size():
		var l := _lights[i]
		l.light_energy = lerpf(l.light_energy, _lamp_at[i][1], 1.0 - exp(-dt * 7.0))
		l.visible = l.light_energy > 0.02 or _lamp_at[i][1] > 0.0


## Si algo sale mal (caida al vacio) vuelve a un lugar seguro.
func _rescue(p: Vector3) -> void:
	if p.y < -30.0 and (not in_tokyo() or not ViaPlan.on(p) and p.y < ShibuyaPlan.height(p.x, p.z) - 30.0):      # hay pueblos de ladera que bajan mucho
		if fleet.driving:
			fleet.recover()
		else:
			walker.place(ShibuyaPlan.wards.pais.nearest_street(p)[1] + Vector3.UP * 0.4 if zone == "pais" else ShibuyaPlan.arrival() if in_tokyo() else CityPlan.properties.room_start.entry + Vector3.UP * 0.2)
			on_place(insides.at, "")


# ------------------------------------------------------------- lugares

func on_place(was: String, now: String) -> void:
	if CityPlan.properties.has(was) and not CityPlan.properties.has(now):      # a la calle o al hall del edificio
		insides.visiting = ""
		Life.deed.emit("leave_home", {})
	if insides.live.has(was) and CityPlan.venues.has(was) and not CityPlan.open_now(CityPlan.venues[was], Life.hour()):
		insides.on_hour()
	Life.s.inside = now if CityPlan.properties.has(now) else ""
	if now != "" and insides.current() and CityPlan.properties.has(now):
		insides._apply_smart(now)
	_reached(now)
	if ui:
		ui.hud.place_changed(now)
	Life.touch()
	jobs.on_place(now)
	pets.on_place(now)


## Entrar al lugar elegido tambien es llegar (en una torre, el hall ya cuenta).
func _reached(now: String) -> void:
	if now == "" or target.is_empty() or target.kind != "user":
		return
	var door := Vector3.INF
	if CityPlan.properties.has(now):
		door = Life.estate.door(now)
	elif CityPlan.venues.has(now):
		door = CityPlan.venues[now].out
	if door.is_finite() and Vector2(target.pos.x - door.x, target.pos.z - door.z).length() < 22.0:
		clear_target()
		_auto_target.call_deferred()


func _on_hour(_h: int) -> void:
	insides.on_hour()
	via.isle.on_hour()
	if in_tokyo():
		shib.on_hour()
	else:
		city.on_hour()
	_event_props()


func set_target(n: String, pos: Vector3, kind := "user") -> void:
	if kind == "user" and insides.at != "" and CityPlan.properties.has(insides.at) and Life.estate.door(insides.at).distance_to(pos) < 3.0:
		Life.notify("Ya estás acá", n)
		return
	target = {"name": n, "pos": pos, "kind": kind}
	_route_t = 0.0
	route = PackedVector3Array()


## Altura del piso en un punto para apoyar una marca; lo que todavia no esta en memoria no se lee por esto.
func piso_de(p: Vector3) -> float:
	var z := ShibuyaPlan.zone(p)
	if z == "" or ViaPlan.on(p) or z != "pais" and not ShibuyaPlan.wards[z].is_open():
		return p.y
	return maxf(ShibuyaPlan.wards[z].height(p.x, p.z), p.y)


func clear_target() -> void:
	target = {}
	route = PackedVector3Array()


## Sin destino elegido, el GPS sugiere la mision principal.
func _auto_target() -> void:
	if not target.is_empty() and target.kind != "mission":
		return
	if story and story.on or road and road.on:
		return
	var h := Life.missions.hint(focus())
	if h.is_empty():
		clear_target()
	else:
		var igual: bool = target.get("name", "") == h.name and target.get("kind", "") == "mission"
		if not igual or target.pos.distance_to(h.out) > 1.0:
			set_target(h.name, h.out, "mission")


func graph_of(w: String) -> StreetGraph: return _own[0] if w == "" else ShibGraph.of(ShibuyaPlan.wards[w])


## Camino entre dos puntos cualesquiera del pais: calles, rutas y, si hace falta, la autopista.
func find_route(a: Vector3, b: Vector3) -> PackedVector3Array:
	var za := zone_of(a)
	var zb := zone_of(b)
	var on_a := ViaPlan.on(a) or ViaPlan.on_isle(a)
	var on_b := ViaPlan.on(b) or ViaPlan.on_isle(b)
	if not on_a and not on_b:
		if za == zb and za != "pais" and (za == "" or ShibuyaPlan.wards[za].is_open()):
			return graph_of(za).route(a, b)
		if za != "pais" and zb != "pais" and za != "" and zb != "" and not ShibuyaPlan.is_far(za) and not ShibuyaPlan.is_far(zb):
			return PaisGps._por_calles(a, za, b, zb, self)
	if zb == "" and (za == "" or on_a):      # de este lado del mar: por el puente
		var n := ViaPlan.near(a)
		if on_a and not on_b and ViaPlan.on(a) and not n.is_empty() and n.id == "puente" and n.side < 0.0:      # ya va por la mano que lleva
			var o := ViaPlan._part("puente", n.u, 0.0)
			o.append_array(graph_of("").route(ViaPlan.CITY, b))
			return o
		if not (ViaPlan.on(a) and not n.is_empty() and n.id != "puente") and not (ViaPlan.on(b) and ViaPlan.near(b).get("id", "puente") != "puente"):
			var o := ViaPlan.to_hub(a, graph_of)
			o.append_array(ViaPlan.from_hub(b, graph_of))
			return o
	return PaisGps.route(a, za, b, zb, self)


## De un barrio de Tokio a otro por las avenidas que los unen.
func _across(a: Vector3, b: Vector3, za: String, zb: String) -> PackedVector3Array:
	const ROW := ["akihabara", "shibuya", "tokio"]
	var i := ROW.find(za)
	var to := ROW.find(zb)
	var out := PackedVector3Array()
	var at := a
	while i != to:
		var next := i + signi(to - i)
		var best := PackedVector3Array()
		var bd := INF
		for l: PackedVector3Array in ShibuyaPlan.links(ROW[i], ROW[next]):
			var d := at.distance_to(l[0]) + l[l.size() - 1].distance_to(b)
			if d < bd:
				bd = d
				best = l
		out.append_array(graph_of(ROW[i]).route(at, best[0]))
		out.append_array(best)
		at = best[best.size() - 1]
		i = next
	out.append_array(graph_of(zb).route(at, b))
	return out


func _reroute(p: Vector3) -> void:
	var d := Vector2(target.pos.x - p.x, target.pos.z - p.z).length()
	if d < 7.0:
		if target.kind == "mission" and not target.get("ya", false):
			target["ya"] = true
			Life.notify("Llegaste: " + target.name, Life.missions.tracked().get("text", ""), "good")
			route = PackedVector3Array()
		elif target.kind == "user":
			Life.notify("Llegaste a destino", target.name, "good")
			clear_target()
			_auto_target()
		else:
			route = PackedVector3Array()
		return
	if route.size() > 1 and _ruta_de == target.pos and _ruta_zona == zone and p.distance_squared_to(_ruta_desde) < 9.0:      # quieto: el camino es el mismo
		return
	if _ruta_de == target.pos and _ruta_zona == zone and _ruta_sigue < 8 and p.distance_squared_to(_ruta_desde) < 22500.0:
		var r := recorta(route, p)      # va por el camino marcado: se le saca lo andado y no se busca de nuevo
		if r.size() > 1:
			_ruta_sigue += 1
			_ruta_desde = p
			route = r
			return
	_ruta_sigue = 0
	_ruta_de = target.pos
	_ruta_zona = zone
	_ruta_desde = p
	route = find_route(p, target.pos)


var _ruta_sigue := 0
## La misma ruta desde donde se esta ahora. Vacia si se aparto mas de 14 m: ahi hay que buscar otra.
static func recorta(r: PackedVector3Array, p: Vector3) -> PackedVector3Array:
	var mejor := 196.0
	var k := -1
	var en := Vector3.ZERO
	var largo := 0.0
	for i in range(1, r.size()):
		var a := r[i - 1]
		var b := r[i]
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		var d := q.distance_squared_to(Vector2(p.x, p.z))
		if d < mejor - 0.5:
			mejor = d
			k = i
			en = Vector3(q.x, lerpf(a.y, b.y, Vector2(a.x, a.z).distance_to(q) / maxf(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)), 0.01)), q.y)
		largo += a.distance_to(b)
		if largo > 260.0: break      # mas adelante el camino puede volver a pasar cerca
	if k < 0: return PackedVector3Array()
	var o := PackedVector3Array([p, en])
	o.append_array(r.slice(k))
	return o


var _ruta_de := Vector3.INF
var _ruta_desde := Vector3.INF
var _ruta_zona := ""


# ------------------------------------------------------------- acciones al alcance

func add_fixture(pos: Vector3, text: String, act: String, data := {}, r := 2.0) -> void:
	var k := Vector2i(floori(pos.x / 40.0), floori(pos.z / 40.0))
	if not fixtures.has(k):
		fixtures[k] = []
	fixtures[k].append({"pos": pos, "text": text, "act": act, "data": data, "r": r})


func _fixtures() -> void:
	var atm: Array = []
	for v: Dictionary in CityPlan.venues.values():
		if v.has("zone"):
			continue
		var o := CityPlan.side_dir(v.side)
		var lat := Vector3(-o.z, 0, o.x)
		if v.type in ["bank", "supermarket", "convenience", "hotel", "hospital"]:
			var p: Vector3 = v.front + lat * (float(v.w) * 0.5 - 0.8) + o * 0.36 + Vector3(0, 0.15, 0)
			atm.append(Transform3D(Basis(Vector3.UP, CityPlan.side_yaw(v.side) + PI), p))
			add_fixture(p + o * 0.7 + Vector3.UP, "Usar el cajero", "atm")
		if v.type == "gas":
			for q in 4:
				add_fixture(v.pumps + Vector3(-Lots.PUMP_X if q % 2 else Lots.PUMP_X, 1, -3.2 if q > 1 else 3.2), "Cargar combustible", "pump", {"venue": v.id}, 4.4)
			var c := CityPlan.center(CityPlan.block_at(v.center))
			for k in 3:
				add_fixture(c + Vector3(-28.6, 1, -10 + k * 5), "Cargar batería", "charger", {"venue": v.id}, 4.2)
			add_fixture(c + Lots.WASH + Vector3.UP, "Lavar el auto", "wash", {}, 5.0)
	var mm := Models.multi(Models.furn("atm"), atm)
	mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mm)
	for st: Dictionary in Transit.STOPS:
		add_fixture(st.pos + Vector3.UP, "Tomar el colectivo", "bus", {"stop": st.id}, 3.2)
	for id: String in LifeEvents.RACE_AT:
		add_fixture(LifeEvents.RACE_AT[id] + Vector3.UP, "Carrera: " + Life.data.races[id].name, "race", {"id": id}, 7.0)
	add_fixture(CityPlan.landmarks["Mirador de las Sierras"] + Vector3(0, Terrain.height(120, -1330) + 1.0, 0), "Contemplar la vista", "view", {}, 12.0)
	add_fixture(CityPlan.landmarks["Muelle"] + Vector3(0, 1.1, 122), "Contemplar el mar", "view", {}, 9.0)
	add_fixture(CityPlan.landmarks["Muelle"] + Vector3(3.4, 1.1, 100), "Pescar", "fishing", {}, 3.0)
	add_fixture(CityPlan.landmarks["Parada de taxis"] + Vector3.UP, "Pedir un taxi", "taxi_stop", {}, 5.0)
	for s: Array in sectors.spots:
		if s[0] == "sit":
			add_fixture(s[1] + Vector3.UP * 0.8, "Sentarse", "bench", {"pos": s[1], "yaw": s[2] + PI}, 1.3)
	for q: Array in sectors.spots:
		if q[0] == "talk":
			add_fixture(q[1] + Vector3.UP, "Comprar en el puesto", "stall", {}, 1.9)
	_flags()
	_event_props()
	ShibActs.fixtures(self)


## Escenario y puestos de los eventos en curso.
var _ev_nodes: Dictionary = {}
func _event_props() -> void:
	for id: String in LifeEvents.KINDS:
		var on: bool = Life.events.now(id) and LifeEvents.KINDS[id][1] != ""
		if on and not _ev_nodes.has(id):
			var n := Node3D.new()
			add_child(n)
			var at := Life.events.position(id)
			n.position = at + Vector3(0, 0.15, 0)
			for k in 3:
				var m := MeshInstance3D.new()
				m.mesh = Models.street("stage_event" if id == "festival" and k == 0 else "tent")
				n.add_child(m)
				m.position = Vector3(0, 0, -14) if id == "festival" and k == 0 else Vector3(-9 + k * 9.0, 0, -4.0 if id in ["festival", "market"] else 5.4)
			for k in 5:
				var r := RandomNumberGenerator.new()
				r.seed = hash([id, k])
				var h := Human.create(Look.random_look(r), true)
				n.add_child(h)
				h.position = Vector3(-6 + k * 3.0, 0, 1.5 + (k % 2) * 1.4)
				h.rotation.y = r.randf() * TAU
				h.play(["dance", "clap", "talk", "dance2", "listen"][k] if id == "festival" else ["talk", "listen", "idle2", "phone", "wait"][k])
			_ev_nodes[id] = n
		elif not on and _ev_nodes.has(id):
			_ev_nodes[id].queue_free()
			_ev_nodes.erase(id)


## Arcos de largada de las carreras del mundo.
func _flags() -> void:
	var b := MeshBuffer.new()
	for id: String in LifeEvents.RACE_AT:
		var p: Vector3 = LifeEvents.RACE_AT[id]
		for s in [-1, 1]:
			b.box(Transform3D(Basis.IDENTITY, p + Vector3(s * 1.6, 1.6, 0)), Vector3(0.12, 3.2, 0.12), Color(0.05, 0.05, 0.06))
		for k in 8:
			for j in 2:
				b.box(Transform3D(Basis.IDENTITY, p + Vector3(-1.4 + k * 0.4, 2.75 + j * 0.4, 0)), Vector3(0.4, 0.4, 0.05), Color(0.9, 0.9, 0.9) if (k + j) % 2 else Color(0.02, 0.02, 0.02))
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b})
	add_child(mi)


func _add_prompt(list: Array, t: Dictionary, d: float, pri: int) -> void:
	list.append({"text": t.text, "act": t.act, "data": t.get("data", {}), "pos": t.get("pos", Vector3.ZERO), "d": d, "pri": pri})


func _find() -> void:
	var o: Array = []
	var p := focus()
	if ui.blocked() or walker.busy() or actions.busy:
		prompts = []
		return
	if craft.piloting:
		craft.prompts(o, self)
	elif fleet.driving:
		var ex: Array = []
		story.prompts(ex, p, true)
		jobs.prompts(ex, p, true)
		for t: Dictionary in ex:
			_add_prompt(o, t, 0.0, 0)
		for t: Dictionary in _near_fixtures(p):
			if t.act in ["pump", "charger", "wash", "race", "meet"] or t.act == "road_race" and not road.on:
				_add_prompt(o, t, 1.0, 1)
		if fleet.uid != "job" and OwnGarage.at_door(p) and absf(fleet.driving.speed) < 4.0:
			_add_prompt(o, {"text": "Guardar en el garaje", "act": "store_car", "data": {"uid": fleet.uid}}, 0.0, 0)
		if fleet.can_leave():
			_add_prompt(o, {"text": "Bajar", "act": "leave_car"}, 0.0, 5 if o.is_empty() else 9)
	elif ride.on:
		var ex: Array = []
		ride.prompts(ex, p)
		for t: Dictionary in ex:
			_add_prompt(o, t, t.d, t.pri)
	elif net.duo.riding:
		_add_prompt(o, {"text": "Bajar", "act": "net", "data": {"do": "off"}}, 0.0, 0)
	elif net.duo.holding:
		_add_prompt(o, {"text": "Soltar la mano", "act": "net", "data": {"do": "let_go"}}, 0.0, 0)
	elif walker.mode == Walker.Mode.POSE:
		_add_prompt(o, {"text": "Levantarse" if not net.share.bed.is_empty() or not doing.on() or doing.d.get("seat", false) else "Terminar", "act": "stand"}, 0.0, 0)
		if tele.here() and net.share.bed.is_empty() and tele.nearest(p).global_position.distance_to(p) < 6.5:
			_add_prompt(o, {"text": "Control remoto", "act": "tele"}, 0.0, 1)
			if tele.on():
				_add_prompt(o, {"text": "Pantalla completa", "act": "tele_full"}, 0.0, 2)
	else:
		var ex: Array = []
		story.prompts(ex, p, false)
		jobs.prompts(ex, p, false)
		pets.prompts(ex, p)
		kids.prompts(ex, p)
		campus.prompts(ex, p)
		courier.prompts(ex, p)
		if net.duo.led:
			ex.append({"text": "Soltar la mano", "act": "net", "data": {"do": "let_go"}, "pos": p, "d": 1.2, "pri": 3})
		craft.prompts(ex, self)
		ride.prompts(ex, p)
		net.prompts(ex, p)
		for t: Dictionary in ex:
			_add_prompt(o, t, t.get("d", 0.0), t.get("pri", 0))
		var fw := Basis(Vector3.UP, cam.yaw) * Vector3.FORWARD
		for it: Interior in [insides.current()] + _houses_near(p):
			if it == null:
				continue
			for t: Dictionary in it.things:
				var d: Vector3 = t.pos - (p + Vector3.UP)
				if absf(d.y) > 1.7:
					continue
				d.y = 0
				if d.length() < t.r + 0.25:
					if t.act == "talk" and not is_instance_valid(t.data.node):
						continue
					var home: bool = CityPlan.properties.has(it.id)
					if home and not Life.estate.has_key(it.id) and t.act not in ["leave"]:
						continue
					_add_prompt(o, t, d.length() - d.normalized().dot(fw) * 0.7, 2)
		for t: Dictionary in _near_fixtures(p):
			if t.act in ["wash", "race", "meet", "road_race"] and p.distance_to(t.pos) > 4.0:
				continue
			_add_prompt(o, t, p.distance_to(t.pos), 3)
		for id: String in fleet.cars:
			var v: Vehicle = fleet.cars[id]
			var l := v.global_transform.affine_inverse() * p
			var out := Vector2(maxf(absf(l.x) - v.config.size.x * 0.5, 0), maxf(absf(l.z) - v.config.size.z * 0.5, 0)).length()
			if out < 1.5 and absf(l.y) < 2.0 and insides.at == "":
				_add_prompt(o, {"text": "Subir a " + v.config.display_name, "act": "enter_car", "data": {"uid": id}, "pos": v.global_position}, out, 1)
				if id != "job" and l.z > v.config.size.z * 0.4:
					_add_prompt(o, {"text": "Abrir el baúl", "act": "trunk", "data": {"uid": id}, "pos": v.global_position}, out - 0.5, 1)
		for id: String in _ev_nodes:
			if Life.events.position(id).distance_to(p) < 9.0:
				_add_prompt(o, {"text": "Participar: " + LifeEvents.KINDS[id][0], "act": "event", "data": {"id": id}, "pos": p}, 2.0, 3)
		if insides.at == "":
			for q: Dictionary in CityPlan.locales_cerca(p, 3.0):
				if q.type != "lobby" and q.out.distance_squared_to(p) < 9.0 and not CityPlan.open_now(q, Life.hour()):
					_add_prompt(o, {"text": "%s · cerrado" % q.name, "act": "closed", "data": {"id": q.id}, "pos": q.out}, q.out.distance_to(p), 3)
			_loose_cars(o, p)
			var k := crowd.near(p)
			if k and k.h:
				_add_prompt(o, {"text": "Hablar", "act": "talk", "data": {"npc": "", "node": k.h, "walk": k}, "pos": k.pos}, k.pos.distance_to(p) + 0.6, 4)
			for pr: Dictionary in CityPlan.viviendas_cerca(p, 64.0):
				var id: String = pr.id
				if pr.kind != "house" or pr.entry.distance_squared_to(p) > 81.0:
					continue
				if Life.estate.has_key(id) and Life.estate.empty_lot(id):
					_add_prompt(o, {"text": "Construir mi casa", "act": "build_home", "data": {"id": id}, "pos": pr.entry}, 2.0, 7)
				elif pr.entry.distance_to(p) < 4.5 and not Life.estate.mine(id):
					_add_prompt(o, {"text": "Ver ficha: " + pr.name, "act": "property", "data": {"id": id}, "pos": pr.entry}, 2.0, 4)
				elif Life.estate.has_key(id) and int(Life.estate.spec(id)[3]) > 0:
					_add_prompt(o, {"text": "Garaje de la casa", "act": "home_garage", "data": {"id": id}, "pos": pr.entry}, 5.0, 5)
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pri + a.d * 0.8 < b.pri + b.d * 0.8)
	var seen := {}
	prompts = []
	for e: Dictionary in o:
		if not seen.has(e.text) and prompts.size() < 3:
			seen[e.text] = true
			prompts.append(e)


## Autos ajenos al alcance: los del transito que van despacio y los estacionados.
func _loose_cars(o: Array, p: Vector3) -> void:
	if net.duo.holding or net.duo.led or jobs.active() and fleet.cars.has("job") and fleet.borrowed_why == "job" or net.share._borrowed.size():
		return
	for l: Array in [traffic.list, via.traffic.list]:
		for c: Dictionary in l:
			if c.xf.origin.distance_squared_to(p) > 64.0 or c.v > 5.0 or c.has("gone") or c.len > 9.0 or c.has("free") and c.free.v.length() > 1.5:
				continue
			var q: Vector3 = c.xf.affine_inverse() * p
			var out := Vector2(maxf(absf(q.x) - c.w * 0.5, 0), maxf(absf(q.z) - c.len * 0.5, 0)).length()
			if out < 2.4 and absf(q.y) < 2.0:
				_add_prompt(o, {"text": "Robar " + VehicleRegistry.config(c.m).display_name, "act": "steal_car", "data": {"car": c, "list": l}, "pos": c.xf.origin}, out + 0.8, 3)
	var cs := calles()
	for i in cs.parked.size():
		var e: Array = cs.parked[i]
		if e[1].origin.distance_squared_to(p) < 16.0:
			_add_prompt(o, {"text": "Robar " + VehicleRegistry.config(e[0]).display_name, "act": "steal_car", "data": {"parked": i, "at": e[1].origin}, "pos": e[1].origin}, e[1].origin.distance_to(p) - 1.0, 3)


func _houses_near(p: Vector3) -> Array:
	var o := []
	if insides.at == "" or insides.houses.has(insides.at):
		for id: String in insides.vivas:
			if insides.houses.has(id) and id != insides.at and insides.houses[id].is_live() and p.distance_squared_to(insides.houses[id].global_position) < 900.0:
				o.append(insides.houses[id])
	return o


func _near_fixtures(p: Vector3) -> Array:
	var o := []
	if insides.at != "":
		return o
	var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for t: Dictionary in fixtures.get(c + Vector2i(dx, dz), []):
				if absf(t.pos.y - p.y) < 3.0 and Vector2(t.pos.x - p.x, t.pos.z - p.z).length() < t.r:
					o.append(t)
	return o


func use_prompt(i := 0) -> void:
	if i < prompts.size() and not ui.blocked():
		var t: Dictionary = prompts[i]
		prompts = []
		_find_t = 0.35
		Haptics.pulse(8, 0.3)
		actions.run(t.act, t.data, t.pos)


# ------------------------------------------------------------- sucesos

func _on_enter(v: Vehicle) -> void:
	playa_hora.retira(fleet.uid)
	walker.hide_away(true)
	car_cam.attach(v)
	if not v.has_meta("cam"):
		v.set_meta("cam", true)
		v.impact.connect(func(s: float, at: Vector3, _n: Vector3) -> void:
			if v == fleet.driving and s > 1.6 and traffic.bump(at, v._prev_velocity, s, v.config.mass) and s > 4.0 and SaveSystem.setting("fines"):
				Life.bank.bill("Multa por choque", 45.0))
	car_cam.current = true
	post.camera = car_cam
	post.target = v
	post.car_size = v.config.size
	ui.set_mode("car")


## Estacionar en las zonas centricas se paga de 8 a 20 h con parquimetro automatico.
func _meter(v: Vehicle) -> void:
	var c := Life.garage.car(fleet.uid) if fleet.uid != "job" else {}
	var h := Life.hour()
	if Life.free_mode() or v == null or h < 8.0 or h >= 20.0 or not CityPlan.in_city(v.global_position) or not CityPlan.district_at(v.global_position) in ["Núcleo", "Centro", "Distrito Neón"]:
		return
	if c.is_empty() or int(c.get("meter", -1)) == Life.day():
		return
	if Life.bank.can(4.0):
		Life.bank.pay(4.0, "Parquímetro")
		c["meter"] = Life.day()
		Life.notify("Parquímetro pagado", "¥600 por todo el día en zona céntrica.")
	elif SaveSystem.setting("fines"):
		c["meter"] = Life.day()
		Life.bank.bill("Multa por estacionar", 35.0)
		Life.notify("Multa por estacionar", "No te alcanzó para el parquímetro.", "bad")


func _on_exit(_v: Vehicle) -> void:
	cam.current = true
	post.camera = cam
	post.sun = sky.sun
	post.target = walker
	post.car_size = Vector3(0.6, 1.8, 0.6)
	ui.set_mode("foot")


func leave_car(force := false) -> bool:
	var parked := fleet.driving
	if parked and not force and fleet.can_leave():
		_meter(parked)
		playa_hora.deja(fleet.uid, parked)
	var p := fleet.leave(force)
	if not p.is_finite():
		return false
	walker.hide_away(false)
	walker.place(p, walker.facing)
	cam.behind()
	return true


## Daño de un disparo o un golpe ajeno: al auto si va manejando, y si no a la persona.
func hurt_me(k: float, from: Vector3, in_car := false) -> void:
	if safe_t > 0.0 or not in_car and powers.blocks(from):
		return
	if powers.kit() != "":      # quien tiene poderes aguanta mucho mas
		k *= Powers.HARD
	if in_car and fleet.driving:
		var c := fleet.rec()
		c.body = maxf(4.0, float(c.body) - k * 0.8)
		if float(c.body) <= 9.0:
			combat._light(fleet.driving, Combat.FUSE)
		AudioManager.at(self, "golpe_metal", fleet.driving.global_position, -4.0)
		return
	Haptics.pulse(30, 0.8)
	ui.hud.pain(from)
	if Life.needs.on():
		Life.needs.hurt(k, "Te hirieron.")
	else:
		_pain += k
		if _pain > 100.0:
			_pain = 0.0
			_on_fainted("Te hirieron.")


var _pain := 0.0                  ## golpes acumulados cuando las necesidades estan apagadas
func on_pedestrian_hit(sp: float, dead := false) -> void:
	if sp > 5.5:      # un roce a paso de hombre no es para llamar a la policia
		heat.crime("kill" if dead else "hit", focus())
	Life.add_rep(-6.0 if dead else -3.0 if sp > 5.5 else -1.0)
	Life.needs.add("stress", 10.0)
	fleet.smooth = maxf(0.0, fleet.smooth - 0.5)
	Life.notify("Atropellaste a alguien", "No sobrevivió. Tu reputación bajó mucho." if dead else "Se va a recuperar, pero tu reputación bajó.", "bad")
	if SaveSystem.setting("fines"):
		Life.bank.bill("Multa de tránsito", 60.0 + sp * 6.0)


func _on_fainted(why: String) -> void:
	if _busy_faint:
		return
	if story.on and echoes.fighting:      # en la historia no hay hospital: se vuelve a intentar
		story.fell()
		return
	_busy_faint = true
	await ui.fade(func() -> void:
		ui.close()
		jobs.abort("")
		if fleet.driving:
			leave_car(true)
		if craft.piloting:
			craft.leave(true)
		walker.stand()
		if insides.is_flat():
			insides.leave_flat()
		heat.clear()
		_pain = 0.0
		var cost := Life.needs.hospital()
		var v: Dictionary = CityPlan.refuge(focus(), ["hospital", "clinic", "pharmacy"])
		var salud: bool = v.type in ["hospital", "clinic"]
		teleport(v.out + Vector3.UP * 0.2, CityPlan.venue_yaw(v))
		Life.notify(v.name if salud else "Puesto de salud", "%s Te atendieron%s%s." % [why, "" if salud else " junto a " + String(v.name), " por " + Life.money(cost) if cost > 0.0 else ""], "warn"), 1.2)
	_busy_faint = false


## Traslado con todo cargado alrededor.
func teleport(p: Vector3, yaw := 0.0) -> void:
	ride.drop()
	extras.clear()
	safe_t = 2.5
	if insides.is_flat():
		insides.leave_flat()
	insides.at = ""
	_load_around(p)
	walker.stand()
	walker.place(p, yaw)
	cam.behind()
	on_place("", "")
	Life.s.inside = ""
	traffic.clear_near(p, 25.0)
	traffic.prime(p)
	crowd.prime(p)


## Autopista nacional: llega manejando a otra ciudad, por la calle que entra desde afuera.
func drive_to(z: String) -> void:
	var v := fleet.driving
	if v == null or jobs.active() or road.on:
		Life.notify("Subite a un vehículo primero", "Para ir por la autopista nacional hay que estar al volante.", "warn")
		return
	var toll := Life.yen(2400.0) + TrainRide.fare(zone, z) * 0.4
	if not Life.bank.pay(toll, "Peaje a " + TrainRide.name_of(z)):
		return
	ui.close()
	await ui.fade(func() -> void:
		v.linear_velocity = Vector3.ZERO
		var at := Vector3(0, 0.6, -112.0)
		var yaw := 0.0
		if z != "":
			ShibuyaPlan.use(z)
			var w: Ward = ShibuyaPlan.wards[z]
			var best := -INF
			at = w.arrival()
			for e: Array in w.exits():
				var s := float(w.streets[e[3]].w) - (e[0] as Vector3).distance_to(w.arrival()) * 0.002
				if s > best:
					best = s
					at = e[0]
					yaw = atan2(-e[2].x, -e[2].z)
		_load_around(at)
		var xf := Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.6) if z != "" else fleet.street_spot(Transit.TRAIN)
		fleet.place(v, xf)
		cam.behind()
		traffic.clear_near(at, 40.0)
		traffic.prime(at)
		crowd.prime(at)
		Life.advance(140.0)
		sky.snap(Life.hour(), Life.weather()), 1.0)
	Life.notify("Llegaste a " + TrainRide.name_of(z), "ETC · peaje %s" % Life.money(toll), "good")


func pause_world(on: bool) -> void:
	get_tree().paused = on
