class_name Expressway
extends Node3D
## La autopista construida: rampa, puente atirantado sobre la bahia, isla con parador y tubos a cada barrio, con su transito,
## sus luces, el peaje automatico y los radares. Esta siempre armada; se dibuja por tramos segun la distancia.

const CHUNK := 20                 ## puntos por tramo (100 m)
const TOWERS := [1200.0, 1540.0]  ## x de las torres del puente
const TOWER_H := 78.0
const KIND := 1.0 / 32.0

var world: Node3D
var mat: ShaderMaterial
var traffic: ViaTraffic
var isle: ViaIsle
var _body: StaticBody3D
var _gates: Dictionary = {}       ## barrio -> [barrera, forma, abierta 0..1, cobrado]
var _radar := {}
var _lamps: PackedVector3Array = []
var _city_side: Node3D            ## lo que solo se ve desde el lado de la ciudad
var _signs: Array = []
var tower: MeshInstance3D


## Se conecta con el mundo. La geometria pudo haberse armado antes, en otro hilo (Warm).
func build(w: Node3D) -> void:
	world = w
	prepare()
	_skyline()
	isle.fixtures(world as OpenWorld)
	traffic = ViaTraffic.new()
	add_child(traffic)
	traffic.setup(world)


var _made := false
## Toda la geometria: no toca el mundo ni el arbol de nodos, asi que puede correr en otro hilo.
func prepare() -> void:
	if _made:
		return
	_made = true
	name = "Autopista"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Pais.ensure()      # los pilares miran el relieve: sin esto lo leia mientras otro hilo lo cargaba, y a veces cerraba el juego
	ViaPlan.ensure()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/via.gdshader")
	for k: Array in [["albedo_tex", "asphalt_albedo"], ["nh_tex", "asphalt_nh"], ["noise_tex", "noise"], ["grass_tex", "grass_albedo"]]:
		mat.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_city_side = Node3D.new()
	add_child(_city_side)
	_bridge()
	for id: String in ViaPlan.roads:
		if id != "puente" and not Warm.stop:
			if id.begins_with("muelle"):
				_deck(ViaPlan.roads[id])
			else:
				_tube(ViaPlan.roads[id])
	if not Warm.stop:
		_isle()


static func _c(kind: int, g := 0.0, b := 0.0, a := 0.0) -> Color: return Color(kind * KIND, g, b, a)


func _put(b: MeshBuffer, reach: float, parent: Node3D = null, solid := true, shade := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh_from({mat: b})
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0:
		m.visibility_range_end = reach
	(parent if parent else self).add_child(m)
	if solid:
		_solid(b.faces())
	return m


func _solid(f: PackedVector3Array) -> void:
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(f)
	var c := CollisionShape3D.new()
	c.shape = s
	_body.add_child(c)


## Rumbo horizontal en el punto `i`, promediado con sus vecinos.
static func _dir(p: PackedVector3Array, i: int) -> Vector3:
	var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
	return d.normalized()


# ---------------------------------------------------------------- puente

func _bridge() -> void:
	var r: Dictionary = ViaPlan.roads.puente
	var p: PackedVector3Array = r.pts
	var hw := 9.0
	for i0 in range(1, p.size() - 1, CHUNK):
		var deck := MeshBuffer.new()
		var rail := MeshBuffer.new()
		var solid := MeshBuffer.new()
		for i in range(i0, mini(i0 + CHUNK, p.size() - 1)):
			var a := p[i]
			var b := p[i + 1]
			var ra := _right(_dir(p, i))
			var rb := _right(_dir(p, i + 1))
			var u0: float = r.at[i]
			var u1: float = r.at[i + 1]
			var up := Vector3.UP
			_strip(deck, a, b, ra, rb, -hw, hw, u0, u1, _c(0, hw / 32.0))
			_strip(solid, a, b, ra, rb, -hw, hw, u0, u1, _c(0))
			if i < 4:
				continue      # la bocacalle queda libre
			for s: float in [-1.0, 1.0]:
				var e := hw + 0.05
				var col := _c(2, (s * e + 16.0) / 32.0, 0.0)
				_wall(rail, a + ra * e * s, b + rb * e * s, 0.0, 1.0, u0, u1, col, s < 0)
				_wall(rail, a + ra * (e + 0.35) * s, b + rb * (e + 0.35) * s, -1.6, 1.0, u0, u1, col, s > 0)
				rail.quad_pts(a + ra * e * s + up, b + rb * e * s + up, b + rb * (e + 0.35) * s + up, a + ra * (e + 0.35) * s + up, Vector2(u1 - u0, 0.3), col) if s < 0 else rail.quad_pts(a + ra * (e + 0.35) * s + up, b + rb * (e + 0.35) * s + up, b + rb * e * s + up, a + ra * e * s + up, Vector2(u1 - u0, 0.3), col)
				_wall(solid, a + ra * e * s, b + rb * e * s, -0.3, 3.2, u0, u1, col, s < 0)
				if a.x > 960.0:      # tira de color en el canto del tablero
					_wall(rail, a + ra * (e + 0.37) * s, b + rb * (e + 0.37) * s, -0.95, -0.70, u0, u1, _c(5, 0.55, 1.0), s > 0)
			if i > 12 and a.x < 1800.0:      # separador central
				for s: float in [-1.0, 1.0]:
					_wall(rail, a + ra * 0.22 * s, b + rb * 0.22 * s, 0.0, 0.85, u0, u1, _c(2, 0.5), s > 0)
				rail.quad_pts(a - ra * 0.22 + up * 0.85, a + ra * 0.22 + up * 0.85, b + rb * 0.22 + up * 0.85, b - rb * 0.22 + up * 0.85, Vector2(0.4, u1 - u0), _c(2, 0.5))
				_wall(solid, a, b, -0.2, 1.0, u0, u1, _c(2), true)
			if a.y > 3.0:      # panza del tablero
				var d0 := a - up * 1.6
				var d1 := b - up * 1.6
				rail.quad_pts(d0 - ra * (hw + 0.4), d0 + ra * (hw + 0.4), d1 + rb * (hw + 0.4), d1 - rb * (hw + 0.4), Vector2(18, u1 - u0), _c(10))
		_put(deck, 1500.0, _city_side, false)
		_put(rail, 1700.0, _city_side, false, true)
		_solid(solid.faces())
	# Columnas, faroles y torres
	var b := MeshBuffer.new()
	var steel := MeshBuffer.new()
	var lamp: Array = []
	var ground := func(q: Vector3) -> float: return maxf(Terrain.height(q.x, q.z), -9.0) if q.z < 800.0 else -9.0
	for i in range(6, p.size() - 8):
		var f := _dir(p, i)
		var a := p[i]
		if i % 8 == 0 and a.y > 4.0 and (a.x < TOWERS[0] - 40.0 or a.x > TOWERS[1] + 40.0) and a.x < ViaPlan.ISLE.position.x + 6.0:
			var g: float = ground.call(a)
			for s: float in [-5.0, 5.0]:
				b.box(Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), a + _right(f) * s + Vector3.UP * ((g - a.y) * 0.5 - 1.6)), Vector3(1.7, a.y - g, 1.7), _c(10))
			b.box(Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), a - Vector3.UP * 2.3), Vector3(16.0, 1.4, 2.2), _c(10))
	var k := 1
	while k * 40.0 < r.len - 60.0:
		var x := _at(r, k * 40.0)
		for s: float in [-1.0, 1.0]:
			lamp.append(Transform3D(Basis(Vector3.UP, atan2(-x[1].x, -x[1].z) + (0.0 if s > 0 else PI)), x[0] + _right(x[1]) * 9.25 * s + Vector3.UP))
			_lamps.append(x[0] + _right(x[1]) * 8.0 * s + Vector3.UP * 8.6)
		k += 1
	var post := MeshBuffer.new()
	post.box(Transform3D(Basis.IDENTITY, Vector3(0, 3.9, 0)), Vector3(0.16, 7.8, 0.16), _c(4))
	post.box(Transform3D(Basis.IDENTITY, Vector3(-0.7, 7.75, 0)), Vector3(1.6, 0.10, 0.22), _c(4))
	post.box(Transform3D(Basis.IDENTITY, Vector3(-1.1, 7.68, 0)), Vector3(0.8, 0.05, 0.2), _c(5, 0.1, 0.0), true)
	var mm := Models.multi(Models.mesh_from({mat: post}), lamp)
	mm.visibility_range_end = 700.0
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_city_side.add_child(mm)
	_cables(steel, b)
	_put(b, 0.0, _city_side, false, true)
	_put(steel, 0.0, _city_side, false)


static func _right(f: Vector3) -> Vector3: return Vector3(-f.z, 0, f.x)


## [punto, rumbo] a `u` metros del comienzo de una traza.
static func _at(r: Dictionary, u: float) -> Array:
	var i := clampi(int(u / r.len * (r.pts.size() - 1)), 0, r.pts.size() - 2)
	var t := clampf((u - r.at[i]) / maxf(r.at[i + 1] - r.at[i], 0.01), 0.0, 1.0)
	return [(r.pts[i] as Vector3).lerp(r.pts[i + 1], t), _dir(r.pts, i).lerp(_dir(r.pts, i + 1), t).normalized()]


func _strip(b: MeshBuffer, a: Vector3, z: Vector3, ra: Vector3, rz: Vector3, x0: float, x1: float, u0: float, u1: float, col: Color, x0b := INF, x1b := INF) -> void:
	var i := b.vert(a + ra * x0, Vector3.UP, Vector2(x0, u0), col)
	b.vert(a + ra * x1, Vector3.UP, Vector2(x1, u0), col)
	b.vert(z + rz * (x1 if x1b == INF else x1b), Vector3.UP, Vector2(x1 if x1b == INF else x1b, u1), col)
	b.vert(z + rz * (x0 if x0b == INF else x0b), Vector3.UP, Vector2(x0 if x0b == INF else x0b, u1), col)
	b.quad(i, i + 1, i + 2, i + 3)


func _wall(b: MeshBuffer, a: Vector3, z: Vector3, y0: float, y1: float, u0: float, u1: float, col: Color, flip: bool) -> void:
	var up := Vector3.UP
	var n := (z - a).cross(up).normalized() * (1.0 if flip else -1.0)
	var i := b.vert(a + up * y0, n, Vector2(u0, y0), col)
	b.vert(z + up * y0, n, Vector2(u1, y0), col)
	b.vert(z + up * y1, n, Vector2(u1, y1), col)
	b.vert(a + up * y1, n, Vector2(u0, y1), col)
	if flip:
		b.quad(i, i + 1, i + 2, i + 3)
	else:
		b.quad(i + 1, i, i + 3, i + 2)


## Dos torres con doble cable y tirantes iluminados, como el Rainbow Bridge.
func _cables(st: MeshBuffer, con: MeshBuffer) -> void:
	var z0 := ViaPlan.HUB.z
	var deck := func(x: float) -> float:
		var r: Dictionary = ViaPlan.roads.puente
		for i in range(1, r.pts.size()):
			if r.pts[i].x >= x:
				return lerpf(r.pts[i - 1].y, r.pts[i].y, clampf((x - r.pts[i - 1].x) / maxf(r.pts[i].x - r.pts[i - 1].x, 0.01), 0.0, 1.0))
		return 4.0
	for x: float in TOWERS:
		con.box(Transform3D(Basis.IDENTITY, Vector3(x, -3.0, z0)), Vector3(26, 14, 40), _c(10))
		for s: float in [-12.0, 12.0]:
			st.box(Transform3D(Basis.IDENTITY, Vector3(x, TOWER_H * 0.5 + 2.0, z0 + s)), Vector3(4.6, TOWER_H - 4.0, 3.6), _c(4))
			for c: float in [-2.35, 2.35]:
				st.box(Transform3D(Basis.IDENTITY, Vector3(x + c, TOWER_H * 0.5 + 6.0, z0 + s)), Vector3(0.1, TOWER_H - 16.0, 0.5), _c(5, 0.55, 1.0))
		for y: float in [deck.call(x) - 3.0, 44.0, 60.0, TOWER_H - 3.0]:
			st.box(Transform3D(Basis.IDENTITY, Vector3(x, y, z0)), Vector3(3.4, 3.2, 21.0), _c(4), true)
		st.box(Transform3D(Basis.IDENTITY, Vector3(x, TOWER_H + 1.0, z0 - 12.0)), Vector3(0.7, 0.7, 0.7), _c(5, 0.0))
		st.box(Transform3D(Basis.IDENTITY, Vector3(x, TOWER_H + 1.0, z0 + 12.0)), Vector3(0.7, 0.7, 0.7), _c(5, 0.0))
	var spans := [[TOWERS[0] - 170.0, 21.0, TOWERS[0], TOWER_H - 1.0, 0.10], [TOWERS[0], TOWER_H - 1.0, TOWERS[1], TOWER_H - 1.0, 0.135], [TOWERS[1], TOWER_H - 1.0, TOWERS[1] + 150.0, 6.4, 0.10]]
	for s: float in [-11.2, 11.2]:
		for e: Array in spans:
			var n := 28 if e[2] - e[0] > 300.0 else 14
			var last := Vector3.INF
			for i in n + 1:
				var t := float(i) / n
				var q := Vector3(lerpf(e[0], e[2], t), lerpf(e[1], e[3], t) - (e[2] - e[0]) * float(e[4]) * 4.0 * t * (1.0 - t), z0 + s)
				q.y = maxf(q.y, deck.call(q.x) + 1.4)
				if last != Vector3.INF:
					var m := (q + last) * 0.5
					var bs := Basis.looking_at((q - last).normalized())
					st.box(Transform3D(bs, m), Vector3(0.26, 0.26, q.distance_to(last) + 0.1), _c(5, 0.55, 1.0), true)
				last = q
				var dy: float = deck.call(q.x)
				if i > 0 and i < n and q.y - dy > 2.6:
					st.box(Transform3D(Basis.IDENTITY, Vector3(q.x, (q.y + dy) * 0.5, z0 + s * 0.88)), Vector3(0.12, q.y - dy, 0.12), _c(4))


# ---------------------------------------------------------------- tubos

func _tube(r: Dictionary) -> void:
	var p: PackedVector3Array = r.pts
	var n := p.size()
	var into: bool = r.way == "in"
	var hue := 0.3
	var open := ViaPlan.open_from(r.id)
	for i0 in range(0, n - 1, CHUNK):
		var b := MeshBuffer.new()
		var sh := MeshBuffer.new()
		var solid := MeshBuffer.new()
		for i in range(i0, mini(i0 + CHUNK, n - 1)):
			var a := p[i]
			var z := p[i + 1]
			var ra := _right(_dir(p, i))
			var rz := _right(_dir(p, i + 1))
			var h0: float = r.half[i]
			var h1: float = r.half[i + 1]
			var u0: float = r.at[i]
			var u1: float = r.at[i + 1]
			var from: float = u0 if into else r.len - u0
			var gate: float = r.len - from
			var sky := from < open - 1.0
			_strip(b, a, z, ra, rz, -h0, h0, u0, u1, _c(0 if sky else 1, h0 / 32.0, 1.0, 1.0 if sky else 0.0), -h1, h1)
			_strip(solid, a, z, ra, rz, -h0, h0, u0, u1, _c(1), -h1, h1)
			if from > 30.0:
				for s: float in [-1.0, 1.0]:
					_wall(solid, a + ra * h0 * s, z + rz * h1 * s, -0.3, 4.0, u0, u1, _c(1), true)
			if sky:      # la trinchera que baja desde la isla
				for s: float in [-1.0, 1.0]:
					var top0 := maxf(ViaPlan.IY - a.y, 0.0) + 0.9
					var top1 := maxf(ViaPlan.IY - z.y, 0.0) + 0.9
					if from > 28.0:
						_wall(b, a + ra * h0 * s, z + rz * h1 * s, 0.0, maxf(top0, top1), u0, u1, _c(2, 0.5, 1.0, 0.25), s < 0)
						_wall(b, a + ra * (h0 + 0.5) * s, z + rz * (h1 + 0.5) * s, -0.2, maxf(top0, top1), u0, u1, _c(2, 0.5, 1.0, 0.25), s > 0)
						var t := Vector3.UP * maxf(top0, top1)
						var q := [a + ra * h0 * s + t, z + rz * h1 * s + t, z + rz * (h1 + 0.5) * s + t, a + ra * (h0 + 0.5) * s + t]
						if s > 0:
							q.reverse()
						b.quad_pts(q[0], q[1], q[2], q[3], Vector2(u1 - u0, 0.5), _c(2, 0.5, 1.0, 0.25))
				continue
			var ca := _section(h0)
			var cz := _section(h1)
			for k in ca.size() - 1:
				var q := [a + ra * ca[k].x + Vector3.UP * ca[k].y, a + ra * ca[k + 1].x + Vector3.UP * ca[k + 1].y, z + rz * cz[k + 1].x + Vector3.UP * cz[k + 1].y, z + rz * cz[k].x + Vector3.UP * cz[k].y]
				var nr := ((q[3] - q[0]) as Vector3).cross(q[1] - q[0]).normalized()      # hacia adentro: el tubo se ve desde la calzada
				var j := b.vert(q[0], nr, Vector2(ca[k].x, u0), _c(3, ca[k].y / 8.0, hue, h0 * 0.52 / 8.0))
				b.vert(q[1], nr, Vector2(ca[k + 1].x, u0), _c(3, ca[k + 1].y / 8.0, hue, h0 * 0.52 / 8.0))
				b.vert(q[2], nr, Vector2(cz[k + 1].x, u1), _c(3, cz[k + 1].y / 8.0, hue, h1 * 0.52 / 8.0))
				b.vert(q[3], nr, Vector2(cz[k].x, u1), _c(3, cz[k].y / 8.0, hue, h1 * 0.52 / 8.0))
				b.quad(j + 1, j, j + 3, j + 2)
			if gate < 30.0:      # cascara de afuera: solo donde asoma
				for s: float in [-1.0, 1.0]:
					_wall(sh, a + ra * (h0 + 0.5) * s, z + rz * (h1 + 0.5) * s, -3.0, 6.1, u0, u1, _c(10), s > 0)
				sh.quad_pts(a - ra * (h0 + 0.5) + Vector3.UP * 6.1, a + ra * (h0 + 0.5) + Vector3.UP * 6.1, z + rz * (h1 + 0.5) + Vector3.UP * 6.1, z - rz * (h1 + 0.5) + Vector3.UP * 6.1, Vector2(10, u1 - u0), _c(10))
		_put(b, 420.0, null, false)
		if not sh.empty() and ViaPlan.side(p[i0]):
			_put(sh, 420.0, null, false, true)
		_solid(solid.faces())
	var k := 10.0
	while k < r.len:
		var x := _at(r, k)
		if (k if into else r.len - k) > open:
			_lamps.append(x[0] + Vector3.UP * 4.9)
		k += 24.0
	if into:
		_toll(r)
	_portal(r)


static func _section(h: float) -> Array: return [Vector2(-h, 0), Vector2(-h, 0.95), Vector2(-h, 3.6), Vector2(-h * 0.62, 5.1), Vector2(h * 0.62, 5.1), Vector2(h, 3.6), Vector2(h, 0.95), Vector2(h, 0)]


## Marco de hormigon con el cartel en cada boca.
func _portal(r: Dictionary) -> void:
	var into: bool = r.way == "in"
	var open := ViaPlan.open_from(r.id)
	var isle := _at(r, open if into else r.len - open)
	var ward := _at(r, r.len if into else 0.0)
	var name_: Array = ViaPlan.NAMES[r.arm]
	for e: Array in [[isle, true], [ward, false]]:
		var f: Vector3 = e[0][1] * (1.0 if into else -1.0) * (-1.0 if e[1] else 1.0)      # mira hacia afuera del tunel
		var h: float = r.half[0 if e[1] != into else r.half.size() - 1] if not e[1] else ViaPlan.TUBE
		var bs := Basis.looking_at(-f, Vector3.UP)
		var o: Vector3 = e[0][0] + f * 0.3
		var b := MeshBuffer.new()
		for s: float in [-1.0, 1.0]:
			b.box(Transform3D(bs, o + bs * Vector3(s * (h + 0.55), 2.6, 0)), Vector3(1.1, 5.6, 1.4), _c(10))
		b.box(Transform3D(bs, o + bs * Vector3(0, 6.35, 0)), Vector3(h * 2.0 + 2.2, 2.2, 1.4), _c(10), true)
		b.box(Transform3D(bs, o + bs * Vector3(0, 5.32, 0.72)), Vector3(h * 2.0, 0.12, 0.06), _c(5, 0.94, 0.0), true)
		_put(b, 500.0, null, true, true)
		if not e[1] and into:
			_ladera()
		var into_isle: bool = e[1]
		var txt := ("%s\n%s" % name_) if into_isle and into else ("海底道路  ·  Ciudad Neón" if not into_isle and not into else "進入禁止  ·  No entrar")
		_sign(txt, o + bs * Vector3(0, 6.4, 0.74), bs, 0.85 if into_isle and into else 0.6)


## Muro de contencion que recorta la ladera alrededor de las dos bocas.
func _ladera() -> void:
	var g := ViaPlan.gate("boca")
	var bs := Basis.looking_at(-(g[1] as Vector3), Vector3.UP)      # z hacia afuera del cerro
	var b := MeshBuffer.new()
	var o: Vector3 = g[0] - g[1] * 1.6
	for s: float in [-1.0, 1.0]:
		b.box(Transform3D(bs, o + bs * Vector3(s * 11.2, 3.5, 0)), Vector3(9.4, 17.0, 2.4), _c(10))
	b.box(Transform3D(bs, o + bs * Vector3(0, 9.9, 0)), Vector3(13.2, 5.0, 2.4), _c(10))
	b.box(Transform3D(bs, o + bs * Vector3(0, 12.4, 0.3)), Vector3(32.4, 0.7, 3.4), _c(10), true)
	b.box(Transform3D(bs, o + bs * Vector3(0, 3.0, 0.4)), Vector3(0.8, 6.4, 1.4), _c(10))
	_put(b, 900.0, null, true, true)


## Tablero de una mano del puente largo hacia Yokohama: baranda, tira de luz, faroles y columnas hasta el fondo del mar.
func _deck(r: Dictionary) -> void:
	var p: PackedVector3Array = r.pts
	var n := p.size()
	var up := Vector3.UP
	for i0 in range(0, n - 1, CHUNK):
		var deck := MeshBuffer.new()
		var rail := MeshBuffer.new()
		var solid := MeshBuffer.new()
		for i in range(i0, mini(i0 + CHUNK, n - 1)):
			var a := p[i]
			var z := p[i + 1]
			var ra := _right(_dir(p, i))
			var rz := _right(_dir(p, i + 1))
			var h0: float = r.half[i]
			var h1: float = r.half[i + 1]
			var u0: float = r.at[i]
			var u1: float = r.at[i + 1]
			var from: float = u0 if r.way == "in" else r.len - u0
			_strip(deck, a, z, ra, rz, -h0, h0, u0, u1, _c(0, h0 / 32.0, 1.0, 1.0), -h1, h1)
			_strip(solid, a, z, ra, rz, -h0, h0, u0, u1, _c(1), -h1, h1)
			if from < 30.0 or r.len - from < 12.0:
				continue
			for s: float in [-1.0, 1.0]:
				var col := _c(2, (s * h0 + 16.0) / 32.0, 0.0)
				_wall(rail, a + ra * h0 * s, z + rz * h1 * s, 0.0, 0.95, u0, u1, col, s < 0)
				_wall(rail, a + ra * (h0 + 0.35) * s, z + rz * (h1 + 0.35) * s, -1.4, 0.95, u0, u1, col, s > 0)
				var q := [a + ra * h0 * s + up * 0.95, z + rz * h1 * s + up * 0.95, z + rz * (h1 + 0.35) * s + up * 0.95, a + ra * (h0 + 0.35) * s + up * 0.95]
				if s > 0:
					q.reverse()
				rail.quad_pts(q[0], q[1], q[2], q[3], Vector2(u1 - u0, 0.3), col)
				_wall(rail, a + ra * (h0 + 0.37) * s, z + rz * (h1 + 0.37) * s, -0.85, -0.6, u0, u1, _c(5, 0.55, 1.0), s > 0)
				_wall(solid, a + ra * h0 * s, z + rz * h1 * s, -0.3, 3.0, u0, u1, col, s < 0)
			var d0 := a - up * 1.4
			var d1 := z - up * 1.4
			rail.quad_pts(d0 - ra * (h0 + 0.35), d0 + ra * (h0 + 0.35), d1 + rz * (h1 + 0.35), d1 - rz * (h1 + 0.35), Vector2(9, u1 - u0), _c(10))
			if i % 10 == 0 and a.y > 5.0 and not ViaPlan.isle_has(a):
				var otro: PackedVector3Array = ViaPlan.roads[r.arm + ("_out" if r.way == "in" else "_in")].pts
				var libre := true
				for q in otro:
					if q.y < a.y - 1.0 and Vector2(q.x - a.x, q.z - a.z).length() < 9.0:
						libre = false
						break
				if libre:
					var g := -9.5 if Pais.en_neon(a.x, a.z) else maxf(Pais.raw(a.x, a.z) - 1.0, -9.5)
					rail.box(Transform3D(Basis.looking_at(_dir(p, i)), Vector3(a.x, (a.y - 1.4 + g) * 0.5, a.z)), Vector3(2.4, a.y - 1.4 - g, 1.6), _c(10))
					rail.box(Transform3D(Basis.looking_at(_dir(p, i)), a - up * 1.9), Vector3(8.4, 1.1, 2.0), _c(10))
			if i % 9 == 4:
				var side := 1.0 if r.way == "in" else -1.0
				var bs := Basis.looking_at(_dir(p, i))
				var at := a + ra * (h0 + 0.18) * side
				rail.box(Transform3D(bs, at + up * 4.4), Vector3(0.14, 7.0, 0.14), _c(4))
				rail.box(Transform3D(bs, at + up * 7.9 - ra * side * 0.8), Vector3(1.7, 0.1, 0.2), _c(4))
				rail.box(Transform3D(bs, at + up * 7.82 - ra * side * 1.2), Vector3(0.8, 0.06, 0.2), _c(5, 0.1, 0.0), true)
				_lamps.append(a + up * 7.6)
		_put(deck, 2200.0, null, false)
		_put(rail, 2600.0, null, false, true)
		_solid(solid.faces())
	if r.way == "in":
		_toll(r)
		var x := _at(r, 175.0)
		var bs := Basis.looking_at(x[1], up)
		_sign("%s\n%s" % ViaPlan.NAMES[r.arm], x[0] + bs * Vector3(0, 6.6, 0.3), bs, 0.8, Vector2(5.4, 2.4))


## Cartel verde de autopista: el japones manda y abajo va el español.
func _sign(t: String, at: Vector3, bs: Basis, size := 1.0, board := Vector2.ZERO) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	l.font_size = 72
	l.pixel_size = 0.0125 * size
	l.outline_size = 0
	l.line_spacing = -8.0
	l.shaded = false
	l.modulate = Color(0.95, 0.97, 0.95)
	l.double_sided = false
	l.visibility_range_end = 260.0
	add_child(l)
	l.transform = Transform3D(bs, at)
	if board != Vector2.ZERO:
		var m := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(board.x, board.y, 0.12)
		m.mesh = q
		m.material_override = _green()
		m.visibility_range_end = 420.0
		add_child(m)
		m.transform = Transform3D(bs, at - bs.z * 0.08)


var _g: StandardMaterial3D
func _green() -> StandardMaterial3D:
	if _g == null:
		_g = StandardMaterial3D.new()
		_g.albedo_color = Color("0b5a36")
		_g.emission_enabled = true
		_g.emission = Color("0b5a36")
		_g.emission_energy_multiplier = 0.5
		_g.roughness = 0.6
	return _g


# ---------------------------------------------------------------- peaje

## Barrera automatica al final del tubo de ida. Si el telefono todavia esta armando el barrio, no abre hasta que este listo.
func _toll(r: Dictionary) -> void:
	var x := _at(r, r.len - 74.0)
	var f: Vector3 = x[1]
	var h := ViaPlan.TUBE
	var b := MeshBuffer.new()
	var bs := Basis.looking_at(f, Vector3.UP)
	b.box(Transform3D(bs, x[0] + bs * Vector3(0, 4.35, 0)), Vector3(h * 1.9, 0.5, 0.6), _c(10), true)
	b.box(Transform3D(bs, x[0] + bs * Vector3(0, 4.05, 0.05)), Vector3(h * 1.8, 0.08, 0.5), _c(5, 0.76, 0.0), true)
	_put(b, 260.0, null, false)
	_sign("ETC  ·  Peaje %s" % Life.money(TOLL), x[0] + bs * Vector3(0, 4.36, 0.34), bs, 0.42)
	var arm := MeshInstance3D.new()
	var a := MeshBuffer.new()
	for k in 8:
		a.box(Transform3D(Basis.IDENTITY, Vector3(0.45 + k * h * 0.235, 0, 0)), Vector3(h * 0.235, 0.13, 0.05), Color(0.85, 0.08, 0.05) if k % 2 else Color(0.9, 0.9, 0.9), true)
	arm.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): a})
	arm.visibility_range_end = 260.0
	add_child(arm)
	arm.transform = Transform3D(bs, x[0] + bs * Vector3(-h + 0.1, 1.05, 0))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var c := Models.box_shape(body, Vector3(h * 2.0, 4.6, 0.25), Transform3D(Basis.IDENTITY, Vector3(h, 1.2, 0)))
	add_child(body)
	body.transform = arm.transform
	_gates[r.arm] = {"arm": arm, "xf": arm.transform, "shape": c, "k": 0.0, "paid": false, "at": x[0], "f": f}


const TOLL := 8.0

func _tolls(dt: float, p: Vector3) -> void:
	for w: String in _gates:
		var g: Dictionary = _gates[w]
		var v: Vector3 = p - g.at
		var al := v.dot(g.f)
		var close := v.length_squared() < 3600.0 and absf(v.y) < 6.0
		var ready: bool = world.ward_ready("pais")
		var want := close and ready
		if want and not g.paid and al < 0.0 and al > -40.0 and world.fleet.driving:
			g.paid = true
			Life.bank.pay(TOLL, "Peaje a " + ViaPlan.NAMES[w][1])
			AudioManager.ui("beep_high", -8.0)
			Life.notify("ETC · Peaje cobrado", "%s · %s" % [ViaPlan.NAMES[w][1], Life.money(TOLL)], "good")
		elif close and not ready and al > -30.0 and al < 0.0 and not g.get("said", false):
			g["said"] = true
			Life.notify("Leyendo el ETC…", "La barrera abre en un momento.")
		if al > 20.0 or v.length_squared() > 14400.0:
			g.paid = false
			g.erase("said")
		var k := move_toward(float(g.k), 1.0 if want or al > 1.0 and al < 60.0 else 0.0, dt * 1.7)
		if k != g.k:
			g.k = k
			(g.arm as Node3D).global_transform = (g.xf as Transform3D) * Transform3D(Basis(Vector3.BACK, k * 1.45), Vector3.ZERO)
			(g.shape as CollisionShape3D).disabled = k > 0.35


# ---------------------------------------------------------------- radares

const RADARS := [430.0, 860.0]

func _radars(p: Vector3) -> void:
	var car: Vehicle = world.fleet.driving
	if car == null:
		return
	var n := ViaPlan.near(p)
	if n.is_empty() or n.id != "puente":
		_radar.clear()
		return
	for u: float in RADARS:
		var was: float = _radar.get(u, n.u)
		if (was - u) * (n.u - u) < 0.0:
			var kmh := car.linear_velocity.length() * 3.6
			AudioManager.ui("shutter", -4.0)
			Life.s["radar"] = maxf(float(Life.s.get("radar", 0.0)), kmh)
			if kmh > ViaPlan.LIMIT + 12.0:
				var fine := snappedf(20.0 + (kmh - ViaPlan.LIMIT) * 0.6, 5.0) if SaveSystem.setting("fines") else 0.0
				if fine > 0.0:
					Life.bank.pay(fine, "Multa por velocidad")
				Life.notify("¡Flash! %d km/h" % int(kmh), ("Máxima %d. Multa de %s." % [int(ViaPlan.LIMIT), Life.money(fine)]) if fine > 0.0 else "Tu récord en el puente: %d km/h." % int(Life.s.radar), "warn")
			elif kmh > 40.0:
				Life.notify("Radar: %d km/h" % int(kmh), "Dentro del límite.")
		_radar[u] = n.u


# ---------------------------------------------------------------- isla

func _isle() -> void:
	var g := ViaIsle.new()
	g.via = self
	add_child(g)
	g.build()
	isle = g
	_lamps.append_array(g.lamps)


# ---------------------------------------------------------------- la otra orilla

## Ciudad Neon vista desde el resto del pais: su isla y sus torres en una sola malla. Cuando se vuelve, la ciudad de verdad ocupa su lugar.
var lejana: Node3D
func _skyline() -> void:
	lejana = Node3D.new()
	add_child(lejana)
	var xf: Array = []
	var col: Array = []
	var cus: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for bd: Dictionary in CityPlan.buildings:
		var h: float = bd.h
		if h < 12.0:
			continue
		xf.append(Transform3D(Basis.from_scale(Vector3(bd.w, h, bd.d)), Vector3(bd.c.x, h * 0.5, bd.c.z)))
		var led: int = [CityGlow.Led.PLAIN, CityGlow.Led.PLAIN, CityGlow.Led.CROWN, CityGlow.Led.SCREEN, CityGlow.Led.WAVE][rng.randi() % 5]
		col.append(CityGlow.pack(CityGlow.PAL[rng.randi() % 8], led, rng.randi() % 8))
		cus.append(Color(rng.randf(), [0, 1, 4, 5][rng.randi() % 4] / 8.0, rng.randf(), rng.randf()))
	if not xf.is_empty():
		var n := Models.multi(CityBuilder._unit_cube(), xf, col, cus)
		n.material_override = world.city.facade_far
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lejana.add_child(n)
	lejana.add_child(Outskirts.isla(world.outskirts.mat))
	lejana.visible = false
	tower = MeshInstance3D.new()
	tower.mesh = ShibMarks.far_tower()
	tower.transform = ShibMarks.find(ShibuyaPlan.wards.tokio, "torre")
	tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tower)


## Desde el campo o desde otro lugar se ve la silueta; en la isla, la ciudad de verdad.
func show_city(on: bool) -> void:
	_city_side.visible = on
	lejana.visible = not on
	isle.visible = true
	for k in _signs:
		k.visible = on


# ---------------------------------------------------------------- bucle

func lamps(p: Vector3) -> Array:
	var o := []
	for q in _lamps:
		if q.distance_squared_to(p) < 3600.0:
			o.append([q, q])
	return o


var _cyc := -1.0
func update(p: Vector3, dt: float) -> void:
	tower.visible = not world.tiene("tokio")      # la torre roja se ve desde todos lados
	if p.x < 540.0 and world.zone == "" and p.z > -1700.0 or world.zone not in ["", "pais"] or world.zone == "pais" and not ViaPlan.on(p) and not ViaPlan.ARMS.keys().any(func(w: String) -> bool: return p.distance_to(ViaPlan.gate(w)[0]) < 300.0):      # lejos de la autopista no hay a quien mostrarle autos
		if traffic.enabled:
			traffic.stop()
		return
	var c := Life.hour() / 24.0 * 3.0
	if absf(c - _cyc) > 0.02:
		_cyc = c
		mat.set_shader_parameter("cycle", fposmod(c, 1.0))
	isle.town.tick(p, dt, world)
	traffic.enabled = true
	_tolls(dt, p)
	_radars(p)
