class_name PaisZona
extends ShibZone
## El campo como zona del mundo: siempre armado, sin locales ni semaforos. El terreno lo lleva PaisMundo (que se ve desde todas
## partes); aca esta el transito de las rutas y lo que el mundo le pide a cualquier barrio.

const CERCA := 260.0             ## a esta distancia del borde de un lugar andan los dos transitos


func armar(w: Node3D) -> void:
	world = w
	ward = ShibuyaPlan.wards.pais
	name = "ZonaPais"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	graph = ShibGraph.of(ward)
	street = PaisCalle.new()
	add_child(street)
	folk = PaisGente.new()
	add_child(folk)
	traffic = PaisTransito.new()
	traffic.graph = graph
	add_child(traffic)
	traffic.setup(world)
	crowd = PaisPeatones.new()
	crowd.graph = graph
	add_child(crowd)
	crowd.setup(world)
	done = true
	_ask = -1
	set_active(false)


func work(_ms: float) -> bool: return true
func _exit_tree() -> void: pass
func set_active(on: bool) -> void:
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	crowd.visible = on
	crowd.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	viva(on)
	if on:
		CityGlow.town()


## El transito de las rutas anda tambien cuando se esta en un lugar pero cerca de la salida.
func viva(on: bool) -> void:
	if traffic.enabled == on and traffic.visible == on:
		return
	traffic.enabled = on
	traffic.visible = on
	traffic.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if not on:
		traffic.list.clear()


func set_aside() -> void: pass
func on_hour() -> void: pass
func world_hour(_h: float) -> void: pass
func set_front(_id: String, _on: bool) -> void: pass
func open_facade(_b: int, _xf := Transform3D.IDENTITY, _lo := Vector3.ZERO, _hi := Vector3.ZERO) -> void: pass
func murmur(_p: Vector3, _outside: bool) -> void: pass
func tower_solid(_b: int, _on: bool) -> void: pass
func wet(_w: float) -> void: pass
func load_around(_p: Vector3) -> void: pass
func tick(_dt: float, _t: float, _p: Vector3, _rain: float) -> void: pass


class PaisCalle extends ShibStreet:
	func _init() -> void:
		field = InstanceField.new()
		add_child(field)
	func build(_air: Pausa = null) -> void: pass
	func build_now(_p: Vector3) -> void: pass
	func update(_p: Vector3, _now := false) -> void: pass
	func lamps(_p: Vector3) -> Array: return []


class PaisGente extends ShibFolk:
	func setup(_g: ShibGraph, _air: Pausa = null) -> void: pass
	func prime(_p: Vector3, _r := 0.0) -> void: pass
	func tick(_dt: float, _now: float, _p: Vector3, _rain: float) -> void: pass
	func part(_me: Vector3, _other: Vector3, _car: Node3D, _size := Vector3.ZERO) -> void: pass
	func count_near(_p: Vector3, _r: float) -> int: return 0
	func panic(_p: Vector3, _r: float) -> void: pass
	func apply_quality() -> void: pass


class PaisPeatones extends ShibCrowd:
	func wanted() -> int: return 0
	func _place(_k: Walk, _p: Vector3, _far: bool) -> bool: return false


## Autos en las rutas: menos y mas rapidos que en la calle. En las puntas pasan al transito del lugar, si esta cargado.
class PaisTransito extends ShibTraffic:
	const RUTA := 1.5

	func setup(w: Node3D) -> void:
		super(w)
		reach = 330.0

	func target_count() -> int: return ceili(super() * 0.55)

	func _somewhere(p: Vector3) -> Dictionary:
		for q in 14:
			var c := Vector2i(floori(p.x / 32.0) + _rng.randi_range(-10, 10), floori(p.z / 32.0) + _rng.randi_range(-10, 10))
			var l: PackedInt32Array = Pais._rc.get(c, PackedInt32Array())
			if l.is_empty():
				continue
			var i := l[_rng.randi() % l.size()]
			if Pais.pts[i].distance_to(p) > reach - 12.0:
				continue
			var e := Pais.indice_de(i)
			var d: Dictionary = graph.edges[e]
			var s := _rng.randi() % 2
			var a := graph.path(e, s, 0)
			var u := clampf(Pais.largo[i] - d.ini if s == 0 else a.len - (Pais.largo[i] - d.ini), 0.0, a.len - 2.0)
			return pone(_make(Vector2i.ZERO, Vector2i.ZERO, u), e, s, u)
		return {}

	func pone(c: Dictionary, e: int, s: int, u: float) -> Dictionary:
		c["e"] = e
		c["s"] = s
		c["k"] = 0
		c["p0"] = graph.path(e, s, 0)
		c.u = u
		c.limit = maxf(c.limit, Traffic.LIMIT * RUTA * _rng.randf_range(0.85, 1.12) * (0.8 if c.len > 7.0 else 1.0))
		_plan(c)
		return c

	## Llega por la autopista (`arm`) o por una salida del lugar de al lado (`nodo`: "lugar/salida").
	func llega(from: Dictionary, nodo: String) -> bool:
		if list.size() > 30:
			return false
		for i in Pais.nodos.size():
			if Pais.nodos[i][3] != nodo:
				continue
			var a: Array = graph.arms[i][_rng.randi() % graph.arms[i].size()]
			if ViaPlan.ARMS.has(nodo.get_slice("/", 0)):
				a = graph.arms[i].filter(func(q: Array) -> bool: return q[0] == ViaPlan.gate(nodo.get_slice("/", 0))[3])[0]
			var s := 1 - int(a[1])
			var c := _make(Vector2i.ZERO, Vector2i.ZERO, 0.0)
			for k in ["m", "len", "w", "h", "r", "roll", "who", "col", "dirt", "v", "xf"]:
				c[k] = from[k]
			c.erase("moto")      # la marca es del modelo que llega, no del que salio sorteado
			if TrafficKit.es_moto(c.m): c["moto"] = true
			var path := graph.path(a[0], s, 0)
			c["off"] = ShibGraph.along(path, 0.0).affine_inverse() * (from.xf as Transform3D)      # entra sin salto: se acomoda andando
			c["off_k"] = 1.0
			list.append(pone(c, a[0], s, 0.0))
			return true
		return false

	func _advance(c: Dictionary) -> void:
		var fin: bool = c.p1.is_empty() and c.u >= c.p0.len
		super(c)
		if not fin or not c.has("gone"):
			return
		var n := String(Pais.nodos[c.at][3])
		if n == "" or ViaPlan.ARMS.has(n.get_slice("/", 0)):
			return
		var z: ShibZone = world.lugar(n.get_slice("/", 0))
		if z:
			z.traffic.llega_de_afuera(c, n.get_slice("/", 1))
