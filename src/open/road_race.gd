class_name RoadRace
extends Node3D
## Carreras de punta a punta por el mundo abierto: de una ciudad a la otra, por la autopista y sin pantallas de carga.
## Corren rivales (RoadRival) y, si hay alguien conectado que acepta, tambien la otra persona. No hay pista: vale cualquier camino.

signal ended(place: int, won: bool)

## Carreras fijas: [nombre, largada, llegada, inscripcion, premios, rivales [[quien, modelo, habilidad, color]...], zona]
const LIST := {
	"bahia": ["Bahía Nocturna", "c:-6:200", "k:shibuya", 150, [2600, 1200, 500], [["zen", "kappa_6r", 0.80, ""], ["rei", "lexus_lc500", 0.76, "8a8f98"], ["tomo", "centella_coupe", 0.70, "2d4a34"]], "Ciudad → Shibuya"],
	"electrica": ["Corriente Alterna", "k:shibuya", "k:akihabara", 200, [3200, 1500, 600], [["kaito", "volta_ev", 0.80, "c9a227"], ["hana", "brisa_hatch", 0.74, "e07aa0"], ["rei", "bmw_m4", 0.84, "26262b"]], "Shibuya → Akihabara"],
	"torre": ["Subida a la Torre", "k:akihabara", "m:tokio:deck_up", 250, [3800, 1800, 700], [["hayate", "bmw_m4", 0.88, "101014"], ["kaito", "volta_ev", 0.82, "c9a227"], ["zen", "kappa_6r", 0.80, ""]], "Akihabara → Tokio"],
	"costera": ["Regreso a la Costa", "k:tokio", "c:-300:396", 300, [4600, 2200, 900], [["hayate", "bmw_m4", 0.92, "101014"], ["zen", "kappa_6r", 0.86, ""], ["rei", "amg_gt3", 0.88, "c9302c"]], "Tokio → Playa Coral"],
	"estrellas": ["Mano a mano con Hoshi", "c:-300:396", "k:akihabara", 350, [5200, 1200], [["hoshi", "yoru_1000", 0.94, ""]], "Playa Coral → Akihabara"],
}
const REACH := 16.0              ## a esta distancia de la llegada se da por terminada

var world: OpenWorld
var on := false
var id := ""
var to := Vector3.ZERO
var title := ""
var rivals: Array[RoadRival] = []
var order: Array = []            ## llegadas: [nombre, tiempo, si es del propio equipo]
var clock := 0.0
var count := 0.0                 ## cuenta regresiva
var mate := 0                    ## par que corre conmigo
var mate_left := INF
var place := 1
var total := 0
var _len := 1.0
var _left := 0.0
var _t := 0.0
var _net_t := 0.0
var _gate: Node3D
var _done := false
var _cost := 0.0
var _asked := {}


func setup(w: OpenWorld) -> void:
	world = w
	_gate = Node3D.new()
	add_child(_gate)
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = REACH * 0.55
	c.bottom_radius = REACH * 0.55
	c.height = 9.0
	c.cap_top = false
	c.cap_bottom = false
	m.mesh = c
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/marker.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = 4
	m.position.y = 4.5
	_gate.add_child(m)
	_gate.visible = false


static func start_of(k: String) -> Vector3: return LifeStory.place(LIST[k][1])


static func fixtures(w: OpenWorld) -> void:
	for k: String in LIST:
		w.add_fixture(start_of(k) + Vector3.UP, "Carrera: %s" % LIST[k][0], "road_race", {"id": k}, 7.0)


## Desde el lugar de largada, arriba de un vehiculo propio.
func enter(k: String) -> void:
	var l: Array = LIST[k]
	if on:
		return
	if world.fleet.driving == null:
		Life.notify("Vení manejando", "Esta carrera se larga con tu auto o tu moto.", "warn")
		return
	var opts := [["Correr contra %d rivales  ·  %s" % [l[5].size(), Life.money(l[3])], _pay_and_go.bind(k)]]
	for f: int in world.net.friends:
		opts.append(["Correr con " + world.net.friends[f].name, _invite.bind(k, f)])
	world.ui.choose(l[0], "%s. Vale cualquier camino. Premios: %s." % [l[6], ", ".join(PackedStringArray(l[4].map(func(x: float) -> String: return Life.money(x))))], opts)


func _pay_and_go(k: String) -> void:
	var l: Array = LIST[k]
	if not Life.bank.pay(l[3], "Inscripción: " + l[0]):
		Life.notify("No te alcanza", "La inscripción sale %s." % Life.money(l[3]), "bad")
		return
	_cost = l[3]
	begin(k, l[0], LifeStory.place(l[2]), l[5])


# ---------------------------------------------------------------- de a dos

func _invite(k: String, f: int) -> void:
	_ask.rpc_id(f, k)
	Life.notify("Invitación enviada", "Larga cuando %s acepte." % world.net.friends[f].name)


@rpc("any_peer", "reliable")
func _ask(k: String) -> void:
	var f := multiplayer.get_remote_sender_id()
	if not LIST.has(k) or not world.net.friends.has(f) or on:
		return
	_asked = {"k": k, "f": f}
	world.ui.choose("%s te desafía" % world.net.friends[f].name, "%s · %s. Subite a tu auto y aceptá: larga en cinco segundos." % [LIST[k][0], LIST[k][6]], [["Acepto", _accept]])


func _accept() -> void:
	if world.fleet.driving == null:
		Life.notify("Subite a un vehículo", "Y pedile que te invite otra vez.", "warn")
		return
	if _asked.is_empty() or not world.net.friends.has(_asked.f):
		return
	_go.rpc_id(_asked.f, _asked.k)
	_together(_asked.k, _asked.f)


@rpc("any_peer", "reliable")
func _go(k: String) -> void:
	var f := multiplayer.get_remote_sender_id()
	if LIST.has(k) and world.net.friends.has(f) and not on:
		_together(k, f)


func _together(k: String, f: int) -> void:
	var l: Array = LIST[k]
	if not Life.bank.pay(l[3], "Inscripción: " + l[0]):
		return
	_cost = l[3]
	mate = f
	begin(k, l[0], LifeStory.place(l[2]), l[5].slice(0, 2), 5.0)


@rpc("any_peer", "unreliable_ordered")
func _pos(left: float) -> void:
	if on and multiplayer.get_remote_sender_id() == mate and is_finite(left):
		mate_left = left


@rpc("any_peer", "reliable")
func _arrived(t: float) -> void:
	if on and multiplayer.get_remote_sender_id() == mate and is_finite(t):
		mate_left = 0.0
		order.append([world.net.friends[mate].name if world.net.friends.has(mate) else "Tu rival", t, false])
		world.ui.hud.toast("%s llegó" % order[-1][0], "Puesto %d" % order.size())


# ---------------------------------------------------------------- carrera

func begin(k: String, name_: String, goal: Vector3, list: Array, wait := 3.5) -> void:
	id = k
	title = name_
	to = goal
	on = true
	_done = false
	order = []
	clock = 0.0
	count = wait
	mate_left = INF
	place = 1
	var p := world.focus()
	var way := world.find_route(p, to)
	if way.is_empty() or way[way.size() - 1].distance_to(to) > 3.0:
		way.append(to)
	way.insert(0, p)
	_len = StreetGraph.length(way)
	_left = _len
	for i in list.size():
		var e: Array = list[i]
		var r := RoadRival.new()
		add_child(r)
		r.setup(world, Gente.LISTA.get(e[0], {}).get("name", Life.story.cast(e[0]).get("name", e[0])), Gente.look(e[0]) if Gente.LISTA.has(e[0]) else StoryRun.look_of(e[0]), e[1], float(e[2]), e[3])
		r.aim(way, [-2.6, 2.6, 0.0][i % 3])
		r.u = 6.0 + 6.5 * int(i / 2) + (3.0 if i % 2 == 0 else 0.0)
		r._pose(0.0, true)
		rivals.append(r)
	total = list.size() + 1 + (1 if mate else 0)
	world.set_target("Llegada: " + name_, to, "race")
	_gate.global_position = to
	_gate.visible = true
	world.traffic.clear_near(p, 45.0)


func quit(why := "") -> void:
	if on and why != "":
		Life.notify("Carrera abandonada", why, "bad")
	if on and not _done:
		_done = true
		ended.emit(total, false)
	_clear()


func _clear() -> void:
	on = false
	id = ""
	mate = 0
	_cost = 0.0
	_gate.visible = false
	for r: RoadRival in rivals:
		if is_instance_valid(r):
			var t := create_tween()
			t.tween_interval(8.0)
			t.tween_callback(r.queue_free)
	rivals = []
	if world.target.get("kind", "") == "race":
		world.clear_target()


func text() -> String:
	if count > 0.0:
		return "%s · larga en %d" % [title, ceili(count)]
	return "%s · puesto %d de %d" % [title, place, total]


func _process(dt: float) -> void:
	if not on or world == null:
		return
	if mate and not world.net.friends.has(mate):
		mate = 0
	if count > 0.0:
		var was := ceili(count)
		count -= dt
		if ceili(count) != was:
			AudioManager.ui("beep_high" if count <= 0.0 else "beep_low", -2.0)
			world.ui.hud.toast("¡YA!" if count <= 0.0 else str(ceili(count)), "" if count <= 0.0 else title)
			Haptics.pulse(20, 0.5)
		if world.fleet.driving and count > 0.0:
			world.fleet.driving.linear_velocity *= pow(0.02, dt)
		if count <= 0.0:
			for r: RoadRival in rivals:
				r.running = true
		return
	clock += dt
	_t -= dt
	var p := world.focus()
	if _t <= 0.0:      # cuanto falta por el camino del GPS
		_t = 0.5
		var l := StreetGraph.length(world.route) if world.route.size() > 1 else p.distance_to(to)
		_left = maxf(l, Vector2(p.x - to.x, p.z - to.z).length())
	place = 1
	for r: RoadRival in rivals:
		var was := r.finished
		r.drive(dt, _left - r.left())
		if r.finished and not was:
			order.append([r.who, clock, false])
			world.ui.hud.toast("%s llegó" % r.who, "Puesto %d" % order.size())
		if r.finished or r.left() < _left:
			place += 1
	if mate and mate_left < _left:
		place += 1
	_net_t -= dt
	if mate and _net_t <= 0.0:
		_net_t = 0.4
		_pos.rpc_id(mate, _left)
	var riding: bool = world.net.duo.riding != 0
	if world.fleet.driving == null and not riding and clock > 6.0 and Vector2(p.x - to.x, p.z - to.z).length() > REACH * 2.0:
		_walk += dt
		if _walk > 45.0:
			quit("Te bajaste del auto.")
			return
	else:
		_walk = 0.0
	if Vector2(p.x - to.x, p.z - to.z).length() < REACH and absf(p.y - to.y) < 8.0:
		_finish()


var _walk := 0.0
func _finish() -> void:
	_done = true
	order.append([Life.full_name(), clock, true])
	var pos := order.size()
	if mate:
		_arrived.rpc_id(mate, clock)
	AudioManager.ui("checkpoint", -2.0)
	Haptics.pulse(60, 0.8)
	if LIST.has(id) and _cost > 0.0:
		var l: Array = LIST[id]
		var prize: float = l[4][pos - 1] if pos <= l[4].size() else 0.0
		if prize > 0.0:
			Life.bank.earn(prize, "Carrera: " + l[0])
		Life.gain("racing", [60.0, 40.0, 28.0][pos - 1] if pos <= 3 else 14.0)
		Life.stat("races")
		if pos == 1:
			Life.stat("race_wins")
			Life.deed.emit("win", {})
		if pos <= 3:
			Life.deed.emit("podium", {})
		Life.deed.emit("race", {})
		var rec: Dictionary = Life.s.get_or_add("road", {})
		var best: float = float(rec.get(id, 0.0))
		var better := best <= 0.0 or clock < best
		if better:
			rec[id] = snappedf(clock, 0.01)
		Life.notify("%dº puesto" % pos, "%s · %s%s%s" % [l[0], stamp(clock), " · récord" if better else "", " · premio " + Life.money(prize) if prize > 0.0 else ""], "good" if pos <= 3 else "info")
	var won := pos == 1
	_clear()
	ended.emit(pos, won)


static func stamp(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]
