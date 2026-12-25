class_name Mangas
extends RefCounted
## Biblioteca de historietas: las de licencia libre que trae el juego y las que cada uno copie en su telefono (carpetas de imagenes, CBZ o ZIP).

const DIR := "user://manga"
const INDEX := "res://assets/mangas/indice.json"
const PIC := ["jpg", "jpeg", "png", "webp"]
const MAX_SIDE := 1600

static var _own: Array = []
static var _free: Array = []
static var _scanned := false


static func folder() -> String:
	if not DirAccess.dir_exists_absolute(DIR):
		DirAccess.make_dir_recursive_absolute(DIR)
		var f := FileAccess.open(DIR + "/LEEME.txt", FileAccess.WRITE)
		if f:
			f.store_string("Dejá acá tus mangas para leerlos en el juego: archivos CBZ o ZIP, o una carpeta con las páginas en JPG, PNG o WEBP.\nSe leen de derecha a izquierda.\n")
	return DIR


static func free_list() -> Array:
	if _free.is_empty() and FileAccess.file_exists(INDEX):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if j is Array:
			_free = j
	return _free


## Los propios: se vuelve a mirar la carpeta solo cuando se pide.
static func own_list(again := false) -> Array:
	if _scanned and not again:
		return _own
	_scanned = true
	_own = []
	var root := folder()
	for f in DirAccess.get_files_at(root):
		if f.get_extension().to_lower() in ["cbz", "zip"]:
			var z := ZIPReader.new()
			if z.open(root + "/" + f) == OK:
				var p := _pages(z.get_files())
				if not p.is_empty():
					_own.append({"id": "mio:" + f, "titulo": f.get_basename(), "autor": "Tu biblioteca", "zip": root + "/" + f, "archivos": p, "paginas": p.size(), "rtl": true})
				z.close()
	for d in DirAccess.get_directories_at(root):
		var p := _pages(DirAccess.get_files_at(root + "/" + d))
		if not p.is_empty():
			_own.append({"id": "mio:" + d, "titulo": d, "autor": "Tu biblioteca", "dir": root + "/" + d, "archivos": p, "paginas": p.size(), "rtl": true})
	_own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.titulo).naturalnocasecmp_to(b.titulo) < 0)
	return _own


static func _pages(all: PackedStringArray) -> Array:
	var o := []
	for f in all:
		if f.get_extension().to_lower() in PIC and not f.get_file().begins_with(".") and not f.begins_with("__MACOSX"):
			o.append(f)
	o.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return o


static func find(id: String) -> Dictionary:
	for e: Dictionary in free_list() + own_list():
		if e.id == id:
			return e
	return {}


## Pagina `i` como imagen lista para subir a la placa. Se llama desde un hilo.
static func load_page(e: Dictionary, i: int) -> Image:
	var b := PackedByteArray()
	if e.has("zip"):
		var z := ZIPReader.new()
		if z.open(e.zip) != OK:
			return null
		b = z.read_file(e.archivos[i])
		z.close()
	elif e.has("dir"):
		b = FileAccess.get_file_as_bytes(e.dir + "/" + e.archivos[i])
	var im := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if b.size() > 12:
		match Tele.kind_of(b):
			"jpg": err = im.load_jpg_from_buffer(b)
			"png": err = im.load_png_from_buffer(b)
			"webp": err = im.load_webp_from_buffer(b)
	if err != OK or im.is_empty():
		return null
	var big := maxi(im.get_width(), im.get_height())
	if big > MAX_SIDE:
		im.resize(im.get_width() * MAX_SIDE / big, im.get_height() * MAX_SIDE / big, Image.INTERPOLATE_BILINEAR)
	return im


# ---------------------------------------------------------------- por donde vas

static func marks() -> Dictionary:
	if not Life.s.get("manga") is Dictionary:
		Life.s["manga"] = {}
	return Life.s.manga


static func at(id: String) -> int: return int(marks().get(id, {}).get("p", 0))
static func done(id: String) -> int: return int(marks().get(id, {}).get("n", 0))


static func mark(id: String, p: int) -> void:
	var m: Dictionary = marks().get(id, {"p": 0, "n": 0})
	m.p = p
	marks()[id] = m


## Lo termino: vuelve a empezar y cuenta una lectura mas.
static func finish(id: String) -> int:
	mark(id, 0)
	marks()[id].n = done(id) + 1
	return done(id)
