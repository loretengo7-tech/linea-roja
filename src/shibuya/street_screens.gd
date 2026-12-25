class_name StreetScreens
extends RefCounted
## Material de los carteles que se mueven en la calle (shaders/shib_anim.gdshader): bucles de animé, letras que corren y pantallas grandes.
## Las pantallas intercalan los GIF y fotos que el jugador haya puesto en "Mis GIF" de la tele: se arma con ellos una lamina de 8 cuadros x 4, en otro hilo.

const W := 256
const H := 144
const FRAMES := 8
const MAX := 4
static var _mat: ShaderMaterial
static var _of := ""
static var _task := -1


static func files() -> Array: return ["res://assets/calle/gifs.webp", "res://assets/calle/letras.webp"]


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/shib_anim.gdshader")
		_mat.set_shader_parameter("gifs", load(files()[0]))
		_mat.set_shader_parameter("letras", load(files()[1]))
	refresh()
	return _mat


## Vuelve a mirar los GIF propios. Si no cambiaron, no hace nada.
static func refresh() -> void:
	if _mat == null or _task >= 0:
		return
	var mine: Array = Tele.files().filter(func(f: String) -> bool: return f.get_extension().to_lower() != "ogv").slice(0, MAX)
	var sign_ := ",".join(mine)
	if sign_ == _of:
		return
	_of = sign_
	if mine.is_empty():
		_mat.set_shader_parameter("mios_n", 0)
		return
	_task = WorkerThreadPool.add_task(func() -> void: _done.call_deferred(sheet(mine)), false, "GIF propios para la calle")


static func _done(r: Array) -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if r[1] > 0:
		_mat.set_shader_parameter("mios", ImageTexture.create_from_image(r[0]))
	_mat.set_shader_parameter("mios_n", r[1])
	refresh()      # por si cambiaron mientras tanto


## [lamina, cuantos entraron]
static func sheet(names: Array) -> Array:
	var im := Image.create(W * FRAMES, H * MAX, false, Image.FORMAT_RGB8)
	var n := 0
	for f: String in names:
		var got := _frames(f)
		if got.is_empty():
			continue
		for i in FRAMES:
			im.blit_rect(got[i % got.size()], Rect2i(0, 0, W, H), Vector2i(i * W, n * H))
		n += 1
	im.generate_mipmaps()
	return [im, n]


static func _frames(f: String) -> Array:
	var o := []
	if f.get_extension().to_lower() in Tele.PIC:
		var im := Image.new()
		if im.load(Tele.DIR + "/" + f) == OK and not im.is_empty():
			o.append(_fit(im))
		return o
	var g := GifClip.open(Tele._cache(f))
	if g == null:
		g = GifClip.new()
		if not g.read(FileAccess.get_file_as_bytes(Tele.DIR + "/" + f)):
			return o
	var step := maxf(1.0, minf(g.frames.size() / float(FRAMES), 3.0))      # los largos se muestran por tramos, sin saltearse demasiado
	for i in mini(FRAMES, g.frames.size()):
		var im := Image.new()
		if im.load_jpg_from_buffer(g.frames[mini(int(i * step), g.frames.size() - 1)]) == OK:
			o.append(_fit(im))
	return o


## Recorta al centro y deja la imagen en 16:9.
static func _fit(im: Image) -> Image:
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGB8)
	var s := Vector2(im.get_size())
	var k := minf(s.x / W, s.y / H)
	var c := Vector2i(maxi(1, int(W * k)), maxi(1, int(H * k)))
	var r := im.get_region(Rect2i((Vector2i(s) - c) / 2, c))
	r.resize(W, H, Image.INTERPOLATE_BILINEAR)
	return r
