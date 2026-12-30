class_name Tela
extends RefCounted
## Los noren con tela de verdad: cambia los cuatro paños rigidos del mueble por una grilla que sigue una simulacion guardada (tools/estilo/tela.py).

const ARCHIVO := "res://assets/real/tela.bin"
const PANOS := 4

static var _mov: ImageTexture3D
static var _n := Vector3i.ZERO


static func _leer_mov(archivo: String) -> ImageTexture3D:
	var f := FileAccess.open(archivo, FileAccess.READ)
	if f == null: return null
	var n := Vector3i(f.get_32(), f.get_32(), f.get_32())
	var im: Array[Image] = []
	for q in n.z:
		var i := Image.create(n.x, n.y, false, Image.FORMAT_RGBAH)
		for y in n.y:
			for x in n.x:
				i.set_pixel(x, y, Color(f.get_half(), f.get_half(), f.get_half()))
		im.append(i)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGBAH, n.x, n.y, n.z, false, im)
	return t


## Material de los koinobori: las cuatro carpas siguen mangas de tela simuladas (tools/estilo/carpas.py). Si falta el archivo queda el de siempre.
static func carpas(base: ShaderMaterial) -> ShaderMaterial:
	var t := _leer_mov("res://assets/real/carpas.bin")
	if t == null: return base
	var m := base.duplicate() as ShaderMaterial
	m.shader = load("res://shaders/carpas.gdshader")
	m.set_shader_parameter("mov", t)
	return m


static func hay() -> bool: return _leer()


static func _leer() -> bool:
	if _n != Vector3i.ZERO:
		return _n.x > 0
	var f := FileAccess.open(ARCHIVO, FileAccess.READ)
	if f == null:
		_n = Vector3i(-1, 0, 0)
		return false
	var n := Vector3i(f.get_32(), f.get_32(), f.get_32())
	var im: Array[Image] = []
	for q in n.z:
		var i := Image.create(n.x, n.y, false, Image.FORMAT_RGBAH)
		for y in n.y:
			for x in n.x:
				i.set_pixel(x, y, Color(f.get_half(), f.get_half(), f.get_half()))
		im.append(i)
	_mov = ImageTexture3D.new()
	_mov.create(Image.FORMAT_RGBAH, n.x, n.y, n.z, false, im)
	_n = n
	return true


static func material() -> Material:
	_leer()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/tela.gdshader")
	m.set_shader_parameter("tex", load("res://assets/textures/art_jp.webp"))
	m.set_shader_parameter("mov", _mov)
	m.set_shader_parameter("celda", Vector2(1.0 / _n.x, 1.0 / _n.y))
	m.set_shader_parameter("paso", Vector2(0.328 / (_n.x / PANOS - 1), 0.66 / (_n.y - 1)))
	return m


## `d` = superficies del mueble. Devuelve lo mismo con el paño "japan" cambiado por la grilla; el palo queda igual.
static func vestir(d: Array) -> Array:
	var out := []
	for s: Array in d:
		if s[0] != "japan":
			out.append(s)
			continue
		var pv: PackedVector3Array = s[1]
		var pu: PackedVector2Array = s[4]
		var fr := Rect2(Vector2(1e9, 1e9), Vector2.ZERO)      # el dibujo entero, de los cuatro paños
		var ca := AABB(pv[0], Vector3.ZERO)
		for i in pv.size():
			fr = Rect2(pu[i], Vector2.ZERO) if i == 0 else fr.expand(pu[i])
			ca = ca.expand(pv[i])
		var c := _n.x / PANOS
		var w := ca.size.x / PANOS
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var k := PackedColorArray()
		var u := PackedVector2Array()
		var u2 := PackedVector2Array()
		var ix := PackedInt32Array()
		for p in PANOS:
			for y in _n.y:
				for x in c:
					var a := float(x) / (c - 1)
					var b := float(y) / (_n.y - 1)
					v.append(Vector3(ca.position.x + (p + 0.5) * w + (a - 0.5) * (w - 0.012), ca.end.y - b * ca.size.y, 0.048 + 0.008 * (p % 2)))
					n.append(Vector3.BACK)
					k.append(Color.WHITE)
					u.append(fr.position + fr.size * Vector2((p + a) / PANOS, b))
					u2.append(Vector2((p * c + x + 0.5) / _n.x, (y + 0.5) / _n.y))
					if x < c - 1 and y < _n.y - 1:
						var i := (p * _n.y + y) * c + x
						ix.append_array([i, i + 1, i + c, i + 1, i + c + 1, i + c])
		out.append(["tela", v, n, k, u, ix, u2])
	return out
