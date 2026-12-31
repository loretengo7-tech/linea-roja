class_name Viento
extends RefCounted
## El viento de todos: una direccion, una fuerza y rafagas que viajan por el mapa. Lo mueve el cielo (WorldSky) y lo leen los sombreadores
## (shaders/viento.gdshaderinc, la misma cuenta) y el codigo: lluvia, nieve, hojas sueltas, pelo y sonido.

const VUELTA := 1024.0                 ## metros en que la mancha de rafagas se repite
static var hacia := Vector2(0.932, -0.362)     ## hacia donde sopla, de largo 1 (x, z)
static var fuerza := 0.2               ## 0.15 despejado, 1 temporal
static var corrio := Vector2.ZERO
static var _canal := Vector3(1, 0, 0)  ## calle entre edificios: eje (x, z) y cuanto encauza, 0 a 1
static var _va := Vector3(1, 0, 0)
static var _libre := PackedFloat32Array([200, 200, 200, 200, 200, 200, 200, 200])
static var _rayo := 0
static var brisa := 0.0                ## 0 a 1: cuan abiertas estan las ventanas de casa (mueve las cortinas)


## De dia y con buen tiempo la gente abre; con frio, lluvia o de noche cierra (en verano, mas tarde).
static func ventanas(estacion: int, h: float, lluvia: float, frio: float) -> float:
	if estacion == 0 or frio > 0.2 or lluvia > 0.05: return 0.0
	return 1.0 if h > 6.5 and h < (22.5 if estacion == 2 else 18.5) else 0.0
const LEJOS := 60.0


static func rafaga(p: Vector3) -> float:
	var q := (Vector2(p.x, p.z) - corrio) * TAU / VUELTA
	return clampf(0.5 + 0.34 * sin(q.dot(Vector2(11, 5)) + 1.7 * sin(q.dot(Vector2(-4, 9)))) + 0.24 * sin(q.dot(Vector2(-7, 16)) + 1.3 * sin(q.dot(Vector2(13, 3)))), 0.0, 1.0)


static func soplo(p: Vector3) -> float:
	var r := rafaga(p)
	return fuerza * (0.30 + 1.20 * r * r)


static func dir() -> Vector3: return Vector3(hacia.x, 0.0, hacia.y)


## El rumbo de un momento del calendario: gira despacio alrededor del viento de siempre, y al cargar la partida es el mismo.
static func rumbo(dias: float) -> float:
	return -0.37 + 0.55 * sin(dias * TAU * 1.31) + 0.25 * sin(dias * TAU * 5.17 + 1.0)


## `cuanto`: el viento del clima. Llamar una vez por cuadro.
static func tick(dt: float, dias: float, cuanto: float) -> void:
	_va = _va.lerp(_canal, 1.0 - exp(-dt * 0.6))
	var a := Vector2.from_angle(rumbo(dias))
	var eje := Vector2(_va.x, _va.y)
	if eje.length() > 0.1:      # entre edificios altos corre a lo largo de la calle, y con mas fuerza
		eje = eje.normalized()
		a = a.slerp(eje if eje.dot(a) > 0.0 else -eje, clampf(_va.z, 0.0, 1.0) * 0.85)
	hacia = hacia.slerp(a, 1.0 - exp(-dt * 0.5)).normalized()
	fuerza = cuanto * (1.0 + 0.45 * _va.z)
	corrio += hacia * (2.5 + 11.0 * fuerza) * dt
	corrio = Vector2(fposmod(corrio.x, VUELTA), fposmod(corrio.y, VUELTA))
	RenderingServer.global_shader_parameter_set("viento", fuerza)
	RenderingServer.global_shader_parameter_set("brisa", brisa * (0.45 + 0.55 * minf(fuerza, 1.0)))
	RenderingServer.global_shader_parameter_set("aire", Vector4(hacia.x, hacia.y, corrio.x, corrio.y))


## Mira de a un rayo por llamada cuanto lugar libre hay alrededor, a la altura de un primer piso.
static func encauzar(sp: PhysicsDirectSpaceState3D, ojo: Vector3) -> void:
	var d := Vector2.from_angle(_rayo * TAU / 8.0)
	var de := ojo + Vector3.UP * 4.0
	var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3(d.x, 0, d.y) * LEJOS, 1))
	_libre[_rayo] = LEJOS if hit.is_empty() else de.distance_to(hit.position)
	_rayo = (_rayo + 1) % 8
	if _rayo == 0:
		_canal = calle(_libre)


## De los ocho largos libres (cada 45 grados): el eje mas abierto y cuanto encierran los costados.
static func calle(l: PackedFloat32Array) -> Vector3:
	var mejor := 0
	for i in 4:
		if l[i] + l[i + 4] > l[mejor] + l[mejor + 4]: mejor = i
	var largo := l[mejor] + l[mejor + 4]
	var c := (mejor + 2) % 4
	var ancho := maxf(l[c], l[c + 4])      # tiene que haber pared de los dos lados
	var k := smoothstep(50.0, 95.0, largo) * smoothstep(34.0, 14.0, ancho)
	var e := Vector2.from_angle(mejor * TAU / 8.0)
	return Vector3(e.x, e.y, k)
