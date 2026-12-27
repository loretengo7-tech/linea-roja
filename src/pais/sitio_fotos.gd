class_name SitioFotos
extends PaisSitio
## Las piezas de los lugares de las fotos que mando el usuario: el paso a nivel del Enoden, la escalera de Ōyama, los cerezos del foso de Hirosaki,
## los faroles con musgo de Kamishikimi, las casas de paja de Saiko, el castillo negro de Matsumoto y el puente rojo de Sado. Datos: tools/pais/sitios.py.

const PIEDRA := "8f8d86"
const PAJA := "8a7550"

var _quietos: Array = []          ## gente parada en su lugar: [marco, aspecto, gesto, Human]
var _luces: Array[Light3D] = []


## Los sitios que usan estas piezas.
static func new_para(s: Dictionary) -> bool: return s.id in ["enoden", "oyama", "hirosaki", "kumanoimasu", "saiko", "matsumoto", "sado", "nachi"]


# --------------------------------------------------------------- ayudas

func _puntos_linea() -> Array:      ## los puntos de la linea del hito, tal cual, en el mundo
	return (_h[7] as Array).map(func(q: Array) -> Vector3: return ward.at(q[0], q[1]))


## A los dos lados de la linea, cada `paso` metros y a `sep` del medio.
func _a_los_lados(paso: float, sep: float, suelto := 0.0, semilla := 21) -> Array:
	var l := _senda(_h, paso)
	var az := _az(semilla)
	var o: Array = []
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			var q := l[i] + Vector2(-d.y, d.x) * s * (sep + az.randf() * suelto) + d * az.randf_range(-0.3, 0.3) * suelto
			o.append(Transform3D(Basis(Vector3.UP, atan2(d.y * s, -d.x * s)), ward.at(q.x, q.y, -0.05)))      # mirando al camino
	return o


func _paradito(t: Transform3D, l: Dictionary, gesto: String) -> void: _quietos.append([t, l, gesto, null])


func _ventana(at: Vector3, w: float, h: float, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	_box(at, Vector3(w + 0.16, h + 0.16, 0.08), col("f2efe6", 1), yaw)
	_box(at + b * Vector3(0, 0, 0.03), Vector3(w, h, 0.06), col("5a7f9c", 1), yaw)
	_box(at + b * Vector3(0, 0, 0.06), Vector3(0.05, h, 0.04), col("f2efe6", 1), yaw)


# --------------------------------------------------------------- Enoden

func _via_enoden() -> void:
	var l: Array = (_h[7] as Array).map(func(q: Array) -> Array: return [q[0], q[1]])
	_way(["tren", l])


func _cruce() -> void:
	var p := _here.origin
	var d := _here.basis.z
	p.y = ward.height(p.x, p.z) + 0.12
	_gate_at(p, d, 7.0)
	_here = Transform3D(_here.basis, p)
	_b = MeshBuffer.new()
	_solid = []
	for z: float in [-3.1, 3.1]:      # linea de frenado y franjas amarillas para los que caminan
		_box(Vector3(0, 0.03, z * 1.9), Vector3(6.4, 0.02, 0.45), col("f4f2ea", 1))
		_box(Vector3(0, 0.03, z), Vector3(6.4, 0.02, 0.30), col("e8c23a", 1))
	for x: float in [-3.0, 3.0]:
		for i in 8:
			_box(Vector3(x, 0.035, -2.6 + i * 0.75), Vector3(0.12, 0.02, 0.4), col("f4f2ea", 1))


func _anden_madera() -> void:      ## el anden con techo de madera, a un paso del mar
	var g := col("c4c0b4", 5)
	var w := col("6e5138", 4)
	var pz := -4.1      # del lado de tierra, la via queda adelante
	_both(Vector3(0, 0.25, pz), Vector3(42, 1.5, 3.4), g)
	_box(Vector3(0, 1.012, pz + 1.35), Vector3(42, 0.02, 0.32), col("e8c23a", 1))
	for s: float in [-1.0, 1.0]:      # rampas
		_beam(Vector3(21.0 * s, 0.94, pz), Vector3(26.0 * s, _suelo(26.0 * s, pz) + 0.02, pz), 3.2, g, 0.16)
		_solid.append([Transform3D(Basis.looking_at(Vector3(5.0 * s, _suelo(26.0 * s, pz) - 0.92, 0).normalized()), Vector3(23.5 * s, (_suelo(26.0 * s, pz) + 0.92) * 0.5, pz)), Vector3(3.2, 0.16, 5.3)])
	for i in 7:
		var x := -12.0 + i * 4.0
		_box(Vector3(x, 2.5, pz - 0.5), Vector3(0.2, 3.0, 0.2), w)
		_wall(Vector3(x, 2.0, pz - 0.5), Vector3(0.24, 2.2, 0.24))
		for s: float in [-1.0, 1.0]:
			_beam(Vector3(x, 3.1, pz - 0.5), Vector3(x, 3.9, pz - 0.5 + 1.3 * s), 0.12, w)
		_beam(Vector3(x, 3.95, pz - 2.4), Vector3(x, 4.35, pz - 0.5), 0.14, w)
		_beam(Vector3(x, 4.35, pz - 0.5), Vector3(x, 3.95, pz + 1.5), 0.14, w)
	for s: float in [-1.0, 1.0]:      # chapa verde gastada a dos aguas
		_beam(Vector3(-13.4, 4.2, pz - 0.5 + 1.05 * s), Vector3(13.4, 4.2, pz - 0.5 + 1.05 * s), 0.10, w)
		var q := [Vector3(-13.6, 4.5, pz - 0.5), Vector3(13.6, 4.5, pz - 0.5), Vector3(13.6, 4.02, pz - 0.5 + 2.2 * s), Vector3(-13.6, 4.02, pz - 0.5 + 2.2 * s)]
		var c := col("5f7f72", 2)
		if s < 0.0: q.reverse()
		_b.quad_pts(q[3], q[2], q[1], q[0], Vector2(27, 2.2), c)
		for e in 4: q[e] += Vector3.DOWN * 0.07
		_b.quad_pts(q[0], q[1], q[2], q[3], Vector2.ONE, w)
	for i in 3:
		var x := -8.0 + i * 8.0
		_both(Vector3(x, 1.42, pz - 1.0), Vector3(2.6, 0.09, 0.44), col("3f7fa8", 1))
		for s: float in [-1.0, 1.0]:
			_box(Vector3(x + s, 1.2, pz - 1.0), Vector3(0.08, 0.4, 0.4), col("6a6c70", 7))
	for x: float in [-17.0, 17.0]:      # cartel de la estacion
		for s: float in [-1.0, 1.0]:
			_box(Vector3(x + 1.1 * s, 1.9, pz - 1.2), Vector3(0.08, 1.9, 0.08), col("2f6b4a", 1))
		_both(Vector3(x, 2.5, pz - 1.2), Vector3(2.6, 0.95, 0.07), col("f8f6ee", 1))
		_box(Vector3(x, 2.12, pz - 1.15), Vector3(2.6, 0.12, 0.03), col("2f7a4c", 1))
		_words("鎌倉高校前", Vector3(x, 2.62, pz - 1.14), 0.38)
		_words("Kamakurakōkōmae", Vector3(x, 2.27, pz - 1.14), 0.17)
	for i in 21:      # cerco de atras
		_box(Vector3(-20.0 + i * 2.0, 1.55, pz - 1.62), Vector3(0.12, 1.1, 0.12), col("b9b5a8", 5))
	for h: float in [1.45, 1.95]:
		_beam(Vector3(-20.5, h, pz - 1.62), Vector3(20.5, h, pz - 1.62), 0.10, col("b9b5a8", 5))
	_wall(Vector3(0, 1.6, pz - 1.62), Vector3(41.0, 1.4, 0.14))


func _baranda_mar() -> void:      ## murito y baranda blanca de la costanera
	var p := _puntos_linea()
	var a: Vector3 = p[0] - _here.origin
	var z: Vector3 = p[1] - _here.origin
	var n := 44
	for i in n:
		var q := a.lerp(z, float(i) / n)
		var r := a.lerp(z, float(i + 1) / n)
		q.y = _suelo(q.x, q.z)
		r.y = _suelo(r.x, r.z)
		if i % 11 == 5:      # bajada a la playa
			continue
		_beam(q + Vector3.UP * 0.2, r + Vector3.UP * 0.2, 0.34, col("cfcabd", 5), 0.8)
		_box(q + Vector3.UP * 0.85, Vector3(0.09, 0.7, 0.09), col("f4f4f0", 1))
		for h: float in [0.85, 1.15]:
			_beam(q + Vector3.UP * h, r + Vector3.UP * h, 0.06, col("f4f4f0", 1))
		_solid.append([Transform3D(Basis.looking_at((r - q).normalized()), (q + r) * 0.5 + Vector3.UP * 0.6), Vector3(0.34, 1.3, q.distance_to(r))])


func _furgoneta() -> void:      ## la furgonetita blanca que espera la barrera
	var w := col("f3f3ee", 1)
	var n := col("26303a", 1)
	var y := 0.1
	_both(Vector3(0, y + 0.72, 0), Vector3(1.46, 0.86, 3.3), w)
	_box(Vector3(0, y + 1.40, -0.14), Vector3(1.40, 0.62, 2.9), n)
	_box(Vector3(0, y + 1.76, -0.16), Vector3(1.42, 0.12, 2.86), w)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.52, -0.45, 0.62, 1.22]:
			_box(Vector3(0.69 * s, y + 1.42, z), Vector3(0.07, 0.66, 0.10), w)
		for z: float in [-1.05, 1.08]:
			_tube(Vector3(0.58 * s, y + 0.27, z), Vector3(0.74 * s, y + 0.27, z), 0.27, 0.27, col("1d1e21", 1), 14, true)
			_tube(Vector3(0.70 * s, y + 0.27, z), Vector3(0.755 * s, y + 0.27, z), 0.15, 0.15, col("b9bcc0", 7), 10, true)
		_box(Vector3(0.52 * s, y + 0.78, 1.66), Vector3(0.28, 0.24, 0.05), col("fff4d4", 1))
		_box(Vector3(0.62 * s, y + 0.86, -1.66), Vector3(0.14, 0.34, 0.05), col("d8281c", 1))
		_box(Vector3(0.86 * s, y + 1.22, 1.12), Vector3(0.18, 0.2, 0.08), w)
	_box(Vector3(0, y + 0.42, 1.68), Vector3(1.42, 0.18, 0.08), col("d9d9d4", 1))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0, y + 0.56, 1.70 * s), Vector3(0.36, 0.18, 0.04), col("f2d23a", 1))


func _isla_mar() -> void:      ## la isla de Enoshima al fondo, con su faro
	var y := -1.6 - _here.origin.y
	_piedra(Vector3(0, y - 3.0, 0), Vector3(62, 16, 30), 0.4, "8a7f70")
	var az := _az(31)
	for i in 34:
		var a := az.randf() * TAU
		var r := sqrt(az.randf())
		var p := Vector3(cos(a) * r * 46.0, y + 9.0 + 5.0 * (1.0 - r), sin(a) * r * 20.0)
		_piedra(p, Vector3(az.randf_range(7, 12), az.randf_range(7, 13), az.randf_range(6, 10)), a, ["3f7a48", "4c8a50", "5a9858", "356b42"][i % 4])
	_tube(Vector3(8, y + 18, 0), Vector3(8, y + 40, 0), 1.7, 1.3, col("eceae2", 1), 14)
	_tube(Vector3(8, y + 40, 0), Vector3(8, y + 44, 0), 2.8, 3.2, col("dfe6ea", 1), 14, true)
	_tube(Vector3(8, y + 44, 0), Vector3(8, y + 47, 0), 1.6, 0.2, col("c8402a", 1), 12)


func _hortensias() -> void:
	var xf := _a_los_lados(2.42, 0.0)
	var o: Array = []
	for i in range(0, xf.size(), 2): o.append(xf[i])
	_muchos(Models.roji("azalea_b"), o, 130.0)


func _claro() -> void: pass      # solo guarda el lugar


func _postes_calle() -> void:      ## postes de cemento con transformador y la maraña de cables, de un solo lado
	var l := _senda(_h, 24.0)
	var de: Array = []
	for i in l.size():
		var d := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var g := ward.at(l[i].x - d.y * 4.6, l[i].y + d.x * 4.6, -0.2) - _here.origin
		var n := Vector3(-d.y, 0, d.x)
		_tube(g, g + Vector3.UP * 8.6, 0.17, 0.12, col("b4b1a8", 5), 9)
		_solid.append([Transform3D(Basis.IDENTITY, g + Vector3.UP * 1.6), Vector3(0.36, 3.4, 0.36)])
		for k in 4:
			_tube(g + Vector3.UP * (0.9 + k * 0.3), g + Vector3.UP * (1.2 + k * 0.3), 0.185, 0.185, col("f0c21c" if k % 2 else "1c1c1e", 1), 9)
		for h: float in [7.6, 8.2]:
			_beam(g + Vector3.UP * h - n * 0.8, g + Vector3.UP * h + n * 0.8, 0.08, col("6a6c70", 7))
		if i % 2 == 1:
			_tube(g + Vector3.UP * 6.2 - n * 0.42, g + Vector3.UP * 7.1 - n * 0.42, 0.27, 0.27, col("a9adae", 7), 10, true)
		var p: Array = []
		for e: Array in [[8.24, -0.75], [8.24, 0.0], [8.24, 0.75], [7.64, -0.7], [7.64, 0.7], [6.6, 0.2], [6.2, -0.2]]:
			p.append(g + Vector3.UP * float(e[0]) + n * float(e[1]))
		for k in p.size() if not de.is_empty() else 0:
			var a: Vector3 = de[k]
			var b: Vector3 = p[k]
			for q in 5:
				var f := func(u: float) -> Vector3: return a.lerp(b, u) + Vector3.DOWN * sin(u * PI) * (0.45 + 0.09 * k)
				_beam(f.call(q / 5.0), f.call((q + 1) / 5.0), 0.022, col("1e2024", 1))
		de = p


func _casita_mar() -> void:      ## casa de barrio: revoque claro, tejas y balcon con ropa
	var k := int(_dato(0, 0.0))
	var pared := col(["f1e9d8", "e9eef0", "f4efe6", "dfe6dc"][k % 4], 1)
	var teja := col(["4a5560", "7a4a3a", "3f5a6a", "5a5a5c"][k % 4], 2)
	var w := 8.4 + k % 3
	_both(Vector3(0, 1.4, 0), Vector3(w, 3.4, 6.6), pared)
	_both(Vector3(-0.4, 4.4, -0.4), Vector3(w - 1.2, 2.8, 5.4), pared)
	_skirt(w + 1.1, 7.7, w - 1.2, 5.4, 3.05, 0.75, 0.0, teja, WOOD)
	_roof(w + 0.4, 7.0, 5.75, 1.9, 0.08, teja, Vector3(-0.4, 0, -0.4), 0.9, WOOD)
	_box(Vector3(w * 0.28, 1.15, 3.34), Vector3(1.05, 2.1, 0.08), col("6e4a30", 4))
	_box(Vector3(w * 0.28, 2.45, 3.75), Vector3(1.7, 0.1, 1.0), col("8a8c90", 1))
	_ventana(Vector3(-w * 0.18, 1.5, 3.32), 2.6, 1.5)
	_ventana(Vector3(-w * 0.26, 4.5, 2.32), 1.8, 1.3)
	_ventana(Vector3(w * 0.14, 4.5, 2.32), 1.4, 1.1)
	for s: float in [-1.0, 1.0]:
		_ventana(Vector3(w * 0.5 * s, 1.7, -0.6), 1.2, 1.0, PI * 0.5 * s)
	_box(Vector3(w * 0.42, 1.5, 3.42), Vector3(0.7, 0.5, 0.3), col("e2e4e4", 1))
	for i in 3:
		_box(Vector3(-w * 0.34 + i * 0.7, 0.32, 3.75), Vector3(0.36, 0.3, 0.36), col("a8583a", 1))
		_box(Vector3(-w * 0.34 + i * 0.7, 0.62, 3.75), Vector3(0.42, 0.34, 0.42), col(["d85a8a", "5a9a4a", "e8a83a"][i], 1), i * 0.6)


# --------------------------------------------------------------- templos de piedra y musgo

func _torii_piedra() -> void:      ## torii de granito con la soga sagrada
	var g := col(PIEDRA, 5)
	for s: float in [-1.0, 1.0]:
		_tube(Vector3(2.95 * s, -0.5, 0), Vector3(2.62 * s, 4.9, 0), 0.30, 0.25, g, 12)
		_tube(Vector3(2.95 * s, -0.4, 0), Vector3(2.93 * s, 0.22, 0), 0.46, 0.42, g, 12, true)
		_wall(Vector3(2.8 * s, 2.0, 0), Vector3(0.7, 4.6, 0.7))
	_box(Vector3(0, 4.05, 0), Vector3(6.6, 0.34, 0.28), g)
	_box(Vector3(0, 4.95, 0), Vector3(7.4, 0.34, 0.42), g)
	_box(Vector3(0, 5.24, 0), Vector3(8.2, 0.28, 0.62), g)
	_box(Vector3(0, 4.5, 0), Vector3(0.62, 0.62, 0.16), col("4a4a48", 1))
	var paja := col("d8c07a", 1)
	for i in 10:
		var a := lerpf(-2.5, 2.5, i / 10.0)
		var b := lerpf(-2.5, 2.5, (i + 1) / 10.0)
		_tube(Vector3(a, 3.72 - 0.42 * (1.0 - a * a / 6.25), 0.24), Vector3(b, 3.72 - 0.42 * (1.0 - b * b / 6.25), 0.24), 0.13, 0.13, paja, 8)
	for i in 4:
		var x := -1.65 + i * 1.1
		_box(Vector3(x, 2.95, 0.27), Vector3(0.2, 0.55, 0.02), col("fbf8ee", 1))
		_box(Vector3(x + 0.12, 2.6, 0.27), Vector3(0.2, 0.36, 0.02), col("fbf8ee", 1))


func _faroles_centro() -> void:      ## la hilera de faroles por el medio de la escalera
	var l := _senda(_h, 3.6)
	var xf: Array = []
	for q in l:
		xf.append(Transform3D(_marco(), ward.at(q.x, q.y, -0.15)))
		_solid.append([Transform3D(Basis.IDENTITY, xf[-1].origin - _here.origin + Vector3.UP), Vector3(0.7, 2.4, 0.7)])
	_muchos(_pieza(_stone_lamp.bind(Vector3.ZERO)), xf, 230.0, true)


func _marco() -> Basis: return Basis(Vector3.UP, atan2(-float(sitio.f[0]), -float(sitio.f[1])))


func _faroles_musgo() -> void:
	var xf: Array = []
	for t: Transform3D in _a_los_lados(6.2, 2.5):
		xf.append(t.scaled_local(Vector3.ONE * 1.12))
		_solid.append([Transform3D(Basis.IDENTITY, t.origin - _here.origin + Vector3.UP), Vector3(0.7, 2.2, 0.7)])
	_muchos(Models.japon("toro_musgo"), xf, 220.0, true)


func _arces() -> void:      ## arces rojos que se juntan arriba de la escalera
	var xf: Array = []
	for f in 2:
		for t: Transform3D in _a_los_lados(6.4, 7.6 + f * 6.6, 3.0, 40 + f):
			xf.append(Transform3D(Basis(Vector3.UP, t.origin.x * 1.7).scaled(Vector3.ONE * (0.72 + 0.22 * fposmod(t.origin.z * 0.37, 1.0))), t.origin))
	_arbol("momiji", xf)


func _jizos_lado() -> void:      ## los niñitos de piedra con su babero rojo
	var xf: Array = []
	for t: Transform3D in _a_los_lados(3.4, 5.4): xf.append(t.scaled_local(Vector3.ONE * 1.25))
	_muchos(Models.japon("jizo"), xf, 130.0)
	_muchos(_pieza(func() -> void:      # murito de piedra con musgo al borde de la escalera
		_box(Vector3(0, 0.12, 0), Vector3(3.45, 0.55, 0.42), col("8b897f", 5))
		_box(Vector3(0, 0.42, 0), Vector3(3.45, 0.08, 0.48), col("6f8a48", 1))), _a_los_lados(3.4, 4.5), 200.0)


func _niebla() -> void:
	var l := _senda(_h, 26.0)
	for i in l.size():
		var s := -1.0 if i % 2 else 1.0
		_vapor(ward.at(l[i].x + 9.0 * s * float(sitio.f[1]), l[i].y - 9.0 * s * float(sitio.f[0]), 2.5), 8.0, 0.55)


func _pabellon() -> void:      ## pabellon abierto de madera con techo de cobre
	var w := col("6e4c34", 4)
	for x: float in [-3.4, 0.0, 3.4]:
		for z: float in [-2.0, 2.0]:
			_box(Vector3(x, 1.7, z), Vector3(0.26, 3.9, 0.26), w)
			_wall(Vector3(x, 1.7, z), Vector3(0.3, 3.9, 0.3))
	_box(Vector3(0, 3.5, 0), Vector3(7.2, 0.24, 4.4), w)
	_box(Vector3(0, 0.45, -1.6), Vector3(6.4, 0.1, 0.5), col("a5835c", 4))
	_roof(10.0, 7.0, 3.6, 2.4, 0.35, col("5d8a78", 2), Vector3.ZERO, 1.2, WOOD)
	for i in 3:
		_lantern(Vector3(-2.2 + i * 2.2, 2.7, 1.9), 0.2, 0.55, "fff0d2")


func _plaza_losas() -> void:
	var c := [col("a5a39a", 5), col("9a988f", 5), col("b0ada3", 5)]
	var nx := int(_dato(0, 12.0))
	var nz := int(_dato(1, 7.0))
	for i in range(-nx, nx):
		for j in range(-nz, nz):
			var y := _suelo(i + 0.5, j + 0.5)
			_box(Vector3(i + 0.5, y - 0.02, j + 0.5), Vector3(0.97, 0.16, 0.97), c[posmod(i * 7 + j * 3, 3)])


# --------------------------------------------------------------- castillos y foso

## Torre de pisos que se achican: [ancho, fondo, alto] por piso, sobre base de piedra.
func _tenshu(at: Vector3, base: float, pisos: Array, negro: bool, teja: Color) -> float:
	var y := at.y
	var p0: Array = pisos[0]
	for i in 5:      # la base se angosta hacia arriba
		var e := (5 - i) * 0.42
		_box(Vector3(at.x, y - 1.0 + (i + 0.5) * (base + 1.0) / 5.0, at.z), Vector3(p0[0] + e * 2.0, (base + 1.0) / 5.0 + 0.02, p0[1] + e * 2.0), col("8a867a" if i % 2 else "7d7a70", 5))
	_wall(Vector3(at.x, y + base * 0.5, at.z), Vector3(p0[0] + 2.4, base + 2.0, p0[1] + 2.4))
	y += base
	var n := pisos.size()
	for i in n:
		var w: float = pisos[i][0]
		var d: float = pisos[i][1]
		var h: float = pisos[i][2]
		var k := 0.58 if negro else 0.0
		_box(Vector3(at.x, y + h * 0.5, at.z), Vector3(w, h, d), col("f4f1e8", 1))
		_wall(Vector3(at.x, y + h * 0.5, at.z), Vector3(w, h, d))
		for f in 4:
			var b := Basis(Vector3.UP, f * PI * 0.5)
			var a := w if f % 2 == 0 else d
			var z := (d if f % 2 == 0 else w) * 0.5
			if negro:
				_box(at * Vector3(1, 0, 1) + b * Vector3(0, 0, z + 0.05) + Vector3.UP * (y + h * k * 0.5), Vector3(a + 0.2, h * k, 0.14), col("1f1c1d", 4), f * PI * 0.5)
				for q in 2:
					_box(at * Vector3(1, 0, 1) + b * Vector3(0, 0, z + 0.13) + Vector3.UP * (y + h * k * (0.04 + 0.94 * q)), Vector3(a + 0.3, 0.12, 0.08), col("0f0d0e", 4), f * PI * 0.5)
			var m := int(a / 2.3)
			for j in m:      # ventanas y aspilleras
				var x := (float(j) + 0.5 - m * 0.5) * 2.0
				_box(at * Vector3(1, 0, 1) + b * Vector3(x, 0, z + 0.14) + Vector3.UP * (y + h * (0.36 if negro else 0.5)), Vector3(0.8 if j % 2 == 0 else 0.34, h * 0.24, 0.08), col("4b4038" if negro else "2c2826", 4), f * PI * 0.5)
		y += h
		if i < n - 1:
			var s: Array = pisos[i + 1]
			_skirt(w + 2.6, d + 2.6, s[0], s[1], y - 0.35, 1.25, 0.42, teja, "f4f1e8")
			if i % 2 == 1:      # frontones
				for r: float in [-1.0, 1.0]:
					_roof(5.2, 3.4, y - 0.1, 1.9, 0.2, teja, Vector3(at.x, 0, at.z + (d * 0.5 + 0.1) * r), 0.5, "f4f1e8")
			y += 0.45
		else:
			_roof(w + 3.4, d + 3.4, y - 0.1, 3.4, 0.6, teja, Vector3(at.x, 0, at.z), 1.3, "f4f1e8")
			y += 3.4
	return y


func _castillo_negro() -> void:      ## Matsumoto: la torre de seis pisos, la torrecita del noroeste y el salon para mirar la luna
	var t := col("565b63", 2)
	_here.origin.y = ward.height(_here.origin.x, _here.origin.z)
	_tenshu(Vector3(0, 0, 0), 4.6, [[18.0, 16.0, 3.7], [17.0, 15.0, 3.3], [14.6, 12.8, 3.1], [12.8, 11.0, 3.1], [10.2, 8.8, 2.9], [8.4, 7.2, 2.9]], true, t)
	_tenshu(Vector3(-17.5, 0, -2.0), 4.2, [[9.4, 9.4, 3.2], [8.2, 8.2, 2.8], [6.2, 6.2, 2.7]], true, t)
	_both(Vector3(-11.0, 4.6, -2.0), Vector3(6.0, 9.2, 6.0), col("26221f", 4))
	_roof(7.4, 8.0, 9.2, 1.6, 0.1, t, Vector3(-11.0, 0, -2.0), 0.7, "f4f1e8")
	_both(Vector3(14.5, 2.0, 3.0), Vector3(12.0, 5.6, 10.0), col("7d7a70", 5))      # el salon de la luna, con baranda roja
	_both(Vector3(14.0, 6.3, 3.0), Vector3(8.8, 3.0, 7.6), col("f4f1e8", 1))
	_roof(12.4, 10.8, 7.8, 2.4, 0.4, t, Vector3(14.0, 0, 3.0), 1.2, "f4f1e8")
	for s: float in [-1.0, 1.0]:
		for y: float in [5.2, 5.7]:
			_beam(Vector3(8.8, y, 3.0 + 4.8 * s), Vector3(20.3, y, 3.0 + 4.8 * s), 0.12, col("c8301c", 1))
	for y: float in [5.2, 5.7]:
		_beam(Vector3(20.3, y, -1.8), Vector3(20.3, y, 7.8), 0.12, col("c8301c", 1))
	_foco(Vector3(-10, 1.0, 34), Vector3(-2, 15, 0))
	_foco(Vector3(20, 1.0, 32), Vector3(3, 13, 0))


func _castillito() -> void:      ## Hirosaki: tres pisos blancos con techo de cobre
	_here.origin.y = ward.height(_here.origin.x, _here.origin.z)
	_tenshu(Vector3.ZERO, 3.4, [[11.8, 9.8, 3.5], [9.8, 7.8, 3.0], [7.6, 5.8, 2.9]], false, col("5d8a78", 2))
	_foco(Vector3(8, 0.8, 24), Vector3(0, 8, 0))


## Un foco que se prende de noche; solo en calidad media para arriba.
func _foco(de: Vector3, a: Vector3) -> void:
	if GraphicsSettings.level < 1:
		return
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.66)
	l.light_energy = 7.0
	l.spot_range = 62.0
	l.spot_angle = 38.0
	l.spot_attenuation = 0.6
	l.distance_fade_enabled = true
	l.distance_fade_begin = 220.0
	l.distance_fade_length = 60.0
	l.transform = _here * Transform3D(Basis.looking_at((a - de).normalized()), de)
	l.visible = false
	add_child(l)
	_luces.append(l)


func _cerezos_foso() -> void: _cerezos()


func _pinos_foso() -> void:
	var r := _dato(0, 105.0)
	var az := _az(19)
	var pino: Array = []
	var flor: Array = []
	for i in 56:
		var u := i / 56.0 * 4.0
		var f := int(u)
		var q := Basis(Vector3.UP, f * PI * 0.5) * Vector3((fposmod(u, 1.0) * 2.0 - 1.0) * r, 0, r + az.randf_range(0, 5))
		var p := _here * q
		if Pais.hay_agua(p.x, p.z) or Pais.ruta(p.x, p.z).x < 14.0 or f == 0 and absf(q.x) < 16.0:
			continue
		p.y = Pais.height(p.x, p.z) - 0.15
		(flor if i % 4 == 0 else pino).append(Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * az.randf_range(0.6, 0.85)), p))
	_arbol("pine_a", pino)
	_arbol("sakura", flor)


func _botes_foso() -> void:      ## botecitos blancos y celestes amarrados en fila
	var r := _dato(0, 70.0)
	for i in 14:
		var x := (-20.0 if i < 7 else 11.0) + (i % 7) * 1.9 - (4.0 if i < 7 else 0.0)
		var p := _here * Vector3(x, 0, r)
		_barca("remo", p.x, p.z, _here.basis.get_euler().y + 0.06 * sin(i * 2.7), 1.35)
	var y := Pais.nivel(_here.origin.x, _here.origin.z) if Pais.hay_agua((_here * Vector3(9, 0, r)).x, (_here * Vector3(9, 0, r)).z) else _here.origin.y
	var az := _az(33)      # el agua rosa: los petalos que ya cayeron
	var xf: Array = []
	for i: int in [700, 1300, 2200, 3000][GraphicsSettings.level]:
		var f: int = i % 4
		var q := Basis(Vector3.UP, f * PI * 0.5) * Vector3(az.randf_range(-r, r), 0, r + az.randf_range(-22.0, 6.0))
		var p := _here * q
		var m := sin(p.x * 0.11) + sin(p.z * 0.13 + 1.0) + sin((p.x + p.z) * 0.05)      # se juntan en manchones
		if m < -0.2 or not Pais.hay_agua(p.x, p.z):
			continue
		p.y = Pais.nivel(p.x, p.z) + 0.05
		xf.append(Transform3D(Basis(Vector3.UP, az.randf() * TAU).scaled(Vector3.ONE * az.randf_range(0.8, 1.5)), p))
	_muchos(_pieza(func() -> void:
		for i in 22:      # cada petalo, un rombito girado
			var o := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.10 + 0.045 * i)
			var u := Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * 0.046
			var n := Vector3(-u.z, 0, u.x) * 0.6
			_b.quad_pts(o - u, o + n + u * 0.2, o + u, o - n + u * 0.2, Vector2.ONE, col(["f8c4d2", "fbdbe4", "f0a8bc"][i % 3], 1))), xf, 95.0)


func _petalos() -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.085, 0.062)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() { vec2 q = UV * 2.0 - 1.0; if (length(vec2(q.x, q.y * (1.35 + 0.5 * q.x))) > 1.0) discard; ALBEDO = mix(vec3(1.0, 0.86, 0.90), vec3(0.96, 0.62, 0.72), q.x * 0.5 + 0.5); }"""
	q.material = m
	p.mesh = q
	p.amount = [90, 160, 260, 340][GraphicsSettings.level]
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(36, 4, 26)
	p.position = _here * Vector3(0, 8.0, _dato(0, 80.0))
	p.direction = Vector3(-1.0, -0.4, 0.2)
	p.spread = 20.0
	p.gravity = Vector3(-0.05, -0.12, 0.0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.2
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.visibility_range_end = 150.0
	add_child(p)


func _faroles_papel() -> void:      ## bonbori rosados al costado del camino
	var xf := _a_los_lados(7.0, 3.9)
	_muchos(_pieza(func() -> void:
		_box(Vector3(0, 0.9, 0), Vector3(0.09, 1.9, 0.09), col("4a3226", 4))
		_tube(Vector3(0, 1.8, 0), Vector3(0, 2.45, 0), 0.17, 0.27, col("ffd2dc", 10), 6)
		_box(Vector3(0, 2.49, 0), Vector3(0.60, 0.07, 0.60), col("2a1c18", 4))), xf, 170.0)


func _cajas_luz() -> void:      ## cajitas de papel con luz y soga entre postes, a los dos lados del camino
	_muchos(_pieza(func() -> void:
		_box(Vector3(0, 0.36, 0), Vector3(0.34, 0.62, 0.34), col("ffdf9c", 3))
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				_box(Vector3(0.18 * a, 0.36, 0.18 * b), Vector3(0.04, 0.70, 0.04), col("2a201a", 4))
		_box(Vector3(0, 0.72, 0), Vector3(0.42, 0.04, 0.42), col("2a201a", 4))), _a_los_lados(3.6, 3.5), 200.0)
	_muchos(_pieza(func() -> void:
		_box(Vector3(0, 0.4, 0), Vector3(0.10, 0.95, 0.10), col("4a3a2c", 4))
		for i in 6:
			var f := func(u: float) -> Vector3: return Vector3(lerpf(-1.8, 1.8, u), 0.78 - 0.2 * sin(fposmod(u + 0.5, 1.0) * PI), 0)
			_beam(f.call(i / 6.0), f.call((i + 1) / 6.0), 0.035, col("d8c79a", 1))), _a_los_lados(3.6, 4.1), 120.0)


# --------------------------------------------------------------- Saiko

func _casa_paja() -> void:      ## casa de campo con techo de paja gruesa, galeria de madera y puertas de papel
	var k := int(_dato(0, 0.0))
	var w := 11.0 + (k * 3) % 4
	var d := 7.4
	var m := col("5a4030", 4)
	_both(Vector3(0, 0.1, 0), Vector3(w + 1.0, 0.9, d + 1.0), col(PIEDRA, 5))
	_both(Vector3(0, 2.0, 0), Vector3(w, 3.0, d), col(["efe7d4", "d9c9a4", "f2ede0"][k % 3], 1))
	for i in 7:
		var x := (i / 6.0 - 0.5) * w
		for s: float in [-1.0, 1.0]:
			_box(Vector3(x, 2.0, (d * 0.5 + 0.03) * s), Vector3(0.2, 3.0, 0.12), m)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0, 3.3, (d * 0.5 + 0.04) * s), Vector3(w, 0.22, 0.14), m)
		_ventana(Vector3(w * 0.5 * s, 2.2, 0.8), 1.4, 1.1, PI * 0.5 * s)
	_lattice(-w * 0.32, w * 0.16, 0.62, 2.9, d * 0.5 + 0.05, false)
	_box(Vector3(w * 0.34, 1.7, d * 0.5 + 0.06), Vector3(1.5, 2.3, 0.08), col("6e4a30", 4))
	_both(Vector3(-w * 0.08, 0.62, d * 0.5 + 0.75), Vector3(w * 0.62, 0.12, 1.2), col("a5835c", 4))
	_roof(w + 3.4, d + 3.6, 3.15, 5.0, 0.05, col(PAJA, 4), Vector3.ZERO, 1.6, "6a5236")
	_box(Vector3(0, 8.25, 0), Vector3(w * 0.62, 0.5, 0.9), col("6a5a3c", 4))      # la cumbrera, con lirios encima
	for i in 5:
		_beam(Vector3((i - 2) * w * 0.13, 8.0, -0.9), Vector3((i - 2) * w * 0.13, 8.75, 0.1), 0.14, m)
		_beam(Vector3((i - 2) * w * 0.13, 8.0, 0.9), Vector3((i - 2) * w * 0.13, 8.75, -0.1), 0.14, m)
	if k % 2 == 0:      # caquis colgados a secar
		for i in 9:
			_beam(Vector3(-w * 0.3 + i * 0.36, 2.95, d * 0.5 + 0.9), Vector3(-w * 0.3 + i * 0.36, 1.95, d * 0.5 + 0.9), 0.02, col("d8c79a", 1))
			for j in 4:
				_box(Vector3(-w * 0.3 + i * 0.36, 2.75 - j * 0.24, d * 0.5 + 0.9), Vector3(0.13, 0.14, 0.13), col("e8782a", 1), i + j)
	else:
		_modelo("sombrilla", _here * Transform3D(Basis.IDENTITY, _al_suelo(w * 0.5 + 0.4, d * 0.5 + 2.6)), 170.0)


func _molino_chico() -> void: _modelo("molino", _here * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), _al_suelo(0, 0, -0.1)), 300.0, Vector3(8.0, 6.0, 6.0) * 0.62)


func _kimono_rojo() -> void:      ## la mujer del kimono rojo con su sombrilla de papel
	var l := Look.random_look(_az(5), "yukata")
	l.sex = "f"
	l.a_body = "f_yukata"
	l.a_de = l.outfit
	l.top = "c81e2a"
	_paradito(_here, l, "idle")
	var rojo := col("d8242e", 10)
	var o := _al_suelo(0.30, 0.05)
	_beam(o + Vector3(0, 1.0, 0), o + Vector3(-0.10, 2.15, -0.18), 0.03, col("3a2418", 4))
	for i in 16:
		var a := i * TAU / 16.0
		var b := (i + 1) * TAU / 16.0
		var c := o + Vector3(-0.10, 2.15, -0.18)
		var p := c + Vector3(cos(a) * 0.72, -0.24 + 0.10 * sin(a), sin(a) * 0.72)
		var q := c + Vector3(cos(b) * 0.72, -0.24 + 0.10 * sin(b), sin(b) * 0.72)
		_b.quad_pts(c, c, q, p, Vector2.ONE, rojo if i % 2 else col("e8404a", 10))
		_b.quad_pts(p, q, c, c, Vector2.ONE, col("b01a24", 10))


func _juncos() -> void:      ## orilla del estanque: piedras, juncos y nenufares
	var az := _az(14)
	var ju: Array = []
	var ne: Array = []
	var a0 := _dato(0, 37.0)
	var b0 := _dato(1, 27.0)
	for i in 260:
		var a := az.randf() * TAU
		var k := az.randf_range(0.88, 1.08)
		var p := _here * Vector3(cos(a) * a0 * k, 0, sin(a) * b0 * k)
		if Pais.hay_agua(p.x, p.z):
			p.y = Pais.nivel(p.x, p.z) + 0.03
			if i % 3 == 0 and k < 0.98: ne.append(Transform3D(Basis(Vector3.UP, a * 7.0), p))
		else:
			p.y = Pais.height(p.x, p.z) - 0.05
			ju.append(Transform3D(Basis(Vector3.UP, a * 7.0).scaled(Vector3.ONE * az.randf_range(0.9, 1.6)), p))
	_muchos(_mata("junco"), ju, 110.0)
	_muchos(_mata("nenufar"), ne, 110.0)
	for i in 40:
		var a := i * TAU / 40.0 + az.randf_range(-0.05, 0.05)
		var q := Vector3(cos(a) * a0 * 0.97, 0, sin(a) * b0 * 0.97)
		_piedra(_al_suelo(q.x, q.z, -0.5), Vector3(az.randf_range(0.5, 1.1), az.randf_range(0.8, 1.3), az.randf_range(0.5, 1.0)), a * 5.0, ["7d7c78", "8f8d86", "6c6b68"][i % 3])


func _cerezos_sueltos() -> void:
	var xf: Array = []
	for p: Vector3 in _puntos_linea(): xf.append(Transform3D(Basis(Vector3.UP, p.x), p + Vector3.DOWN * 0.15))
	_arbol("sakura", xf)


# --------------------------------------------------------------- Sado

func _islote() -> void:      ## el islote del puente: rocas en el borde, pinos torcidos y un altarcito
	var r := _dato(0, 21.0)
	var az := _az(17)
	for i in 34:
		var a := i * TAU / 34.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.24:      # por ahi entra el puente
			continue
		_piedra(Vector3(cos(a) * r, -1.6 - _here.origin.y - 2.0, sin(a) * r), Vector3(az.randf_range(2.0, 3.8), az.randf_range(3.2, 6.6), az.randf_range(2.0, 3.6)), a * 3.0, ["7a6f66", "8a7d70", "6a625c"][i % 3])
	var xf: Array = []
	for i in 13:
		var a := az.randf() * TAU
		var d := az.randf_range(4.0, 13.0)
		var q := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(q.x) < 3.0 and q.z > -2.0:
			continue
		var p := _here * _al_suelo(q.x, q.z, -0.2)
		xf.append(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, az.randf_range(-0.16, 0.16)) * Basis.IDENTITY.scaled(Vector3.ONE * az.randf_range(0.55, 0.85)), p))
	_arbol("pino_rojo", xf)
	var c := _al_suelo(0, -5.0)
	_both(c + Vector3(0, 0.3, 0), Vector3(2.4, 0.9, 2.2), col(PIEDRA, 5))
	_both(c + Vector3(0, 1.5, 0), Vector3(1.5, 1.5, 1.3), col("a8683a", 4))
	_roof(3.0, 2.8, 0.0, 1.1, 0.2, col("5d8a78", 2), c + Vector3.UP * 2.2, 0.5, WOOD)


func _tinas() -> void:      ## botes redondos como un barril, con su botera
	var y := -1.6
	for i in 4:
		var q: Vector2 = [Vector2(9, 4), Vector2(-11, 9), Vector2(16, -7), Vector2(-20, -4)][i]
		var p := _here * Vector3(q.x, 0, q.y)
		var n := MeshInstance3D.new()
		n.mesh = _pieza(func() -> void:
			var m := ["a87a4a", "8f6438"]
			for k in 16:
				var a := k * TAU / 16.0
				_box(Vector3(cos(a) * 0.84, 0.18, sin(a) * 0.84), Vector3(0.35, 0.62, 0.07), col(m[k % 2], 4), PI * 0.5 - a)
			_tube(Vector3(0, -0.1, 0), Vector3(0, 0.0, 0), 0.82, 0.82, col("7a5632", 4), 16, true)
			for h: float in [0.02, 0.34]:
				_tube(Vector3(0, h, 0), Vector3(0, h + 0.07, 0), 0.90, 0.90, col("c8a860", 1), 16)
			_beam(Vector3(0, 0.5, 0.6), Vector3(0.1, -0.3, 1.7), 0.05, col("c8a878", 4)))
		n.position = Vector3(p.x, y, p.z)
		n.rotation.y = i * 1.7
		n.visibility_range_end = 260.0
		add_child(n)
		_flota.append([n, n.position, i * 1.9])
		if i < 2:
			var l := Look.random_look(_az(60 + i))
			l.sex = "f"
			l.a_body = "f_yukata"
			l.a_de = l.outfit
			l.top = ["2b3f86", "c84a5e"][i]
			_paradito(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(p.x, y + 0.02, p.z)), l, "idle")


func _rocas_mar() -> void:
	var az := _az(18)
	for i in 26:
		var x := az.randf_range(24.0, 74.0) * (-1.0 if i % 2 else 1.0)
		_piedra(Vector3(x, -1.6 - _here.origin.y - 1.6, az.randf_range(-26, 26)), Vector3(az.randf_range(1.4, 5.0), az.randf_range(2.4, 6.4), az.randf_range(1.4, 4.6)), i * 1.7, ["7a6f66", "8a7d70", "6a625c"][i % 3])


# --------------------------------------------------------------- por cuadro

func _process(dt: float) -> void:
	super(dt)
	if not _luces.is_empty() and Engine.get_process_frames() % 20 == 0:
		var h := Life.hour()
		for l in _luces: l.visible = h > 17.8 or h < 6.0
	if _quietos.is_empty() or Engine.get_process_frames() % 11 != 0:
		return
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	for q: Array in _quietos:
		var d := c.global_position.distance_to(q[0].origin)
		if q[3] != null and d > 95.0:
			q[3].queue_free()
			q[3] = null
		elif q[3] == null and d < 80.0:
			var h := Human.create(q[1], true)
			add_child(h)
			h.global_transform = (q[0] as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
			h.play(q[2], 0.9)
			q[3] = h
			return

## Canal costero junto al Enoden. El agua queda por encima del terreno
## y el tablero se divide en tramos con la misma pendiente que su colisión.
func _canal_kamakura() -> void:
	var piedra := col("656466", 5)
	var tapa := col("b4afa4", 5)
	var rojo := col("a53529", 1)
	var agua := MeshBuffer.new()
	var nivel := 0.21
	agua.quad_pts(Vector3(-3, nivel, 18), Vector3(3, nivel, 18), Vector3(3, nivel, -18), Vector3(-3, nivel, -18), Vector2(6, 36), Color(0.4, 0.4, 0))
	var espejo := MeshInstance3D.new()
	espejo.mesh = ArrayMesh.new()
	(espejo.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, agua.arrays())
	espejo.material_override = load("res://assets/materials/water.tres")
	espejo.transform = _here
	espejo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	espejo.visibility_range_end = 350.0
	add_child(espejo)
	for lado: float in [-1.0, 1.0]:
		var x := lado * 3.18
		_both(Vector3(x, 0.25, 0), Vector3(0.48, 1.3, 36), piedra)
		_both(Vector3(0, 0.25, lado * 18), Vector3(6, 1.3, 0.4), piedra)
		for i in 30:
			var z := i * 1.2 - 17.4
			_box(Vector3(x, 0.95, z), Vector3(0.60, 0.10, 1.18), tapa)
			for j in 2:
				_box(Vector3(lado * 2.95, 0.39 + j * 0.33, z + j * 0.4), Vector3(0.13, 0.31, 1.17), col(["83817a","767570","908c86"][(i + j * 2) % 3], 5))
	for i in 16:
		var a := float(i - 8)
		var b := a + 1.0
		var p := Vector3(a, 1.52 * (1.0 - a * a / 64.0), 0)
		var q := Vector3(b, 1.52 * (1.0 - b * b / 64.0), 0)
		var t := Transform3D(Basis(Vector3.BACK, atan2(q.y - p.y, 1.0)), (p + q) * 0.5 - Vector3.UP * 0.12)
		var tam := Vector3(p.distance_to(q) + 0.04, 0.27, 2.7)
		_b.box(t, tam, tapa, true)
		_solid.append([t, tam])
		for lado: float in [-1.0, 1.0]:
			var d := Vector3(0, 0, lado * 1.29)
			for h: float in [0.38, 0.9]:
				_beam(p + d + Vector3.UP * h, q + d + Vector3.UP * h, 0.10, rojo)
			_solid.append([Transform3D(t.basis, t.origin + d + Vector3.UP * 0.6), Vector3(tam.x, 0.94, 0.12)])
			if i % 2 == 0:
				_box(p + d + Vector3.UP * 0.5, Vector3(0.16, 1.1, 0.16), rojo)
			if i == 15:
				_box(q + d + Vector3.UP * 0.5, Vector3(0.16, 1.1, 0.16), rojo)
