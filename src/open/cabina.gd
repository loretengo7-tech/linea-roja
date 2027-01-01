class_name Cabina
extends Node3D
## La vida adentro del avion: pozos de aire segun el clima, el cartel de cinturones y quien pasa con el carrito.
## Cuelga de la nave, en sus medidas. La mueve AirRide.

const MENU := {
	"te": ["Pedir té verde", "Té verde caliente", {"thirst": 26.0, "stress": -4.0}, "drink"],
	"jugo": ["Pedir jugo de manzana", "Jugo de manzana de Aomori", {"thirst": 30.0, "energy": 2.0}, "drink"],
	"onigiri": ["Pedir un onigiri", "Onigiri de salmón", {"hunger": 24.0}, "eat"],
}
const ANCHO := 0.34

var sacude := 0.0              ## 0 a 1.4: cuanto se mueve ahora
var cinturon := true
var servido := false
var junto := false             ## el carrito esta al lado de la butaca
var _azafata: Human
var _carro: Node3D
var _luz: Label3D
var _z := 0.0                  ## por donde va el carrito
var _fin := 0.0
var _asiento := 0.0
var _espera := 0.0
var _pozos: Array = []         ## [desde, hasta, fuerza] en segundos de crucero
var _t := 0.0
var _clima := 0.0
var _n := FastNoiseLite.new()


func armar(piso: float, asiento: float, desde: float, hasta: float, semilla: int, dura := INF) -> void:
	position.y = piso
	_asiento = asiento
	_z = desde
	_fin = hasta
	_n.seed = semilla
	_n.frequency = 0.35
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var a := minf(r.randf_range(14.0, 22.0), maxf((asiento - desde) / 0.75 + 2.5, dura - 6.0))      # en un vuelo corto el pozo llega antes, pero despues del carrito
	_pozos = [[a, a + r.randf_range(6.0, 9.0), r.randf_range(0.35, 0.65)]]
	_luz = Label3D.new()
	_luz.text = "シートベルト着用"
	_luz.font_size = 40
	_luz.pixel_size = 0.0011
	_luz.outline_size = 0
	_luz.position = Vector3(0, 2.02, asiento - 2.1)
	add_child(_luz)
	_aviso(true, false)
	var look := Look.default_look("f")      # de uniforme: sueter y pollera larga
	look.merge({"a_body": "f_sueter", "a_de": look.outfit, "hair": 0, "hair_style": 4, "age": 27, "face": 3}, true)
	look.outfit = Look.faces("f")[3]
	look.a_de = look.outfit
	_azafata = Human.create(look, true)
	_azafata.set_shadow(false)
	_azafata.rotation.y = PI
	add_child(_azafata)
	_carro = _carrito()
	add_child(_carro)
	_pone()


static func _carrito() -> Node3D:
	var n := Node3D.new()
	var b := MeshBuffer.new()
	var g := MeshBuffer.new()
	var gris := Color(0.62, 0.65, 0.69)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.52, 0)), Vector3(ANCHO, 0.88, 0.62), gris)
	b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0)), Vector3(ANCHO + 0.02, 0.03, 0.64), Color(0.20, 0.22, 0.27))
	for i in 3: b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.26 + i * 0.27, 0.313)), Vector3(ANCHO - 0.05, 0.23, 0.01), gris * 1.12)
	for i in 2: for j in 4:      # latas y botellitas: dos cajas cruzadas, de ocho caras
		for k in 2: g.box(Transform3D(Basis(Vector3.UP, k * PI * 0.25), Vector3(-0.09 + i * 0.075, 1.05, -0.22 + j * 0.075)), Vector3(0.042, 0.11 + 0.004 * k, 0.042), [Color("2f7d4a"), Color("d9a21b"), Color("c8402f"), Color("e9e4d8")][j].srgb_to_linear())
	b.box(Transform3D(Basis.IDENTITY, Vector3(0.10, 1.09, 0.12)), Vector3(0.10, 0.19, 0.13), Color(0.80, 0.82, 0.84))
	for x: float in [-0.13, 0.13]: for z: float in [-0.25, 0.25]: b.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.04, z)), Vector3(0.03, 0.08, 0.06), Color(0.05, 0.05, 0.06))
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh_from({WorldMaterials.get_role("gloss"): b, WorldMaterials.get_role("matte"): g})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	return n


func _aviso(on: bool, suena := true) -> void:
	cinturon = on
	_luz.modulate = Color(1.0, 0.62, 0.16) if on else Color(0.16, 0.13, 0.10)
	if suena:
		AudioManager.ui("beep_high", -12.0)


func _pone() -> void:
	_carro.position = Vector3(0, 0, _z)
	_azafata.position = Vector3(0, 0, _z - 0.62)


## `crucero`: ya se estabilizo y todavia no baja. `clima`: 0 despejado, 1 temporal. Devuelve lo que hay que sumarle a la nave: (sube, cabecea, ladea).
func tick(dt: float, crucero: bool, clima: float) -> Vector3:
	_clima = move_toward(_clima, clima, dt * 0.25)
	if crucero or _t > 0.0: _t += dt      # en los vuelos cortos el pozo agarra al empezar a bajar
	var q := _clima * 0.75
	for e: Array in _pozos:
		if _t > e[0] and _t < e[1]: q += float(e[2]) * smoothstep(0.0, 1.2, minf(_t - e[0], e[1] - _t))
	sacude = lerpf(sacude, minf(q, 1.4), 1.0 - exp(-dt * 2.0))
	var quiere := not crucero or sacude > 0.22
	if quiere and not cinturon:
		_aviso(true)
		if crucero: Life.notify("Cinturones abrochados", "Pasamos por una zona de turbulencia. Quedate en tu asiento.", "warn")
		junto = false
	elif not quiere and cinturon and sacude < 0.12:
		_aviso(false)
	_servicio(dt, crucero)
	var t := Time.get_ticks_msec() * 0.001
	return Vector3(_n.get_noise_2d(t * 9.0, 0.0) * 1.1 + _n.get_noise_2d(t * 26.0, 9.0) * 0.16, _n.get_noise_2d(t * 5.0, 30.0) * 0.022, _n.get_noise_2d(t * 6.0, 60.0) * 0.06) * sacude


func _servicio(dt: float, crucero: bool) -> void:
	var va := crucero and not cinturon and _z < _fin
	junto = false
	if va and not servido and absf(_z - (_asiento - 0.30)) < 0.06:
		_espera += dt
		junto = true
		va = _espera > 14.0      # nadie pidio nada: sigue de largo
	if va:
		_z = minf(_z + dt * 0.75, _fin)
		_pone()
	_azafata.play("walk" if va and _z < _fin else "idle")


func prompts(o: Array) -> void:
	if not junto or servido: return
	var i := 0
	for k: String in MENU:
		o.append({"text": MENU[k][0], "act": "ride", "data": {"do": "pedir", "q": k}, "d": 0.0, "pri": -3 + i})
		i += 1


func pedir(k: String) -> void:
	if not junto or servido or not MENU.has(k): return
	servido = true
	junto = false
	if Life.needs.on():
		for n: String in MENU[k][2]: Life.needs.add(n, MENU[k][2][n])
	AudioManager.ui(MENU[k][3], -8.0)
	Life.notify(MENU[k][1], "Invita la casa. ごゆっくりどうぞ", "good")
