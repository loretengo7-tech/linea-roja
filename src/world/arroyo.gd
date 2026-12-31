class_name Arroyo
extends RefCounted
## Lo que le pasa al agua de los arroyos cerca de quien mira: las piedras que la desvian (shaders/arroyo.gdshader) y la crecida, marron y espumosa,
## que dejan las lluvias fuertes y que tarda en irse.

const CUANTAS := 8
const LEJOS := 42.0
static var crecida := 0.0
static var _mat: WeakRef
static var _t := 0.0


static func usa(m: ShaderMaterial) -> void:
	_mat = weakref(m)
	_t = 0.0


## `llueve` de 0 a 1. Sube en unos minutos de lluvia fuerte y baja mucho mas despacio.
static func tick(dt: float, p: Vector3, llueve: float) -> void:
	var meta := smoothstep(0.35, 0.9, llueve)
	crecida = maxf(move_toward(crecida, meta, dt * (0.012 if meta > crecida else 0.0025)), Riada.nivel)
	_t -= dt
	if _t > 0.0: return
	_t = 0.5
	var m: ShaderMaterial = _mat.get_ref() if _mat else null
	if m == null: return
	var l := cerca(Vector2(p.x, p.z))
	m.set_shader_parameter("cuantas", l.size())
	m.set_shader_parameter("crecida", crecida)
	if l.is_empty(): return
	while l.size() < CUANTAS: l.append(Vector4.ZERO)
	m.set_shader_parameter("piedras", l)


## Las piedras metidas en el agua mas cercanas: x, z, radio, hacia donde corre (radianes).
static func cerca(p: Vector2) -> PackedVector4Array:
	var l := []
	for j in range(floori((p.y - LEJOS) / 32.0), floori((p.y + LEJOS) / 32.0) + 1):
		for i in range(floori((p.x - LEJOS) / 32.0), floori((p.x + LEJOS) / 32.0) + 1):
			for k: int in Pais._ac.get(Vector2i(i, j), PackedInt32Array()):
				var q := PaisDetalle.piedra(k)
				var d := Vector2(q.x - p.x, q.y - p.y).length()
				if q.z > 0.0 and d < LEJOS and not l.any(func(z: Array) -> bool: return z[1] == q): l.append([d, q])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var o := PackedVector4Array()
	for q: Array in l.slice(0, CUANTAS): o.append(q[1])
	return o
