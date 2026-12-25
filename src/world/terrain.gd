class_name Terrain
extends RefCounted
## Relieve fuera de la ciudad: funcion pura de (x, z). Sierras al norte, playa y mar al sur; la ciudad es plana.

const EXT := 1750.0
const ROAD_HW := 4.6
static var _noise: FastNoiseLite
static var _ridge: FastNoiseLite
static var road: PackedVector3Array = []      ## eje de la ruta de montaña (con altura)
static var road_len: PackedFloat32Array = []
static var _grid: Dictionary = {}
static var _lock := Mutex.new()

## Trazado de la Ruta de las Sierras: sale por Av. Motor, sube al mirador y vuelve por Calle Voltaje.
const CONTROL := [Vector2(-400, -500), Vector2(-400, -560), Vector2(-420, -640), Vector2(-500, -700), Vector2(-560, -780), Vector2(-540, -880), Vector2(-560, -980), Vector2(-500, -1070), Vector2(-390, -1080), Vector2(-330, -1010), Vector2(-250, -1000), Vector2(-190, -1070),
	Vector2(-200, -1170), Vector2(-140, -1260), Vector2(-20, -1290), Vector2(80, -1310), Vector2(170, -1270), Vector2(170, -1190), Vector2(100, -1130), Vector2(110, -1050), Vector2(200, -1010), Vector2(290, -1040), Vector2(370, -990), Vector2(360, -890), Vector2(270, -850), Vector2(190, -870),
	Vector2(120, -830), Vector2(130, -750), Vector2(210, -700), Vector2(220, -620), Vector2(200, -560), Vector2(200, -500)]


static var _ok := false
static func ensure() -> void:
	if _ok:      # sin candado: lo llaman miles de veces a la vez desde los hilos
		return
	_lock.lock()
	if _noise == null:
		var n := FastNoiseLite.new()
		n.seed = 77
		n.frequency = 0.0021
		n.fractal_octaves = 5
		n.fractal_gain = 0.46
		var r := FastNoiseLite.new()
		r.seed = 12
		r.frequency = 0.0032
		r.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		r.fractal_octaves = 4
		_ridge = r
		_noise = n
		_build_road()
		_ok = true
	_lock.unlock()


static func raw(x: float, z: float) -> float:
	var dn := -500.0 - 45.0 - z
	var dx := maxf(absf(x) - 745.0, 0.0)
	var d := maxf(dn, dx if z < 380.0 else 0.0)
	if z > 380.0:
		dx = 0.0
	if d <= 0.0:
		return 0.0
	var up := smoothstep(0.0, 620.0, d)
	var base := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var rid := _ridge.get_noise_2d(x, z) * 0.5 + 0.5
	var h := up * (18.0 + base * 90.0 + rid * rid * 95.0 * smoothstep(250.0, 900.0, d))
	h += smoothstep(0.0, 120.0, d) * base * 9.0
	if z > 60.0:      # las sierras bajan hasta la costa
		h *= smoothstep(402.0, 60.0, z)
	# Lago
	var lk := Vector2(x + 420.0, z + 900.0).length()
	h = lerpf(26.0, h, smoothstep(62.0, 150.0, lk))
	if lk < 62.0:
		h -= (1.0 - lk / 62.0) * 7.0 + 0.6
	# Granja: terraza llana
	var gr := Vector2(x + 640.0, z + 760.0).length()
	h = lerpf(20.0, h, smoothstep(50.0, 130.0, gr))
	# Es una isla: las sierras bajan al mar por los cuatro costados (el rectangulo Pais.NEON)
	var m := isla(x, z)
	return h if m < 0.80 else lerpf(h * smoothstep(1.0, 0.80, m), -9.0, smoothstep(0.93, 1.12, m))


## 0 en el centro de la isla, 1 en la costa.
static func isla(x: float, z: float) -> float:
	var u := absf(x) / 1800.0
	var v := absf(z + 60.0) / 1720.0
	return pow(u * u * u + v * v * v, 1.0 / 3.0)


static func _build_road() -> void:
	var c := Curve3D.new()
	c.bake_interval = 6.0
	for i in CONTROL.size():
		var p: Vector2 = CONTROL[i]
		var a: Vector2 = CONTROL[maxi(i - 1, 0)]
		var b: Vector2 = CONTROL[mini(i + 1, CONTROL.size() - 1)]
		var t := (b - a) * 0.19
		c.add_point(Vector3(p.x, 0, p.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	var pts := c.get_baked_points()
	var h := PackedFloat32Array()
	for p in pts:
		h.append(raw(p.x, p.z))
	# Suaviza la rasante: pendientes manejables y empalme a nivel con la ciudad
	for k in 60:
		var o := h.duplicate()
		for i in range(1, h.size() - 1):
			h[i] = (o[i - 1] + o[i] * 2.0 + o[i + 1]) * 0.25
		for i in 6:
			h[i] = 0.0
			h[h.size() - 1 - i] = 0.0
	for pass_i in 2:
		for i in range(1, h.size()):
			h[i] = clampf(h[i], h[i - 1] - 0.62, h[i - 1] + 0.62)
		for i in range(h.size() - 2, -1, -1):
			h[i] = clampf(h[i], h[i + 1] - 0.62, h[i + 1] + 0.62)
	var s := 0.0
	for i in pts.size():
		road.append(Vector3(pts[i].x, h[i], pts[i].z))
		if i > 0:
			s += road[i].distance_to(road[i - 1])
		road_len.append(s)
		var cell := Vector2i(floori(pts[i].x / 40.0), floori(pts[i].z / 40.0))
		if not _grid.has(cell):
			_grid[cell] = PackedInt32Array()
		_grid[cell].append(i)


## Distancia al eje de la ruta y su altura en ese punto. x = distancia (INF si esta lejos), y = altura.
static func road_info(x: float, z: float) -> Vector2:
	var best := INF
	var y := 0.0
	var c := Vector2i(floori(x / 40.0), floori(z / 40.0))
	var p := Vector2(x, z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for i: int in _grid.get(c + Vector2i(dx, dz), PackedInt32Array()):
				if i + 1 >= road.size():
					continue
				var a := Vector2(road[i].x, road[i].z)
				var b := Vector2(road[i + 1].x, road[i + 1].z)
				var ab := b - a
				var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var d := p.distance_to(a + ab * t)
				if d < best:
					best = d
					y = lerpf(road[i].y, road[i + 1].y, t)
	return Vector2(best, y)


static func height(x: float, z: float) -> float:
	ensure()
	if z > 413.0:       # Playa y fondo marino
		var basin := smoothstep(394.0, 404.0, x) * smoothstep(524.0, 512.0, x)     # darsena dragada de la marina
		var orilla := 0.0 if absf(x) < 1100.0 else smoothstep(1100.0, 1500.0, absf(x))
		return lerpf(-9.0 * orilla, -9.0, maxf(smoothstep(418.0, 560.0, z), 0.8 * basin * smoothstep(420.0, 434.0, z))) + 0.15 * sin(x * 0.07) * smoothstep(420.0, 440.0, z)
	var h := raw(x, z)
	if h <= 0.0 and z > -545.0:
		return 0.0
	var r := road_info(x, z)
	if r.x < 34.0:
		h = lerpf(r.y - 0.12, h, smoothstep(ROAD_HW + 1.6, 34.0, r.x))
	return h if x < 716.0 else ViaPlan.carve(x, z, h)


static func normal(x: float, z: float) -> Vector3:
	var e := 1.5
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


static func surface(x: float, z: float) -> String:
	if z > 413.5 or isla(x, z) > 0.9:
		return "sand"
	if CityPlan.in_city(Vector3(x, 0, z)):
		return "asphalt"
	var r := road_info(x, z)
	if r.x < ROAD_HW:
		return "asphalt"
	return "dirt" if r.x < ROAD_HW + 2.0 else "grass"
