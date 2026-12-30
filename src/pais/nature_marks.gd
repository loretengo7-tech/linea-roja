class_name NatureMarks
extends JapanMarks
## Lo que hace unicos a los lugares de naturaleza y a los sitios famosos: el pantano con sus tablas, el torii en el mar, los tuneles de
## torii, castillos, cascadas, animales, botes, flores. Sirve para los pueblos (hitos del plano) y para los sitios sueltos del pais.

var _bichos: Array = []          ## [nodo, casa, radio, semilla, alto, tipo]
var _flota: Array = []           ## [nodo, lugar, semilla]
static var _mat_cascada: ShaderMaterial


func setup(w: Ward, air: Pausa = null) -> void:
	await super(w, air)


## Caminos propios de un lugar, en metros desde su centro: nada de postes ni arboles encima (JapanMarks.covers).
const SENDAS := {
	"humedal": [Vector2(-166, 318), Vector2(-166, 306), Vector2(-162, 302), Vector2(-162, 262), Vector2(-150, 250), Vector2(-150, 234), Vector2(-158, 226), Vector2(-158, 210), Vector2(-154, 206), Vector2(-154, 194), Vector2(-150, 190), Vector2(-194, 146), Vector2(-198, 146), Vector2(-162, 110), Vector2(-118, 110), Vector2(-130, 98), Vector2(-186, 98), Vector2(-190, 94), Vector2(-198, 94), Vector2(-206, 86), Vector2(-214, 86), Vector2(-254, 50), Vector2(-254, 46), Vector2(-262, 38), Vector2(-262, 14), Vector2(-318, -42), Vector2(-330, -42), Vector2(-306, -70), Vector2(-306, -126), Vector2(-310, -130), Vector2(-302, -138), Vector2(-290, -142), Vector2(-262, -170), Vector2(-250, -170), Vector2(-230, -190), Vector2(-230, -198), Vector2(-238, -202), Vector2(-178, -206), Vector2(-150, -234), Vector2(-130, -234), Vector2(-122, -226), Vector2(-42, -226), Vector2(2, -182), Vector2(6, -170), Vector2(18, -158), Vector2(18, -122), Vector2(30, -110), Vector2(30, 54), Vector2(22, 62), Vector2(22, 70), Vector2(-18, 110), Vector2(-46, 110), Vector2(-54, 118), Vector2(-58, 118), Vector2(-66, 110), Vector2(-102, 110)],
	"bambu_senda": [Vector2(-212, -246), Vector2(-200, -216), Vector2(-186, -188), Vector2(-170, -162), Vector2(-152, -146), Vector2(-128, -130)],
}

## Cosas para hacer en cada hito: [punto en su marco, texto, accion, datos, radio].
const PUNTOS := {
	"torii_mar": [[Vector3(0, 1.2, 0), "Foto bajo el gran torii", "mark_photo", {"n": "el gran torii"}, 9.0]],
	"cartel_parque": [[Vector3(0, 1.2, 1.4), "Foto en la entrada", "mark_photo", {"n": "el cartel del parque"}, 2.6]],
	"ciervos": [[Vector3(0, 1.0, 0), "Dar galletas a los ciervos (¥300)", "feed", {"n": "Galletas para ciervos", "t": "Uno te hizo una reverencia."}, 9.0]],
	"galletas": [[Vector3(0, 1.0, 1.4), "Dar galletas a los ciervos (¥300)", "feed", {"n": "Galletas para ciervos", "t": "Se te vinieron todos encima."}, 2.6]],
	"monos": [[Vector3(0, 1.0, 0), "Dar una manzana a los monos (¥300)", "feed", {"n": "Manzana para los monos", "t": "Te la sacó de la mano y salió corriendo."}, 6.0]],
	"kimonos": [[Vector3(0, 1.2, 0), "Foto en el bosque de kimonos", "mark_photo", {"n": "el bosque de kimonos"}, 5.0]],
	"molino": [[Vector3(0, 1.2, 7.0), "Foto con el molino", "mark_photo", {"n": "el molino de agua"}, 4.0]],
	"banco": [[Vector3(0, 0.6, 0.3), "Sentarse a mirar", "bench", {}, 1.7]],
	"daibutsuden": [[Vector3(0, 2.6, 8.6), "Rezar ante el Gran Buda (¥150)", "shrine", {}, 4.0]],
	"altar_agua": [[Vector3(0, 1.0, 1.6), "Rezar ante la cascada (¥150)", "shrine", {}, 2.8]],
	"ranas": [[Vector3(0, 1.0, 1.6), "Tocar la rana de la suerte", "mark_photo", {"n": "las ranas de la suerte"}, 3.0]],
	"torii_buzon": [[Vector3(0, 1.0, 2.0), "Tirar una moneda a la caja (¥150)", "shrine", {}, 3.0]],
	"ruinas": [[Vector3(0, 1.0, 0), "Foto en el castillo del cielo", "mark_photo", {"n": "las ruinas sobre las nubes"}, 9.0]],
	"flores_azules": [[Vector3(0, 1.0, 0), "Foto entre las flores azules", "mark_photo", {"n": "la colina azul"}, 8.0]],
	"glicina_domo": [[Vector3(4.0, 1.0, 0), "Foto bajo la glicina", "mark_photo", {"n": "la glicina gigante"}, 5.0]],
	"onsen_monos": [[Vector3(0, 1.0, 8.6), "Meter los pies en el agua", "onsen_pies", {}, 4.0]],
	"salon_colgado": [[Vector3(0, 1.6, 2.0), "Foto con todo el valle", "mark_photo", {"n": "el valle de Yamadera"}, 4.0]],
	"pagoda_vieja": [[Vector3(0, 1.2, 7.0), "Foto con la pagoda milenaria", "mark_photo", {"n": "la pagoda entre los cedros"}, 4.0]],
	"salon_paja": [[Vector3(0, 2.2, 8.8), "Rezar en el altar (¥150)", "shrine", {}, 3.4]],
	"gatos": [[Vector3(0, 1.0, 2.0), "Foto con los gatos de la suerte", "mark_photo", {"n": "cientos de gatos"}, 3.4]],
	"puesto_helado": [[Vector3(0, 1.0, 2.0), "Helado de lavanda (¥450)", "feed", {"v": 3.0, "n": "Helado de lavanda", "t": "Sabe a flores. Está buenísimo."}, 2.6]],
	"yagura": [[Vector3(0, 1.2, 4.6), "Tocar el gran taiko", "taiko", {}, 2.4], [Vector3(0, 1.2, 9.0), "Bailar bon odori con todos", "bon", {}, 5.0]],
	"carro_ramen": [[Vector3(0, 1.2, 1.9), "Comer ramen en el carrito", "feria", {"k": "carrito"}, 2.2]],
	"banco_jp": [[Vector3(0, 0.6, 0.35), "Sentarse a mirar los fuegos", "bench", {}, 1.6]],
	"puesto_feria": [],
	"cruce": [[Vector3(-5.2, 1.0, 3.0), "Foto cuando pasa el tren", "mark_photo", {"n": "el paso a nivel del Enoden"}, 2.6]],
	"casa_paja": [],
	"castillito": [[Vector3(0, 1.0, 12.0), "Foto con el castillo entre cerezos", "mark_photo", {"n": "el castillo de Hirosaki"}, 4.0]],
	"castillo_negro": [[Vector3(0, 1.0, 17.0), "Foto con el castillo cuervo", "mark_photo", {"n": "el castillo de Matsumoto"}, 5.0]],
	"kimono_rojo": [[Vector3(0.6, 1.0, 1.4), "Pedirle una foto con el Fuji", "mark_photo", {"n": "Saiko y el monte Fuji"}, 2.4]],
	"tinas": [[Vector3(0, 1.0, -16.0), "Foto con los botes redondos", "mark_photo", {"n": "los botes barril de Sado"}, 4.0]],
	"torii_piedra": [[Vector3(0, 1.0, 2.0), "Foto en el torii de piedra", "mark_photo", {"n": "el torii de piedra"}, 2.8]],
	"estacion_mar": [[Vector3(0, 2.0, 0.4), "Foto en la estación del mar", "mark_photo", {"n": "la estación frente al mar"}, 2.2], [Vector3(-1.4, 1.4, -0.4), "Sentarse a mirar el mar", "bench", {}, 1.6]],
}


static func en_senda(id: String, l: Vector2, m := 3.4) -> bool:
	var s: Array = SENDAS[id]
	for i in s.size() - 1:
		if l.distance_squared_to(Geometry2D.get_closest_point_to_segment(l, s[i], s[i + 1])) < m * m:
			return true
	return false


## Los puestos de la feria: [cartel, nombre, accion, texto, color de la tela, color de la letra].
const PUESTOS := [["やきそば", "fideos", "Comprar yakisoba y bebidas", "feria", "c8281c", "fff2d8"], ["りんご飴", "manzanas", "Comprar manzana acaramelada y dulces", "feria", "f6c8d4", "b01830"], ["金魚すくい", "peces", "Pescar peces dorados (¥300)", "peces", "2a6fc0", "ffffff"],
	["お面", "mascaras", "Probarse una máscara de zorro", "mascara", "fff6e4", "c01c1c"], ["たこ焼き", "pulpo", "Comprar takoyaki recién hecho", "feria", "e8a020", "6a1410"], ["射的", "tiro", "Tirar al blanco (¥450)", "tiro", "f4f0e6", "1a1a2a"],
	["かき氷", "hielo", "Comprar raspado de hielo", "feria", "d8f0ff", "1860b0"], ["わたあめ", "algodon", "Comprar algodón de azúcar", "feria", "ffd8ec", "c03880"], ["焼き鳥", "brochettes", "Comprar brochettes a la parrilla", "feria", "7a1818", "ffe8b0"],
	["ラムネ", "bebidas", "Comprar ramune bien fría", "feria", "30a0a8", "ffffff"], ["くじ引き", "sorteo", "Sacar un número de la suerte (¥450)", "sorteo", "f2c838", "b01c1c"], ["たい焼き", "taiyaki", "Comprar taiyaki", "feria", "a8501c", "fff0d0"]]


static func puntos_de(id: String, t: Transform3D, _h: Array = []) -> Array:
	var o := []
	if id == "puesto_feria":
		var q: Array = PUESTOS[int(_h[7][0])]
		return [[t * Vector3(0, 1.1, 2.0), q[2], q[3], {"k": "p_" + q[1]}, 2.0]]
	for q: Array in PUNTOS[id]:
		var d: Dictionary = q[3].duplicate()
		if q[2] == "bench":
			d = {"pos": t * (Vector3(q[0].x, 0, 0) + Vector3(0, q[0].y - 0.6, 0)), "yaw": t.basis.get_euler().y}
		o.append([t * q[0], q[1], q[2], d, q[4]])
	return o


# --------------------------------------------------------------- ayudas

## Altura del suelo en un punto del marco del hito.
func _suelo(x: float, z: float) -> float:
	var q := _here * Vector3(x, 0, z)
	return ward.height(q.x, q.z) - _here.origin.y


func _al_suelo(x: float, z: float, dy := 0.0) -> Vector3: return Vector3(x, _suelo(x, z) + dy, z)


## Nivel del agua (en el mundo) en un punto; -INF si ahi no hay. En los pueblos sale del plano; en el campo, de Pais.
func _agua(x: float, z: float) -> float:
	var l := Vector2(x - ward.origin.x, z - ward.origin.z)
	for q: Array in ward.data.get("agua", []):
		var p := PackedVector2Array()
		for e: Array in q:
			p.append(Vector2(e[0], e[1]))
		if p.size() > 2 and Geometry2D.is_point_in_polygon(l, p):
			var a := 0.0
			var per := 0.0
			for i in p.size():
				var n := p[(i + 1) % p.size()]
				a += p[i].cross(n) * 0.5
				per += p[i].distance_to(n)
			return ward.height(x, z) - clampf(absf(a) / maxf(per, 1.0) * 0.32, 0.75, 2.8)
	return -INF


func _az(s := 1) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(ward.id) + s * 977
	return r


## Un modelo de la hoja de objetos, suelto.
func _modelo(id: String, t: Transform3D, far := 260.0, caja := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Models.japon(id)
	n.transform = t
	n.visibility_range_end = far
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(n)
	if caja != Vector3.ZERO:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = caja
		c.position = Vector3(0, caja.y * 0.5, 0)
		b.add_child(c)
		b.transform = Transform3D(t.basis.orthonormalized(), t.origin)
		add_child(b)
	return n


## Muchas copias de una malla chica, en manzanas de 50 m para no dibujar lo que no se ve.
func _muchos(m: Mesh, xf: Array, far: float, sombra := false, desde := 0.0) -> void:
	var by := {}
	for t: Transform3D in xf:
		var c := Vector2i(floori(t.origin.x / 50.0), floori(t.origin.z / 50.0))
		if not by.has(c):
			by[c] = []
		by[c].append(t)
	for c: Vector2i in by:
		var n := Models.multi(m, by[c])
		n.visibility_range_end = far
		n.visibility_range_begin = desde
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


## Malla chica armada con las mismas piezas (flores, plantas, tablitas).
func _pieza(f: Callable) -> ArrayMesh:
	var b := _b
	var s := _solid
	_b = MeshBuffer.new()
	_solid = []
	f.call()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _b.arrays())
	am.surface_set_material(0, material())
	_b = b
	_solid = s
	return am


func _arbol(id: String, xf: Array) -> void:
	var t: Array = Models.tree(id) if id != "bambu" else Models.bambu()
	_muchos(t[0], xf, 62.0, true)
	_muchos(Models.lejano(id) if id != "bambu" else t[1], xf, 700.0 if id != "bambu" else 260.0, false, 60.0)


## Linea del hito a pasos parejos: [puntos sobre el suelo, en el mundo].
static func _parejo(l: PackedVector2Array, paso: float, vueltas := 2) -> PackedVector2Array:
	var p := l
	for v in vueltas:      # esquinas redondeadas
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			q.append(p[i].lerp(p[i + 1], 0.25 if i > 0 else 0.5))
			q.append(p[i].lerp(p[i + 1], 0.75 if i < p.size() - 2 else 0.5))
		q.append(p[p.size() - 1])
		p = q
	var o := PackedVector2Array([p[0]])
	var falta := paso
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		var u := falta
		while u <= d:
			o.append(p[i].lerp(p[i + 1], u / d))
			u += paso
		falta = u - d
	if o[o.size() - 1].distance_to(p[p.size() - 1]) > paso * 0.3:
		o.append(p[p.size() - 1])
	return o


func _senda(h: Array, paso: float) -> PackedVector2Array:
	var l := PackedVector2Array()
	for q: Array in h[7]:
		l.append(Vector2(q[0], q[1]))
	return _parejo(l, paso)


# --------------------------------------------------------------- caminos

## Un camino que se puede caminar de verdad: losas en lo llano, escalones donde sube, tablas o puente.
## Devuelve los puntos con su altura (los usan los torii y la gente).
func camino(l: PackedVector2Array, w: float, tipo: String, otros := []) -> PackedVector3Array:
	var p := _parejo(l, 1.0, 0 if tipo in ["puente", "arco"] else 2)
	var n := p.size()
	var y := PackedFloat32Array()
	y.resize(n)
	var lado := PackedVector2Array()
	for i in n:
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		lado.append(Vector2(-d.y, d.x))
		var h := -INF
		for s: float in [-0.5, 0.0, 0.5]:
			var q := p[i] + lado[i] * w * s
			h = maxf(h, ward.height(ward.origin.x + q.x, ward.origin.z + q.y))
		y[i] = h + 0.12
	for e: int in [0, n - 1]:      # donde toca a otro camino, a la misma altura
		for s: PackedVector3Array in otros:
			for q in s:
				if Vector2(q.x - ward.origin.x - p[e].x, q.z - ward.origin.z - p[e].y).length_squared() < 4.0:
					y[e] = q.y
	if tipo in ["puente", "arco"]:
		var a := y[0]
		var b := y[n - 1]
		for i in n:
			y[i] = lerpf(a, b, float(i) / (n - 1)) + sin(PI * i / (n - 1)) * (0.9 if tipo == "puente" else 3.3)
	else:
		for v in 5:
			var q := y.duplicate()
			for i in range(1, n - 1):
				y[i] = maxf((q[i - 1] + 2.0 * q[i] + q[i + 1]) * 0.25, q[i] - 0.06)
	var o := ward.origin
	var tono := {"piedra": ["8f9298", 12], "tablas": ["8f7556", 4], "blanco": ["e4decf", 1], "puente": ["7a5236", 4], "arco": ["b8341f", 4], "asfalto": ["4a4c53", 1], "tierra": ["b59a72", 13], "musgo": ["7c8468", 5]}[tipo] as Array
	var c := col(tono[0], tono[1])
	var c2 := col(tono[0], tono[1]).darkened(0.07)
	var c3 := (col("5f7440", 1) if tipo == "musgo" else col(tono[0], tono[1]).darkened(0.24))      # contrahuella: se lee cada escalon
	c2.a = c.a
	var liso := tipo in ["blanco", "asfalto", "tierra"]
	var arco := tipo == "arco"
	if arco: tipo = "puente"
	var caras := PackedVector3Array()
	var pts := PackedVector3Array()
	var desde := 0
	_here = Transform3D.IDENTITY
	for i in n:
		pts.append(Vector3(o.x + p[i].x, y[i], o.z + p[i].y))
	for i in n - 1:
		if _b == null or i == desde:
			_b = MeshBuffer.new()
			_solid = []
			_here = Transform3D(Basis.IDENTITY, pts[i])
		var a := pts[i] - _here.origin
		var b := pts[i + 1] - _here.origin
		var ra := Vector3(lado[i].x, 0, lado[i].y) * w * 0.5
		var rb := Vector3(lado[i + 1].x, 0, lado[i + 1].y) * w * 0.5
		var dy := b.y - a.y
		if absf(dy) > 0.13 and tipo != "puente" and not liso:
			var k := maxi(1, ceili(absf(dy) / 0.17))
			for j in k:
				var u0 := float(j) / k
				var u1 := float(j + 1) / k
				var top := a.y + dy * (j + 0.5) / k
				var q0 := a.lerp(b, u0)
				var q1 := a.lerp(b, u1)
				q0.y = top
				q1.y = top
				var r0 := ra.lerp(rb, u0)
				var r1 := ra.lerp(rb, u1)
				_b.quad_pts(q0 - r0, q0 + r0, q1 + r1, q1 - r1, Vector2.ONE, c if (i + j) % 2 else c2)
				var f := q0 if dy > 0.0 else q1      # la contrahuella
				var g := r0 if dy > 0.0 else -r1
				_b.quad_pts(f - g + Vector3.DOWN * 0.5, f + g + Vector3.DOWN * 0.5, f + g, f - g, Vector2.ONE, c3)
				for s: float in [-1.0, 1.0]:
					var e0 := q0 + r0 * s
					var e1 := q1 + r1 * s
					if s < 0.0:
						_b.quad_pts(e0 + Vector3.DOWN * 0.6, e0, e1, e1 + Vector3.DOWN * 0.6, Vector2.ONE, c2)
					else:
						_b.quad_pts(e1 + Vector3.DOWN * 0.6, e1, e0, e0 + Vector3.DOWN * 0.6, Vector2.ONE, c2)
		elif tipo == "tablas" or tipo == "puente":
			for j in 3:
				var u0 := j / 3.0 + 0.012
				var u1 := (j + 1) / 3.0 - 0.012
				var q0 := a.lerp(b, u0)
				var q1 := a.lerp(b, u1)
				_b.quad_pts(q0 - ra, q0 + ra, q1 + rb, q1 - rb, Vector2.ONE, c if (i * 3 + j) % 2 else c2)
			if tipo == "puente":
				_b.quad_pts(b - rb + Vector3.DOWN * 0.3, b + rb + Vector3.DOWN * 0.3, a + ra + Vector3.DOWN * 0.3, a - ra + Vector3.DOWN * 0.3, Vector2.ONE, c2)
		else:
			_b.quad_pts(a - ra, a + ra, b + rb, b - rb, Vector2.ONE, c if i % 2 or liso else c2)
		if absf(dy) <= 0.13 or tipo == "puente" or liso:
			var h := Vector3.DOWN * (0.45 if tipo != "puente" else 0.3)
			_b.quad_pts(a - ra + h, a - ra, b - rb, b - rb + h, Vector2.ONE, c2)
			_b.quad_pts(b + rb + h, b + rb, a + ra, a + ra + h, Vector2.ONE, c2)
		if tipo == "puente":
			for s: float in [-1.0, 1.0]:
				var e0 := a + ra * s
				var e1 := b + rb * s
				if i % 2 == 0:
					_box(e0 + Vector3(0, 0.55, 0), Vector3(0.16, 1.15, 0.16), col("b8341f", 1))
				for h: float in [0.6, 1.1]:
					_beam(e0 + Vector3.UP * h, e1 + Vector3.UP * h, 0.11, col("b8341f", 1))
				var q0 := e0 + _here.origin
				var q1 := e1 + _here.origin
				caras.append_array([q0, q1, q1 + Vector3.UP * 1.2, q0, q1 + Vector3.UP * 1.2, q0 + Vector3.UP * 1.2])
				if i % 8 == 4:      # pilares hasta el fondo
					_tube(e0 + Vector3.DOWN * 0.2, e0 + Vector3.DOWN * minf(34.0, 3.0 + maxf(0.0, pts[i].y - ward.height(pts[i].x, pts[i].z) + 1.0)), 0.24, 0.28, col("6a4a34", 4), 8)
		var A := pts[i]
		var B := pts[i + 1]
		caras.append_array([A - ra, A + ra, B + rb, A - ra, B + rb, B - rb])
		if i - desde >= 40 or i == n - 2:
			_place(_here, 460.0)
			if tipo != "puente" and get_child_count() > 0:      # al ras del piso: su sombra sobre si mismo solo hace rayitas
				for q in get_children().slice(-2):
					if q is MeshInstance3D:
						(q as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			desde = i + 1
	_solido(caras)
	return pts


func _solido(caras: PackedVector3Array) -> void:
	if caras.is_empty():
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(caras)
	var c := CollisionShape3D.new()
	c.shape = s
	var b := StaticBody3D.new()
	b.add_child(c)
	add_child(b)


# --------------------------------------------------------------- pantano y montaña

func _mata(id: String) -> ArrayMesh: return _pieza(_mata_de.bind(id))


func _mata_de(id: String) -> void:
	match id:
		"col_blanca":      # mizubasho: espata blanca sobre hojas anchas
			for i in 4:
				var d := Vector3(cos(i * 1.7), 0, sin(i * 1.7))
				var w := Vector3(-d.z, 0, d.x) * 0.09
				_b.quad_pts(-w * 0.3, w * 0.3, d * 0.34 + w + Vector3.UP * 0.34, d * 0.34 - w + Vector3.UP * 0.34, Vector2.ONE, col("5da04a", 1))
			for i in 2:
				var o := Vector3(0.10 - i * 0.2, 0, 0.04)
				var w := Vector3(0.07, 0, 0)
				_b.quad_pts(o - w * 0.4, o + w * 0.4, o + w + Vector3(0, 0.26, -0.05), o - w + Vector3(0, 0.26, -0.05), Vector2.ONE, col("f8f8f2", 1))
				_b.quad_pts(o - w + Vector3(0, 0.26, -0.05), o + w + Vector3(0, 0.26, -0.05), o + Vector3(0.01, 0.42, -0.08), o + Vector3(-0.01, 0.42, -0.08), Vector2.ONE, col("f8f8f2", 1))
				_box(o + Vector3(0, 0.16, 0.03), Vector3(0.035, 0.14, 0.035), col("e8c83a", 1))
		"lirio":      # nikko-kisuge: varas con flores amarillas
			for i in 3:
				var o := Vector3(cos(i * 2.1) * 0.12, 0, sin(i * 2.1) * 0.12)
				var h := 0.55 + 0.12 * i
				_b.quad_pts(o - Vector3(0.012, 0, 0), o + Vector3(0.012, 0, 0), o + Vector3(0.05, h, 0.012), o + Vector3(0.02, h, 0), Vector2.ONE, col("5a8a3a", 1))
				for k in 5:
					var a := k * TAU / 5.0
					var d := Vector3(cos(a), 0.5, sin(a)) * 0.13
					var w := Vector3(-sin(a), 0, cos(a)) * 0.04
					var t := o + Vector3(0.035, h, 0)
					_b.quad_pts(t - w * 0.3, t + w * 0.3, t + d + w, t + d - w, Vector2.ONE, col("f7b52a", 1))
		"junco":
			for i in 7:
				var a := i * 0.9
				var o := Vector3(cos(a), 0, sin(a)) * 0.14
				var w := Vector3(-sin(a), 0, cos(a)) * 0.022
				_b.quad_pts(o - w, o + w, o * 2.6 + w * 0.2 + Vector3.UP * (0.75 + 0.1 * (i % 3)), o * 2.6 - w * 0.2 + Vector3.UP * (0.75 + 0.1 * (i % 3)), Vector2.ONE, col(["8aa24a", "a8a254", "6f9440"][i % 3], 1))
		"nenufar":
			for i in 5:
				var o := Vector3(cos(i * 1.4) * 0.5, 0.01 * i, sin(i * 1.4) * 0.45)
				_tube(o, o + Vector3.UP * 0.015, 0.26 - 0.02 * i, 0.26 - 0.02 * i, col(["4f8f4a", "66a552"][i % 2], 1), 7, true)
			for k in 6:
				var a := k * TAU / 6.0
				var d := Vector3(cos(a) * 0.12, 0.10, sin(a) * 0.12)
				var w := Vector3(-sin(a), 0, cos(a)) * 0.04
				_b.quad_pts(-w * 0.4 + Vector3.UP * 0.03, w * 0.4 + Vector3.UP * 0.03, d + w, d - w, Vector2.ONE, col("f6d6e2", 1))
		"nemofila":      # florcitas celestes al ras
			for i in 9:
				var o := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.12 + 0.05 * i)
				var h := 0.14 + 0.03 * (i % 4)
				var w := 0.085
				_b.quad_pts(o + Vector3(-w, h, w), o + Vector3(w, h, w), o + Vector3(w, h + 0.02, -w), o + Vector3(-w, h + 0.02, -w), Vector2.ONE, col(["5aa6ee", "78bcf8", "9ad0ff"][i % 3], 1))
		"lavanda":
			for i in 9:
				var o := Vector3((i % 3 - 1) * 0.16, 0, (i / 3 - 1) * 0.16)
				var t := o * 1.7 + Vector3.UP * (0.5 + 0.06 * (i % 3))
				_beam(o, t, 0.02, col("7a9a5a", 1))
				_beam(t, t + (t - o).normalized() * 0.24, 0.06, col(["8a5fd0", "7448c0", "a57ce4"][i % 3], 1))


func _humedal() -> void:      ## Oze: pasarelas de tablas entre las lagunas, repollos blancos, lirios amarillos y nenufares
	var r := _az(3)
	var ida := PackedVector2Array(SENDAS.humedal)
	camino(ida, 1.5, "tablas")
	for q: Vector2 in [Vector2(-262, 24), Vector2(-150, -234), Vector2(30, -40)]:      # descansos con banco
		_here = Transform3D(Basis.IDENTITY, ward.at(q.x + 3.2, q.y, 0.2))
		_b = MeshBuffer.new()
		_solid = []
		_both(Vector3(0, 0, 0), Vector3(5.0, 0.25, 4.2), col("8f7556", 4))
		for s: float in [-1.0, 1.0]:
			_both(Vector3(1.2, 0.42, 1.1 * s), Vector3(1.6, 0.12, 0.5), col("a5835c", 4))
		_place(_here, 260.0)
	var seg := _parejo(ida, 6.0)
	var en := {"col_blanca": [], "lirio": [], "junco": [], "nenufar": []}
	var agua: Array = []
	for q: Array in ward.data.get("agua", []):
		var p := PackedVector2Array()
		var c := Vector2.ZERO
		for e: Array in q:
			p.append(Vector2(e[0], e[1]))
			c += Vector2(e[0], e[1])
		if p.size() > 2:
			agua.append([p, c / p.size()])
	for a: Array in agua:      # nenufares en las lagunas y mizubasho en las orillas
		var p: PackedVector2Array = a[0]
		for i in p.size():
			var q := p[i]
			var hacia: Vector2 = (a[1] - q).normalized()
			if r.randf() < 0.5:
				var f := q - hacia * r.randf_range(0.6, 2.4)
				en["col_blanca" if r.randf() < 0.65 else "junco"].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.5)), ward.at(f.x, f.y, -0.02)))
			if r.randf() < 0.30:
				var f := q + hacia * r.randf_range(1.5, 5.0)
				if Geometry2D.is_point_in_polygon(f, p):
					var y := _agua(ward.origin.x + f.x, ward.origin.z + f.y)
					if y > -1e6:
						en["nenufar"].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.6)), Vector3(ward.origin.x + f.x, y + 0.03, ward.origin.z + f.y)))
	for q: Vector2 in seg:      # flores a los costados de las tablas
		for k in [9, 14, 20, 28][GraphicsSettings.level]:
			var f := q + Vector2.from_angle(r.randf() * TAU) * (1.6 + 14.0 * r.randf() * r.randf())
			if _seco(f, agua) and ward.nearest_street(ward.at(f.x, f.y))[2] > 6.0:
				en[["lirio", "lirio", "junco", "junco", "col_blanca"][r.randi() % 5]].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 1.35)), ward.at(f.x, f.y, -0.02)))
	for k: String in en:
		_muchos(_mata(k), en[k], 120.0 if k != "nenufar" else 170.0)
	var abe: Array = []
	for i in 34:      # abedules sueltos
		var f := Vector2(r.randf_range(-440, 440), r.randf_range(-390, 230))
		var libre := _seco(f, agua)
		for q: Vector2 in seg:
			libre = libre and q.distance_to(f) > 6.0
		if libre:
			abe.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.1)), ward.at(f.x, f.y, -0.1)))
	_arbol("ginkgo", abe)


static func _seco(f: Vector2, agua: Array) -> bool:
	for a: Array in agua:
		if (a[1] as Vector2).distance_to(f) < 260.0 and Geometry2D.is_point_in_polygon(f, a[0]):
			return false
	return true


func _cartel_parque() -> void:      ## cartel de madera con techito: nombre del lugar y plano
	var w := col("5a3b28", 4)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(1.7 * s, 1.3, 0), Vector3(0.2, 2.9, 0.2), w)
	_both(Vector3(0, 1.55, 0), Vector3(3.3, 1.7, 0.14), col("c9a878", 4))
	_roof(4.4, 1.5, 2.7, 0.6, 0.0, col("4d5a4a", 2), Vector3.ZERO, 0.3)
	_words(String(ward.info.get("jp", "")), Vector3(0, 1.98, 0.09), 0.44)
	_words(String(ward.info.get("name", "")), Vector3(0, 1.5, 0.09), 0.20)
	_box(Vector3(0, 1.05, 0.08), Vector3(2.8, 0.5, 0.02), col("dfe8cf", 1))


# --------------------------------------------------------------- Miyajima

func _torii_mar() -> void:      ## el gran torii: 16 m, con cuatro patas de apoyo, parado en el agua
	var red := col("d8431f", 1)
	var y := maxf(_agua(_here.origin.x, _here.origin.z), -1.6) - _here.origin.y if _agua(_here.origin.x, _here.origin.z) > -1e6 else -1.0
	var k := 1.0
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(5.9 * s, y - 5.0, 0), Vector3(5.2 * s, y + 12.8, 0), 0.95, 0.72, red, 16)
		_wall(Vector3(5.6 * s, y + 4.0, 0), Vector3(1.9, 18.0, 1.9))
		for f: float in [-1.0, 1.0]:
			_tube(Vector3(5.8 * s, y - 5.0, 3.6 * f), Vector3(5.6 * s, y + 7.4, 3.3 * f), 0.42, 0.36, red, 12)
			_wall(Vector3(5.7 * s, y + 1.0, 3.5 * f), Vector3(0.8, 13.0, 0.8))
			_box(Vector3(5.6 * s, y + 7.6, 3.3 * f), Vector3(1.2, 0.3, 1.2), col("4c3a30", 2))
		for q: float in [2.6, 6.2]:
			_box(Vector3(5.65 * s, y + q, 0), Vector3(0.36, 0.5, 8.0), red)
	_box(Vector3(0, y + 9.8, 0), Vector3(14.4, 0.95, 0.7), red)
	_box(Vector3(0, y + 11.4, 0), Vector3(1.5, 2.3, 0.6), col("241812", 1))
	_words("嚴島神社", Vector3(0, y + 11.4, 0.34), 0.5, "e8c25a")
	for i in 12:
		var x0 := -9.6 + i * 1.6
		var f := func(x: float) -> float: return y + 13.1 + 1.0 * pow(absf(x) / 9.6, 2.2)
		_beam(Vector3(x0, f.call(x0), 0), Vector3(x0 + 1.6, f.call(x0 + 1.6), 0), 1.1, red, 0.9)
		_beam(Vector3(x0, f.call(x0) + 0.75, 0), Vector3(x0 + 1.6, f.call(x0 + 1.6) + 0.75, 0), 1.9, col("5b4636", 2), 0.5)
	k = k


func _santuario_mar() -> void:      ## santuario sobre el agua: salones rojos unidos por galerias, con la plataforma que mira al torii
	var red := col("d8431f", 1)
	var tabla := col("a98a66", 4)
	var techo := col("6a4c36", 2)
	var na := _agua(_here.origin.x, _here.origin.z)
	var y := (na if na > -1e6 else _here.origin.y) + 1.5 - _here.origin.y
	var piso := func(c: Vector3, s: Vector2) -> void:
		_both(c + Vector3(0, y - 0.15, 0), Vector3(s.x, 0.3, s.y), tabla)
		var nx := maxi(1, roundi(s.x / 4.0))
		var nz := maxi(1, roundi(s.y / 4.0))
		for i in nx + 1:
			for j in nz + 1:
				if i == 0 or i == nx or j == 0 or j == nz:
					_box(c + Vector3((float(i) / nx - 0.5) * (s.x - 0.4), y - 2.2, (float(j) / nz - 0.5) * (s.y - 0.4)), Vector3(0.34, 4.2, 0.34), red)
	var techado := func(c: Vector3, s: Vector2, h: float, sube: float) -> void:
		var nx := maxi(1, roundi(s.x / 3.6))
		var nz := maxi(1, roundi(s.y / 3.6))
		for i in nx + 1:
			for j in nz + 1:
				if i == 0 or i == nx or j == 0 or j == nz:
					var p := c + Vector3((float(i) / nx - 0.5) * (s.x - 1.0), y + h * 0.5, (float(j) / nz - 0.5) * (s.y - 1.0))
					_box(p, Vector3(0.26, h, 0.26), red)
					_wall(p, Vector3(0.3, h, 0.3))
		_roof(s.x + 2.4, s.y + 2.4, y + h, sube, 0.45, techo, c, 1.2, RED2)
	piso.call(Vector3(0, 0, 14.0), Vector2(26, 20))                 # plataforma hacia el torii
	piso.call(Vector3(0, 0, 26.5), Vector2(6, 6))
	piso.call(Vector3(0, 0, -3.0), Vector2(26, 14))
	techado.call(Vector3(0, 0, -3.0), Vector2(26, 14), 4.4, 3.4)      # salon de ofrendas
	piso.call(Vector3(0, 0, -19.0), Vector2(20, 14))
	_both(Vector3(0, y + 2.1, -19.0), Vector3(18, 4.2, 11), col("f1eee6", 1))
	_roof(24.0, 18.0, y + 4.2, 4.6, 0.6, techo, Vector3(0, 0, -19.0), 1.6, RED2)
	for s: float in [-1.0, 1.0]:      # galerias
		piso.call(Vector3(27.0 * s, 0, 0), Vector2(28, 5))
		techado.call(Vector3(27.0 * s, 0, 0), Vector2(28, 5), 3.2, 1.6)
		for i in 5:
			_lantern(Vector3((15.0 + i * 6.0) * s, y + 2.4, 0), 0.24, 0.5, "f2ead6")
		_stone_lamp(Vector3(11.0 * s, y, 21.0))
	piso.call(Vector3(38.5, 0, -26.0), Vector2(5, 48))
	techado.call(Vector3(38.5, 0, -14.0), Vector2(5, 24), 3.2, 1.6)
	var fin := Vector3(38.5, 0, -50.0)      # rampa hasta la costa
	var e := _suelo(38.5, -58.0) + 0.15
	var o := fin + Vector3(0, y, 0)
	var q := Vector3(38.5, e, -58.0)
	_solid.append([Transform3D(Basis.looking_at((q - o).normalized()), (o + q) * 0.5 + Vector3.DOWN * 0.1), Vector3(4.6, 0.2, o.distance_to(q) + 0.3)])
	_beam(o + Vector3.DOWN * 0.1, q + Vector3.DOWN * 0.1, 4.6, tabla, 0.2)
	for s: Array in [[Vector3(-13, y, 24), Vector3(-3, y, 24)], [Vector3(3, y, 24), Vector3(13, y, 24)], [Vector3(-13, y, 4), Vector3(-13, y, 24)], [Vector3(13, y, 4), Vector3(13, y, 24)]]:
		var l: float = (s[0] as Vector3).distance_to(s[1])
		for i in int(l / 1.8) + 1:
			_box((s[0] as Vector3).move_toward(s[1], i * 1.8) + Vector3(0, 0.5, 0), Vector3(0.14, 1.0, 0.14), red)
		for h: float in [0.5, 0.95]:
			_beam(s[0] + Vector3(0, h, 0), s[1] + Vector3(0, h, 0), 0.1, red)
		_solid.append([Transform3D(Basis.looking_at((s[1] - s[0]).normalized()), (s[0] + s[1]) * 0.5 + Vector3.UP * 0.55), Vector3(0.12, 1.1, l)])
	_altar(Vector3(0, y, 1.0), 2.4)


# --------------------------------------------------------------- animales

func _bicho(id: String, n: int, r: float, s: float) -> void:
	var az := _az(id.hash() % 97 + int(_h[1]))
	var puesto := 0
	for i in n * 14:
		if puesto >= n:
			break
		var a := az.randf() * TAU
		var d := sqrt(az.randf()) * r
		var p := _here.origin + Vector3(cos(a) * d, 0, sin(a) * d)
		if _agua(p.x, p.z) > -1e6 or ward.id == "pais" and Pais.hay_agua(p.x, p.z):
			continue
		p.y = ward.height(p.x, p.z)
		var c := ward.height(p.x + 1.2, p.z) - ward.height(p.x - 1.2, p.z)
		if absf(c) > 1.6:
			continue
		var m := _modelo(id, Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * s * az.randf_range(0.82, 1.1)), p), 150.0)
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_bichos.append([m, p, az.randf_range(2.0, 5.0), az.randf() * 50.0, id])
		puesto += 1


func _ciervos() -> void: _bicho("ciervo", 9, float(_h[7][0]) * 0.7 if _h[7].size() == 2 and not _h[7][0] is Array else 48.0, 1.0)
func _monos() -> void: _bicho("macaco", 8, 24.0, 1.0)


# --------------------------------------------------------------- Arashiyama

func _bambu_senda() -> void:      ## el pasillo entre bambues, con su cerquito de ramas
	_bambuzal(PackedVector2Array(SENDAS.bambu_senda), 2.4)


func _bambuzal(l: PackedVector2Array, libre: float) -> void:
	var r := _az(8)
	var p := _parejo(l, 1.7)
	var xf: Array = []
	var cerca: Array = []
	for i in p.size() - 1:
		var d := (p[i + 1] - p[i]).normalized()
		var n := Vector2(-d.y, d.x)
		for s: float in [-1.0, 1.0]:
			var c := (p[i] + p[i + 1]) * 0.5 + n * libre * s
			cerca.append(Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), ward.at(c.x, c.y)))
			for k in 4:
				var q := p[i] + n * s * (libre + 1.3 + k * 2.6 + r.randf() * 1.6) + d * r.randf_range(-0.9, 0.9)
				xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, r.randf_range(1.0, 1.45), 1)), ward.at(q.x, q.y, -0.15)))
	_arbol("bambu", xf)
	_muchos(_pieza(func() -> void:
		for i in 9:
			_beam(Vector3(-0.85 + i * 0.21, 0, 0), Vector3(-0.92 + i * 0.21, 1.15, 0.04 * (i % 3 - 1)), 0.05, col(["8a7046", "a0845a", "74603c"][i % 3], 4))
		for h: float in [0.35, 0.95]:
			_beam(Vector3(-0.9, h, 0.05), Vector3(0.9, h, 0.05), 0.06, col("5e4a30", 4))), cerca, 130.0)


func _kimonos() -> void:      ## el bosque de kimonos: cilindros con telas estampadas, encendidos por dentro
	var telas := ["c8324a", "2f4fa8", "7a3fa0", "e08a2e", "2f8a6a", "d85a90", "f0c23a", "3a6ac8"]
	for i in 26:
		var x := (i % 2) * 5.0 - 2.5
		var z := (i / 2) * 2.4 - 14.0
		var a := _al_suelo(x, z)
		var c: String = telas[(i * 5) % telas.size()]
		_tube(a + Vector3(0, -0.2, 0), a + Vector3(0, 0.12, 0), 0.3, 0.3, col("26221f", 1), 12, true)
		for k in 6:
			_tube(a + Vector3(0, 0.12 + k * 0.33, 0), a + Vector3(0, 0.45 + k * 0.33, 0), 0.22, 0.22, col(c if k % 2 == 0 else telas[(i * 3 + k) % telas.size()], 10), 12)
		_tube(a + Vector3(0, 2.1, 0), a + Vector3(0, 2.18, 0), 0.25, 0.25, col("26221f", 1), 12, true)
		_wall(a + Vector3(0, 1.0, 0), Vector3(0.5, 2.2, 0.5))


func _puente_madera() -> void:      ## Togetsukyo: baranda de cipres y patas de madera sobre el rio
	var c := col("b08c62", 4)
	for s: float in [-1.0, 1.0]:
		_posts(_line(), 6.2 * s, 2.4, func(a: Vector3, b: Vector3) -> void:
			_box(a + Vector3(0, 0.6, 0), Vector3(0.24, 1.3, 0.24), c)
			for y: float in [0.45, 1.05]:
				_beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.16, c)
			_solid.append([Transform3D(Basis.looking_at((b - a).normalized() + Vector3(0.0001, 0, 0)), (a + b) * 0.5 + Vector3.UP * 0.6), Vector3(0.2, 1.2, a.distance_to(b))]))


func _barca(id: String, x: float, z: float, giro: float, e := 1.0) -> void:
	var y := _agua(x, z)
	if ward.id == "pais" and Pais.hay_agua(x, z):
		y = Pais.nivel(x, z)
	if y < -1e6:
		return
	var n := _modelo(id, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * e), Vector3(x, y - (0.28 if id == "remo" else 0.55) * e, z)), 320.0, Vector3(1.2, 0.8, 2.6) * e if id == "remo" else Vector3(2.2, 1.6, 5.0) * e)
	_flota.append([n, n.position, giro + x])


func _botes_rio() -> void:
	var r := _az(4)
	for i in 9:
		_barca("remo", _here.origin.x - 60.0 + i * 15.0, _here.origin.z + r.randf_range(-16, 16), PI * 0.5 + r.randf_range(-0.4, 0.4), 1.5)


func _botes() -> void:
	var r := _az(int(_h[1]))
	var n := 0
	for i in 60:
		if n >= 5:
			return
		var a := r.randf() * TAU
		var d := r.randf_range(4.0, 60.0)
		var x := _here.origin.x + cos(a) * d
		var z := _here.origin.z + sin(a) * d
		if _agua(x, z) > -1e6 and _agua(x + 4.0, z) > -1e6 and _agua(x - 4.0, z) > -1e6 and _agua(x, z + 4.0) > -1e6 and _agua(x, z - 4.0) > -1e6:
			_barca("bote" if n % 3 == 0 else "remo", x, z, r.randf() * TAU, 1.0 if n % 3 == 0 else 1.4)
			n += 1


func _carpas_camping() -> void:
	var r := _az(5)
	for i in 8:
		var a := i * TAU / 8.0
		var p := _here.origin + Vector3(cos(a) * r.randf_range(12, 26), 0, sin(a) * r.randf_range(12, 26))
		if _agua(p.x, p.z) > -1e6:
			continue
		p.y = ward.height(p.x, p.z) - 0.05
		_modelo("carpa", Transform3D(Basis(Vector3.UP, atan2(_here.origin.x - p.x, _here.origin.z - p.z)), p), 220.0, Vector3(2.4, 1.6, 2.4))
	_fogon(_al_suelo(0, 0))


func _fogon(at: Vector3) -> void:
	for i in 9:
		var a := i * TAU / 9.0
		_box(at + Vector3(cos(a) * 0.7, 0.1, sin(a) * 0.7), Vector3(0.34, 0.26, 0.3), col(STONE, 5), a)
	for i in 4:
		_beam(at + Vector3(cos(i * 1.6) * 0.5, 0.08, sin(i * 1.6) * 0.5), at + Vector3(0, 0.55, 0), 0.13, col("5a3b28", 4))
	for i in 5:
		_beam(at + Vector3(cos(i * 1.3) * 0.18, 0.2, sin(i * 1.3) * 0.18), at + Vector3(cos(i * 1.3) * 0.05, 0.85 + 0.1 * (i % 2), 0), 0.16, col("ff9a3a", 3))
	for i in 5:      # troncos para sentarse
		var a := i * TAU / 5.0 + 0.4
		var o := at + Vector3(cos(a) * 2.6, 0.22, sin(a) * 2.6)
		var d := Vector3(-sin(a), 0, cos(a)) * 0.7
		_tube(o - d, o + d, 0.22, 0.22, col("6a4a34", 4), 8, true)


func _molino() -> void: _modelo("molino", _here, 420.0, Vector3(8.0, 6.0, 6.0))


# --------------------------------------------------------------- movimiento

func _process(dt: float) -> void:
	super(dt)
	if not is_visible_in_tree() or _bichos.is_empty() and _flota.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else ward.origin
	for b: Array in _bichos:
		var n: MeshInstance3D = b[0]
		var h: Vector3 = b[1]
		if absf(h.x - eye.x) > 140.0 or absf(h.z - eye.z) > 140.0:
			continue
		var ciclo := 11.0 if b[4] == "ciervo" else 17.0      # camina un rato y se queda pastando otro
		var t: float = _t + float(b[3])
		var k := floorf(t / ciclo)
		var u := smoothstep(0.0, 0.36, fposmod(t, ciclo) / ciclo)
		var a0 := fposmod(sin(k * 12.9 + float(b[3])) * 437.5, TAU)
		var a1 := fposmod(sin((k + 1.0) * 12.9 + float(b[3])) * 437.5, TAU)
		var p0 := h + Vector3(cos(a0), 0, sin(a0)) * float(b[2])
		var p1 := h + Vector3(cos(a1), 0, sin(a1)) * float(b[2])
		var p := p0.lerp(p1, u)
		p.y = ward.height(p.x, p.z)
		var e := n.scale.x
		var anda := u > 0.01 and u < 0.99
		if anda:
			p.y += absf(sin(t * 7.0)) * 0.05
			var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
			n.rotation.y = lerp_angle(n.rotation.y, yaw, minf(1.0, dt * 5.0))
		n.rotation.x = sin(t * 7.0) * 0.03 if anda else (0.10 + 0.05 * sin(t * 0.9)) if b[4] == "ciervo" else 0.0
		n.scale = Vector3.ONE * e
		n.position = p
	for f: Array in _flota:
		var n: Node3D = f[0]
		n.position = f[1] + Vector3(0, sin(_t * 1.1 + float(f[2])) * 0.06, 0)
		n.rotation.z = sin(_t * 0.9 + float(f[2])) * 0.035
