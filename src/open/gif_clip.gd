class_name GifClip
extends RefCounted
## Lee un GIF animado y lo deja como cuadros JPG con su duracion. Godot no trae lector de GIF.
## El diccionario LZW guarda directamente los pixeles ya pintados (4 bytes cada uno): asi cada codigo copia un tramo entero y no hay
## que recorrer pixel por pixel en GDScript.

const MAX_W := 480
const MAX_FRAMES := 400
const MAX_PIXELS := 2048 * 2048
const MAX_BYTES := 40 * 1024 * 1024

var w := 0
var h := 0
var frames: Array[PackedByteArray] = []      ## JPG
var times := PackedFloat32Array()            ## segundos de cada cuadro
var tint := PackedColorArray()               ## color medio de cada cuadro
var error := ""
var cancel := false
var _b: PackedByteArray
var _p := 0


static func is_gif(b: PackedByteArray) -> bool: return b.size() > 13 and b.slice(0, 4).get_string_from_ascii() == "GIF8"


func length() -> float:
	var t := 0.0
	for v in times:
		t += v
	return t


func _u16() -> int:
	_p += 2
	return _b.decode_u16(_p - 2) if _p <= _b.size() else 0


func _u8() -> int:
	_p += 1
	return _b[_p - 1] if _p <= _b.size() else 0


func _palette(n: int) -> Array:
	var o := []
	for i in n:
		var c := PackedByteArray([_u8(), _u8(), _u8(), 255])
		o.append(c)
	return o


func _skip() -> void:
	while _p < _b.size():
		var n := _u8()
		if n == 0:
			return
		_p += n


## Bloques de datos juntos en uno solo.
func _blocks() -> PackedByteArray:
	var o := PackedByteArray()
	while _p < _b.size():
		var n := _u8()
		if n == 0:
			break
		o.append_array(_b.slice(_p, mini(_p + n, _b.size())))
		_p += n
	return o


## Se puede llamar desde un hilo.
func read(b: PackedByteArray) -> bool:
	if not is_gif(b) or b.size() > MAX_BYTES:
		error = "No es un GIF o es demasiado pesado"
		return false
	_b = b
	_p = 6
	w = _u16()
	h = _u16()
	if w < 1 or h < 1 or w * h > MAX_PIXELS:
		error = "El tamaño del GIF no sirve"
		return false
	var fl := _u8()
	_p += 2
	var pal := _palette(2 << (fl & 7)) if fl & 0x80 else []
	var cv := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	cv.fill(Color(0, 0, 0, 1))
	var wait := 0.1
	var clear := -1
	var disp := 0
	while _p < _b.size() and not cancel and frames.size() < MAX_FRAMES:
		var k := _u8()
		if k == 0x21:
			var e := _u8()
			if e == 0xF9 and _p + 5 < _b.size():
				_p += 1
				var f := _u8()
				wait = _u16() / 100.0
				if wait < 0.02:
					wait = 0.1           # igual que los navegadores
				clear = _u8() if f & 1 else -1
				if not f & 1:
					_p += 1
				disp = (f >> 2) & 7
			_skip()
		elif k == 0x2C:
			var r := Rect2i(_u16(), _u16(), 0, 0)
			r.size = Vector2i(_u16(), _u16())
			var g := _u8()
			var loc := _palette(2 << (g & 7)) if g & 0x80 else pal
			var bits := _u8()
			var data := _blocks()
			if r.size.x < 1 or r.size.y < 1 or r.size.x * r.size.y > MAX_PIXELS or loc.is_empty() or bits < 1 or bits > 11:
				continue
			var px := _lzw(data, bits, loc, clear, r.size.x * r.size.y * 4)
			if g & 0x40:
				px = _weave(px, r.size)
			var before: Image = cv.duplicate() if disp == 3 else null
			var im := Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, px)
			cv.blend_rect(im, Rect2i(Vector2i.ZERO, r.size), r.position)
			_keep(cv, wait)
			if disp == 2:
				cv.fill_rect(r, Color(0, 0, 0, 1))
			elif before:
				cv = before
			clear = -1
			disp = 0
		elif k == 0x3B:
			break
	_b = PackedByteArray()
	if frames.is_empty() and error == "":
		error = "El GIF está dañado"
	return not frames.is_empty()


func _keep(cv: Image, wait: float) -> void:
	var o: Image = cv.duplicate()
	if w > MAX_W or h > MAX_W:
		var k := float(MAX_W) / maxi(w, h)
		o.resize(maxi(2, int(w * k)), maxi(2, int(h * k)), Image.INTERPOLATE_BILINEAR)
	o.convert(Image.FORMAT_RGB8)
	frames.append(o.save_jpg_to_buffer(0.86))
	times.append(wait)
	o.resize(1, 1, Image.INTERPOLATE_LANCZOS)
	tint.append(o.get_pixel(0, 0))


func _lzw(d: PackedByteArray, bits: int, pal: Array, clear: int, need: int) -> PackedByteArray:
	var out := PackedByteArray()
	var root := 1 << bits
	var base := []
	for i in root:
		base.append(PackedByteArray([0, 0, 0, 0]) if i == clear or i >= pal.size() else pal[i])
	base.append(PackedByteArray())
	base.append(PackedByteArray())
	var dic := base.duplicate()
	var size := bits + 1
	var top := 1 << size
	var acc := 0
	var n := 0
	var prev := PackedByteArray()
	var stop := root + 1
	for v in d:
		acc |= v << n
		n += 8
		while n >= size:
			var c := acc & (top - 1)
			acc >>= size
			n -= size
			if c == root:
				dic = base.duplicate()
				size = bits + 1
				top = 1 << size
				prev = PackedByteArray()
				continue
			if c == stop:
				n = -1
				break
			var cur: PackedByteArray
			if c < dic.size():
				cur = dic[c]
			elif prev.is_empty():
				n = -1                   # dato roto
				break
			else:
				cur = prev.duplicate()
				cur.append_array(prev.slice(0, 4))
			out.append_array(cur)
			if not prev.is_empty() and dic.size() < 4096:
				var e := prev.duplicate()
				e.append_array(cur.slice(0, 4))
				dic.append(e)
				if dic.size() == top and size < 12:
					size += 1
					top <<= 1
			prev = cur
		if n < 0 or out.size() >= need:
			break
	out.resize(need)
	return out


## Filas entrelazadas -> en orden.
func _weave(px: PackedByteArray, s: Vector2i) -> PackedByteArray:
	var rows := []
	rows.resize(s.y)
	var i := 0
	var ln := s.x * 4
	for p: Array in [[0, 8], [4, 8], [2, 4], [1, 2]]:
		for y in range(p[0], s.y, p[1]):
			rows[y] = px.slice(i * ln, (i + 1) * ln)
			i += 1
	var o := PackedByteArray()
	for r: PackedByteArray in rows:
		o.append_array(r)
	return o


# ---------------------------------------------------------------- copia ya leida (para no decodificar cada vez)

func save(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"v": 1, "w": w, "h": h, "t": times, "c": tint, "f": frames})
	return true


static func open(path: String) -> GifClip:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 16:
		return null
	var d: Variant = f.get_var()
	if not d is Dictionary or int(d.get("v", 0)) != 1 or not d.get("f") is Array or d.f.is_empty() or not d.get("t") is PackedFloat32Array or d.t.size() != d.f.size() or not d.get("c") is PackedColorArray or d.c.size() != d.f.size():
		return null
	var g := GifClip.new()
	g.w = int(d.w)
	g.h = int(d.h)
	g.times = d.t
	g.tint = d.c
	for b: Variant in d.f:
		if not b is PackedByteArray:
			return null
		g.frames.append(b)
	return g
