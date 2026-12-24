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
var _trains: Array = []                ## [MultiMesh de cabezas, MultiMesh de coches, sentido, desfase]
var _tracks: Array = []                ## {pts, len, from}: vias elevadas del barrio
var _roar: AudioStreamPlayer3D
var _screens: Array = []


## `w` puede ser el mundo abierto o la escena de la carrera: solo hace falta con `life`.
func build(w: Node3D, life := true) -> void:
	begin(w, life)
	work(INF)


var ward: Ward
var done := false
var _todo: Array[Callable] = []
var _files: Array = []


## Prepara el armado: `work` lo va haciendo.
func begin(w: Node3D, life := true) -> void:
	world = w
	ward = ShibuyaPlan.cur
	name = "Zona" + ward.id.capitalize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	map = Shibuya.new()
	map.ward = ward
	add_child(map)
	_files = map.files()
	for f: String in _files:
		ResourceLoader.load_threaded_request(f, "", false, ResourceLoader.CACHE_MODE_REUSE)
	_todo.assign([map.prepare])
	for i in 4:
		_todo.append(map.raise.bind(i, 4))
	_todo.append_array([func() -> void: graph = ShibGraph.of(ward), func() -> void:
		street = ShibStreet.new()
		add_child(street)
		street.build(), _signals, _wires, _rail, _shop_fronts, _limits, func() -> void:
		marks = ShibMarks.new()
		add_child(marks)
		marks.setup(ward), func() -> void:
		folk = ShibFolk.new()
		add_child(folk)
		folk.setup(graph)])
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
		crowd.setup(world)])


## Avanza el armado durante `ms` milisegundos como mucho (un paso puede pasarse). Devuelve si ya termino.
func work(ms: float) -> bool:
	if done:
		return true
	if ms != INF:      # lo pesado lo lee otro hilo: hasta que no este, no se traba el juego esperandolo
		for f: String in _files:
			if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty():
		_todo.pop_front().call()
		if (Time.get_ticks_usec() - t0) / 1000.0 > ms:
			break
	done = _todo.is_empty()
	return done


## Paredes invisibles en el borde de lo que se puede recorrer.
func _limits() -> void:
	var r: Array = ShibuyaPlan.data.play
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var w: float = r[2] - r[0]
	var d: float = r[3] - r[1]
	var m := Vector3((r[0] + r[2]) * 0.5, 40, (r[1] + r[3]) * 0.5)
	for q: Array in [[Vector3(-w * 0.5 - 2, 0, 0), Vector3(4, 120, d + 8)], [Vector3(w * 0.5 + 2, 0, 0), Vector3(4, 120, d + 8)], [Vector3(0, 0, -d * 0.5 - 2), Vector3(w + 8, 120, 4)], [Vector3(0, 0, d * 0.5 + 2), Vector3(w + 8, 120, 4)]]:
		var s := BoxShape3D.new()
		s.size = q[1]
		var c := CollisionShape3D.new()
		c.shape = s
		c.position = ShibuyaPlan.ORIGIN + m + q[0]
		b.add_child(c)
	add_child(b)
	if ViaPlan.ARMS.has(ward.id) and not ward.info.gate.is_empty():      # por aca se entra y se sale: se corre la pared al costado de la boca
		var g := ViaPlan.gate(ward.id)
		for c: CollisionShape3D in b.get_children():
			var s: BoxShape3D = c.shape
			var on_x: bool = s.size.x < 5.0
			var hit: bool = absf(c.position.x - g[0].x) < 40.0 if on_x else absf(c.position.z - g[0].z) < 40.0
			if not hit:
				continue
			var half: float = (g[2] as float) + 1.6
			var mid: float = g[0].z if on_x else g[0].x
			var lo: float = (c.position.z - s.size.z * 0.5) if on_x else (c.position.x - s.size.x * 0.5)
			var hi: float = (c.position.z + s.size.z * 0.5) if on_x else (c.position.x + s.size.x * 0.5)
			for e: Array in [[lo, mid - half], [mid + half, hi]]:
				var q := CollisionShape3D.new()
				q.shape = BoxShape3D.new()
				q.shape.size = Vector3(s.size.x, s.size.y, e[1] - e[0]) if on_x else Vector3(e[1] - e[0], s.size.y, s.size.z)
				q.position = Vector3(c.position.x, c.position.y, (e[0] + e[1]) * 0.5) if on_x else Vector3((e[0] + e[1]) * 0.5, c.position.y, c.position.z)
				b.add_child(q)
			c.queue_free()
			break


func set_active(on: bool) -> void:
	if on:
		map.light()
	else:
		CityGlow.town()
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# --------------------------------------------------------------- semaforos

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
	for w: Array in ShibuyaPlan.data.wires:
		var k := Vector2i((p[int(w[0])] / 120.0).floor().x, (p[int(w[0])] / 120.0).floor().z)
		if not by.has(k):
			by[k] = []
		by[k].append(w)
	for k: Vector2i in by:
		var n := MeshInstance3D.new()
		n.mesh = ShibKit.wires(p, by[k])
		n.position = ShibuyaPlan.ORIGIN
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 230.0
		add_child(n)


# --------------------------------------------------------------- trenes

const SPEED := 13.5
const EVERY := 64.0            ## segundos entre trenes de un mismo sentido
const HIDE := 60.0             ## Shibuya: al sur de aca la via corre dentro de la estacion

## Las vias elevadas del barrio, con sus pilares, y dos trenes por via.
func _rail() -> void:
	for r: Dictionary in ward.data.get("rails", []):
		var pts := ShibKit.track(r.p)
		var t := {"pts": pts, "len": StreetGraph.length(pts), "from": 14.0 if not r.piers else 0.0}
		_tracks.append(t)
		var a := 1
		while not r.piers and a < pts.size() and pts[a].z > HIDE + 20.0:
			a += 1
		while a < pts.size() - 1:
			var z := mini(a + 28, pts.size() - 1)
			var n := MeshInstance3D.new()
			n.mesh = ShibKit.viaduct(pts, a, z, float(r.deep), r.piers)
			n.position = ward.origin
			add_child(n)
			a = z
		if r.piers:
			_piers(pts, float(r.deep))
		var bb := AABB(pts[0], Vector3.ZERO)
		for q in pts:
			bb = bb.expand(q)
		for s in 2:
			var h := _many(ShibKit.train_car(true), [Transform3D.IDENTITY, Transform3D.IDENTITY], [], 0.0)
			var c := _many(ShibKit.train_car(false), Skyway._ident(ShibKit.CARS - 2), [], 0.0)
			for n: MultiMeshInstance3D in [h, c]:
				n.custom_aabb = AABB(ward.origin + bb.position, bb.size).grow(14.0)
			_trains.append([h.multimesh, c.multimesh, s, (s * 0.47 + _tracks.size() * 0.23) * EVERY, t])
	if _tracks.is_empty():
		return
	_roar = AudioStreamPlayer3D.new()
	_roar.bus = "Ambient"
	_roar.stream = AudioManager.sound("roll", true)
	_roar.unit_size = 14.0
	_roar.max_distance = 170.0
	_roar.volume_db = -80.0
	add_child(_roar)


## Pilares de a pares cada veinte metros. Donde caerian sobre la calzada no se ponen: la via cruza de un salto.
func _piers(pts: PackedVector3Array, deep: float) -> void:
	var b := MeshBuffer.new()
	var body := StaticBody3D.new()
	var tone := Color(0.40, 0.40, 0.405)
	for i in range(2, pts.size() - 2, 2):
		var p := pts[i] + ward.origin
		var f := ((pts[i + 1] - pts[i - 1]) * Vector3(1, 0, 1)).normalized()
		var r := Vector3(-f.z, 0, f.x)
		var g := ward.height(p.x, p.z)
		var top := p.y - deep
		if top - g < 1.0:
			continue
		var legs := 0
		for s: float in [-3.7, 3.7]:
			var q := p + r * s
			if ward.inside(q) and (ward.surface(Vector3(q.x, 0, q.z)) == "asphalt" or ward.surface(Vector3(q.x, 0, q.z) + r * signf(s) * 1.2) == "asphalt" or ward.on_crossing(q, 1.0)):
				continue
			legs += 1
			var h := top - g + 1.5
			b.box(Transform3D(Basis(r, Vector3.UP, -f), Vector3(q.x, top - h * 0.5, q.z)), Vector3(1.3, h, 1.5), tone)
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = Vector3(1.3, h, 1.5)
			c.transform = Transform3D(Basis(r, Vector3.UP, -f), Vector3(q.x, top - h * 0.5, q.z))
			body.add_child(c)
		if legs > 0:
			b.box(Transform3D(Basis(r, Vector3.UP, -f), Vector3(p.x, top - 0.55, p.z)), Vector3(9.4, 1.2, 1.7), tone.darkened(0.1), true)
	add_child(body)
	if not b.empty():
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b})
		add_child(n)


## Punto de la via a `u` metros de su comienzo, con la curva repartida entre los tramos.
func _on_track(k: Dictionary, u: float, side: float) -> Transform3D:
	var pts: PackedVector3Array = k.pts
	var f := clampf(u / float(k.len), 0.0, 0.9999) * (pts.size() - 1)
	var i := int(f)
	var a := pts[i]
	var b := pts[i + 1]
	var d := (b - a).normalized()
	var r := Vector3(-d.z, 0, d.x).normalized()
	return Transform3D(Basis.looking_at(d, Vector3.UP), a.lerp(b, f - i) + r * side + Vector3.DOWN * 0.12 + ward.origin)


func _move_trains(t: float, p: Vector3) -> void:
	if _trains.is_empty():
		return
	var near := INF
	var at := Vector3.ZERO
	var long := ShibKit.CAR_L * ShibKit.CARS
	for e: Array in _trains:
		var k: Dictionary = e[4]
		var far: float = k.len
		var u: float = fposmod((t + e[3]) * SPEED, maxf(EVERY * SPEED, far + long))
		var south: bool = e[2] == 1
		for i in ShibKit.CARS:
			var v: float = u - (i + 0.5) * ShibKit.CAR_L
			var w := far - v if south else v
			var x := _on_track(k, w, 2.28 if south else -2.28)      # tambien los trenes van por la izquierda
			var back := i == ShibKit.CARS - 1
			if south != back:
				x.basis = x.basis.rotated(Vector3.UP, PI)
			if v < 0.0 or v > far or w < float(k.from):
				x.origin.y = -300.0
			if i == 0 or back:
				e[0].set_instance_transform(0 if i == 0 else 1, x)
			else:
				e[1].set_instance_transform(i - 1, x)
			var d := x.origin.distance_to(p)
			if d < near:
				near = d
				at = x.origin
	_roar.global_position = at if near < 400.0 else p
	_roar.volume_db = -80.0 if near > 165.0 else -3.0
	if near < 170.0 and not _roar.playing:
		_roar.play()
	elif near > 190.0 and _roar.playing:
		_roar.stop()


# --------------------------------------------------------------- frentes de los locales

func _shop_fronts() -> void:
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var body := StaticBody3D.new()
	add_child(body)
	for v: Dictionary in ShibuyaPlan.data.venues:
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
func on_hour() -> void: world_hour(Life.hour())
func world_hour(h: float) -> void:
	for v: Dictionary in ShibuyaPlan.data.venues:
		var e: Array = _front["%s_%d" % [map.ward.info.ids[0], int(v.cel)]]
		var c := _fronts.get_instance_custom_data(e[0])
		c.g = float(CityPlan.is_open(ShibuyaPlan.TYPE.get(v.tema, v.tipo), h) or v.tipo == "lobby")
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


func tower_solid(_b: int, on: bool) -> void: map.body.collision_layer = 1 if on else 0
func wet(w: float) -> void: map.wet(w)


# --------------------------------------------------------------- bucle

func load_around(p: Vector3) -> void:
	map.update(p, true)
	street.build_now(p)


## `t`: reloj de los semaforos. `p`: donde esta el jugador.
func tick(dt: float, t: float, p: Vector3, rain: float) -> void:
	map.update(p)
	var cam := get_viewport().get_camera_3d()
	map.sight(cam.global_position if cam else p)
	folk.tick(dt, t, p, rain)
	_move_trains(t, p)
	ShibKit.signal_material().set_shader_parameter("clock", t)
