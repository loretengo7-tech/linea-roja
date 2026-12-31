class_name ShibZone
extends Node3D
## Un barrio de Tokio funcionando: junta el barrio, su mobiliario, el transito, la gente, los semaforos y los trenes.
## Se arma la primera vez que se viaja, de a pasos si hace falta (mientras se maneja por el tunel). Mientras se esta aca, el mundo
## abierto usa estas calles, este transito y esta gente en lugar de los de la ciudad.

var world: Node3D
var map: Shibuya
var graph: ShibGraph
var street: ShibStreet
var traffic: ShibTraffic
var crowd: ShibCrowd
var folk: ShibFolk
var marks: ShibMarks
var building_bodies: Dictionary = {}
var _fronts: MultiMesh
var _front: Dictionary = {}            ## local -> [indice, transform, forma]
var _screens: Array = []


## `w` puede ser el mundo abierto o la escena de la carrera: solo hace falta con `life`.
func build(w: Node3D, life := true) -> void:
	begin(w, life)
	work(INF)


var ward: Ward
var paseadores: Paseadores
var obras: Obras
var goteo: Goteo
var done := false
var unido := false                    ## es parte del pais: alrededor esta el campo, no un horizonte de utileria
var aside := false                    ## se arma como barrio de al lado
var _todo: Array[Callable] = []
var _files: Array = []
var _air := Pausa.new()
var _going := false
var _ask := -1                       ## cuadro en que se empieza a leer: antes se termina de soltar el lugar anterior
var _got: Array = []                  ## lo ya leido, mientras se arma
static var _kept: Dictionary = {}      ## los tres barrios unidos quedan leidos para cruzar de uno a otro sin esperas


## Prepara el armado: `work` lo va haciendo.
func begin(w: Node3D, life := true) -> void:
	world = w
	ward = ShibuyaPlan.cur
	name = "Zona" + ward.id.capitalize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	map = Shibuya.new()
	map.ward = ward
	map.aside = aside
	map.unido = life
	add_child(map)
	_files = map.files() + Playa.archivos(ward.id) + Oclusores.files(ward.id) + ShibFolk.files() + Models.hojas()
	_ask = Engine.get_process_frames() + 2
	_todo.assign([map.prepare.bind(_air)])
	if Playa.hay(ward.id): _todo.append(func() -> void: Playa.quita_muro(ward.id, map.pack.parts))
	_todo.append(map.raise.bind(0, 1, _air))
	if Playa.hay(ward.id):
		_todo.append(func() -> void:
			var pl := Playa.new()
			add_child(pl)
			pl.armar(ward))
	_todo.append(func() -> void: map.add_child(Oclusores.de(ward.id, map.pack)))
	_todo.append(Models.arma_hojas.bind(_air))
	unido = life
	_todo.append_array([func() -> void: graph = ShibGraph.of(ward), ward.warm.bind(_air), func() -> void:
		street = ShibStreet.new()
		add_child(street)
		await street.build(_air), _signals, _altas, _wires, _rail, _shop_fronts, _limits, func() -> void:
		marks = NatureMarks.new() if ShibuyaPlan.is_far(ward.id) else ShibMarks.new()
		add_child(marks)
		await marks.setup(ward, _air)
		if not Obras.sitios(ward.id).is_empty():
			obras = Obras.new()
			add_child(obras)
			obras.arma(ward)
		goteo = Goteo.new()
		add_child(goteo)
		goteo.poner(ShibuyaPlan.data), func() -> void:
		folk = ShibFolk.new()
		add_child(folk)
		await folk.setup(graph, _air)])
	if not life:
		return
	_todo.append_array([func() -> void:
		traffic = ShibTraffic.new()
		traffic.graph = graph
		add_child(traffic)
		traffic.setup(world), func() -> void:
		crowd = ShibCrowd.new()
		crowd.graph = graph
		add_child(crowd)
		crowd.setup(world), func() -> void:
		paseadores = Paseadores.new()
		add_child(paseadores)
		paseadores.setup(ward, graph)])


## Avanza el armado durante `ms` milisegundos como mucho (un paso puede pasarse). Devuelve si ya termino.
func work(ms: float) -> bool:
	if done:
		return true
	if _ask >= 0:
		if ms != INF and Engine.get_process_frames() < _ask:
			return false
		_ask = -1
		for f: String in _files:
			ResourceLoader.load_threaded_request(f, "", false, ResourceLoader.CACHE_MODE_REUSE)
	if ms != INF:      # lo pesado lo lee otro hilo: hasta que no este, no se traba el juego esperandolo
		for f: String in _files:
			if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
	_collect()
	var t0 := Time.get_ticks_usec()
	var was := ShibuyaPlan.cur
	ShibuyaPlan.cur = ward      # se puede armar mientras se esta en el barrio de al lado
	_air.hasta = t0 + int(ms * 1000.0) if ms != INF else 0x7FFFFFFFFFFFFFFF
	if _going:
		_air.sigue.emit()
	else:
		_going = true
		_run()
	ShibuyaPlan.cur = was
	if done:
		if not ShibuyaPlan.is_far(ward.id):
			_kept[ward.id] = _got
		_got = []
	return done


## Los pasos, uno detras de otro. Se queda esperando cuando se acaba el tiempo del cuadro, tambien en medio de un paso.
func _run() -> void:
	while not _todo.is_empty():
		if _air.corto():
			await _air.sigue
		await _todo.pop_front().call()
	done = true


## Retira lo pedido al otro hilo. Lo que se pide y no se retira queda en memoria para siempre: cada ciudad visitada sumaba 55 MB.
func _collect() -> void:
	for f: String in _files:
		_got.append(ResourceLoader.load_threaded_get(f))
	_files = []


func _exit_tree() -> void:
	if _ask < 0:
		_collect()


## De viaje a un lugar lejano, los barrios de Tokio se sueltan.
static func forget() -> void:
	_kept = {}


## Paredes invisibles en el borde de lo que se puede recorrer.
func _limits() -> void:
	var r: Array = ShibuyaPlan.data.play
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var wall := func(x0: float, z0: float, x1: float, z1: float, t: float) -> void:
		var s := BoxShape3D.new()
		s.size = Vector3(x1 - x0 + t, 120.0, z1 - z0 + t)
		var c := CollisionShape3D.new()
		c.shape = s
		c.position = ward.origin + Vector3((x0 + x1) * 0.5, 40.0, (z0 + z1) * 0.5)
		b.add_child(c)
	for k: String in ["n", "s"]:
		if unido and (ShibuyaPlan.is_far(ward.id) or ward.id == "akihabara" and k == "n" or ward.id == "tokio" and k == "s"):      # da al campo
			continue
		# se abren donde pasa la avenida que lleva al barrio de al lado
		var z: float = float(r[1]) - 2.0 if k == "n" else float(r[3]) + 2.0
		var x: float = float(r[0]) - 2.0
		for a: Array in ward.data.get("abre", []):
			if a[0] == k:
				wall.call(x, z, float(a[1]) - 2.0, z, 4.0)
				x = float(a[2]) + 2.0
		wall.call(x, z, float(r[2]) + 2.0, z, 4.0)
	for x: float in [float(r[0]) - 2.0, float(r[2]) + 2.0] if not unido else []:
		wall.call(x, float(r[1]) - 2.0, x, float(r[3]) + 2.0, 4.0)
	for m: Array in ward.data.get("muros", []):
		wall.call(m[0], m[1], m[2], m[3], 0.6)
	add_child(b)


func set_active(on: bool) -> void:
	if on:
		map.light()
	else:
		CityGlow.town()
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for n: Node3D in [traffic, crowd, folk, paseadores]:
		if n:
			n.visible = true
			n.process_mode = Node.PROCESS_MODE_INHERIT


## Queda a la vista como barrio de al lado: calles, edificios y mobiliario, sin gente ni autos propios.
func set_aside() -> void:
	map.light_aside()
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT      # apagado del todo tambien perderia el piso y las paredes
	for n: Node3D in [traffic, crowd, folk, paseadores]:
		if n == traffic and world.zone == "pais":      # desde la ruta se ven los autos del lugar
			continue
		if n:
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED


# --------------------------------------------------------------- semaforos

var _cabezales: Array = []       ## [lugar de las luces, ciclo], para los reflejos en el piso

var _pia: CruceSonoro
## Luces rojas de los edificios altos y el pitido de los cruces.
func _altas() -> void:
	var o := ward.origin
	var b := Balizas.nodo(Balizas.de(ward.id))
	if b:
		add_child(b)
		b.position = o
	_pia = CruceSonoro.new()
	_pia.graph = graph
	add_child(_pia)


func _signals() -> void:
	var by: Array = [[[], []], [[], []]]
	var walk: Array = [[], []]
	for s: Array in ShibuyaPlan.data.signals:
		var o := Vector3(cos(s[2]), 0, sin(s[2]))
		var f := -o
		var r := Vector3(-f.z, 0, f.x)
		var at := ShibuyaPlan.at(s[0], s[1], 0.14)
		var wide := int(float(s[5]) > 6.3)
		by[wide][0].append(Transform3D(Basis(r, Vector3.UP, -f), at))
		by[wide][1].append(graph.lamp(int(s[3]), int(s[4])))
		_cabezales.append([at + r * (7.5 if wide else 3.6) + Vector3(0, ShibKit.ARM_Y, 0), by[wide][1].back(), -f])
	# Un poste en cada punta de las sendas de los cruces con semaforo, mirando a quien viene de enfrente
	for c: Array in ShibuyaPlan.data.cross:
		if not graph.lit.has(int(c[5])):
			continue
		var a := Vector2(c[0], c[1])
		var z := Vector2(c[2], c[3])
		var d := (z - a).normalized()
		for e: Array in [[a, d], [z, -d]]:
			var side := Vector2(-e[1].y, e[1].x) * (float(c[4]) * 0.5 + 0.35)
			var p: Vector2 = e[0] - e[1] * 0.7 + side
			walk[0].append(Transform3D(Basis(Vector3.UP, atan2(e[1].x, e[1].y)), ShibuyaPlan.at(p.x, p.y, 0.14)))
			walk[1].append(graph.lamp(int(c[5]), 0))
	for i in 2:
		_many(ShibKit.signal_mesh(i == 1), by[i][0], by[i][1], 260.0)
	_many(ShibKit.walk_mesh(), walk[0], walk[1], 110.0)


func _many(m: Mesh, xf: Array, custom: Array, reach := 0.0, colors: Array = []) -> MultiMeshInstance3D:
	var n := Models.multi(m, xf, colors, custom)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(n)
	return n


func _wires() -> void:
	var l: Array = ShibuyaPlan.data.props.pole
	var p := PackedVector3Array()
	for i in range(0, l.size(), 4):
		p.append(ShibuyaPlan.at(l[i], l[i + 1]) - ShibuyaPlan.ORIGIN)
	# Por cuadras: cada tramo se descarta cuando no se ve
	var by := {}
	var tapados := {}
	var malos := {}
	for i in ShibuyaPlan.data.get("tapados", {}).get("wires", []): tapados[int(i)] = true
	for i in ShibuyaPlan.data.get("tapados", {}).get("pole", []): malos[int(i)] = true
	var num := -1
	for w: Array in ShibuyaPlan.data.wires:
		num += 1
		if tapados.has(num): continue
		if _air.corto(): await _air.sigue
		var q := int(w[0]) * 4
		var r := int(w[1]) * 4
		if ShibStreet.cruza_via(l[q], l[q + 1], l[r], l[r + 1]):
			continue
		var k := Vector2i((p[int(w[0])] / 120.0).floor().x, (p[int(w[0])] / 120.0).floor().z)
		if not by.has(k):
			by[k] = []
		by[k].append(w)
	var baj := {}      # de cada poste a las paredes de las casas: [poste, x, alto, z]
	for w: Array in ShibuyaPlan.data.get("bajadas", []):
		if malos.has(int(w[0])) or ShibStreet.bajo_via(l[int(w[0]) * 4], l[int(w[0]) * 4 + 1]):
			continue
		var k := Vector2i((p[int(w[0])] / 120.0).floor().x, (p[int(w[0])] / 120.0).floor().z)
		if not baj.has(k):
			baj[k] = []
		baj[k].append([w[0], w[1], float(w[3]) + ShibuyaPlan.cur.origin.y - ShibuyaPlan.ORIGIN.y, w[2]])
		if not by.has(k):
			by[k] = []
	for k: Vector2i in by:
		if _air.corto(): await _air.sigue
		var n := MeshInstance3D.new()
		n.mesh = ShibKit.wires(p, by[k], baj.get(k, []), ShibuyaPlan.ORIGIN)
		n.position = ShibuyaPlan.ORIGIN
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 230.0
		add_child(n)


# --------------------------------------------------------------- trenes

const HIDE := 60.0             ## Shibuya: al sur de aca la via corre dentro de la estacion
var rail: RailLine

## Las vias elevadas del barrio, con sus pilares, los trenes y la estacion.
func _rail() -> void:
	if ShibuyaPlan.is_far(ward.id):
		return
	rail = RailLine.new()
	add_child(rail)
	await rail.setup(ward.origin, ward.data.get("rails", []), ward, RailLine.STATIONS[ward.id], _air)


# --------------------------------------------------------------- frentes de los locales

func _shop_fronts() -> void:
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var body := StaticBody3D.new()
	add_child(body)
	for v: Dictionary in ShibuyaPlan.data.venues:
		if _air.corto(): await _air.sigue
		var o := Vector3(v.ox, 0, v.oz)
		var id := "%s_%d" % [map.ward.info.ids[0], int(v.cel)]
		var w := float(v.w)
		var t := Transform3D(Basis(Vector3(o.z, 0, -o.x) * w, Vector3.UP * 4.36, o), ShibuyaPlan.ORIGIN + Vector3(v.x, v.y, v.z) - o * 0.12)
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(w, 4.36, 0.2)
		s.transform = Transform3D(Basis(Vector3(o.z, 0, -o.x), Vector3.UP, o), t.origin + Vector3.UP * 2.18)
		body.add_child(s)
		_front[id] = [xf.size(), t, s]
		xf.append(t)
		col.append(Color(String(v.color)).srgb_to_linear())
		cus.append(Color(ShibKit.sight({"type": ShibuyaPlan.TYPE.get(v.tema, v.tipo), "raw": v}), 1.0, float(int(v.cel) * 37 % 100) / 100.0, 0.0))
	_fronts = _many(ShibKit.front_mesh(), xf, cus, 0.0, col).multimesh
	world_hour(Life.hour() if Life.active else 21.0)


## Muestra u oculta el frente simulado de un local (se oculta cuando su interior esta armado).
func set_front(id: String, on: bool) -> void:
	if not _front.has(id):
		return
	var e: Array = _front[id]
	(e[2] as CollisionShape3D).set_deferred("disabled", not on)
	_fronts.set_instance_transform(e[0], e[1] if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), (e[1] as Transform3D).origin - Vector3.UP * 60.0))


## Persianas: cada local abre y cierra con su horario.
## Lunes, miercoles y viernes pasa el camion a las nueve: la vereda queda limpia hasta que a la noche vuelven a sacar las bolsas.
static func recogida(dia: int, h: float) -> bool: return dia in [0, 2, 4] and h >= 9.0 and h < 19.0


func on_hour() -> void:
	world_hour(Life.hour())
	if obras: obras.dia(Life.day() - Life.START_DAY)
func world_hour(h: float) -> void:
	(ShibStreet.luz_maquina().surface_get_material(0) as ShaderMaterial).set_shader_parameter("humedad", 1.0 if Life.active and Life.season() == 2 else 0.0)
	Models.aires(Models.aires_a(Life.season() if Life.active else 2, h))
	if goteo: goteo.hora(Life.season() if Life.active else 0, Models.aires_a(Life.season() if Life.active else 2, h))
	if street and street.field: street.field.guardar("roji_basura", Life.active and recogida(Life.weekday(), h))
	for v: Dictionary in ward.data.venues:
		var id := "%s_%d" % [map.ward.info.ids[0], int(v.cel)]
		var e: Array = _front[id]
		var c := _fronts.get_instance_custom_data(e[0])
		c.g = float(CityPlan.open_now(CityPlan.venues[id], h) or v.tipo == "lobby")
		_fronts.set_instance_custom_data(e[0], c)


func open_facade(b: int, xf := Transform3D.IDENTITY, lo := Vector3.ZERO, hi := Vector3.ZERO) -> void: map.open_facade(b, xf, lo, hi)
## Murmullo de la gente: crece con la cantidad de personas alrededor.
var _voices: AudioStreamPlayer
func murmur(p: Vector3, outside: bool) -> void:
	if _voices == null:
		_voices = AudioStreamPlayer.new()
		_voices.stream = AudioManager.sound("amb_crowd", true)
		_voices.bus = "Ambient"
		_voices.volume_db = -60.0
		add_child(_voices)
		_voices.play()
	var k := clampf(folk.count_near(p, 26.0) / 45.0, 0.0, 1.0) if outside else 0.0
	_voices.volume_db = lerpf(_voices.volume_db, lerpf(-34.0, -15.0, sqrt(k)) if k > 0.0 else -60.0, 0.25)


func tower_solid(_b: int, on: bool) -> void: map.set_solid(on)
func wet(w: float) -> void:
	_moja = w
	map.wet(w)
	if street and street.field:      # cuando llueve entran la ropa, y la sacan de nuevo cuando la calle se seca
		if w > 0.3: street.field.guardar("roji_ropa", true)
		elif w < 0.08: street.field.guardar("roji_ropa", false)


# --------------------------------------------------------------- bucle

var noche := 0.0                 ## la pone quien maneja el cielo
var _moja := 0.0
var _reflejo: ReflejoPiso

## Luces sueltas que se reflejan en la calle: [lugar, color, tamaño].
func _brillos(ojo: Vector3, t: float) -> Array:
	var o: Array = []
	for s: Array in _cabezales:
		if (s[0] as Vector3).distance_squared_to(ojo) < 3600.0 and (ojo - s[0]).dot(s[2]) > 0.0:
			var c: Color = s[1]
			var u := fposmod(t + c.g, maxf(c.r, 1.0))
			o.append([s[0], (Color(0.05, 1.6, 1.0) if u < c.b else Color(1.8, 0.8, 0.05) if u < c.b + 1.6 else Color(1.9, 0.08, 0.05)) * Corriente.en(s[0]), 0.30])
	if noche > 0.25:
		if street:
			for l: Array in street.lamps(ojo): o.append([l[1], Color(1.5, 1.05, 0.65) * noche * Corriente.en(l[1]), 0.42])
		if traffic:
			for c: Dictionary in traffic.list:
				if not c.has("xf") or (c.xf as Transform3D).origin.distance_squared_to(ojo) > 3600.0: continue
				var x: Transform3D = c.xf
				var va := (ojo - x.origin).dot(-x.basis.z) > 0.0
				for l: float in [-0.62, 0.62]:
					o.append([x * Vector3(l, 0.68, (-0.5 if va else 0.5) * float(c.len)), (Color(1.7, 1.6, 1.4) if va else Color(1.4, 0.05, 0.03)) * noche, 0.24])
	return o


func load_around(p: Vector3) -> void:
	street.build_now(p)


## `t`: reloj de los semaforos. `p`: donde esta el jugador.
func tick(dt: float, t: float, p: Vector3, rain: float) -> void:
	var cam := get_viewport().get_camera_3d()
	map.sight(cam.global_position if cam else p)
	folk.tick(dt, t, p, rain)
	if paseadores: paseadores.tick(dt, p, rain)
	if obras: obras.tick(dt, p, rain)
	if _pia: _pia.tick(dt, t, cam.global_position if cam else p, Life.hour() if Life.active else 12.0)
	if rail:
		rail.move(t, p)
	ShibKit.signal_material().set_shader_parameter("clock", t)
	if _reflejo == null:
		_reflejo = ReflejoPiso.new()
		_reflejo.setup(map)
		add_child(_reflejo)
	var ojo := cam.global_position if cam else p
	_reflejo.tick(dt, ojo, _moja, noche, _brillos.bind(ojo, t))
