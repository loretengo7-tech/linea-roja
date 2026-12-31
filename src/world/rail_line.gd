class_name RailLine
extends Node3D
## Vias elevadas con sus pilares, los trenes que pasan y una estacion con anden donde paran. La usan los barrios y la ciudad.

const SPEED := 13.5
const EVERY := 64.0            ## segundos entre trenes de un mismo sentido
const LIFT := 0.23             ## del punto de la via al origen del coche
const SOFT := 1.1              ## frenada y arranque, m/s2
const DWELL := 18.0            ## segundos que para en la estacion
const FLOOR := 0.80            ## altura del anden sobre la via
const IN := 3.98               ## bordes del anden desde el eje
const OUT := 9.2
const HALF := 48.0             ## medio largo del anden
const LONG := ShibKit.CAR_L * ShibKit.CARS

## `side`: 1 = anden a la derecha de la via (segun crece u). `lift`: donde baja el ascensor, en metros del barrio.
const STATIONS := {
	"": {"name": "Núcleo", "jp": "中央駅", "line": 0, "u": 932.0, "side": -1.0, "lift": Vector2(59.0, -111.0)},
	"shibuya": {"name": "Shibuya", "jp": "渋谷駅", "line": 0, "u": 200.0, "side": 1.0, "lift": Vector2(85.1, -21.6)},
	"akihabara": {"name": "Akihabara", "jp": "秋葉原駅", "line": 0, "u": 580.0, "side": 1.0, "lift": Vector2(142.9, -93.4)},
	"tokio": {"name": "Tokio", "jp": "東京駅", "line": 0, "u": 675.0, "side": -1.0, "lift": Vector2(207.8, 67.5)},
}

## Estacion de cada zona; los lugares lejanos no tienen via elevada: solo el nombre.
static func at(z: String) -> Dictionary:
	if z == "pais":
		return {"name": "Campo", "jp": "", "line": -1, "u": 0.0, "side": 1.0, "lift": Vector2.ZERO}
	return STATIONS[z] if STATIONS.has(z) else {"name": ShibuyaPlan.infos[z].name, "jp": ShibuyaPlan.infos[z].jp + "駅", "line": -1, "u": 0.0, "side": 1.0, "lift": Vector2.ZERO}


## Via de la ciudad: va sobre la avenida de Nucleo y entra en los cerros por las dos puntas.
static func city_rail() -> Dictionary:
	var p: Array = []
	for i in 74:
		p.append([-100.0, -876.0 + i * 24.0, 9.4])
	return {"p": p, "deep": 2.0, "piers": true}


var origin := Vector3.ZERO
var tracks: Array = []         ## {pts, len, from}
var trains: Array = []         ## [cabezas, coches, sentido, desfase, via, para]
var station := {}
var mine := -1                 ## tren que para en el anden
var lift_low := Vector3.ZERO   ## pies del ascensor
var lift_top := Vector3.ZERO
var stand := Vector3.ZERO      ## donde se espera, en el medio del anden
var _ground: RefCounted
var _t := 0.0
var _roar: AudioStreamPlayer3D
var _pasa := Doppler.new()
static var pasa := Transform3D()       ## el coche mas cercano y a cuanto va (0 si esta lejos): el pasto se acuesta con su aire
static var pasa_v := 0.0
var _doors: MultiMeshInstance3D
var _board: Label3D
var _said := ""
var aboard := false              ## viajando: las puertas de afuera no se dibujan


func setup(o: Vector3, rails: Array, ground: RefCounted, st: Dictionary, air: Pausa = null) -> void:
	origin = o
	_ground = ground
	station = st
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for r: Dictionary in rails:
		var pts := _evenly(ShibKit.track(r.p))
		var t := {"pts": pts, "len": StreetGraph.length(pts), "from": 14.0 if not r.piers else 0.0}
		tracks.append(t)
		var stop := Vector3.ZERO
		if tracks.size() - 1 == int(st.line):
			var k := (pts.size() - 1) / float(t.len)
			stop = Vector3((float(st.u) - HALF) * k - 0.3, (float(st.u) + HALF) * k + 0.3, signf(float(st.side)))
		var hierro := PackedByteArray()      # los tramos que pasan sobre una calle son puentes de hierro verde
		if _ground and r.piers:
			hierro.resize(pts.size())
			for i in range(1, pts.size()):
				if air and air.corto(): await air.sigue
				var q := pts[i - 1].lerp(pts[i], 0.5) + origin
				hierro[i] = 1 if _street(q) or _street(pts[i] + origin) and _street(pts[i - 1] + origin) else 0
			var solo := hierro.duplicate()      # y un tramo mas a cada lado, hasta pasar las veredas
			for i in range(1, pts.size() - 1):
				hierro[i] = 1 if solo[i - 1] or solo[i] or solo[i + 1] else 0
		var a := 1
		while not r.piers and a < pts.size() and pts[a].z > ShibZone.HIDE + 20.0:
			a += 1
		while a < pts.size() - 1:
			if air and air.corto(): await air.sigue
			var z := mini(a + 28, pts.size() - 1)
			var n := MeshInstance3D.new()
			n.mesh = ShibKit.viaduct(pts, a, z, float(r.deep), r.piers, stop, hierro)
			n.position = origin
			add_child(n)
			a = z
		if air and air.corto(): await air.sigue
		if r.piers:
			_piers(pts, float(r.deep))
		var bb := AABB(pts[0], Vector3.ZERO)
		for q in pts:
			bb = bb.expand(q)
		for s in 2:
			if air and air.corto(): await air.sigue
			var h := _many(Models.train(true), 2)
			var c := _many(Models.train(false), ShibKit.CARS - 2)
			for n: MultiMeshInstance3D in [h, c]:
				n.custom_aabb = AABB(origin + bb.position, bb.size).grow(14.0)
			var stops: bool = tracks.size() - 1 == int(st.line) and (s == 1) == (float(st.side) > 0.0)
			if stops:
				mine = trains.size()
			trains.append([h.multimesh, c.multimesh, s, (s * 0.47 + tracks.size() * 0.23) * EVERY, t, stops])
	if tracks.is_empty():
		return
	_roar = AudioStreamPlayer3D.new()
	_roar.bus = "Ambient"
	_roar.stream = AudioManager.sound("roll", true)
	_roar.unit_size = 14.0
	_roar.max_distance = 170.0
	_roar.volume_db = -80.0
	add_child(_roar)
	if air and air.corto(): await air.sigue
	await _platform(air)


## Puntos a la misma distancia uno del otro (unos diez metros): asi `u` son metros de verdad en toda la via.
static func _evenly(p: PackedVector3Array) -> PackedVector3Array:
	var l := StreetGraph.length(p)
	var n := int(l / 10.0)
	var o := PackedVector3Array()
	var i := 0
	var at := 0.0
	for k in n + 1:
		var want := l * k / n
		while i < p.size() - 2 and at + p[i].distance_to(p[i + 1]) < want:
			at += p[i].distance_to(p[i + 1])
			i += 1
		o.append(p[i].lerp(p[i + 1], clampf((want - at) / maxf(p[i].distance_to(p[i + 1]), 0.001), 0.0, 1.0)))
	return o


func _many(m: Mesh, n: int) -> MultiMeshInstance3D:
	var o := Models.multi(m, Skyway._ident(n))
	o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(o)
	return o


func ground_y(x: float, z: float) -> float:
	return (_ground as Ward).height(x, z) if _ground else maxf(Terrain.height(x, z), 0.0) if not CityPlan.in_city(Vector3(x, 0, z)) else 0.0


func _street(q: Vector3) -> bool:
	if _ground == null:
		return false
	var w := _ground as Ward
	return w.inside(q) and (w.surface(Vector3(q.x, w.height(q.x, q.z), q.z)) == "asphalt" or w.on_crossing(q, 1.0))


## Pilares de a pares cada veinte metros. Donde caerian sobre la calzada no se ponen: la via cruza de un salto.
## En la ciudad la via va sobre la avenida: porticos con las patas en las veredas.
func _piers(pts: PackedVector3Array, deep: float) -> void:
	var b := MeshBuffer.new()
	var body := StaticBody3D.new()
	var tone := Color(0.23, 0.225, 0.215)
	var wide := 3.7 if _ground else 10.0
	for i in range(2, pts.size() - 2, 2 if _ground else 1):
		var p := pts[i] + origin
		var f := ((pts[i + 1] - pts[i - 1]) * Vector3(1, 0, 1)).normalized()
		var r := Vector3(-f.z, 0, f.x)
		var g := ground_y(p.x, p.z)
		var top := p.y - deep
		if top - g < 1.0:
			continue
		if _ground == null:
			var m := fposmod(p.x, 100.0)       # lejos de las esquinas, los faroles y las paradas
			if CityPlan.in_city(p) and not (absf(m - 28.0) < 5.1 or absf(m - 72.0) < 5.1) or not CityPlan.in_city(p) and i % 2 == 1:
				continue
			for k: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0]:      # sin tapar entradas de autos
				if not Lots.blocked(p + f * k + r * wide, 1.0) and not Lots.blocked(p + f * k - r * wide, 1.0):
					p += f * k
					break
		var legs := 0
		for s: float in [-1.0, 1.0]:
			var q := p + r * s * wide
			if _street(q) or _ground and _street(q + r * s * 1.2):
				continue
			legs += 1
			var gy := ground_y(q.x, q.z)
			var h := top - gy + 1.5
			var size := Vector3(1.3, h, 1.5) if _ground else Vector3(0.9, h, 1.1)
			var x := Transform3D(Basis(r, Vector3.UP, -f), Vector3(q.x, top - h * 0.5, q.z))
			b.box(x, size, tone)
			Models.box_shape(body, size, x)
		if legs > 0:
			b.box(Transform3D(Basis(r, Vector3.UP, -f), Vector3(p.x, top - 0.55, p.z)), Vector3(wide * 2.0 + 2.0, 1.2, 1.7 if _ground else 1.2), tone.darkened(0.1), true)
	add_child(body)
	if not b.empty():
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): b})
		add_child(n)


# --------------------------------------------------------------- estacion

## Punto del anden: `u` por la via, `off` metros al costado (siempre del lado del anden), `y` sobre la via.
func spot(u: float, off: float, y := 0.0) -> Transform3D:
	var x := on_track(tracks[station.line], u, off * float(station.side))
	var f := (-x.basis.z * Vector3(1, 0, 1)).normalized()
	x.basis = Basis(Vector3(-f.z, 0, f.x) * float(station.side), Vector3.UP, f * float(station.side) * -1.0)      # +X = hacia afuera
	x.origin.y += y - LIFT
	return x


static func _c(r: float, g: float, b: float) -> Color: return Color(r, g, b).srgb_to_linear() * 0.8


func _platform(air: Pausa = null) -> void:
	var con := MeshBuffer.new()
	var steel := MeshBuffer.new()
	var glow := MeshBuffer.new()
	var glass := MeshBuffer.new()
	var body := StaticBody3D.new()
	var c0: float = station.u
	var grey := _c(0.60, 0.59, 0.57)
	var pale := _c(0.74, 0.75, 0.76)
	var line := _c(0.45, 0.72, 0.16)
	var mid := (IN + OUT) * 0.5
	var step := 6.0
	var n := int(HALF * 2.0 / step)
	for i in n:
		if air and air.corto(): await air.sigue
		var u := c0 - HALF + (i + 0.5) * step
		var x := func(off: float, y: float) -> Transform3D: return spot(u, off, y)
		var long := step + 0.25
		con.box(x.call(mid, FLOOR - 0.17), Vector3(OUT - IN, 0.34, long), grey, true)
		con.box(x.call(IN + 0.95, FLOOR + 0.004), Vector3(0.34, 0.012, long), _c(0.95, 0.80, 0.10))
		con.box(x.call(mid + 0.4, FLOOR - 0.62), Vector3(OUT - IN - 1.0, 0.6, 0.45), grey.darkened(0.25), true)
		# Barrera baja con puertas, para que nadie caiga a la via
		steel.box(x.call(IN + 0.16, FLOOR + 0.62), Vector3(0.16, 1.24, long), pale)
		steel.box(x.call(IN + 0.16, FLOOR + 1.02), Vector3(0.18, 0.10, long), line)
		# Baranda de afuera
		steel.box(x.call(OUT - 0.08, FLOOR + 1.12), Vector3(0.08, 0.07, long), pale.darkened(0.3))
		steel.box(x.call(OUT - 0.08, FLOOR + 0.55), Vector3(0.05, 1.1, 0.06), pale.darkened(0.3))
		glass.box(x.call(OUT - 0.08, FLOOR + 0.56), Vector3(0.02, 0.98, long - 0.1), Color(1, 1, 1))
		Models.box_shape(body, Vector3(OUT - IN, 1.2, step * 2.0 + 0.3), x.call(mid, FLOOR - 0.6))      # se pisan de a dos: sin juntas donde hundirse
		Models.box_shape(body, Vector3(0.3, 2.6, long), x.call(IN + 0.10, FLOOR + 1.3))
		var gate := absf(u - _lift_u()) < 3.4
		if not gate:
			Models.box_shape(body, Vector3(0.2, 2.2, long), x.call(OUT, FLOOR + 1.1))
	for s: float in [-1.0, 1.0]:
		var e := spot(c0 + s * HALF, mid, FLOOR + 0.6)
		steel.box(e, Vector3(OUT - IN, 1.2, 0.08), pale)
		Models.box_shape(body, Vector3(OUT - IN, 2.6, 0.2), e)
	# Refugios con bancos y reloj, uno al lado del otro
	var roofs: Array = []
	for k in 8:
		var b := spot(c0 + (k - 3.5) * 11.2, OUT - 1.75, FLOOR)
		roofs.append(b * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO))
		if absf(c0 + (k - 3.5) * 11.2 - _lift_u()) > 7.5:
			Models.box_shape(body, Vector3(0.7, 0.9, 2.4), b * Transform3D(Basis.IDENTITY, Vector3(0.85, 0.45, 0)))
		glow.box(b * Transform3D(Basis.IDENTITY, Vector3(0.1, 2.72, 0)), Vector3(0.12, 0.04, 6.0), Color(0.95, 0.97, 1.0), true)
	if air and air.corto(): await air.sigue
	var roof := Models.multi(Models.pueblo("refugio"), roofs)
	roof.visibility_range_end = 420.0
	add_child(roof)
	if air and air.corto(): await air.sigue
	_lift(con, steel, glow, glass, body)
	if air and air.corto(): await air.sigue
	add_child(body)
	for e: Array in [["matte", con], ["metal", steel], ["emit", glow], ["glass", glass]]:
		if air and air.corto(): await air.sigue
		if not (e[1] as MeshBuffer).empty():
			var m := MeshInstance3D.new()
			m.mesh = Models.mesh_from({WorldMaterials.get_role(e[0]): e[1]})
			m.visibility_range_end = 420.0
			if e[0] in ["emit", "glass"]:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
	stand = spot(c0, mid + 0.4, FLOOR + 0.05).origin
	# Carteles con el nombre, de los dos lados
	for k: float in [-24.0, 0.0, 24.0]:
		if air and air.corto(): await air.sigue
		var at := spot(c0 + k, mid, FLOOR + 2.55)
		var plate := MeshBuffer.new()
		plate.box(at, Vector3(2.9, 0.72, 0.09), _c(0.93, 0.94, 0.93), true)
		plate.box(at * Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)), Vector3(2.92, 0.10, 0.10), line, true)
		var mi := MeshInstance3D.new()
		mi.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): plate})
		mi.visibility_range_end = 160.0
		add_child(mi)
		for s: float in [0.0, PI]:
			var y := at.basis.get_euler().y + s
			CityBuilder.sign_pair(self, station.jp, station.name, at.origin + Basis(Vector3.UP, y) * Vector3(0, 0.08, 0.06), y, 2.5, 0.36, Color(0.05, 0.06, 0.07), Color(0.1, 0.12, 0.14), 70.0)
	if air and air.corto(): await air.sigue
	_board = Label3D.new()
	_board.font = UITheme.font("cond")
	_board.font_size = 64
	_board.pixel_size = 0.0036
	_board.outline_size = 0
	_board.modulate = Color(1.0, 0.72, 0.2) * 1.5
	_board.shaded = false
	_board.double_sided = true
	_board.visibility_range_end = 45.0
	var bt := spot(c0 + 8.0, mid + 0.2, FLOOR + 2.6)
	_board.transform = bt
	add_child(_board)
	# Puertas abiertas mientras para
	var d := MeshBuffer.new()
	d.box(Transform3D.IDENTITY, Vector3(0.03, 2.02, 1.28), _c(0.34, 0.30, 0.27), true)
	var xf: Array = []
	for car in ShibKit.CARS:
		for q in 4:
			var u := c0 + (car - (ShibKit.CARS - 1) * 0.5) * ShibKit.CAR_L + (-7.38 + q * 4.92)
			xf.append(spot(u, 2.28 + 1.47, LIFT + 1.46))
	_doors = Models.multi(Models.mesh_from({WorldMaterials.get_role("matte"): d}), xf)
	_doors.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_doors.visible = false
	add_child(_doors)


func _lift_at() -> Vector3:
	var l: Vector2 = station.lift
	return Vector3(origin.x + l.x, 0, origin.z + l.y)


func _lift_u() -> float:
	var t: Dictionary = tracks[station.line]
	var p := _lift_at()
	var best := 0.0
	var near := INF
	var u: float = float(station.u) - HALF
	while u <= float(station.u) + HALF:
		var d := Vector2(on_track(t, u, 0.0).origin.x - p.x, on_track(t, u, 0.0).origin.z - p.z).length_squared()
		if d < near:
			near = d
			best = u
		u += 1.0
	return clampf(best, float(station.u) - HALF + 3.0, float(station.u) + HALF - 3.0)


## Ascensor vidriado de la vereda al anden, con el puente que los une.
func _lift(con: MeshBuffer, steel: MeshBuffer, glow: MeshBuffer, glass: MeshBuffer, body: StaticBody3D) -> void:
	var p := _lift_at()
	var u := _lift_u()
	var e := spot(u, OUT, FLOOR)
	var g := ground_y(p.x, p.z) + (0.15 if _ground == null else 0.0)
	var up := e.origin.y
	var yaw := e.basis.get_euler().y
	var b := Basis(Vector3.UP, yaw)
	var local := b.inverse() * (p - e.origin)
	p += b * Vector3(0, 0, -local.z)           # alineado con la puerta del anden
	var off := local.x
	var h := up - g + 3.0
	var pale := _c(0.74, 0.75, 0.76)
	var line := _c(0.45, 0.72, 0.16)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			steel.box(Transform3D(b, Vector3(p.x, g + h * 0.5, p.z) + b * Vector3(1.05 * sx, 0, 1.05 * sz)), Vector3(0.14, h, 0.14), pale)
	for k in 4:
		var q := b * Basis(Vector3.UP, k * PI * 0.5)
		glass.box(Transform3D(q, Vector3(p.x, g + 2.5 + (h - 2.5) * 0.5, p.z) + q * Vector3(1.05, 0, 0)), Vector3(0.03, h - 2.5, 2.0), Color(1, 1, 1))
		steel.box(Transform3D(q, Vector3(p.x, g + 2.45, p.z) + q * Vector3(1.05, 0, 0)), Vector3(0.12, 0.35, 2.2), line)
	con.box(Transform3D(b, Vector3(p.x, g + h + 0.08, p.z)), Vector3(2.5, 0.16, 2.5), pale, true)
	con.box(Transform3D(b, Vector3(p.x, g + 1.15, p.z)), Vector3(1.9, 2.3, 1.9), _c(0.32, 0.34, 0.37))
	glow.box(Transform3D(b, Vector3(p.x, g + 2.38, p.z)), Vector3(1.94, 0.10, 1.94), Color(0.9, 0.82, 0.66), true)
	Models.box_shape(body, Vector3(2.2, 2.6, 2.2), Transform3D(b, Vector3(p.x, g + 1.3, p.z)))
	var long := maxf(off - 1.0, 0.2)
	if off > 1.3:
		var c := e.origin + b * Vector3(long * 0.5, 0, 0)
		con.box(Transform3D(b, c + Vector3(0, -0.17, 0)), Vector3(long + 0.2, 0.34, 2.2), _c(0.60, 0.59, 0.57), true)
		for s: float in [-1.0, 1.0]:
			glass.box(Transform3D(b, c + b * Vector3(0, 0.6, 1.06 * s)), Vector3(long, 1.1, 0.03), Color(1, 1, 1))
			steel.box(Transform3D(b, c + b * Vector3(0, 1.15, 1.06 * s)), Vector3(long, 0.07, 0.08), pale)
			Models.box_shape(body, Vector3(long + 0.2, 2.4, 0.2), Transform3D(b, c + b * Vector3(0, 1.2, 1.1 * s)))
		con.box(Transform3D(b, c + Vector3(0, 2.75, 0)), Vector3(long + 0.4, 0.12, 2.5), _c(0.62, 0.64, 0.66), true)
	Models.box_shape(body, Vector3(long + 0.4, 0.4, 2.2), Transform3D(b, e.origin + b * Vector3(long * 0.5, -0.2, 0)))
	Models.box_shape(body, Vector3(0.2, 2.6, 2.2), Transform3D(b, e.origin + b * Vector3(maxf(off - 1.0, 0.25), 1.3, 0)))
	lift_top = e.origin + b * Vector3(-0.8, 0.05, 0)
	# De pie en la vereda, del lado donde haya lugar
	lift_low = Vector3(p.x, g, p.z)
	for s: float in [0.0, PI]:
		var y := yaw + PI * 0.5 + s
		CityBuilder.sign_pair(self, station.jp, "Estación " + station.name, Vector3(p.x, g + 3.4, p.z) + Basis(Vector3.UP, y) * Vector3(0, 0, 1.16), y, 1.9, 0.5, Color(0.98, 0.98, 0.95), Color(0.8, 0.9, 0.7), 110.0)


# --------------------------------------------------------------- trenes

## Punto de la via a `u` metros de su comienzo, con la curva repartida entre los tramos.
func on_track(k: Dictionary, u: float, side: float) -> Transform3D:
	var pts: PackedVector3Array = k.pts
	var f := clampf(u / float(k.len), 0.0, 0.9999) * (pts.size() - 1)
	var i := int(f)
	var a := pts[i]
	var b := pts[i + 1]
	var d := (b - a).normalized()
	var r := Vector3(-d.z, 0, d.x).normalized()
	return Transform3D(Basis.looking_at(d, Vector3.UP), a.lerp(b, f - i) + r * side + Vector3.UP * LIFT + origin)


## Cuanto tarda en volver a salir un tren.
func period(e: Array) -> float:
	var far: float = e[4].len
	return maxf(EVERY, (far + LONG) / SPEED + (DWELL + SPEED / SOFT + 6.0 if e[5] else 0.0))


## Metros que hizo la punta del tren a `t` segundos de salir. El que para frena, espera y arranca.
func progress(e: Array, t: float) -> float:
	if not e[5]:
		return t * SPEED
	var stop := halt(e)
	var dd := SPEED * SPEED / (2.0 * SOFT)
	var td := SPEED / SOFT
	var t1 := (stop - dd) / SPEED
	if t < t1:
		return t * SPEED
	t -= t1
	if t < td:
		return stop - dd + SPEED * t - SOFT * t * t * 0.5
	t -= td
	if t < DWELL:
		return stop
	t -= DWELL
	if t < td:
		return stop + SOFT * t * t * 0.5
	return stop + dd + SPEED * (t - td)


## Metros a los que queda la punta del tren parado en el anden.
func halt(e: Array) -> float:
	var c: float = station.u
	return (float(e[4].len) - c if e[2] == 1 else c) + LONG * 0.5


## Segundos desde que salio.
func since(e: Array) -> float: return fposmod(_t + e[3], period(e))


## Segundo en el que se detiene.
func halt_time(e: Array) -> float: return (halt(e) - SPEED * SPEED / (2.0 * SOFT)) / SPEED + SPEED / SOFT


## Segundos que faltan para que pare; 0 si esta parado.
func wait_time() -> float:
	var e: Array = trains[mine]
	var s := since(e)
	var h := halt_time(e)
	return 0.0 if s >= h and s < h + DWELL else fposmod(h - s, period(e))


func dwelling() -> bool: return mine >= 0 and wait_time() == 0.0
func dwell_left() -> float: return halt_time(trains[mine]) + DWELL - since(trains[mine])


## Adelanta el proximo tren para que llegue en `sec` segundos, si no hay uno a la vista.
func hurry(sec: float) -> void:
	var e: Array = trains[mine]
	if dwelling() or wait_time() <= sec:
		return
	var s := since(e)
	var h := halt_time(e)
	if s > h and s < h + DWELL + 30.0:      # recien se fue: que termine de alejarse
		sec = maxf(sec, 40.0)
		if wait_time() <= sec:
			return
	e[3] += wait_time() - sec


## Pone al tren que para con la punta en el metro `at` de su camino.
func put(at: float) -> void:
	var e: Array = trains[mine]
	e[3] += at / SPEED - since(e)


## Coche `i` del tren que para.
func car_xf(i: int) -> Transform3D:
	var e: Array = trains[mine]
	return _car(e, progress(e, since(e)), i)


func speed() -> float:
	var e: Array = trains[mine]
	return progress(e, since(e) + 0.05) * 20.0 - progress(e, since(e)) * 20.0


func _car(e: Array, u: float, i: int) -> Transform3D:
	var k: Dictionary = e[4]
	var v := u - (i + 0.5) * ShibKit.CAR_L
	var south: bool = e[2] == 1
	var x := on_track(k, float(k.len) - v if south else v, 2.28 if south else -2.28)      # tambien los trenes van por la izquierda
	if south:
		x.basis = x.basis.rotated(Vector3.UP, PI)
	return x


func move(t: float, p: Vector3) -> void:
	_t = t
	if trains.is_empty():
		return
	var near := INF
	var at := Vector3.ZERO
	var quien: Array = []
	for e: Array in trains:
		var k: Dictionary = e[4]
		var far: float = k.len
		var u := progress(e, since(e))
		var south: bool = e[2] == 1
		for i in ShibKit.CARS:
			var v: float = u - (i + 0.5) * ShibKit.CAR_L
			var w := far - v if south else v
			var x := _car(e, u, i)
			var back := i == ShibKit.CARS - 1
			if back:
				x.basis = x.basis.rotated(Vector3.UP, PI)
			if v < 0.0 or v > far or w < float(k.from):
				x.origin.y = -300.0
			if i == 0 or back:
				e[0].set_instance_transform(0 if i == 0 else 1, x)
			else:
				e[1].set_instance_transform(i - 1, x)
			var d := x.origin.distance_to(p)
			if d < near:
				near = d
				at = x.origin
				quien = e
				pasa = x
	pasa_v = absf(progress(quien, since(quien) + 0.05) - progress(quien, since(quien))) * 20.0 if near < 60.0 else 0.0
	_roar.global_position = at if near < 400.0 else p
	_roar.volume_db = -80.0 if near > 165.0 else -3.0
	_roar.pitch_scale = _pasa.tono(minf(near, 400.0), get_process_delta_time())
	if near < 170.0 and not _roar.playing:
		_roar.play()
	elif near > 190.0 and _roar.playing:
		_roar.stop()
	if p.distance_squared_to(stand) < 62500.0:
		var w := wait_time()
		_doors.visible = not aboard and w == 0.0 and dwell_left() < DWELL - 0.8 and dwell_left() > 0.8
		var s := "Tren en el andén" if w == 0.0 else "Próximo tren  %d:%02d" % [int(w) / 60, int(w) % 60]
		if s != _said:
			_said = s
			_board.text = s
