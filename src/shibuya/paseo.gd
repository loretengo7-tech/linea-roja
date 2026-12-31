class_name Paseo
extends Node3D
## Botes de cisne que andan despacio por el lago, globos aerostaticos que pasan por arriba de dia, y veleros y gaviotas en la costa.

const CISNES := {"suwa": 11, "fukuoka": 9}
const GLOBOS := {"suwa": 5, "fuji": 4}
const VELEROS := {"kamakura": 5, "miyajima": 4, "ine": 3, "onomichi": 3, "suwa": 3, "yokohama": 2, "fukuoka": 1}
const GAVIOTAS := {"kamakura": 16, "miyajima": 12, "ine": 14, "onomichi": 12, "yokohama": 12, "fukuoka": 8, "otaru": 12, "hiroshima": 6}
const ORDEN := [[0, 1, 2], [2, 1, 0], [0, 2, 1], [1, 0, 2], [2, 0, 1]]      ## los mismos gajos con otros colores

static var _datos := {}

var _ward: Ward
var _cisnes: MultiMesh
var _p: Array = []            ## [centro sobre el agua, radio, vuelta, fase]
var _g: Array = []            ## [nodo, lugar, fase]
var _veleros: MultiMesh
var _v: Array = []            ## como los cisnes
var _alas: Array = []         ## dos mallas: el ala derecha y la izquierda, cada una con su mitad del cuerpo
var _a: Array = []            ## [centro, radio, vuelta, fase]
var _t := 0.0


static func crear(w: Ward) -> Paseo:
	if not CISNES.has(w.id) and not GLOBOS.has(w.id) and not VELEROS.has(w.id) and not GAVIOTAS.has(w.id):
		return null
	var n := Paseo.new()
	n.name = "Paseo"
	n._ward = w
	return n


static func malla(id: String, orden: Array = ORDEN[0]) -> ArrayMesh:
	if _datos.is_empty():
		var b := FileAccess.get_file_as_bytes("res://assets/models/paseo.bin")
		var h := b.decode_u32(0)
		_datos = JSON.parse_string(b.slice(4, 4 + h).get_string_from_utf8())
		_datos.f = b.slice(4 + h).to_float32_array()
	var f: PackedFloat32Array = _datos.f
	var a: int = _datos[id][0]
	var k: int = _datos[id][1]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	v.resize(k)
	n.resize(k)
	c.resize(k)
	for i in k:
		var o := (a + i) * 9
		var j: int = i - i % 3 + [0, 2, 1][i % 3]      # Godot dibuja las caras al reves que glTF
		v[j] = Vector3(f[o], f[o + 1], f[o + 2])
		n[j] = Vector3(f[o + 3], f[o + 4], f[o + 5])
		c[j] = Color(f[o + 6 + int(orden[0])], f[o + 6 + int(orden[1])], f[o + 6 + int(orden[2])])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.55
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	am.surface_set_material(0, m)
	return am


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	var r := RandomNumberGenerator.new()
	r.seed = hash(_ward.id)
	_botes(r)
	for i in int(GLOBOS.get(_ward.id, 0)):
		var n := MeshInstance3D.new()
		n.mesh = malla("globo", ORDEN[i % ORDEN.size()])
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 1500.0
		add_child(n)
		var a := TAU * i / float(GLOBOS[_ward.id]) + r.randf() * 0.6
		var p := _ward.origin + Vector3(cos(a), 0, sin(a)) * r.randf_range(130.0, 300.0)
		p.y = _ward.height(p.x, p.z) + r.randf_range(85.0, 150.0)
		_g.append([n, p, r.randf() * TAU])
	_process(0.0)


func _botes(r: RandomNumberGenerator) -> void:
	var agua: Array = []      ## [poligono, altura del agua bajo la calle]
	var tope := 0.0
	for a: Array in _ward.data.get("agua", []):
		var q := PackedVector2Array()
		var per := 0.0
		var area := 0.0
		for i in a.size():
			var u := Vector2(a[i][0], a[i][1])
			var v := Vector2(a[(i + 1) % a.size()][0], a[(i + 1) % a.size()][1])
			q.append(u)
			per += u.distance_to(v)
			area += u.cross(v) * 0.5
		if absf(area) > 10000.0:
			agua.append([q, clampf(absf(area) / maxf(per, 1.0) * 0.32, 0.75, 2.8)])
	if agua.is_empty():
		return
	_p = _lugares(r, agua, int(CISNES.get(_ward.id, 0)), Vector2(2.5, 6.0), 3.5, Vector2(9.0, 34.0), 0.42)
	_cisnes = _monton("cisne", _p.size())
	_v = _lugares(r, agua, int(VELEROS.get(_ward.id, 0)), Vector2(12.0, 26.0), 9.0, Vector2(28.0, 170.0), 1.1)
	_veleros = _monton("velero", _v.size())
	_a = _lugares(r, agua, int(GAVIOTAS.get(_ward.id, 0)), Vector2(7.0, 19.0), -5.0, Vector2(4.0, 60.0), 6.5)
	for q: Array in _a:
		q[0].y += r.randf_range(7.0, 19.0)
	_alas = [_monton("gaviota_d", _a.size()), _monton("gaviota_i", _a.size())]


## Circulos que entran en el agua: [centro, radio, vuelta, fase]. `aire` es lo que tiene que sobrar alrededor.
func _lugares(r: RandomNumberGenerator, agua: Array, falta: int, radios: Vector2, aire: float, lejos: Vector2, paso: float) -> Array:
	var o: Array = []
	for i in 1200 if falta else 0:
		if o.size() >= falta:
			break
		var e: Array = agua[r.randi() % agua.size()]
		var q: PackedVector2Array = e[0]
		var k := r.randi() % q.size()
		var c := q[k].lerp(q[(k + 1) % q.size()], r.randf())
		c += Vector2.from_angle(r.randf() * TAU) * r.randf_range(lejos.x, lejos.y)
		var radio := r.randf_range(radios.x, radios.y)
		if absf(c.x) > 465.0 or absf(c.y) > 405.0 or not _cabe(q, c, radio + aire):
			continue
		var playa := Playa.hay(_ward.id)
		if playa and Playa.mar_adentro(_ward, c.x, c.y) < (Playa.ancho(c.x) + radio + 6.0 if aire > 0.0 else 8.0): continue      # los barcos no se suben a la arena
		var w := Vector3(_ward.origin.x + c.x, 0, _ward.origin.z + c.y)
		w.y = _ward.height(w.x, w.z) - float(e[1]) - 0.16 if not playa else Playa.nivel(_ward, c.x, c.y) - 0.1
		if aire > 0.0 and (_p + _v + o).any(func(z: Array) -> bool: return (z[0] as Vector3).distance_to(w) < radio + float(z[1]) + aire + 1.5):
			continue
		o.append([w, radio, (paso / radio) * (1.0 if r.randf() < 0.5 else -1.0), r.randf() * TAU])
	return o


func _monton(id: String, k: int) -> MultiMesh:
	if k == 0:
		return null
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = malla(id)
	m.instance_count = k
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if id == "cisne" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(_ward.origin + Vector3(-480, -40, -420), Vector3(960, 200, 840))
	n.set_meta("id", id)
	add_child(n)
	return m


## El circulo entero queda dentro del agua.
static func _cabe(q: PackedVector2Array, c: Vector2, r: float) -> bool:
	for i in 12:
		if not Geometry2D.is_point_in_polygon(c + Vector2.from_angle(i * TAU / 12.0) * r, q):
			return false
	return Geometry2D.is_point_in_polygon(c, q)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	var dia := Life.hour() > 6.0 and Life.hour() < 18.5
	for g: Array in _g:
		var n: Node3D = g[0]
		n.visible = dia
		n.position = (g[1] as Vector3) + Vector3(sin(_t * 0.011 + float(g[2])) * 60.0, sin(_t * 0.05 + float(g[2])) * 5.0, cos(_t * 0.009 + float(g[2])) * 60.0)
		n.rotation.y = _t * 0.02 + float(g[2])
	for i in _p.size():
		var q: Array = _p[i]
		var a: float = q[3] + _t * float(q[2])
		var s := signf(q[2])
		var x := Transform3D(Basis(Vector3.UP, -a + (0.0 if s > 0.0 else PI)) * Basis(Vector3.BACK, sin(_t * 1.1 + i) * 0.025), (q[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * float(q[1]))
		x.origin.y += sin(_t * 1.4 + i * 1.7) * 0.03
		_cisnes.set_instance_transform(i, x)
	for i in _v.size():
		var q: Array = _v[i]
		var a: float = q[3] + _t * float(q[2])
		var x := Transform3D(Basis(Vector3.UP, -a + (PI if float(q[2]) > 0.0 else 0.0)) * Basis(Vector3.BACK, 0.07 + sin(_t * 0.6 + i) * 0.03), (q[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * float(q[1]))
		x.origin.y += sin(_t * 0.9 + i * 2.3) * 0.05 - 0.45
		_veleros.set_instance_transform(i, x)
	for i in _a.size():      # aletean un rato y planean otro
		var q: Array = _a[i]
		var v := signf(q[2])
		var f: float = q[3]
		var a := f + _t * float(q[2])
		var fuerza := smoothstep(-0.25, 0.35, sin(_t * 0.55 + f * 3.0)) if dia else 0.0
		var ala := lerpf(0.10, sin(_t * 9.5 + f * 5.0) * 0.55 + 0.12, fuerza)
		var b := Basis(Vector3.UP, -a + (PI if v > 0.0 else 0.0)) * Basis(Vector3.BACK, -0.32 * v)
		var o := (q[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * float(q[1]) * (1.0 + 0.2 * sin(_t * 0.17 + f)) + Vector3.UP * sin(_t * 0.31 + f * 2.0) * 2.2
		if not dia:
			o.y -= 500.0
		(_alas[0] as MultiMesh).set_instance_transform(i, Transform3D(b * Basis(Vector3.BACK, ala), o))
		(_alas[1] as MultiMesh).set_instance_transform(i, Transform3D(b * Basis(Vector3.BACK, -ala), o))
