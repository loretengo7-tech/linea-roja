class_name ShibMarks
extends Node3D
## Monumentos de Akihabara y Tokio modelados aparte: la torre roja con su mirador, el templo con su puerta grande, la puerta de la calle
## Daimon, el santuario Myojin, toriis, campana y faroles de piedra. Cada uno es una sola malla con el material `hito`.

const RED := "a8351f"
const WHITE := "d9d0bf"
const TILE := "3b464e"
const COPPER := "4d7a68"
const GOLD := "d9a63a"
const WOOD := "4c3122"
const STONE := "8f8d86"
const STEEL := "e2491c"
const PALE := "f1eee6"

## Por barrio: [que es, x, z, rumbo hacia donde mira (x, z)]. Coordenadas locales.
const PLACES := {
	"akihabara": [["myojin", -325.0, -338.0, -0.55, 0.835], ["puerta_chica", -346.0, -306.0, -0.55, 0.835], ["torii", -322.0, -272.0, 0.35, 0.94], ["campana", -300.0, -352.0, -0.55, 0.835], ["faroles", -325.0, -338.0, -0.55, 0.835]],
	"tokio": [["torre", -267.5, -154.5, 0.832, 0.555], ["templo", -14.0, -26.0, 0.993, 0.12], ["puerta", 142.0, -8.0, 0.993, 0.12], ["daimon", 376.5, 22.0, 0.99, 0.10], ["campana", 96.0, -44.0, -0.12, 0.993], ["torii", -248.0, -270.0, 0.3, 0.95], ["faroles", -14.0, -26.0, 0.993, 0.12]],
}
const DECK := 146.0              ## piso del mirador de la torre, sobre su base
const NAMES := {"torre": "Torre Akai", "templo": "Templo Zōjō", "puerta": "Gran puerta roja", "daimon": "Puerta Daimon", "myojin": "Santuario Myōjin"}

static var _mat: ShaderMaterial
static var _mesh: Dictionary = {}
var ward: Ward
var _b: MeshBuffer
var _solid: Array = []           ## [transform, tamaño] de las cajas de colision, en el marco del monumento
var _canto: Array = []           ## tramos del canto de los techos: [desde, hasta]


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/hito.gdshader")
		_mat.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	return _mat


## Marco de un monumento en el mundo: +Z hacia donde mira, +X a su derecha vista de frente.
static func frame(w: Ward, e: Array) -> Transform3D:
	var f := Vector3(e[3], 0, e[4]).normalized()
	var ahead := {"torre": 38.0, "templo": 34.0, "myojin": 17.0}.get(e[0], 0.0) as float      # la altura es la del frente, por donde se llega
	var y := w.height(w.origin.x + e[1] + f.x * ahead, w.origin.z + e[2] + f.z * ahead) + 0.12
	return Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), Vector3(w.origin.x + e[1], y, w.origin.z + e[2]))


## Nada de arboles ni postes adentro de un monumento, ni tapando el paso de las puertas.
static func blocks(w: Ward, at: Vector3) -> bool:
	if w.info.has("hitos"):
		return JapanMarks.covers(w, at)
	for e: Array in PLACES.get(w.id, []):
		var r: float = {"torre": 36.0, "templo": 30.0, "puerta": 16.0, "daimon": 11.0, "myojin": 18.0, "puerta_chica": 9.0, "torii": 6.0, "campana": 6.0}.get(e[0], 0.0)
		var d := Vector2(at.x - w.origin.x - e[1], at.z - w.origin.z - e[2])
		if d.length_squared() < r * r:
			return true
		if r > 0.0:      # el eje de llegada, de los dos lados en las puertas
			var f := Vector2(e[3], e[4]).normalized()
			var a := d.dot(f)
			if absf(d.dot(f.orthogonal())) < 6.0 and a < r + 26.0 and a > (-r - 20.0 if e[0] in ["puerta", "daimon", "puerta_chica", "torii"] else 0.0):
				return true
	return false


static func find(w: Ward, what: String) -> Transform3D:
	for e: Array in PLACES.get(w.id, []):
		if e[0] == what:
			return frame(w, e)
	return Transform3D.IDENTITY


## Locales que viven adentro de un monumento: se suman a los del barrio.
static func venues(w: Ward) -> Array:
	if w.id != "tokio":
		return []
	var t := find(w, "torre")
	var o := t.basis.z
	var p := t * Vector3(0, 0.35, 22.0 + TORRE_Z) - w.origin
	var out := t * Vector3(0, 0, 25.5 + TORRE_Z) - w.origin
	return [{"tipo": "mall", "tema": "mall", "nombre": "Torre Akai · Galería", "jp": "赤い塔モール", "color": "ff4a1c", "foco": "recuerdos", "x": p.x, "y": p.y, "z": p.z, "ox": o.x, "oz": o.z, "w": 26.0, "d": 30.0, "out": [out.x, out.z]}]


const TORRE_Z := 6.0             ## cuanto sobresale hacia la calle el edificio de la base


## Puntos para usar: [lugar, texto, accion, datos, radio].
static func spots(w: Ward) -> Array:
	if w.info.has("hitos"):
		return JapanMarks.spots_of(w)
	var o := []
	for e: Array in PLACES.get(w.id, []):
		var t := frame(w, e)
		match e[0]:
			"torre":
				o.append([t * Vector3(16.5, 1.4, 24.0 + TORRE_Z), "Subir al mirador (¥1.800)", "deck_up", {"to": t * Vector3(0, DECK + 0.3, 9.4), "yaw": t.basis.get_euler().y, "cost": 12.0}, 2.6])
				o.append([t * Vector3(0, DECK + 1.2, 6.2), "Bajar en ascensor", "deck_down", {"to": t * Vector3(16.5, 0.4, 26.5 + TORRE_Z), "yaw": t.basis.get_euler().y}, 2.2])
				for q: Array in [[0.0, 12.6, 0.0], [12.6, 0.0, 90.0], [0.0, -12.6, 180.0], [-12.6, 0.0, 270.0]]:
					o.append([t * Vector3(q[0], DECK + 1.2, q[1]), "Mirar por el telescopio", "scope", {"yaw": t.basis.get_euler().y + deg_to_rad(q[2])}, 1.7])
			"templo", "myojin":
				var z := 23.2 if e[0] == "templo" else 11.6
				var y := 3.4 if e[0] == "templo" else 2.2
				o.append([t * Vector3(0, y, z), "Rezar en el altar (¥150)", "shrine", {}, 2.4])
				o.append([t * Vector3(6.0, y, z), "Comprar un amuleto (¥900)", "amulet", {"k": e[0]}, 2.0])
				o.append([t * Vector3(-6.0, y, z), "Escribir un deseo (¥600)", "ema", {"k": e[0]}, 2.0])
			"campana": o.append([t * Vector3(0, 2.0, 2.6), "Tocar la campana (¥300)", "bell", {}, 2.4])
			"torii": o.append([t * Vector3(0, 1.2, 0.0), "Foto bajo el torii", "mark_photo", {"n": "el torii"}, 2.6])
			"puerta": o.append([t * Vector3(0, 1.2, 10.5), "Foto con la gran puerta", "mark_photo", {"n": "la gran puerta"}, 2.6])
	return o


func setup(w: Ward, air: Pausa = null) -> void:
	ward = w
	name = "Monumentos"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for e: Array in PLACES.get(w.id, []):
		if air and air.corto(): await air.sigue
		_raise(e)


func _raise(e: Array) -> void:
	var id: String = e[0]
	var key := id if id != "faroles" else "faroles_" + ward.id
	if not _mesh.has(key):
		_b = MeshBuffer.new()
		_solid = []
		_canto = []
		call("_" + id)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _b.arrays())
		am.surface_set_material(0, material())
		_mesh[key] = [am, _solid, _canto]
	var t := frame(ward, e)
	var n := MeshInstance3D.new()
	n.mesh = _mesh[key][0]
	n.transform = t
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.visibility_range_end = {"faroles": 140.0, "campana": 260.0, "torii": 320.0, "daimon": 420.0}.get(id, 0.0)
	add_child(n)
	for q: Array in _mesh[key][2]:      # por el canto del techo gotea cuando llueve
		var u: Vector3 = t * (q[0] as Vector3)
		Cables.anota(u, t * (q[1] as Vector3), 0.0, u.y - t.origin.y, true)
	var body := StaticBody3D.new()
	body.transform = t
	for s: Array in _mesh[key][1]:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = s[1]
		c.transform = s[0]
		body.add_child(c)
	add_child(body)
	var words: Array = {"puerta": [["大門", 0.0, 4.75, 1.86, 1.0], ["増上", 0.0, 4.75, -1.86, 1.0]], "daimon": [["大門", 0.0, 7.55, 1.72, 1.3], ["大門", 0.0, 7.55, -1.72, 1.3]], "torii": [["鳥居", 0.0, 6.35, 0.42, 0.5]], "templo": [["大殿", 0.0, 13.2, 17.4, 1.5]], "myojin": [["明神", 0.0, 7.7, 11.45, 0.9]], "torre": [["赤い塔 · TORRE AKAI", 0.0, 7.2, 22.25 + TORRE_Z, 1.8]]}.get(id, [])
	for q: Array in words:
		var l := Label3D.new()
		l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
		l.text = q[0]
		l.font_size = 96
		l.outline_size = 0
		l.pixel_size = float(q[4]) / 96.0
		l.modulate = Color("1c1210") if id == "puerta" else Color("ffdf9a")
		l.position = t * Vector3(q[1], q[2], q[3])
		l.basis = t.basis if float(q[3]) > 0.0 else t.basis.rotated(Vector3.UP, PI)
		l.double_sided = false
		l.visibility_range_end = 220.0
		add_child(l)


# --------------------------------------------------------------- piezas

static func col(hex: String, k: int) -> Color:
	var c := Color(hex)
	c.a = k / 16.0
	return c


func _box(at: Vector3, s: Vector3, c: Color, yaw := 0.0, bottom := true) -> void:
	_b.box(Transform3D(Basis(Vector3.UP, yaw), at), s, c, bottom)


func _wall(at: Vector3, s: Vector3, yaw := 0.0) -> void:
	_solid.append([Transform3D(Basis(Vector3.UP, yaw), at), s])


func _both(at: Vector3, s: Vector3, c: Color) -> void:
	_box(at, s, c)
	_wall(at, s)


## Viga entre dos puntos.
func _beam(a: Vector3, z: Vector3, th: float, c: Color, tv := 0.0) -> void:
	var d := z - a
	var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD
	_b.box(Transform3D(Basis.looking_at(d.normalized(), up), (a + z) * 0.5), Vector3(th, tv if tv > 0.0 else th, d.length()), c, true)


func _tube(a: Vector3, z: Vector3, r0: float, r1: float, c: Color, sides := 10, cap := false) -> void:
	var d := (z - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var l := a.distance_to(z)
	var base := _b.v.size()
	for i in sides + 1:
		var t := TAU * i / sides
		var n := u * cos(t) + w * sin(t)
		_b.vert(a + n * r0, n, Vector2(t * r0, 0), c)
		_b.vert(z + n * r1, n, Vector2(t * r0, l), c)
	for i in sides:
		var q := base + i * 2
		_b.quad(q, q + 1, q + 3, q + 2)
	if cap:
		var m := _b.vert(z, d, Vector2.ZERO, c)
		var f := _b.v.size()
		for i in sides + 1:
			var t := TAU * i / sides
			_b.vert(z + (u * cos(t) + w * sin(t)) * r1, d, Vector2(cos(t), sin(t)), c)
		for i in sides:
			_b.idx.append_array([m, f + i + 1, f + i])


## Perfil del faldon: mas parado cerca de la cumbrera, como en los templos.
static func _slope(t: float) -> float: return 0.52 * t + 0.48 * t * t


## Techo irimoya: cuatro aguas curvas abajo y dos arriba, con los aleros levantados en las esquinas. `y` es la altura del alero.
func _roof(w: float, d: float, y: float, rise: float, lift: float, c: Color, at := Vector3.ZERO, soffit := 3.0, side := RED) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var ga := hw - hd * 0.52                       # hasta donde llega la cumbrera
	var top := func(x: float, z: float, mid: bool) -> Vector3:
		var tz := 1.0 - absf(z) / hd
		var t := tz if mid else minf(tz, (hw - absf(x)) / hd)
		return at + Vector3(x, y + rise * _slope(clampf(t, 0.0, 1.0)) + lift * pow(absf(x) / hw, 4.0) * pow(absf(z) / hd, 4.0), z)
	var parts := [[-hw, -ga, 5, false], [-ga, ga, 10, true], [ga, hw, 5, false]]
	for q: Array in parts:
		var nx: int = q[2]
		var nz := 14
		var base := _b.v.size()
		for i in nx + 1:
			var x: float = lerpf(q[0], q[1], float(i) / nx)
			for j in nz + 1:
				var z := lerpf(-hd, hd, float(j) / nz)
				var p: Vector3 = top.call(x, z, q[3])
				var e := 0.12
				var x0 := clampf(x - e, minf(q[0], q[1]), maxf(q[0], q[1]))
				var x1 := clampf(x + e, minf(q[0], q[1]), maxf(q[0], q[1]))
				var dx: Vector3 = (top.call(x1, z, q[3]) as Vector3) - (top.call(x0, z, q[3]) as Vector3)
				var dz: Vector3 = (top.call(x, minf(z + e, hd), q[3]) as Vector3) - (top.call(x, maxf(z - e, -hd), q[3]) as Vector3)
				var hip: bool = not q[3] and (hw - absf(x)) < hd - absf(z)
				_b.vert(p, dz.cross(dx).normalized(), Vector2(z, hw - absf(x)) if hip else Vector2(x, hd - absf(z)), c)
		for i in nx:
			for j in nz:
				var a := base + i * (nz + 1) + j
				_b.quad(a, a + 1, a + nz + 2, a + nz + 1)
	# Timpano: la pared triangular entre la cumbrera y las aguas de los costados
	for s: float in [-1.0, 1.0]:
		for j in 14:
			var z0 := lerpf(-hd, hd, j / 14.0)
			var z1 := lerpf(-hd, hd, (j + 1) / 14.0)
			var a: Vector3 = top.call(ga * s, z0, false)
			var b: Vector3 = top.call(ga * s, z1, false)
			var u: Vector3 = top.call(ga * s, z0, true)
			var v: Vector3 = top.call(ga * s, z1, true)
			if u.y - a.y < 0.02 and v.y - b.y < 0.02:
				continue
			if s > 0.0:
				_b.quad_pts(b, a, u, v, Vector2.ONE, col(WHITE, 1))
			else:
				_b.quad_pts(a, b, v, u, Vector2.ONE, col(WHITE, 1))
	# Alero: canto con la punta dorada y cielorraso con cabios
	var ring := PackedVector3Array()
	for q: Array in [[-hw, -hd, hw, -hd], [hw, -hd, hw, hd], [hw, hd, -hw, hd], [-hw, hd, -hw, -hd]]:
		for i in 8:
			var k := i / 8.0
			ring.append(top.call(lerpf(q[0], q[2], k), lerpf(q[1], q[3], k), false))
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var dn := Vector3.DOWN * 0.42 * clampf(d / 15.0, 0.28, 1.0)
		_b.quad_pts(b + dn, a + dn, a, b, Vector2(a.distance_to(b), 0.42), col(WOOD, 4))
		if a.distance_to(b) > 0.8:
			_canto.append([a + dn, b + dn])
		var m := Vector3(1.0 - soffit / hw, 0, 1.0 - soffit / hd)
		var ia := at + (a - at) * m + Vector3(0, y - 0.1, 0)
		var ib := at + (b - at) * m + Vector3(0, y - 0.1, 0)
		_b.quad_pts(a + dn, b + dn, ib, ia, Vector2(a.distance_to(b), soffit), col(side, 4))
	# Cumbrera y limatesas, a la medida del techo
	var ry := y + rise
	var g := clampf(d / 15.0, 0.22, 1.0)
	_box(at + Vector3(0, ry + 0.28 * g, 0), Vector3(ga * 2.0 + 0.7 * g, 0.75 * g, 0.62 * g), c.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		_box(at + Vector3((ga + 0.35 * g) * s, ry + 0.45 * g, 0), Vector3(0.42, 1.1, 0.95) * g, c.darkened(0.2))
		if d > 11.0:      # colas doradas solo en los edificios grandes
			_beam(at + Vector3((ga + 0.30 * g) * s, ry + 0.9 * g, 0), at + Vector3((ga + 0.05 * g) * s, ry + 1.7 * g, 0), 0.40 * g, col(GOLD, 7))
			_beam(at + Vector3((ga + 0.05 * g) * s, ry + 1.6 * g, 0), at + Vector3((ga - 0.35 * g) * s, ry + 2.0 * g, 0), 0.26 * g, col(GOLD, 7))
		for r: float in [-1.0, 1.0]:
			var last: Vector3 = top.call(ga * s, hd * 0.48 * r, false)
			for i in range(1, 6):
				var k := i / 5.0
				var p: Vector3 = top.call(lerpf(ga, hw, k) * s, lerpf(hd * 0.48, hd, k) * r, false)
				_beam(last + Vector3.UP * 0.16 * g, p + Vector3.UP * 0.16 * g, 0.42 * g, c.darkened(0.1), 0.42 * g)
				last = p


## Faldon bajo que rodea un cuerpo: del alero (w0 x d0) a la pared (w1 x d1).
func _skirt(w0: float, d0: float, w1: float, d1: float, y: float, rise: float, lift: float, c: Color, side := RED) -> void:
	for f in 4:
		var bx := Basis(Vector3.UP, f * PI * 0.5)
		var ho := (w0 if f % 2 == 0 else d0) * 0.5
		var hi := (w1 if f % 2 == 0 else d1) * 0.5
		var zo := (d0 if f % 2 == 0 else w0) * 0.5
		var zi := (d1 if f % 2 == 0 else w1) * 0.5
		var base := _b.v.size()
		var n := (bx * Vector3(0, zo - zi, rise)).normalized()
		for j in 5:
			var t := j / 4.0
			for i in 11:
				var u := i / 5.0 - 1.0
				var p := Vector3(u * lerpf(ho, hi, t), y + rise * _slope(t) + lift * pow(absf(u), 5.0) * pow(1.0 - t, 2.0), lerpf(zo, zi, t))
				_b.vert(bx * p, n, Vector2(p.x, (zo - zi) * t), c)
		for j in 4:
			for i in 10:
				var a := base + j * 11 + i
				_b.quad(a, a + 1, a + 12, a + 11)
		for i in 10:
			var a: Vector3 = _b.v[base + i]
			var b: Vector3 = _b.v[base + i + 1]
			var dn := Vector3.DOWN * 0.36
			_b.quad_pts(a + dn, b + dn, b, a, Vector2(a.distance_to(b), 0.36), col(WOOD, 4))
			var u0 := i / 5.0 - 1.0
			var u1 := (i + 1) / 5.0 - 1.0
			_b.quad_pts(bx * Vector3(u0 * hi, y - 0.3, zi), bx * Vector3(u1 * hi, y - 0.3, zi), b + dn, a + dn, Vector2(a.distance_to(b), zo - zi), col(side, 4))


## Farol de papel gigante.
func _lantern(at: Vector3, r: float, h: float, c := "e0301c") -> void:
	var prof := [[0.0, 0.62], [0.12, 0.90], [0.35, 1.0], [0.65, 1.0], [0.88, 0.90], [1.0, 0.62]]
	for i in prof.size() - 1:
		_tube(at + Vector3.UP * h * float(prof[i][0]), at + Vector3.UP * h * float(prof[i + 1][0]), r * float(prof[i][1]), r * float(prof[i + 1][1]), col(c, 10), 18)
	for y: float in [-0.12, h - 0.08]:
		_tube(at + Vector3.UP * y, at + Vector3.UP * (y + 0.24), r * 0.66, r * 0.66, col("1a1614", 1), 18, true)
	_tube(at + Vector3.UP * h, at + Vector3.UP * (h + 1.6), 0.05, 0.05, col("1a1614", 1), 5)


func _stairs(w: float, h: float, z: float, run: float) -> void:
	var n := int(ceilf(h / 0.17))
	for i in n:
		var k := float(i) / n
		_box(Vector3(0, h * (1.0 - k) * 0.5 - 0.02, z + run * (k + 0.5 / n)), Vector3(w, h * (1.0 - k), run / n), col(STONE, 5), 0.0, false)
	var a := atan2(h, run)
	_solid.append([Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, h * 0.5 - 0.25 / cos(a), z + run * 0.5)), Vector3(w, 0.5, Vector2(run, h).length() + 0.3)])


func _lattice(x0: float, x1: float, y0: float, y1: float, z: float, back: bool) -> void:      ## puertas corredizas con luz adentro
	var yaw := PI if back else 0.0
	_box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z), Vector3(x1 - x0, y1 - y0, 0.08), col("ffd9a0", 3), yaw)
	var n := maxi(2, int((x1 - x0) / 0.55))
	var s := -0.09 if back else 0.09
	for i in n + 1:
		_box(Vector3(lerpf(x0, x1, float(i) / n), (y0 + y1) * 0.5, z + s), Vector3(0.09, y1 - y0, 0.09), col(WOOD, 4))
	for i in 5:
		_box(Vector3((x0 + x1) * 0.5, lerpf(y0, y1, i / 4.0), z + s), Vector3(x1 - x0, 0.09, 0.07), col(WOOD, 4))


# --------------------------------------------------------------- monumentos

const LEVEL := [[0.0, 34.0], [15.0, 27.8], [30.0, 23.0], [45.0, 19.4], [60.0, 16.7], [75.0, 14.6], [90.0, 13.0], [105.0, 11.7], [120.0, 10.7], [133.0, 10.0], [146.0, 9.4], [160.0, 8.4], [176.0, 7.3], [192.0, 6.3], [208.0, 5.4], [224.0, 4.6], [240.0, 3.9], [250.0, 3.5]]

## Torre de reticulado de 332 m, naranja y blanca, con dos miradores y un centro comercial en la base.
func _torre(far := false) -> void:
	var band := func(y: float) -> Color: return col(STEEL if int(y / 30.0) % 2 == 0 or y < 90.0 else PALE, 6)
	for i in LEVEL.size() - 1:
		var y0: float = LEVEL[i][0]
		var y1: float = LEVEL[i + 1][0]
		var r0: float = LEVEL[i][1]
		var r1: float = LEVEL[i + 1][1]
		var c: Color = band.call(y0)
		var leg := lerpf(3.4, 0.9, y0 / 250.0)
		for f in 4:
			var bx := Basis(Vector3.UP, f * PI * 0.5)
			var a := bx * Vector3(r0, y0, r0)
			var b := bx * Vector3(r1, y1, r1)
			_beam(a, b, leg, c)
			if far and i % 2 == 1:
				continue
			var z := bx * Vector3(-r0, y0, r0)
			var w := bx * Vector3(-r1, y1, r1)
			var t := lerpf(0.95, 0.42, y0 / 250.0)
			_beam(b, w, t * 1.15, c)
			if i == 0:      # arco entre las patas
				if far:
					continue
				var last := a.lerp(z, 0.03)
				for k in range(1, 13):
					var u := k / 12.0
					var p := a.lerp(z, 0.03 + 0.94 * u) + Vector3.UP * 13.2 * sin(PI * u) - (bx * Vector3(0, 0, 5.0)) * sin(PI * u)
					_beam(last, p, 1.0, c)
					last = p
				continue
			_beam(a, w, t, c)
			_beam(z, b, t, c)
			if i < 9 and not far:      # montante y riostras chicas en los tramos anchos
				var m0 := (a + z) * 0.5
				var m1 := (b + w) * 0.5
				_beam(m0, m1, t * 0.7, c)
				_beam(m0, a.lerp(b, 0.5), t * 0.55, c)
				_beam(m0, z.lerp(w, 0.5), t * 0.55, c)
				_beam(m1, a.lerp(b, 0.5), t * 0.55, c)
				_beam(m1, z.lerp(w, 0.5), t * 0.55, c)
	# Mirador principal: anillo que se puede recorrer
	var dk := DECK
	_box(Vector3(0, dk - 1.2, 0), Vector3(30.0, 2.4, 30.0), col(PALE, 6))
	_box(Vector3(0, dk + 4.4, 0), Vector3(30.0, 1.4, 30.0), col(PALE, 6))
	_box(Vector3(0, dk - 3.2, 0), Vector3(25.0, 1.8, 25.0), col("d8d4ca", 6))
	_box(Vector3(0, dk + 6.0, 0), Vector3(24.0, 2.0, 24.0), col("d8d4ca", 6))
	if far:
		for f in 4:
			_b.box(Transform3D(Basis(Vector3.UP, f * PI * 0.5), Basis(Vector3.UP, f * PI * 0.5) * Vector3(0, dk + 1.8, 14.4)), Vector3(28.8, 3.6, 0.2), col("ffe0b0", 3))
	else:
		_box(Vector3(0, dk + 0.02, 0), Vector3(29.4, 0.06, 29.4), col("5a4a3c", 4))
		_box(Vector3(0, dk + 1.85, 0), Vector3(10.6, 3.7, 10.6), col("c8c2b4", 1))
		for f in 4:
			var bx := Basis(Vector3.UP, f * PI * 0.5)
			var put := func(at: Vector3, s: Vector3, c: Color) -> void: _b.box(Transform3D(bx, bx * at), s, c, true)
			put.call(Vector3(0, dk + 0.45, 14.6), Vector3(29.4, 0.9, 0.16), col("d8d4ca", 1))
			put.call(Vector3(0, dk + 0.98, 14.45), Vector3(29.4, 0.08, 0.34), col(WOOD, 4))
			for i in 9:
				put.call(Vector3(-14.7 + i * 3.675, dk + 1.85, 14.65), Vector3(0.14, 3.7, 0.14), col("e8e4da", 1))
			put.call(Vector3(0, dk + 3.55, 9.8), Vector3(27.0, 0.06, 0.5), col("ffd9a8", 3))
			put.call(Vector3(-3.4 if f == 0 else 0.0, dk + 1.7, 5.36), Vector3(2.6 if f == 0 else 7.0, 2.2, 0.06), col("ffb870", 3) if f != 0 else col("20262c", 1))
			put.call(Vector3(0, dk + 1.0, 13.9), Vector3(0.12, 0.7, 0.12), col("30363c", 1))      # telescopio
			put.call(Vector3(0, dk + 1.42, 13.9), Vector3(0.26, 0.26, 0.6), col("30363c", 7))
			_solid.append([Transform3D(bx, bx * Vector3(0, dk + 2.0, 14.75)), Vector3(30.0, 4.4, 0.3)])
		_box(Vector3(1.6, dk + 1.3, 5.36), Vector3(2.4, 2.6, 0.06), col("b8bcc0", 7))
		_wall(Vector3(0, dk - 0.45, 0), Vector3(30.0, 1.0, 30.0))
		_wall(Vector3(0, dk + 1.9, 0), Vector3(10.6, 3.8, 10.6))
		_wall(Vector3(0, dk + 4.4, 0), Vector3(30.0, 1.4, 30.0))
	# Mirador alto y antena
	_box(Vector3(0, 251.5, 0), Vector3(11.0, 4.6, 11.0), col(PALE, 6))
	for f in 4:
		var bx := Basis(Vector3.UP, f * PI * 0.5)
		_b.box(Transform3D(bx, bx * Vector3(0, 252.0, 5.6)), Vector3(10.2, 2.4, 0.1), col("ffe0b0", 3))
	_box(Vector3(0, 262.0, 0), Vector3(4.4, 17.0, 4.4), col(STEEL, 6))
	_box(Vector3(0, 279.0, 0), Vector3(3.0, 17.0, 3.0), col(PALE, 6))
	_box(Vector3(0, 296.0, 0), Vector3(2.0, 17.0, 2.0), col(STEEL, 6))
	_box(Vector3(0, 318.0, 0), Vector3(1.0, 28.0, 1.0), col(PALE, 6))
	_box(Vector3(0, 332.6, 0), Vector3(1.6, 1.2, 1.6), col("ff3010", 3))
	if far:
		return
	# Centro comercial de la base: hueco en el frente para el interior
	var z := TORRE_Z
	var hw := 23.0
	var hd := 22.0
	var hh := 17.0
	_box(Vector3(0, -3.0, z), Vector3(hw * 2.0 + 1.0, 6.6, hd * 2.0 + 1.0), col(STONE, 5))
	_box(Vector3(-hw, hh * 0.5, z), Vector3(0.4, hh, hd * 2.0), col("e8e2d6", 9))
	_box(Vector3(hw, hh * 0.5, z), Vector3(0.4, hh, hd * 2.0), col("e8e2d6", 9))
	_box(Vector3(0, hh * 0.5, z - hd), Vector3(hw * 2.0, hh, 0.4), col("e8e2d6", 9))
	_box(Vector3(0, (hh + 4.8) * 0.5, z + hd), Vector3(hw * 2.0, hh - 4.8, 0.4), col("e8e2d6", 9))
	for s: float in [-1.0, 1.0]:
		_box(Vector3((hw + 13.0) * 0.5 * s, 2.4, z + hd), Vector3(hw - 13.0, 4.8, 0.4), col("d0c8b8", 1))
		_wall(Vector3((hw + 13.0) * 0.5 * s, 2.4, z + hd), Vector3(hw - 13.0, 5.4, 0.5))
		_wall(Vector3(hw * s, hh * 0.5, z), Vector3(0.5, hh, hd * 2.0))
	_box(Vector3(16.5, 1.5, z + hd + 0.25), Vector3(3.2, 3.0, 0.12), col("b8bcc0", 7))      # ascensor al mirador
	_box(Vector3(16.5, 3.4, z + hd + 0.3), Vector3(3.8, 0.7, 0.2), col("ffb050", 3))
	_box(Vector3(0, 5.6, z + hd + 1.2), Vector3(hw * 2.0, 0.3, 2.6), col(STEEL, 1))
	_box(Vector3(0, 7.2, z + hd + 0.3), Vector3(21.0, 2.6, 0.2), col("7a1c0c", 1))
	_box(Vector3(0, hh + 0.2, z), Vector3(hw * 2.0 + 1.6, 0.8, hd * 2.0 + 1.6), col("d8d2c6", 1))
	_wall(Vector3(0, hh + 0.2, z), Vector3(hw * 2.0, 0.8, hd * 2.0))
	_wall(Vector3(0, hh * 0.5, z - hd), Vector3(hw * 2.0, hh, 0.5))
	_wall(Vector3(0, 4.9, z + hd), Vector3(hw * 2.0, 0.6, 0.5))
	_wall(Vector3(0, -2.9, z), Vector3(hw * 2.0 + 1.0, 6.4, hd * 2.0 + 1.0))
	# Escalinata de entrada: la explanada esta un metro mas abajo que la galeria
	var z1 := z + hd + 0.5
	for i in 7:
		_box(Vector3(0, 0.3 - 0.16 * (i + 1) - 0.5, z1 + 0.45 * (i + 0.5)), Vector3(14.0, 1.0, 0.45), col(STONE, 5), 0.0, false)
	var a := atan2(1.12, 3.15)
	_solid.append([Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, 0.3 - 0.56 - 0.25 / cos(a), z1 + 1.575)), Vector3(14.0, 0.5, Vector2(3.15, 1.12).length() + 0.2)])
	for f in 4:
		var bx := Basis(Vector3.UP, f * PI * 0.5)
		_both(bx * Vector3(33.4, 1.0, 33.4), Vector3(6.4, 5.0, 6.4), col(STONE, 5))


## Salon principal del templo.
func _templo() -> void:
	_box(Vector3(0, -1.6, 0), Vector3(54.0, 8.4, 46.0), col(STONE, 5))
	_wall(Vector3(0, -1.6, 0), Vector3(54.0, 8.4, 46.0))
	_stairs(22.0, 2.6, 23.0, 5.2)
	for s: float in [-1.0, 1.0]:
		_both(Vector3(11.5 * s, 1.6, 25.6), Vector3(0.7, 3.6, 5.4), col(STONE, 5))
		_box(Vector3(19.4 * s, 3.1, 22.8), Vector3(15.0, 0.9, 0.12), col(RED, 1))
		_wall(Vector3(19.4 * s, 3.2, 22.8), Vector3(15.0, 1.4, 0.2))
	var y := 2.6
	_both(Vector3(0, y + 4.4, -3.0), Vector3(42.0, 8.8, 32.0), col(WHITE, 1))
	for i in 8:
		var x := -21.0 + i * 6.0
		_tube(Vector3(x, y, 20.0), Vector3(x, y + 8.6, 20.0), 0.46, 0.44, col(RED, 1), 12)
		_wall(Vector3(x, y + 2.0, 20.0), Vector3(0.9, 4.0, 0.9))
		_box(Vector3(x, y + 4.3, 13.05), Vector3(0.7, 8.6, 0.3), col(RED, 1))
		if i < 7:
			_lattice(x + 0.5, x + 5.5, y + 0.3, y + 4.6, 13.1, false)
			_box(Vector3(x + 3.0, y + 5.4, 13.1), Vector3(5.0, 1.0, 0.2), col(GOLD, 7))
			for k in 3:
				_box(Vector3(x + 1.2 + k * 1.8, y + 7.9, 20.0), Vector3(0.9, 0.55, 1.3), col(WHITE if k % 2 else RED, 1))
	for q: float in [7.0, 8.4]:
		_box(Vector3(0, y + q, 20.0), Vector3(43.0, 0.5, 0.6), col(RED, 1))
	_skirt(54.0, 46.0, 34.0, 26.0, y + 8.8, 4.2, 1.2, col(TILE, 2))
	_box(Vector3(0, y + 13.4, 0), Vector3(34.0, 6.0, 26.0), col(WHITE, 1))
	for i in 9:
		for s: float in [-1.0, 1.0]:
			_box(Vector3(-16.6 + i * 4.15, y + 14.2, 13.0 * s), Vector3(0.6, 4.4, 0.5), col(RED, 1))
	_box(Vector3(0, y + 10.6 + 1.4, 17.3), Vector3(5.4, 2.4, 0.2), col("241812", 1))      # tablero con el nombre
	_box(Vector3(0, y + 10.6 + 1.4, 17.2), Vector3(6.0, 3.0, 0.2), col(GOLD, 7))
	_roof(48.0, 38.0, y + 16.0, 11.0, 1.8, col(TILE, 2), Vector3.ZERO, 5.5)
	_altar(Vector3(0, y, 17.2), 3.4)
	for s: float in [-1.0, 1.0]:
		_both(Vector3(6.0 * s, y + 0.55, 18.0), Vector3(2.6, 1.1, 0.9), col(WOOD, 4))
		_box(Vector3(6.0 * s, y + 1.8, 17.6), Vector3(2.8, 1.3, 0.12), col("f0d8a8", 3))
		_lantern(Vector3(9.0 * s, y + 4.6, 19.6), 0.62, 1.5, "f2e2c0")
	# Incensario en la explanada
	_box(Vector3(0, 0.3, 48.0), Vector3(3.2, 0.6, 3.2), col(STONE, 5))
	_tube(Vector3(0, 0.6, 48.0), Vector3(0, 1.7, 48.0), 0.8, 1.15, col("6a5a3a", 7), 14)
	_tube(Vector3(0, 1.55, 48.0), Vector3(0, 1.6, 48.0), 0.2, 1.0, col("c8b8a0", 1), 14)
	_wall(Vector3(0, 0.8, 48.0), Vector3(2.8, 2.0, 2.8))
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		_tube(Vector3(cos(a) * 1.9, 0.6, 48.0 + sin(a) * 1.9), Vector3(cos(a) * 1.9, 3.4, 48.0 + sin(a) * 1.9), 0.11, 0.11, col(RED, 1), 7)
	_roof(6.0, 5.2, 3.5, 1.5, 0.3, col(TILE, 2), Vector3(0, 0, 48.0), 0.9)


func _altar(at: Vector3, w: float) -> void:      ## caja de ofrendas con la soga del cascabel
	_both(at + Vector3(0, 0.5, 0), Vector3(w, 1.0, 1.1), col(WOOD, 4))
	for i in 8:
		_box(at + Vector3(lerpf(-w * 0.45, w * 0.45, i / 7.0), 1.03, 0), Vector3(0.08, 0.06, 1.0), col("2a1a10", 1))
	_tube(at + Vector3(0, 1.7, 0.5), at + Vector3(0, 5.6, 0.5), 0.09, 0.09, col(RED, 1), 7)
	_tube(at + Vector3(0, 5.5, 0.5), at + Vector3(0, 5.9, 0.5), 0.28, 0.28, col(GOLD, 7), 10, true)


## Gran puerta roja de dos pisos con tres pasos y el farol gigante.
func _puerta() -> void: _gate(28.0, 11.0, 6.4, 1.0)
func _puerta_chica() -> void: _gate(15.0, 7.0, 4.6, 0.62)


func _gate(w: float, d: float, h: float, k: float) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var red := col(RED, 1)
	_box(Vector3(0, -1.0, 0), Vector3(w + 3.0, 2.24, d + 3.0), col(STONE, 5))
	_wall(Vector3(0, -1.0, 0), Vector3(w + 3.0, 2.24, d + 3.0))
	var xs := [-hw, -hw * 0.52, -hw * 0.18, hw * 0.18, hw * 0.52, hw]
	for x: float in xs:
		for z: float in [-hd, 0.0, hd]:
			_tube(Vector3(x, 0.1, z), Vector3(x, h, z), 0.42 * maxf(k, 0.8), 0.40 * maxf(k, 0.8), red, 12)
			_box(Vector3(x, 0.25, z), Vector3(1.2, 0.3, 1.2) * maxf(k, 0.7), col(STONE, 5))
			_wall(Vector3(x, h * 0.5, z), Vector3(0.8, h, 0.8) * Vector3(maxf(k, 0.8), 1, maxf(k, 0.8)))
	for s: float in [-1.0, 1.0]:      # nichos cerrados de los costados
		var x := (hw * 0.76) * s
		_box(Vector3(x, h * 0.5, 0), Vector3(hw * 0.48, h, 0.3), col(WHITE, 1))
		_box(Vector3(hw * s, h * 0.5, 0), Vector3(0.3, h, d), col(WHITE, 1))
		_box(Vector3(hw * 0.52 * s, h * 0.5, 0), Vector3(0.3, h, d), col(WHITE, 1))
		_wall(Vector3(x, h * 0.5, 0), Vector3(hw * 0.48, h, d))
		for z: float in [-hd, hd]:
			for i in 9:
				_box(Vector3(x + lerpf(-hw * 0.21, hw * 0.21, i / 8.0), h * 0.42, z), Vector3(0.1, h * 0.72, 0.1), red)
	for z: float in [-hd, hd]:
		for y: float in [h - 0.5, h - 1.5]:
			_box(Vector3(0, y, z), Vector3(w + 1.0, 0.45, 0.5), red)
		for i in 13:
			_box(Vector3(lerpf(-hw, hw, i / 12.0), h + 0.15, z * 1.05), Vector3(0.8, 0.6, 1.1) * Vector3(k, 1, 1), col(WHITE if i % 2 else GOLD, 1 if i % 2 else 7))
	_skirt(w + 6.0 * k, d + 6.0 * k, w * 0.86, d * 0.78, h + 0.5, 2.2 * k, 0.8 * k, col(TILE, 2))
	var y2 := h + 0.5 + 2.2 * k
	var h2 := 4.6 * k
	_box(Vector3(0, y2 + h2 * 0.5 - 0.3, 0), Vector3(w * 0.8, h2 + 0.8, d * 0.7), col(WHITE, 1))
	_box(Vector3(0, y2 + 0.35, 0), Vector3(w * 0.90, 0.3, d * 0.92), red)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0, y2 + 1.3 * k, d * 0.45 * s), Vector3(w * 0.90, 0.16, 0.12), red)
		for i in 15:
			_box(Vector3(lerpf(-w * 0.45, w * 0.45, i / 14.0), y2 + 0.85 * k, d * 0.45 * s), Vector3(0.12, 1.1 * k, 0.12), red)
		for i in 8:
			_box(Vector3(lerpf(-w * 0.4, w * 0.4, i / 7.0), y2 + h2 * 0.5, d * 0.355 * s), Vector3(0.42 * k, h2, 0.25), red)
		_lattice(-w * 0.12, w * 0.12, y2 + 0.9 * k, y2 + h2 * 0.85, d * 0.36 * s, s < 0.0)
	_wall(Vector3(0, h + (y2 + h2 - h) * 0.5, 0), Vector3(w * 0.9, y2 + h2 - h, d * 0.9))
	_roof(w + 5.0 * k, d + 7.0 * k, y2 + h2, 6.4 * k, 1.3 * k, col(TILE, 2), Vector3.ZERO, 3.4 * k)
	_lantern(Vector3(0, h - 3.5 * k - 0.3, 0), 1.75 * k, 3.2 * k)


## Puerta sobre la calle: los autos pasan por abajo.
func _daimon() -> void:
	var red := col(RED, 1)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.25, 1.25]:
			_tube(Vector3(7.7 * s, -0.5, z), Vector3(7.7 * s, 8.6, z), 0.42, 0.38, red, 12)
			_box(Vector3(7.7 * s, 0.3, z), Vector3(1.3, 0.9, 1.3), col(STONE, 5))
		_wall(Vector3(7.7 * s, 4.0, 0), Vector3(1.3, 8.6, 3.8))
		_box(Vector3(7.7 * s, 6.0, 0), Vector3(0.35, 0.5, 3.4), red)
	for z: float in [-1.25, 1.25]:
		_box(Vector3(0, 6.1, z), Vector3(17.4, 0.55, 0.4), red)
		_box(Vector3(0, 8.5, z), Vector3(18.0, 0.6, 0.5), red)
		_box(Vector3(0, 7.5, z * 1.18), Vector3(4.2, 1.7, 0.2), col("241812", 1))
		_box(Vector3(0, 7.5, z * 1.12), Vector3(4.6, 2.1, 0.2), col(GOLD, 7))
		for s: float in [-1.0, 1.0]:
			_lattice(s * 4.9 - 2.4, s * 4.9 + 2.4, 6.5, 8.1, z * 0.9, z < 0.0)
	_roof(21.0, 7.4, 8.9, 2.9, 0.7, col(TILE, 2), Vector3.ZERO, 1.8)
	for s: float in [-1.0, 1.0]:
		_lantern(Vector3(5.6 * s, 4.65, 0), 0.46, 1.1)


## Santuario Myojin: salon rojo con techo de cobre verde.
func _myojin() -> void:
	_both(Vector3(0, -1.8, 0), Vector3(32.0, 6.4, 25.0), col(STONE, 5))
	_stairs(12.0, 1.4, 12.5, 3.0)
	var y := 1.4
	_both(Vector3(0, y + 3.0, -2.4), Vector3(25.0, 6.0, 15.0), col(WHITE, 1))
	for i in 6:
		var x := -12.5 + i * 5.0
		_tube(Vector3(x, y, 9.6), Vector3(x, y + 6.0, 9.6), 0.36, 0.34, col(RED, 1), 12)
		_wall(Vector3(x, y + 2.0, 9.6), Vector3(0.7, 4.0, 0.7))
		_box(Vector3(x, y + 3.0, 5.15), Vector3(0.6, 6.0, 0.3), col(RED, 1))
		if i < 5:
			_lattice(x + 0.4, x + 4.6, y + 0.3, y + 4.0, 5.2, false)
			_box(Vector3(x + 2.5, y + 4.8, 5.2), Vector3(4.2, 0.8, 0.2), col(GOLD, 7))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(11.0 * s, y + 0.8, 12.2), Vector3(9.6, 0.14, 0.14), col(RED, 1))
		_wall(Vector3(11.0 * s, y + 0.7, 12.2), Vector3(9.6, 1.4, 0.2))
		_box(Vector3(12.6 * s, y + 3.0, -2.4), Vector3(0.3, 6.0, 15.4), col(RED, 1))
		for i in 4:
			_box(Vector3((7.0 + i * 1.3) * s, y + 0.8, 12.2), Vector3(0.14, 1.6, 0.14), col(RED, 1))
	for q: float in [4.9, 6.0]:
		_box(Vector3(0, y + q, 9.6), Vector3(26.0, 0.4, 0.5), col(RED, 1))
	_roof(33.0, 27.0, y + 6.3, 8.2, 1.3, col(COPPER, 2), Vector3.ZERO, 3.6)
	_box(Vector3(0, y + 6.3, 11.3), Vector3(3.4, 1.5, 0.2), col("241812", 1))
	_box(Vector3(0, y + 6.3, 11.22), Vector3(3.8, 1.9, 0.2), col(GOLD, 7))
	_altar(Vector3(0, y, 7.8), 2.8)
	for s: float in [-1.0, 1.0]:
		_both(Vector3(6.0 * s, y + 0.55, 7.6), Vector3(2.4, 1.1, 0.9), col(WOOD, 4))
		_box(Vector3(6.0 * s, y + 1.8, 7.3), Vector3(2.6, 1.3, 0.12), col("f0d8a8", 3))
		_lantern(Vector3(3.2 * s, y + 3.6, 9.4), 0.5, 1.2)


func _torii() -> void:
	var red := col(RED, 1)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(3.9 * s, -0.6, 0), Vector3(3.55 * s, 7.0, 0), 0.40, 0.34, red, 14)
		_tube(Vector3(3.9 * s, -0.6, 0), Vector3(3.88 * s, 0.6, 0), 0.52, 0.50, col("1c1816", 1), 14, true)
		_wall(Vector3(3.8 * s, 3.4, 0), Vector3(0.8, 7.4, 0.8))
	_box(Vector3(0, 5.55, 0), Vector3(9.4, 0.42, 0.34), red)
	_box(Vector3(0, 6.35, 0), Vector3(0.9, 1.2, 0.5), col("241812", 1))
	for i in 10:      # dintel curvo
		var x0 := -5.6 + i * 1.12
		var f := func(x: float) -> float: return 7.15 + 0.55 * pow(absf(x) / 5.6, 2.4)
		_beam(Vector3(x0, f.call(x0), 0), Vector3(x0 + 1.12, f.call(x0 + 1.12), 0), 0.56, red, 0.42)
		_beam(Vector3(x0, f.call(x0) + 0.34, 0), Vector3(x0 + 1.12, f.call(x0 + 1.12) + 0.34, 0), 0.78, col("1c1816", 1), 0.26)


func _campana() -> void:
	_both(Vector3(0, -1.2, 0), Vector3(6.4, 4.2, 6.4), col(STONE, 5))
	_solid.append([Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.12, 3.9)), Vector3(3.0, 0.4, 2.6)])
	for i in 5:
		_box(Vector3(0, 0.75 - i * 0.18, 3.4 + i * 0.32), Vector3(3.0, 0.18, 0.34), col(STONE, 5))
	for x: float in [-2.3, 2.3]:
		for z: float in [-2.3, 2.3]:
			_tube(Vector3(x * 1.08, 0.9, z * 1.08), Vector3(x, 4.9, z), 0.2, 0.18, col(WOOD, 4), 8)
			_wall(Vector3(x, 2.4, z), Vector3(0.4, 3.0, 0.4))
	for q: float in [4.3, 4.9]:
		for s: float in [-2.3, 2.3]:
			_box(Vector3(0, q, s), Vector3(5.4, 0.24, 0.2), col(WOOD, 4))
			_box(Vector3(s, q, 0), Vector3(0.2, 0.24, 5.4), col(WOOD, 4))
	var br := col("5c6a58", 7)
	_tube(Vector3(0, 1.9, 0), Vector3(0, 2.1, 0), 0.92, 0.88, br, 18)
	_tube(Vector3(0, 2.1, 0), Vector3(0, 3.6, 0), 0.86, 0.72, br, 18)
	_tube(Vector3(0, 3.6, 0), Vector3(0, 3.95, 0), 0.72, 0.30, br, 18, true)
	_tube(Vector3(0, 3.95, 0), Vector3(0, 5.0, 0), 0.06, 0.06, br, 6)
	_beam(Vector3(-2.9, 2.5, 0), Vector3(-1.05, 2.5, 0), 0.24, col(WOOD, 4))
	_wall(Vector3(0, 2.6, 0), Vector3(1.6, 2.4, 1.6))
	_roof(8.6, 8.0, 5.1, 3.0, 0.6, col(TILE, 2), Vector3.ZERO, 1.5)


## Hileras de faroles de piedra a los lados del camino.
func _faroles() -> void:
	var far := 108.0 if ward.id == "tokio" else 30.0
	var gap := 9.0 if ward.id == "tokio" else 5.0
	var z := 36.0 if ward.id == "tokio" else 19.0
	var side := 13.0 if ward.id == "tokio" else 7.4
	while z < far:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(side * s, 0.0, z)
			_box(p + Vector3(0, 0.0, 0), Vector3(0.9, 0.7, 0.9), col(STONE, 5))
			_tube(p + Vector3(0, 0.3, 0), p + Vector3(0, 1.5, 0), 0.20, 0.17, col(STONE, 5), 8)
			_box(p + Vector3(0, 1.6, 0), Vector3(0.74, 0.2, 0.74), col(STONE, 5))
			_box(p + Vector3(0, 1.92, 0), Vector3(0.44, 0.46, 0.44), col("ffc070", 3))
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_box(p + Vector3(c.x * 0.23, 1.92, c.y * 0.23), Vector3(0.1, 0.46, 0.1), col(STONE, 5))
			_tube(p + Vector3(0, 2.12, 0), p + Vector3(0, 2.52, 0), 0.66, 0.16, col(STONE, 5), 6, true)
			_wall(p + Vector3(0, 1.0, 0), Vector3(0.6, 2.2, 0.6))
		z += gap


## La torre vista desde lejos (puente, ciudad, otros barrios): pocos triangulos.
static func far_tower() -> ArrayMesh:
	if not _mesh.has("lejos"):
		var m := ShibMarks.new()
		m._b = MeshBuffer.new()
		m._torre(true)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m._b.arrays())
		am.surface_set_material(0, material())
		_mesh["lejos"] = am
		m.free()
	return _mesh.lejos
