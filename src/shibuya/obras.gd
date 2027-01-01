class_name Obras
extends Node3D
## Las obras de un barrio: un terreno vacio que se cerca, se cava, se levanta en madera, se tapa con andamios y termina en una casa habitada.
## Cada etapa dura unos dias de juego y sale de la fecha: no se guarda nada. Los terrenos estan en assets/calle/obras.json (tests/dev/obras_busca.tscn).

enum {VACIO, CIMIENTOS, ESTRUCTURA, ANDAMIOS, CASA}
const DURA := [6, 6, 7, 9]             ## dias de cada etapa; la casa queda para siempre
const LOTE := Vector2(8.6, 8.4)
const CASA_ := Vector3(7.3, 6.3, 6.6)

static var _sitios := {}
var _de: Array = []                    ## [nodo, etapa]
var _id := ""
var _martillo: AudioStreamPlayer3D
var _t := 2.0


static func sitios(id: String) -> Array:
	if _sitios.is_empty():
		_sitios = JSON.parse_string(FileAccess.get_file_as_string("res://assets/calle/obras.json"))
	return _sitios.get(id, [])


## En que anda la obra `i` del barrio ese dia (dias desde que empezo la partida). La primera ya esta en marcha al llegar.
static func etapa(i: int, dias: int) -> int:
	var d: int = dias + [16, 4, -10][i % 3]
	for k in DURA.size():
		d -= DURA[k]
		if d < 0: return k
	return CASA


func arma(w: Ward) -> void:
	name = "Obras"
	_id = w.id
	for s: Array in sitios(w.id):
		var n := Node3D.new()
		n.transform = Transform3D(Basis(Vector3.UP, float(s[2])), Vector3(w.origin.x + float(s[0]), float(s[4]) + 0.10, w.origin.z + float(s[1])))
		n.set_meta("baja", float(s[4]) - float(s[3]) + 0.5)
		add_child(n)
		_de.append([n, -1])
	dia(Life.day() - Life.START_DAY if Life.active else 0)


func dia(d: int) -> void:
	for i in _de.size():
		var e := etapa(i, d)
		if _de[i][1] != e:
			_de[i][1] = e
			_pone(_de[i][0], e)


## Se trabaja de lunes a sabado, de ocho a cinco con una hora para comer, y con lluvia fuerte no.
static func trabajan(dia_semana: int, h: float) -> bool: return dia_semana < 6 and h >= 8.0 and h < 17.0 and not (h >= 12.0 and h < 13.0)


func tick(dt: float, p: Vector3, lluvia: float) -> void:
	_t -= dt
	if _t > 0.0: return
	_t = 1.5
	if Life.s.is_empty() or not trabajan(Life.weekday(), Life.hour()) or lluvia > 0.5 or _martillo and _martillo.playing: return
	for o: Array in _de:
		var at := (o[0] as Node3D).global_position
		if o[1] in [CIMIENTOS, ESTRUCTURA, ANDAMIOS] and at.distance_to(p) < 60.0:
			if _martillo == null:
				_martillo = AudioStreamPlayer3D.new()
				_martillo.stream = load("res://assets/audio/obra.ogg")
				_martillo.bus = "Outside"
				_martillo.unit_size = 7.0
				_martillo.max_distance = 70.0
				_martillo.volume_db = -5.0
				add_child(_martillo)
			_martillo.global_position = at + Vector3(0, 2.5, 0)
			_martillo.pitch_scale = randf_range(0.93, 1.08)
			_martillo.play()
			_t = randf_range(11.0, 26.0)
			return


## La mas cercana a menos de `r` metros: [lugar, etapa] o vacio.
func cerca(p: Vector3, r: float) -> Array:
	for o: Array in _de:
		if (o[0] as Node3D).global_position.distance_to(p) < r: return [o[0].global_position, o[1]]
	return []


func _pone(n: Node3D, e: int) -> void:
	for h in n.get_children(): h.queue_free()
	if e == VACIO: return
	var b := MeshBuffer.new()
	var baja: float = n.get_meta("baja")
	var gris := Color("b9b6ae")
	_c(b, Vector3(0, -baja * 0.5, -0.2), Vector3(CASA_.x + 0.3, baja, CASA_.z + 0.3), Color("a5a29b"))      # el zocalo de hormigon salva la pendiente
	var cuerpo := StaticBody3D.new()
	n.add_child(cuerpo)
	if e == CASA:
		_casa(n, 200.0)
		_c(b, Vector3(0, -0.10 - baja * 0.5 + 0.1, CASA_.z * 0.5 + 0.55), Vector3(1.6, baja, 1.1), gris)
		_solido(cuerpo, Vector3(0, CASA_.y * 0.5, -0.2), CASA_)
		_solido(cuerpo, Vector3(0, -baja * 0.5, -0.2), Vector3(CASA_.x + 0.3, baja, CASA_.z + 0.3))
	else:
		_cerco(b, cuerpo, baja)
		_cartel(n)
		match e:
			CIMIENTOS: _cimientos(b)
			ESTRUCTURA: _estructura(b)
			ANDAMIOS:
				_casa(n, 120.0)
				_andamio(b)
				_lonas(n)
	var g := ArrayMesh.new()
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	Models.pueblo("c_8")
	g.surface_set_material(0, Models.pueblo_mat)
	_malla(n, g, 160.0)


## En los pueblos, un deposito tradicional blanco y negro; en las ciudades, una casa comun angosta.
func _casa(n: Node3D, lejos: float) -> void:
	var pueblo := _id in ["takayama", "kioto"]
	var m := _malla(n, Models.pueblo("c_8" if pueblo else ["c_4", "c_0", "c_2"][n.get_index() % 3]), lejos)
	m.transform = Transform3D(Basis() if pueblo else Basis.from_scale(Vector3(0.76, 0.80, 0.72)), Vector3(0, 0, -0.2))


func _malla(n: Node3D, m: Mesh, lejos: float) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.visibility_range_end = lejos
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.add_child(i)
	return i


static func _c(b: MeshBuffer, at: Vector3, s: Vector3, c: Color, giro := Basis.IDENTITY) -> void: b.box(Transform3D(giro, at), s, c, true)


static func _solido(c: StaticBody3D, at: Vector3, s: Vector3) -> void:
	var f := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = s
	f.shape = x
	f.position = at
	c.add_child(f)


## Paneles blancos plegables, con el porton de acordeon al frente.
func _cerco(b: MeshBuffer, cuerpo: StaticBody3D, baja: float) -> void:
	var h := LOTE * 0.5
	var blanco := Color("eceeec")
	var alto := 2.4 + baja
	for lado in 3:      # izquierda, derecha y fondo
		var largo := LOTE.y if lado < 2 else LOTE.x
		var n := int(largo / 0.6)
		for i in n:
			var u := -largo * 0.5 + (i + 0.5) * largo / n
			var hondo := 0.02 if i % 2 else -0.02
			var at := Vector3((-h.x if lado == 0 else h.x) + hondo, 1.2 - baja * 0.5, u) if lado < 2 else Vector3(u, 1.2 - baja * 0.5, -h.y + hondo)
			_c(b, at, Vector3(0.04, alto, largo / n) if lado < 2 else Vector3(largo / n, alto, 0.04), blanco if i % 7 else Color("dfe6ea"))
		_solido(cuerpo, Vector3([-h.x, h.x, 0.0][lado], 1.2 - baja * 0.5, -h.y if lado == 2 else 0.0), Vector3(0.12, alto, LOTE.y) if lado < 2 else Vector3(LOTE.x, alto, 0.12))
	for i in 5:      # el frente, con el hueco del porton
		for l: float in [-1.0, 1.0]:
			_c(b, Vector3(l * (1.75 + i * 0.56), 1.2 - baja * 0.5, h.y + (0.02 if i % 2 else -0.02)), Vector3(0.56, alto, 0.04), blanco)
	for i in 13:
		var x := -1.44 + i * 0.24
		_c(b, Vector3(x, 1.0, h.y + (0.05 if i % 2 else -0.05)), Vector3(0.03, 1.9, 0.03), Color("d8dcde"))
		if i < 12:
			for y: float in [0.15, 1.0, 1.9]: _c(b, Vector3(x + 0.12, y, h.y), Vector3(0.26, 0.03, 0.03), Color("c2c8cc"), Basis(Vector3.UP, 0.40 if i % 2 else -0.40))
	_solido(cuerpo, Vector3(0, 1.2 - baja * 0.5, h.y), Vector3(LOTE.x, alto, 0.12))
	for i in 3:      # conos en la vereda
		var x := -2.6 + i * 2.6 + (0.4 if i == 1 else 0.0)
		for k in 5: _c(b, Vector3(x, 0.05 + k * 0.13, h.y + 0.45), Vector3(0.34 if k == 0 else 0.25 - k * 0.042, 0.04 if k == 0 else 0.13, 0.34 if k == 0 else 0.25 - k * 0.042), Color("f4f2ee") if k == 3 else Color("e8542a"))


func _cartel(n: Node3D) -> void:
	for q: Array in [["工事中", 0.34, 1.86, "d83a2a"], ["ご迷惑をおかけします", 0.13, 1.52, "26303c"], ["安全第一", 0.24, 1.18, "1f8a4c"]]:
		var l := Label3D.new()
		l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
		l.text = q[0]
		l.font_size = 72
		l.outline_size = 0
		l.pixel_size = float(q[1]) / 72.0
		l.modulate = Color(q[3])
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(-2.86, q[2], LOTE.y * 0.5 + 0.05)
		l.visibility_range_end = 50.0
		n.add_child(l)


func _cimientos(b: MeshBuffer) -> void:
	var g := Color("c4c1b8")
	for z: float in [-3.2, -0.2, 2.8]: _c(b, Vector3(0, 0.28, z), Vector3(CASA_.x, 0.56, 0.16), g)
	for x: float in [-3.55, -1.2, 1.2, 3.55]: _c(b, Vector3(x, 0.28, -0.2), Vector3(0.16, 0.56, 6.1), g)
	for i in 26:      # hierros que esperan la madera
		_c(b, Vector3(-3.55 + (i % 13) * 0.59, 0.72, -3.2 if i < 13 else 2.8), Vector3(0.018, 0.36, 0.018), Color("7a4a34"))
	for i in 7: _c(b, Vector3(-2.4 + 0.02 * (i % 2), 0.10 + i * 0.09, 3.55), Vector3(2.2, 0.08, 0.5), Color("c79a62") if i % 2 else Color("d8ae78"))      # tablones
	_c(b, Vector3(2.6, 0.32, 3.55), Vector3(1.3, 0.6, 0.55), Color("3f74b8"))      # tanque de agua
	for i in 3: _c(b, Vector3(2.6, 0.66 + i * 0.05, 3.55), Vector3(1.0 - i * 0.2, 0.05, 0.4 - i * 0.08), Color("2f5c98"))


## Armazon de cipres claro: postes, vigas, riostras y las lineas del techo.
func _estructura(b: MeshBuffer) -> void:
	_cimientos(b)
	var m := Color("dcb882")
	var m2 := Color("c9a06a")
	for x: float in [-3.55, -1.78, 0.0, 1.78, 3.55]:
		for z: float in [-3.2, -0.2, 2.8]: _c(b, Vector3(x, 2.95, z), Vector3(0.12, 4.8, 0.12), m)
	for y: float in [0.62, 3.0, 5.3]:
		for z: float in [-3.2, -0.2, 2.8]: _c(b, Vector3(0, y, z), Vector3(7.22, 0.18, 0.12), m2)
		for x: float in [-3.55, -1.78, 0.0, 1.78, 3.55]: _c(b, Vector3(x, y, -0.2), Vector3(0.11, 0.17, 6.1), m2)
	for i in 14: _c(b, Vector3(-3.3 + i * 0.508, 3.12, -0.2), Vector3(0.05, 0.10, 6.0), m)
	for l: float in [-1.0, 1.0]:      # riostras y cabios
		_c(b, Vector3(l * 2.66, 1.8, 2.8), Vector3(0.09, 2.85, 0.05), m, Basis(Vector3.BACK, l * 0.66))
		_c(b, Vector3(l * 2.66, 4.15, -3.2), Vector3(0.09, 2.75, 0.05), m, Basis(Vector3.BACK, -l * 0.68))
		for i in 10: _c(b, Vector3(-3.55 + i * 0.789, 6.02, -0.2 + l * 1.62), Vector3(0.07, 0.10, 3.55), m2, Basis(Vector3.RIGHT, l * 0.40))
	_c(b, Vector3(0, 6.66, -0.2), Vector3(7.4, 0.16, 0.12), m)
	_andamio(b)


func _andamio(b: MeshBuffer) -> void:
	var c := Color("9aa3aa")
	for l: float in [-1.0, 1.0]:
		for i in 5:
			_c(b, Vector3(-3.9 + i * 1.95, 3.2, -0.2 + l * 3.72), Vector3(0.05, 6.4, 0.05), c)
			if i < 4: _c(b, Vector3(l * 3.98, 3.2, -3.0 + i * 1.9), Vector3(0.05, 6.4, 0.05), c)
		for k in 3:
			var y := 1.9 + k * 1.85
			_c(b, Vector3(0, y, -0.2 + l * 3.72), Vector3(7.9, 0.05, 0.05), c)
			_c(b, Vector3(0, y - 0.9, -0.2 + l * 3.72), Vector3(7.9, 0.04, 0.04), c)
			_c(b, Vector3(l * 3.98, y, -0.2), Vector3(0.05, 0.05, 7.4), c)
			_c(b, Vector3(0, y - 1.0, -0.2 + l * 3.58), Vector3(7.7, 0.04, 0.26), Color("b8bec2"))


## La red gris azulada que envuelve los andamios.
static var _red: StandardMaterial3D
func _lonas(n: Node3D) -> void:
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.albedo_color = Color(0.50, 0.60, 0.68, 0.86)
		_red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_red.cull_mode = BaseMaterial3D.CULL_DISABLED
		_red.roughness = 1.0
	var b := MeshBuffer.new()
	for l: float in [-1.0, 1.0]:
		for i in 4: _c(b, Vector3(-2.93 + i * 1.95, 3.45, -0.2 + l * 3.78), Vector3(1.90, 5.7, 0.004), Color.WHITE)
		for i in 3: _c(b, Vector3(l * 4.04, 3.45, -2.70 + i * 2.48), Vector3(0.004, 5.7, 2.42), Color.WHITE)
	var g := ArrayMesh.new()
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
	g.surface_set_material(0, _red)
	_malla(n, g, 120.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
