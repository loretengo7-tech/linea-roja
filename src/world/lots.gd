class_name Lots
extends RefCounted
## Accesos y playones: por donde entra un auto a cada manzana con edificio propio (estaciones, talleres, concesionarios,
## hospital, depositos, casas, garaje del jugador). De aca salen el asfalto, los cordones rebajados con su rampa, la pintura
## del piso y los lugares donde no puede haber faroles, arboles ni autos estacionados.
## Coordenadas locales: origen en el centro de la manzana, +X este, +Z sur. Lados: 0 norte, 1 este, 2 sur, 3 oeste.

const KERB := 41.0             ## borde de la manzana
const RAMP := 38.5             ## donde la rampa llega al nivel de la vereda
const TOP := CityBuilder.WALK_Y
enum Kind { ASPHALT = 4, WHITE = 5, YELLOW = 6, CONCRETE = 7, GRASS = 8 }

## Garaje del jugador dentro de la plaza: frente al oeste.
const GARAGE_BLOCK := Vector2i(5, 1)
const GARAGE_AT := Vector3(-26.0, 0, -19.5)
const PUMP_X := 6.6            ## isla de surtidores, a cada lado del eje
const PUMP_Z := 9.0
const WASH := Vector3(27.2, 0, 2.0)

static var _drives: Dictionary = {}


## Entradas de una manzana: [lado, posicion a lo largo, medio ancho]. Las posiciones caen entre faroles y arboles.
static func drives(b: Vector2i) -> Array:
	if _drives.has(b):
		return _drives[b]
	var kind: String = CityPlan.blocks.get(b, {}).get("kind", "")
	var o: Array = []
	match kind:
		"gas": o = [[2, -12.5, 4.0], [2, 12.5, 4.0], [3, 12.5, 4.0], [1, -12.5, 4.0]]
		"workshop", "dealer_new", "dealer_lux", "used_cars": o = [[2, -12.5, 4.0], [2, 12.5, 4.0]]
		"hospital": o = [[2, 12.5, 4.0], [1, 12.5, 4.0]]
		"depot", "busdepot": o = [[2, 13.0, 4.5], [1, 13.0, 4.5]]
		"warehouse", "port": o = [[1, 16.5, 4.5], [3, 16.5, 4.5]]
		"houses", "villas": o = [[0, -11.7, 2.4], [0, 24.7, 2.4], [2, -24.7, 2.4], [2, 11.7, 2.4]]
	if b == GARAGE_BLOCK:
		o = [[3, GARAGE_AT.z, 4.0]]
	o = o.filter(func(d: Array) -> bool: return has_street(b, d[0]))
	_drives[b] = o
	return o


static func has_street(b: Vector2i, side: int) -> bool:
	match side:
		0: return CityPlan.has_road(b, b + Vector2i(1, 0))
		1: return CityPlan.has_road(b + Vector2i(1, 0), b + Vector2i(1, 1))
		2: return CityPlan.has_road(b + Vector2i(0, 1), b + Vector2i(1, 1))
	return CityPlan.has_road(b, b + Vector2i(0, 1))


## De coordenadas de lado (a lo largo, hacia afuera) a locales.
static func at(side: int, along: float, out: float) -> Vector3:
	match side:
		0: return Vector3(along, 0, -out)
		1: return Vector3(out, 0, along)
		2: return Vector3(along, 0, out)
	return Vector3(-out, 0, along)


## Centro del cordon rebajado, en el mundo, y direccion hacia adentro de la manzana.
static func mouth(b: Vector2i, d: Array) -> Array:
	return [CityPlan.center(b) + at(d[0], d[1], KERB), -CityPlan.side_dir(d[0])]


## Hay una entrada de autos o una parada de colectivo en `p` (con margen `r`): no va mobiliario ni autos estacionados.
static func blocked(p: Vector3, r := 0.6) -> bool:
	var b := CityPlan.block_at(p)
	if CityPlan.blocks.has(b):
		var l := p - CityPlan.center(b)
		for d: Array in drives(b):
			var along: float = l.x if d[0] % 2 == 0 else l.z
			var out: float = [-l.z, l.x, l.z, -l.x][d[0]]
			if out > 30.0 and absf(along - float(d[1])) < float(d[2]) + r:
				return true
	for s: Dictionary in Transit.STOPS:
		if absf(p.x - s.pos.x) < 14.0 and absf(p.z - s.pos.z) < 14.0:
			var q := (p - (s.pos as Vector3)).rotated(Vector3.UP, -float(s.yaw))      # +Z hacia la calle
			if absf(q.x) < 2.9 + r and absf(q.z) < 1.6 + r or q.z > 1.2 and q.z < 6.0 and absf(q.x) < 8.5 + r:
				return true
	return false


## Zonas del piso de una manzana: [x0, z0, x1, z1, tipo]; la ultima que cubre un punto gana.
static func floors(b: Vector2i) -> Array:
	var kind: String = CityPlan.blocks[b].kind
	var A := Kind.ASPHALT
	var C := Kind.CONCRETE
	var o: Array = []
	match kind:
		"gas": o = [[-12, -26, 12, -9, C], [-29.4, -13, -26, 3, A], [-26, -9, 24, 31, A], [16, -16.5, RAMP, -5, A], [23.6, -9, 30.8, 31, A], [-RAMP, 8.5, -26, 16.5, A]]
		"workshop": o = [[-26, 6.2, 26, 31, A]]
		"dealer_new", "dealer_lux": o = [[-30, 6.2, 30, 11, C], [-26, 11, 26, 31, A]]
		"hospital": o = [[-24, 6.2, 30, 11, C], [-22, 11, 30, 31, A], [30, 8.5, RAMP, 16.5, A]]
		"used_cars": o = [[-34, -17.8, -10, -12, C], [-34, -12, 34, 31, A]]
		"depot": o = [[-22, 6.2, 32, 17.5, A], [2, 17.5, 32, 31, A], [32, 8.5, RAMP, 17.5, A]]
		"busdepot": o = [[-32, -13.8, 32, 17.5, A], [2, 17.5, 32, 31, A], [32, 8.5, RAMP, 17.5, A]]
		"warehouse", "port": o = [[-RAMP, 12, RAMP, 21, A], [2, 21, 34, 34, A]]
		"houses", "villas":
			for q in 4:
				var s := 1.0 if q < 2 else -1.0
				var x := (-18.2 if q % 2 == 0 else 18.2) + 6.5 * s
				o.append([x - 2.4, -RAMP if q < 2 else 24.0, x + 2.4, -24.0 if q < 2 else RAMP, C])
	if b == GARAGE_BLOCK:
		o = [[-35.5, GARAGE_AT.z - 16.5, GARAGE_AT.x - 0.1, GARAGE_AT.z + 16.5, A]]
	for d: Array in drives(b):          # del cordon al playon
		var k: int = C if kind in ["houses", "villas"] else A
		var inner := 31.0 if kind not in ["houses", "villas", "warehouse", "port"] else 35.0
		var p := at(d[0], float(d[1]) - float(d[2]), inner)
		var q := at(d[0], float(d[1]) + float(d[2]), RAMP)
		o.append([minf(p.x, q.x), minf(p.z, q.z), maxf(p.x, q.x), maxf(p.z, q.z), k])
	return o


## Vereda con cordones rebajados, playones y pintura. Agrega malla en `w` y colision en `body`.
static func build(w: MeshBuffer, body: StaticBody3D, b: Vector2i, kind: float) -> void:
	var c := CityPlan.center(b)
	var col := Color(kind / 16.0, 0, 0)
	var dr := drives(b)
	var box := func(x0: float, z0: float, x1: float, z1: float) -> void:
		w.box(Transform3D(Basis.IDENTITY, c + Vector3((x0 + x1) * 0.5, TOP * 0.5, (z0 + z1) * 0.5)), Vector3(x1 - x0, TOP, z1 - z0), col)
		Models.box_shape(body, Vector3(x1 - x0, 1.0, z1 - z0), Transform3D(Basis.IDENTITY, c + Vector3((x0 + x1) * 0.5, TOP - 0.5, (z0 + z1) * 0.5)))
	box.call(-RAMP, -RAMP, RAMP, RAMP)
	for side in 4:
		var end := KERB if side % 2 == 0 else RAMP      # las franjas norte y sur se llevan las esquinas
		var x := -end
		var cuts := dr.filter(func(d: Array) -> bool: return d[0] == side)
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[1] < q[1])
		for d: Array in cuts + [[side, end, 0.0]]:
			var u0: float = float(d[1]) - float(d[2])
			var u1: float = float(d[1]) + float(d[2])
			if u0 - x > 0.02:
				var p := at(side, x, RAMP)
				var q := at(side, u0, KERB)
				box.call(minf(p.x, q.x), minf(p.z, q.z), maxf(p.x, q.x), maxf(p.z, q.z))
			if d[2] > 0.0:
				_ramp(w, body, c, side, u0, u1, Color((Kind.CONCRETE if d[2] < 3.0 else Kind.ASPHALT) / 16.0, 0, 0))
			x = u1
	_fill(w, c, floors(b))
	_paint(w, c, b)


static func _ramp(w: MeshBuffer, body: StaticBody3D, c: Vector3, side: int, u0: float, u1: float, col: Color) -> void:
	var lo0 := c + at(side, u0, KERB) + Vector3(0, 0.012, 0)
	var lo1 := c + at(side, u1, KERB) + Vector3(0, 0.012, 0)
	var hi0 := c + at(side, u0, RAMP) + Vector3(0, TOP + 0.006, 0)
	var hi1 := c + at(side, u1, RAMP) + Vector3(0, TOP + 0.006, 0)
	quad_up(w, lo0, lo1, hi1, hi0, col)
	var s := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for p: Vector3 in [lo0, lo1, hi0, hi1]:
		pts.append(p)
		pts.append(Vector3(p.x, -0.5, p.z))
	s.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = s
	body.add_child(cs)


## Cuadrilatero que mira hacia arriba sin importar el orden de giro.
static func quad_up(w: MeshBuffer, a: Vector3, b: Vector3, cc: Vector3, d: Vector3, col: Color) -> void:
	if (b - a).cross(d - a).y >= 0.0:
		w.quad_pts(a, b, cc, d, Vector2.ONE, col)
	else:
		w.quad_pts(b, a, d, cc, Vector2.ONE, col)


## Reparte los rectangulos en una grilla para que no queden caras encimadas.
static func _fill(w: MeshBuffer, c: Vector3, rects: Array) -> void:
	var xs: Array = []
	var zs: Array = []
	for r: Array in rects:
		for k in 2:
			if not xs.has(float(r[k * 2])): xs.append(float(r[k * 2]))
			if not zs.has(float(r[k * 2 + 1])): zs.append(float(r[k * 2 + 1]))
	xs.sort()
	zs.sort()
	for j in zs.size() - 1:
		var i := 0
		while i < xs.size() - 1:
			var k := _kind_at(rects, (xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var e := i + 1
			while e < xs.size() - 1 and _kind_at(rects, (xs[e] + xs[e + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5) == k:
				e += 1
			if k >= 0:
				var y := TOP + 0.006
				quad_up(w, c + Vector3(xs[i], y, zs[j + 1]), c + Vector3(xs[e], y, zs[j + 1]), c + Vector3(xs[e], y, zs[j]), c + Vector3(xs[i], y, zs[j]), Color(k / 16.0, 0, 0))
			i = e


static func _kind_at(rects: Array, x: float, z: float) -> int:
	var k := -1
	for r: Array in rects:
		if x > r[0] and x < r[2] and z > r[1] and z < r[3]:
			k = r[4]
	return k


## Pintura: flechas de entrada y salida, bocacalles, boxes, sendas y contorno de islas.
static func _paint(w: MeshBuffer, c: Vector3, b: Vector2i) -> void:
	var kind: String = CityPlan.blocks[b].kind
	var y := TOP + 0.014
	var W := Color(Kind.WHITE / 16.0, 0, 0)
	var Y := Color(Kind.YELLOW / 16.0, 0, 0)
	var rect := func(x0: float, z0: float, x1: float, z1: float, col: Color) -> void:
		quad_up(w, c + Vector3(x0, y, z1), c + Vector3(x1, y, z1), c + Vector3(x1, y, z0), c + Vector3(x0, y, z0), col)
	var arrow := func(p: Vector3, dir: Vector3, s := 1.0) -> void:
		var r := Vector3(-dir.z, 0, dir.x)
		var o := c + p + Vector3(0, y, 0)
		quad_up(w, o - r * 0.16 * s - dir * 1.5 * s, o + r * 0.16 * s - dir * 1.5 * s, o + r * 0.16 * s + dir * 0.4 * s, o - r * 0.16 * s + dir * 0.4 * s, W)
		var i := w.vert(o - r * 0.62 * s + dir * 0.4 * s, Vector3.UP, Vector2.ZERO, W)
		w.vert(o + r * 0.62 * s + dir * 0.4 * s, Vector3.UP, Vector2.RIGHT, W)
		w.vert(o + dir * 1.6 * s, Vector3.UP, Vector2.ONE, W)
		w.idx.append_array([i, i + 2, i + 1])
	if kind in ["houses", "villas"]:
		return
	for d: Array in drives(b):
		var inw := -CityPlan.side_dir(d[0])
		# Mano derecha: se entra por la mitad derecha del acceso y se sale por la otra
		var right := Vector3(-inw.z, 0, inw.x)
		var m := at(d[0], d[1], 34.2)
		var hw: float = d[2]
		arrow.call(m + right * hw * 0.5, inw)
		arrow.call(m - right * hw * 0.5, -inw)
		for k in 3:
			var p := at(d[0], d[1], 37.6 - k * 2.6)
			var q := p - CityPlan.side_dir(d[0]) * 1.3
			var e := right * 0.06
			rect.call(minf(p.x - absf(e.x), q.x - absf(e.x)), minf(p.z - absf(e.z), q.z - absf(e.z)), maxf(p.x + absf(e.x), q.x + absf(e.x)), maxf(p.z + absf(e.z), q.z + absf(e.z)), Y)
	var bays := func(x0: float, n: int, step: float, z0: float, z1: float) -> void:
		for k in n + 1:
			rect.call(x0 + k * step - 0.05, z0, x0 + k * step + 0.05, z1, W)
	match kind:
		"gas":
			for s in [-1.0, 1.0]:          # contorno de las islas y carriles
				var x: float = PUMP_X * s
				for e: Array in [[x - 1.15, 2.4, x - 1.0, 15.6], [x + 1.0, 2.4, x + 1.15, 15.6], [x - 1.15, 2.25, x + 1.15, 2.4], [x - 1.15, 15.6, x + 1.15, 15.75]]:
					rect.call(e[0], e[1], e[2], e[3], Y)
				arrow.call(Vector3(2.9 * s, 0, 19.0), Vector3(0, 0, -1), 0.9)
				arrow.call(Vector3(9.6 * s, 0, 19.0), Vector3(0, 0, -1), 0.9)
				arrow.call(Vector3(17.5 * s, 0, 14.0), Vector3(0, 0, 1), 0.9)
			for k in 6:                    # senda del surtidor al local
				rect.call(-2.4 + k * 0.85, -8.6, -1.95 + k * 0.85, 1.6, W)
			for k in 4:                    # boxes de carga electrica
				rect.call(-29.0, -12.6 + k * 5.0, -24.0, -12.5 + k * 5.0, W)
			for q in 2:
				rect.call(23.9 + q * 6.5, 12.0, 24.0 + q * 6.5, 30.0, W)
			arrow.call(Vector3(WASH.x, 0, 14.0), Vector3(0, 0, -1), 1.1)
			arrow.call(Vector3(WASH.x, 0, 24.0), Vector3(0, 0, -1), 1.1)
			bays.call(-24.0, 4, 2.9, 20.0, 25.0)
		"workshop": bays.call(-25.0, 3, 3.0, 25.4, 30.4)
		"dealer_new", "dealer_lux": bays.call(-22.5, 15, 3.0, 11.4, 16.4)
		"hospital":
			bays.call(-20.0, 12, 3.0, 11.4, 16.4)
			for k in 5:
				rect.call(18.0 + k * 1.6, 11.4, 18.8 + k * 1.6, 13.2, Y)
		"used_cars":
			bays.call(-31.0, 20, 3.1, -11.6, -6.6)
			bays.call(-31.0, 6, 3.1, 20.0, 25.0)
		"depot": bays.call(6.0, 6, 4.0, 22.0, 30.0)
		"busdepot":
			bays.call(-6.0, 9, 4.0, -13.0, -1.0)
			arrow.call(Vector3(20, 0, 24), Vector3(0, 0, -1), 1.3)
	if b == GARAGE_BLOCK:
		for s in [-1.0, 1.0]:
			rect.call(-35.0, GARAGE_AT.z + s * 3.6 - 0.06, GARAGE_AT.x - 0.4, GARAGE_AT.z + s * 3.6 + 0.06, Y)


## Darsena pintada delante de cada parada, sobre la calzada.
static func bus_bays(w: MeshBuffer) -> void:
	var col := Color(Kind.YELLOW / 16.0, 0, 0)
	for s: Dictionary in Transit.STOPS:
		var bs := Basis(Vector3.UP, float(s.yaw))
		var p := func(x: float, z: float) -> Vector3: return (s.pos as Vector3) + bs * Vector3(x, 0, z) + Vector3(0, 0.014, 0)
		for r: Array in [[-8.0, 4.2, 8.0, 4.32], [-8.0, 1.7, -7.88, 4.2], [7.88, 1.7, 8.0, 4.2]]:
			quad_up(w, p.call(r[0], r[3]), p.call(r[2], r[3]), p.call(r[2], r[1]), p.call(r[0], r[1]), col)
		for k in 4:      # zigzag
			var x := -8.0 + k * 4.0
			for q: Array in [[x, 1.8, x + 2.0, 4.1], [x + 2.0, 4.1, x + 4.0, 1.8]]:
				var a: Vector3 = p.call(q[0], q[1])
				var b: Vector3 = p.call(q[2], q[3])
				var n := (b - a).normalized().cross(Vector3.UP) * 0.06
				quad_up(w, a - n, b - n, b + n, a + n, col)
