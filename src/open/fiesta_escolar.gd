class_name FiestaEscolar
extends Node3D
## Lo que se arma en la puerta de la escuela en sus dias de fiesta (LifeCampus.FIESTAS): tela roja y blanca, cartel, banderines, toldos y puestos.
## Una sola malla y unos pocos carteles. `lugar` da el punto del piso a (x al costado, z hacia afuera) metros de la puerta.

const ROJO := Color(0.78, 0.10, 0.11)
const BLANCO := Color(0.86, 0.85, 0.82)
const CAÑO := Color(0.55, 0.57, 0.60)
const PUESTOS := [["焼きそば", Color("c8402f")], ["わたあめ", Color("d86a9c")], ["たこやき", Color("e08a1e")]]

var cual := ""
var puestos: Array = []            ## donde se para a comprar
var pista: Array = []              ## los dos extremos de la carrera
var _b := MeshBuffer.new()
var _x := Vector3.RIGHT
var _z := Vector3.BACK


func armar(que: String, chico: bool, lugar: Callable) -> void:
	cual = que
	_x = (lugar.call(1.0, 3.0) - lugar.call(0.0, 3.0)) * Vector3(1, 0, 1)
	_x = _x.normalized()
	_z = Vector3(-_x.z, 0, _x.x) if ((lugar.call(0.0, 4.0) - lugar.call(0.0, 3.0)) as Vector3).dot(Vector3(-_x.z, 0, _x.x)) > 0.0 else Vector3(_x.z, 0, -_x.x)
	var ancho := 8.0 if chico else 13.0
	for l: float in [-1.0, 1.0]: _tela(lugar, l * 2.0, l * ancho)
	_cartel(lugar.call(1.75, 0.95), {"graduacion": "卒業式", "ingreso": "入学式", "deportes": "大運動会", "cultura": "文化祭"}[que])
	match que:
		"deportes":
			var lejos := 5.6 if chico else 22.0
			_banderines(lugar, ancho, lejos)
			var z := 3.4 if chico else 15.0
			pista = [lugar.call(-ancho + 1.0, z), lugar.call(ancho - 1.0, z)]
			for q: float in [-0.75, 0.75]: _raya(lugar, -ancho + 0.5, ancho - 0.5, z + q)
			if not chico:
				for i in 2: _toldo(lugar, -8.0 + i * 16.0, 19.5)
			_tablero(lugar.call(-3.4, 1.0))
		"cultura":
			var z := 2.6 if chico else 9.0
			for i in 3:
				var x: float = ([-6.0, 4.0, 6.6] if chico else [-7.5, 4.6, 8.6])[i]      # la entrada y el cartel quedan a la vista
				_puesto(lugar.call(x, z), PUESTOS[i])
				puestos.append(lugar.call(x, z + 1.35))
			_banderines(lugar, ancho, 5.4 if chico else 12.0)
		_:
			_arco(lugar.call(0.0, 1.5))
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh_from({WorldMaterials.get_role("matte"): _b})
	m.visibility_range_end = 220.0
	add_child(m)


func _marco(at: Vector3) -> Transform3D: return Transform3D(Basis(_x, Vector3.UP, _z), at)
func _caja(at: Vector3, s: Vector3, c: Color, gira := Basis.IDENTITY) -> void: _b.box(Transform3D(Basis(_x, Vector3.UP, _z) * gira, at), s, c.srgb_to_linear(), true)


func _letra(at: Vector3, t: String, alto: float, c: Color, parado := false) -> void:
	var l := Label3D.new()
	l.text = "\n".join(t.split("")) if parado else t
	l.font_size = 96
	l.pixel_size = alto / 96.0
	l.outline_size = 0
	l.line_spacing = -10.0
	l.modulate = c
	l.visibility_range_end = 60.0
	add_child(l)
	l.global_transform = _marco(at)


## Tela a rayas anchas rojas y blancas (紅白幕) colgada de una soga entre dos palos.
func _tela(lugar: Callable, x0: float, x1: float) -> void:
	var n := int(absf(x1 - x0) / 0.5)
	for i in n:
		var u := (i + 0.5) / n
		var p: Vector3 = lugar.call(lerpf(x0, x1, u), 0.42)
		var cae := 0.10 * sin(fposmod(u * 3.0, 1.0) * PI)
		_caja(p + Vector3(0, 1.15 - cae, 0), Vector3(absf(x1 - x0) / n + 0.004, 1.25, 0.02), ROJO if i % 2 == 0 else BLANCO, Basis(Vector3.UP, 0.10 if i % 2 == 0 else -0.10))
	for x: float in [x0, (x0 + x1) * 0.5, x1]: _caja(lugar.call(x, 0.36) + Vector3(0, 0.98, 0), Vector3(0.05, 1.96, 0.05), CAÑO)


func _flor(p: Vector3, r: float, c: Color) -> void:
	for k in 3: _caja(p, Vector3.ONE * r, c * (0.86 + k * 0.10), Basis(Vector3(0.3, 1.0, 0.2).normalized(), k * 0.55) * Basis(Vector3.RIGHT, k * 0.4))


func _cartel(at: Vector3, t: String) -> void:
	_caja(at + Vector3(0, 1.15, 0), Vector3(0.56, 2.10, 0.06), Color(0.80, 0.62, 0.38))
	_caja(at + Vector3(0, 1.20, 0.035), Vector3(0.48, 1.94, 0.012), BLANCO)
	_caja(at + Vector3(0, 0.05, 0.05), Vector3(0.70, 0.10, 0.45), Color(0.35, 0.26, 0.18))
	_letra(at + _z * 0.046 + Vector3(0, 1.20, 0), t, 0.34 if t.length() < 4 else 0.29, Color(0.03, 0.03, 0.035), true)
	for i in 9:      # flores de papel alrededor
		var u := i / 8.0
		_flor(at + _x * ((-0.30 if i % 2 == 0 else 0.30)) + Vector3(0, 0.45 + u * 1.75, 0) + _z * 0.05, 0.13, Color(0.93, 0.52, 0.62) if i % 3 else BLANCO)


## Arco de flores de papel sobre la puerta: por abajo se pasa.
func _arco(at: Vector3) -> void:
	for l: float in [-1.0, 1.0]: _caja(at + _x * l * 1.35 + Vector3(0, 1.1, 0), Vector3(0.08, 2.2, 0.08), CAÑO)
	for i in 27:
		var a := PI * i / 26.0
		var p := at + _x * cos(a) * 1.35 + Vector3(0, 2.2 + sin(a) * 0.55, 0)
		_flor(p, 0.19, [Color(0.93, 0.52, 0.62), BLANCO, Color(0.96, 0.78, 0.40), Color(0.96, 0.70, 0.76)][i % 4])
		if i % 3 == 0 and i < 9:
			for l: float in [-1.0, 1.0]: _flor(at + _x * l * 1.35 + Vector3(0, 0.5 + i * 0.19, 0), 0.17, Color(0.96, 0.70, 0.76))


func _banderines(lugar: Callable, ancho: float, lejos: float) -> void:
	var tinta := [ROJO, BLANCO, Color("2457a8"), Color("d9a21b"), Color("2f7d4a")]
	var medio: Vector3 = lugar.call(0.0, lejos) + Vector3(0, 5.2, 0)
	_caja(medio - Vector3(0, 2.6, 0), Vector3(0.09, 5.2, 0.09), CAÑO)
	for e: Array in [[-ancho, 0.5], [ancho, 0.5], [-ancho, lejos], [ancho, lejos]]:
		var p: Vector3 = lugar.call(e[0], e[1]) + Vector3(0, 3.0, 0)
		_caja(p - Vector3(0, 1.5, 0), Vector3(0.07, 3.0, 0.07), CAÑO)
		var n := int(p.distance_to(medio) / 0.55)
		var eje := ((medio - p) * Vector3(1, 0, 1)).normalized()
		for i in n:
			var u := (i + 0.5) / n
			var q := p.lerp(medio, u) - Vector3(0, 0.7 * sin(u * PI), 0)
			_b.box(Transform3D(Basis(eje, Vector3.UP, eje.cross(Vector3.UP)), q - Vector3(0, 0.13, 0)), Vector3(0.36, 0.24, 0.012), (tinta[i % 5] as Color).srgb_to_linear(), true)


func _raya(lugar: Callable, x0: float, x1: float, z: float) -> void:
	var n := int((x1 - x0) / 1.5)
	for i in n:
		var p: Vector3 = lugar.call(lerpf(x0, x1, (i + 0.5) / n), z)
		_caja(p + Vector3(0, 0.012, 0), Vector3((x1 - x0) / n, 0.012, 0.07), BLANCO)


func _toldo(lugar: Callable, x: float, z: float) -> void:
	var at: Vector3 = lugar.call(x, z)
	for a: float in [-1.0, 1.0]:
		for c: float in [-1.0, 1.0]: _caja(at + _x * a * 2.4 + _z * c * 1.5 + Vector3(0, 1.1, 0), Vector3(0.06, 2.2, 0.06), CAÑO)
		_caja(at + _z * a * 0.78 + Vector3(0, 2.52, 0), Vector3(5.1, 0.04, 1.75), BLANCO, Basis(Vector3.RIGHT, a * 0.38))
	for i in 3: _caja(at + _x * (i - 1) * 1.5 + Vector3(0, 0.72, 0), Vector3(1.4, 0.04, 0.5), Color(0.62, 0.52, 0.38))


func _tablero(at: Vector3) -> void:      # 紅 contra 白
	_caja(at + Vector3(0, 1.35, 0), Vector3(1.9, 1.1, 0.05), Color(0.05, 0.16, 0.10))
	for l: float in [-1.0, 1.0]:
		_caja(at + _x * l * 0.85 + Vector3(0, 0.45, 0), Vector3(0.05, 0.9, 0.05), CAÑO)
		_letra(at + _x * l * 0.45 + _z * 0.03 + Vector3(0, 1.66, 0), "紅" if l < 0.0 else "白", 0.24, Color(1.0, 0.35, 0.30) if l < 0.0 else Color.WHITE)
		_letra(at + _x * l * 0.45 + _z * 0.03 + Vector3(0, 1.18, 0), str(120 + (hash([Life.day(), l]) % 90)), 0.34, Color.WHITE)


func _puesto(at: Vector3, d: Array) -> void:
	_caja(at + Vector3(0, 0.45, 0.0), Vector3(2.3, 0.90, 0.75), Color(0.52, 0.36, 0.22))
	_caja(at + Vector3(0, 0.92, 0.0), Vector3(2.4, 0.05, 0.85), Color(0.70, 0.55, 0.36))
	for a: float in [-1.0, 1.0]:
		for c: float in [-0.75, 0.45]: _caja(at + _x * a * 1.15 + _z * c + Vector3(0, 1.15, 0), Vector3(0.06, 2.3, 0.06), Color(0.42, 0.30, 0.19))
	for i in 8: _caja(at + _x * (i - 3.5) * 0.33 - _z * 0.1 + Vector3(0, 2.38, 0), Vector3(0.33, 0.04, 1.75), d[1] if i % 2 == 0 else BLANCO, Basis(Vector3.RIGHT, 0.16))
	_caja(at + _z * 0.76 + Vector3(0, 2.02, 0), Vector3(2.4, 0.42, 0.02), d[1])
	_letra(at + _z * 0.775 + Vector3(0, 2.02, 0), d[0], 0.27, Color.WHITE)
	for i in 4: _caja(at + _x * (i - 1.5) * 0.45 + _z * 0.18 + Vector3(0, 0.98, 0), Vector3(0.24, 0.07, 0.17), [Color(0.85, 0.80, 0.68), d[1]][i % 2])
	for i in 5: _caja(at + _x * (i - 2) * 0.5 + _z * 0.70 + Vector3(0, 1.62, 0), Vector3(0.13, 0.20, 0.13), Color(0.90, 0.20, 0.12) if i % 2 else Color(0.95, 0.72, 0.28))
