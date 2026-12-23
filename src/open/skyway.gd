class_name Skyway
extends Node3D
## Vida aerea: autos voladores por corredores entre torres, drones de reparto y el monorriel.

var world: Node3D
var _lanes: Array = []        ## [origen, direccion, largo, altura]
var _cars: Array = []         ## [linea, u, velocidad, tipo]
var _mm: Array[MultiMesh] = []
var _buf: Array = []
var _drones: MultiMesh
var _drone: Array = []
var _planes: Array[Node3D] = []
var _t := 0.0


func setup(w: Node3D) -> void:
	world = w
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in range(3, 12):
		for s in [-1, 1]:
			_lanes.append([Vector3(CityPlan.X0 + i * 100 + s * 4.0, 0, 700.0 * s), Vector3(0, 0, -s), 1500.0, 34.0 + (i * 37 % 5) * 13.0 + (4 if s > 0 else 0)])
	for j in range(2, 8):
		for s in [-1, 1]:
			_lanes.append([Vector3(-950.0 * s, 0, CityPlan.Z0 + j * 100 + s * 4.0), Vector3(s, 0, 0), 1900.0, 44.0 + (j * 29 % 5) * 14.0 + (4 if s > 0 else 0)])
	for k in 84:
		var l := r.randi() % _lanes.size()
		_cars.append([l, r.randf() * _lanes[l][2], r.randf_range(19, 34), k % 2])
	for k in 2:      # los pares usan un modelo y los impares el otro
		var b := PackedFloat32Array()
		for i in 42:
			var f: Vector3 = _lanes[_cars[i * 2 + k][0]][1]
			var x := Basis(Vector3.UP, atan2(-f.x, -f.z))
			b.append_array([x.x.x, x.y.x, x.z.x, 0.0, x.x.y, x.y.y, x.z.y, 0.0, x.x.z, x.y.z, x.z.z, 0.0])
		_buf.append(b)
	for m in ["flyer_a", "flyer_b"]:
		var n := Models.multi(Models.craft(m), _ident(42))
		n.custom_aabb = AABB(Vector3(-1200, 0, -1200), Vector3(2400, 200, 2400))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_mm.append(n.multimesh)
	var d := Models.multi(Models.street("drone"), _ident(14))
	d.custom_aabb = AABB(Vector3(-900, 0, -900), Vector3(1800, 120, 1800))
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	_drones = d.multimesh
	for k in 14:
		_drone.append([Vector3(r.randf_range(-380, 420), r.randf_range(9, 26), r.randf_range(-280, 380)), r.randf() * TAU, r.randf_range(12, 40)])
	var mi := MeshInstance3D.new()       # Avion en aproximacion
	mi.mesh = Models.craft("airliner")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_planes.append(mi)


static func _ident(n: int) -> Array:
	var o := []
	for i in n:
		o.append(Transform3D.IDENTITY)
	return o


func _process(dt: float) -> void:
	if world == null or world.insides.at != "" and not world.insides.is_flat():
		return
	_t += dt
	# Solo cambia la posicion: se escribe en el buffer de cada modelo y se sube una vez
	var n: int = [44, 64, 84, 84][GraphicsSettings.level]
	for k in 2:
		_mm[k].visible_instance_count = n / 2
	for i in n:
		var e: Array = _cars[i]
		var l: Array = _lanes[e[0]]
		var u := fposmod(e[1] + e[2] * dt, l[2])
		e[1] = u
		var k := i & 1
		var o := (i >> 1) * 12
		_buf[k][o + 3] = l[0].x + l[1].x * u
		_buf[k][o + 7] = l[3] + sin(_t * 0.7 + u * 0.02) * 0.8
		_buf[k][o + 11] = l[0].z + l[1].z * u
	for k in 2:
		_mm[k].buffer = _buf[k]
	for i in _drone.size():
		var d: Array = _drone[i]
		var a: float = d[1] + _t * 6.0 / d[2]
		_drones.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a), d[0] + Vector3(cos(a) * d[2], sin(_t + i) * 1.2, sin(a) * d[2])))
	var u := fmod(_t, 90.0) / 34.0
	_planes[0].visible = u < 1.0
	if u < 1.0:
		var p := Vector3(1900, 210, -330).lerp(Vector3(-900, 330, -430), u)
		_planes[0].global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), p)
