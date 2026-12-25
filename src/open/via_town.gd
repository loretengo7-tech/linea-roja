class_name ViaTown
extends Node3D
## Hoshimi-cho (星見町): pueblito japones al sur de la isla. Casas, calles angostas, locales, paso a nivel con su trencito, santuario y costanera con cerezos.
## Las mallas y el plano salen de tools/pueblito_plano.py; aca se arma, se mueve el tren y se puebla cuando hay alguien cerca.

const O := Vector3(1800, ViaPlan.IY, 804)       ## origen del plano
const STOP := Vector3(1802.0, ViaPlan.IY + 0.2, 906.5)
const DIR := "res://assets/anime/pueblo/"
const RAIL_Z := 8.0
const MOUTHS := [-77.0, 105.0]                  ## bocas de los tuneles
const HALT := -26.0                             ## centro del andencito
const NEAR := 210.0                             ## desde aca hay gente, gatos y tren

## Veredas del plano con la forma que espera la multitud (ShibFolk).
class Paths extends ShibGraph:
	var pts: Array = []
	func _build() -> void:
		for s: Array in ViaTown.plan().sendas:
			pts.append(O + Vector3(s[0], s[1] + 0.02, s[2]))
			ped.append(Vector2(pts[-1].x, pts[-1].z))
			hub.append(0.0)
			var w := PackedInt32Array()
			for j: float in s[3]:
				w.append_array([int(j), -1])
			ways.append(w)
	func spot(i: int) -> Vector3: return pts[i]
	func loc(p: Vector3) -> Vector2: return Vector2(p.x, p.z)
	func cross_node(_c: int) -> int: return 0

static var _plan: Dictionary = {}
static func plan() -> Dictionary:
	if _plan.is_empty():
		_plan = JSON.parse_string(FileAccess.get_file_as_string(DIR + "hoshimi.json"))
	return _plan


var lamps := PackedVector3Array()
var folk: ShibFolk
var _cats: Array = []
var _train: Array[MeshInstance3D] = []
var _arms: Array[Node3D] = []
var _gate: Array[CollisionShape3D] = []
var _down := 0.0                                ## barrera: 0 arriba, 1 abajo
var _u := 0.0                                   ## recorrido del tren
var _v := 0.0
var _wait := 14.0
var _way := 1
var _stopped := false
var _bell := 0.0
var _clock := 0.0


## Geometria y choques: puede correr en otro hilo.
func build(via: Expressway) -> void:
	name = "Hoshimi"
	position = O
	var d := plan()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for b: Array in d.solidos:
		Models.box_shape(body, Vector3(b[3], b[4], b[5]), Transform3D(Basis(Vector3.UP, b[6]), Vector3(b[0], b[1] + b[4] * 0.5, b[2])))
	Models.pueblo("vagon")
	var r := (load(DIR + "hoshimi.glb") as PackedScene).instantiate()
	for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var far := String(n.name).begins_with("l_")
		var m := MeshInstance3D.new()
		m.mesh = n.mesh
		m.material_override = Models.pueblo_mat
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		m.visibility_range_begin = 105.0 if far else 0.0
		m.visibility_range_end = 900.0 if far else 105.0
		add_child(m)
	r.free()
	if Warm.stop:
		return
	for e: Array in d.modelos:
		var m := MeshInstance3D.new()
		m.mesh = Models.pueblo(e[0])
		m.position = Vector3(e[1], -0.80 if e[0] == "callecita" else 0.0, e[2])
		m.rotation.y = e[3]
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.visibility_range_end = 190.0
		add_child(m)
	var by := {}
	for t: Array in d.arboles:
		if not by.has(t[0]):
			by[t[0]] = []
		by[t[0]].append(Transform3D(Basis(Vector3.UP, fposmod(t[1] * 1.7, TAU)).scaled(Vector3.ONE * t[3]), Vector3(t[1], 0.0, t[2])))
		if not String(t[0]).begins_with("bush"):
			Models.box_shape(body, Vector3(0.4, 3.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(t[1], 1.5, t[2])))
	for id: String in by:
		for far in 2:
			var n := Models.multi(Models.tree(id)[far], by[id])
			n.visibility_range_begin = 110.0 * far
			n.visibility_range_end = 700.0 if far else 110.0
			if far:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	for l: Array in d.luces:
		lamps.append(O + Vector3(l[0], l[1], l[2]))
	var xf: Array = []
	for e: Array in d.expendedoras:
		xf.append(Transform3D(Basis(Vector3.UP, e[2]), Vector3(e[0], 0, e[1])))
		Models.box_shape(body, Vector3(1.2, 1.9, 0.9), xf[-1] * Transform3D(Basis.IDENTITY, Vector3.UP * 0.95))
	var v := Models.multi(Models.pueblo("expendedora"), xf)
	v.visibility_range_end = 90.0
	add_child(v)
	for i in d.cochera.size():      # dos kei en la cochera
		var id: String = ["koto_kei", "hako_kei"][i]
		var f := TrafficKit.info(id)
		var t := Transform3D(Basis(Vector3.UP, PI * i), O * 0.0 + Vector3(d.cochera[i][0], 0.012, d.cochera[i][1]))
		var c := Models.multi(TrafficKit.mesh(id), [t], [TrafficKit.paint(6 + i * 2)])
		c.visibility_range_end = 120.0
		add_child(c)
		Models.box_shape(body, Vector3(f.W, f.H, f.L), Transform3D(t.basis, t.origin + Vector3.UP * float(f.H) * 0.5))
	for e: Array in d.pisadas:      # "alto" pintado antes de cada esquina
		var l := Label3D.new()
		l.text = "止\nま\nれ"
		l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
		l.font_size = 96
		l.pixel_size = 0.0085
		l.line_spacing = -18.0
		l.outline_size = 0
		l.modulate = Color(0.92, 0.92, 0.90, 0.85)
		l.double_sided = false
		l.visibility_range_end = 60.0
		l.transform = Transform3D(Basis(Vector3.UP, e[3]) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(e[1], 0.03, e[2]))
		add_child(l)
	_rail(body)
	for q: Array in [["星見町  ·  Hoshimi-chō", Vector3(0, 5.9, 1.10), PI, 0.8], ["またね  ·  Volvé pronto", Vector3(0, 5.9, 1.30), 0.0, 0.7], ["星見駅  ·  Hoshimi", Vector3(HALT - 9.5, 2.82, 14.03), PI, 0.17], ["星見駅  ·  Hoshimi", Vector3(HALT + 9.5, 2.82, 14.03), PI, 0.17]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
		l.font_size = 72
		l.pixel_size = 0.0125 * q[3]
		l.double_sided = false
		l.modulate = Color("fff6e0") if q[3] > 0.5 else Color("26302c")
		l.outline_size = 14 if q[3] > 0.5 else 0
		l.outline_modulate = Color("7a2a20")
		l.visibility_range_end = 160.0 if q[3] > 0.5 else 40.0
		l.position = q[1]
		l.rotation.y = q[2]
		add_child(l)


func _rail(body: StaticBody3D) -> void:
	var m := Models.pueblo_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("recorte", 1.0)
	m.set_shader_parameter("entre", Vector2(O.x + MOUTHS[0], O.x + MOUTHS[1]))
	for i in 2:
		var c := MeshInstance3D.new()
		c.mesh = Models.pueblo("vagon")
		c.material_override = m
		c.position = Vector3(-400, 0.12, RAIL_Z)
		c.visibility_range_end = 260.0
		c.visible = false
		add_child(c)
		_train.append(c)
	for i in 2:
		var p: Array = plan().plumas[i]
		var a := MeshInstance3D.new()
		a.mesh = Models.pueblo("pluma")
		a.position = Vector3(p[0] + (0.5 if i == 0 else -0.5), 1.0, p[1])
		a.rotation.y = 0.0 if i == 0 else PI
		a.visibility_range_end = 120.0
		add_child(a)
		_arms.append(a)
		_gate.append(Models.box_shape(body, Vector3(4.6, 1.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(-0.9 if i == 0 else 0.9, 0.7, p[1]))))
		_gate[i].disabled = true
	_pose()


func _pose() -> void:
	for a in _arms:
		a.rotation.z = lerpf(1.45, 0.0, smoothstep(0.0, 1.0, _down))
	for i in 2:
		_train[i].position.x = _u + (6.7 if i == 0 else -6.7)


func fixtures(w: OpenWorld) -> void:
	var d := plan()
	var at := func(p: Array, y := 1.0) -> Vector3: return O + Vector3(p[0], y, p[1])
	w.add_fixture(at.call(d.altar), "Rezar en el altar (¥150)", "shrine", {}, 2.4)
	w.add_fixture(at.call(d.torii), "Foto bajo el torii", "mark_photo", {"n": "el torii"}, 2.6)
	w.add_fixture(O + Vector3(1.5, 1.0, 115.5), "Mirar el mar", "view", {}, 4.0)
	w.add_fixture(O + Vector3(d.modelos[2][1], 1.6, d.modelos[2][2] - 2.0), "Foto en el puentecito", "mark_photo", {"n": "el puentecito"}, 1.6)
	for i in d.expendedoras.size():
		var e: Array = d.expendedoras[i]
		var k: int = i % ShibActs.VEND.size()
		w.add_fixture(O + Vector3(e[0] + sin(e[2]) * 0.9, 1.0, e[1] + cos(e[2]) * 0.9), ShibActs.VEND[k][0], "vend_jp", {"k": k}, 1.3)
	for b: Array in d.bancos:
		var p := O + Vector3(b[0], 0.0, b[1])
		w.add_fixture(p + Vector3.UP * 0.8, "Sentarse", "bench", {"pos": p, "yaw": b[2] + PI}, 1.3)
	w.add_fixture(O + Vector3(9.4, 1.0, 50.2), "Izakaya Inakaya", "shop", {"type": "fastfood", "name": "Izakaya Inakaya", "stock": ["yakitori", "karaage", "onigiri", "sake", "beer", "tea"], "eat": true}, 2.2)
	w.add_fixture(O + Vector3(19.6, 1.0, 49.0), "Panadería Hoshi", "shop", {"type": "fastfood", "name": "Panadería Hoshi", "stock": ["melonpan", "cake", "sandwich", "latte", "matcha", "water"], "eat": true}, 2.2)


## Bucle, solo con el jugador cerca.
func tick(p: Vector3, dt: float, w: OpenWorld) -> void:
	var q := p - O
	var dist := Vector2(maxf(absf(q.x - 14.0) - 98.0, 0.0), maxf(absf(q.z - 59.0) - 59.0, 0.0)).length()
	if dist > NEAR:
		if folk and folk.visible:
			folk.visible = false
			for c: Node3D in _cats:
				c.visible = false
				c.process_mode = Node.PROCESS_MODE_DISABLED
		return
	_clock += dt
	_people(p, dt, w)
	_run(dt, p, w)


func _people(p: Vector3, dt: float, w: OpenWorld) -> void:
	if folk == null:
		folk = ShibFolk.new()
		folk.top_level = true
		add_child(folk)
		folk.setup(Paths.new())
		folk.cap = [16, 26, 38, 50][GraphicsSettings.level]
		folk.prime(p, w.sky.state.get("rain", 0.0))
		for i in mini(plan().gatos.size(), 2 + GraphicsSettings.level):
			var g: Array = plan().gatos[i]
			var c := PetModel.create("cat", PetModel.BREEDS.cat.keys()[i % PetModel.BREEDS.cat.size()])
			c.position = Vector3(g[0], 0.0, g[1])
			c.rotation.y = g[2]
			add_child(c)
			_cats.append(c)
	if not folk.visible:
		folk.visible = true
		folk.prime(p, w.sky.state.get("rain", 0.0))
	folk.tick(dt, _clock, p, w.sky.state.get("rain", 0.0))
	var car: Vehicle = w.fleet.driving
	folk.part(w.walker.global_position if car == null else Vector3(p.x, -99, p.z), w.net.duo.partner_at(), car, car.config.size if car else Vector3.ZERO)
	for c: Node3D in _cats:
		var on: bool = c.global_position.distance_squared_to(p) < 2500.0
		c.visible = on
		c.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## El trencito: sale de un tunel, para en el anden, cruza la calle y se va. Si hay algo en la via, espera.
func _run(dt: float, p: Vector3, w: OpenWorld) -> void:
	var moving := _wait <= 0.0
	if not moving:
		_wait -= dt
		if _wait <= 0.0 and not _stopped:      # arranca un viaje nuevo
			_u = MOUTHS[0] - 16.0 if _way > 0 else MOUTHS[1] + 16.0
			_v = 9.0
			for c in _train:
				c.visible = true
	# Barrera: baja si el tren viene hacia el cruce o esta encima
	var ahead := -_u * _way
	var risk := moving and ahead < (62.0 if _way < 0 else 24.0) and ahead > -17.0 or not moving and _stopped and _wait < 6.0 and ahead > 0.0
	_down = move_toward(_down, 1.0 if risk else 0.0, dt / 2.6)
	for c in _gate:
		if c.disabled != (_down < 0.8):
			c.disabled = _down < 0.8
	Models.pueblo_mat.set_shader_parameter("aviso", 1.0 if risk or _down > 0.05 else 0.0)
	var near := absf(p.x - O.x) < 90.0 and absf(p.z - O.z - RAIL_Z) < 70.0
	if risk and near:
		_bell -= dt
		if _bell <= 0.0:
			_bell = 0.55
			AudioManager.at(self, "bell", O + Vector3(3.7, 3.0, 12.2), -8.0, 1.35, 60.0)
	if moving:
		var goal := 11.0
		if not _stopped:                        # frena para el anden
			var left := (HALT - _u) * _way
			if left > -0.5:
				goal = clampf(sqrt(maxf(left, 0.0) * 1.5), 0.25, 11.0)
			if absf(left) < 0.25:
				_stopped = true
				_wait = 11.0
				_v = 0.0
				if near:
					AudioManager.at(self, "bus_door", O + Vector3(HALT, 2.0, 10.0), -4.0, 1.1, 40.0)
		var nose := _u + 13.4 * _way
		for b in _bodies(p, w):
			var s: float = (b.x - O.x - nose) * _way
			if absf(b.z - O.z - RAIL_Z) < 2.3 and s > -27.0 and s < 16.0 and b.y < O.y + 3.0:
				goal = 0.0
				if _v > 2.0 and near and s > 0.0:
					AudioManager.at(self, "bus_door", O + Vector3(nose, 2.0, RAIL_Z), 0.0, 0.7, 60.0)
		_v = move_toward(_v, goal, dt * (30.0 if goal == 0.0 else 1.6 if goal > _v else 4.0))
		if _wait <= 0.0:
			_u += _v * _way * dt
		if _u * _way > (MOUTHS[1] if _way > 0 else -MOUTHS[0]) + 16.0:
			_way = -_way
			_stopped = false
			_wait = 40.0
			for c in _train:
				c.visible = false
	_pose()


func _bodies(p: Vector3, w: OpenWorld) -> Array:
	var o := [p]
	var f: Vector3 = w.net.duo.partner_at()
	if f.is_finite():
		o.append(f)
	return o
