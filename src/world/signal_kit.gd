class_name SignalKit
extends RefCounted
## Semaforo de la ciudad: un poste por esquina, del otro lado del cruce, con el brazo sobre los carriles que llegan de frente.
## Marco local: los autos que lo obedecen vienen avanzando hacia -Z; el poste esta a su derecha y el brazo va hacia -X.

const AT := 10.5             ## distancia del poste a cada eje
const LANES := [2.2, 6.4]    ## centro de cada carril
const ARM_Y := 6.05

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/traffic_signal.gdshader")
	return _mat


## Transformacion del poste que atiende a los autos que cruzan el nodo con rumbo `f`.
static func place(node: Vector3, f: Vector3, ground: float) -> Transform3D:
	var r := Vector3(-f.z, 0, f.x)
	return Transform3D(Basis(r, Vector3.UP, -f), node + (f + r) * AT + Vector3.UP * ground)


static func _c(k: int) -> Color: return Color(k / 16.0, 0, 0)


## Cara cuadrada que mira hacia `n` (horizontal).
static func _face(b: MeshBuffer, at: Vector3, n: Vector3, s: Vector2, k: int) -> void:
	var x := Vector3.UP.cross(n) * s.x * 0.5
	var y := Vector3.UP * s.y * 0.5
	b.quad_pts(at - x - y, at + x - y, at + x + y, at - x + y, Vector2.ONE, _c(k))


static func _tube(b: MeshBuffer, a: Vector3, z: Vector3, r0: float, r1: float, k: int, sides := 8) -> void:
	var d := (z - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var first := b.v.size()
	for i in sides + 1:
		var q := i * TAU / sides
		var n := u * cos(q) + w * sin(q)
		b.vert(a + n * r0, n, Vector2(i, 0), _c(k))
		b.vert(z + n * r1, n, Vector2(i, 1), _c(k))
	for i in sides:
		var o := first + i * 2
		b.quad(o, o + 2, o + 3, o + 1)


static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var b := MeshBuffer.new()
	var bx := func(c: Vector3, s: Vector3, k: int) -> void: b.box(Transform3D(Basis.IDENTITY, c), s, _c(k), true)
	_tube(b, Vector3.ZERO, Vector3(0, 0.5, 0), 0.19, 0.15, 0)
	_tube(b, Vector3(0, 0.4, 0), Vector3(0, ARM_Y + 0.25, 0), 0.115, 0.085, 0)
	var tip := -(AT - LANES[0]) - 0.35
	_tube(b, Vector3(0.05, ARM_Y, 0), Vector3(tip, ARM_Y + 0.12, 0), 0.075, 0.05, 0)
	bx.call(Vector3(tip * 0.5, ARM_Y - 0.03, 0.075), Vector3(absf(tip) - 0.5, 0.035, 0.02), 10)      # tira LED que repite el color
	for l: float in LANES:
		var x := -(AT - l)
		var y := ARM_Y - 0.56
		bx.call(Vector3(x, ARM_Y - 0.02, 0), Vector3(0.10, 0.22, 0.16), 0)
		bx.call(Vector3(x, y, 0.03), Vector3(0.36, 1.04, 0.20), 1)
		bx.call(Vector3(x, y, 0.0), Vector3(0.62, 1.28, 0.03), 1)
		for q in 3:
			var c := Vector3(x, y + 0.33 - q * 0.33, 0.135)
			_face(b, c, Vector3.BACK, Vector2(0.27, 0.27), 2 + q)
			for e: Array in [[Vector3(0, 0.15, 0.09), Vector3(0.30, 0.018, 0.19)], [Vector3(-0.145, 0.07, 0.07), Vector3(0.018, 0.15, 0.15)], [Vector3(0.145, 0.07, 0.07), Vector3(0.018, 0.15, 0.15)]]:
				bx.call(c + e[0], e[1], 1)      # visera
	# Cuenta regresiva entre los dos cabezales
	var m := -(AT - (LANES[0] + LANES[1]) * 0.5)
	bx.call(Vector3(m, ARM_Y - 0.38, 0.03), Vector3(0.74, 0.56, 0.14), 1)
	_face(b, Vector3(m, ARM_Y - 0.38, 0.105), Vector3.BACK, Vector2(0.60, 0.42), 9)
	# Peatonales: uno para la senda paralela a los autos y otro para la que la corta
	for e: Array in [[Vector3.BACK, 5], [Vector3.LEFT, 7]]:
		var n: Vector3 = e[0]
		var c := Vector3(0, 2.75, 0) + n * 0.20
		bx.call(c, Vector3(0.32, 0.66, 0.16) if absf(n.z) > 0.5 else Vector3(0.16, 0.66, 0.32), 1)
		_face(b, c + n * 0.085 + Vector3.UP * 0.155, n, Vector2(0.27, 0.27), e[1])
		_face(b, c + n * 0.085 - Vector3.UP * 0.155, n, Vector2(0.27, 0.27), e[1] + 1)
	# Boton para peatones
	bx.call(Vector3(-0.02, 1.15, 0.13), Vector3(0.12, 0.2, 0.07), 1)
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	_mesh.surface_set_material(0, material())
	return _mesh
