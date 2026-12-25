class_name Tele
extends Node
## La tele de las casas: canales con video, noticiero con datos reales de la partida y los GIF que cada uno pone desde su telefono.
## Un solo canal suena por vez: el de la casa donde esta el jugador. Se guarda en la ficha de la casa.

## Pantalla de cada mueble (en su propio espacio, mirando a +Z): [x0, y0, ancho, alto, z].
const SCREEN := {
	"tv_small": [-0.438, 0.632, 0.876, 0.482, 0.019], "tv_large": [-0.762, 0.632, 1.524, 0.847, 0.019], "tv_wall": [-0.988, 1.113, 1.976, 1.100, -0.001],
	"tv_unit": [-0.84, 0.632, 1.68, 0.946, -0.021], "projector": [-1.39, 0.82, 2.78, 1.56, 0.025], "jp_pantalla_cine": [-2.25, 0.95, 4.5, 1.95, 0.065],
}
const CHANNELS := [
	["anime", "Akai Anime", "Cortos originales con música: acción, idols, robots, aventura y cocina"],
	["libre", "Animé libre", "Sol Levante, avances y clásicos de 1917"],
	["lofi", "Radio Lo-Fi", "Para estudiar, cocinar o quedarse dormido"],
	["news", "Canal 9 Neón", "Noticias, clima y mercado de la ciudad"],
	["gif", "Mis GIF", "Lo que vos pongas desde el teléfono"],
]
const ANIME := ["noche_roja", "hoshino", "avisos", "raiden", "cerezos", "ramen", "avisos", "isla"]
const NAMES := {"noche_roja": "Noche Roja", "hoshino": "Hoshino, idol del planeta 5", "raiden": "Raiden Cero", "cerezos": "Bajo los cerezos", "isla": "La próxima isla", "ramen": "El club de ramen", "avisos": "Tanda", "lofi": "Lluvia en la ventana"}
const DIR := "user://tele"
const FREE := "res://assets/tele/libre/indice.json"
const HEAR := 13.0
const PIC := ["png", "jpg", "jpeg", "webp"]

var world: OpenWorld
var home := ""                   ## casa cuya tele se esta viendo
var channel := ""                ## canal que se reproduce ("" = nada)
var item := 0
var title := ""
var video: VideoStreamPlayer
var music: AudioStreamPlayer
var news: NewsScreen
var light: OmniLight3D
var busy := ""                   ## GIF que se esta leyendo
var last_error := ""
var _quads: Array[MeshInstance3D] = []
var _mat: ShaderMaterial
var _sig := 0
var _t := 0.0
var _ext := {}                   ## teles de casas ajenas: casa -> estado
var _tex: Texture2D
var _size := Vector2(16, 9)
var _snow := 0.0
var _open := 0.0
var _luz := PackedColorArray()
var _glow := Color.BLACK
var _clip: GifClip
var _frame := -1
var _ft := 0.0                   ## segundos dentro del GIF o la foto
var _loops := 0.0
var _task := -1
var _job: GifClip
var _files: Array = []
var _full := false
var _http: HTTPRequest
var _by_me := true               ## el programa lo elegi yo (si no, sigo al otro telefono)
var _lent := ""                  ## GIF que me paso el otro telefono: ruta
var _get_ := {}                  ## el que estoy recibiendo: {from, name, size, data}


func setup(w: OpenWorld) -> void:
	world = w
	video = VideoStreamPlayer.new()
	video.bus = "FX"
	video.visible = false
	add_child(video)
	video.finished.connect(_next.bind(1, false))
	music = AudioStreamPlayer.new()
	music.bus = "FX"
	add_child(music)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/tele.gdshader")
	light = OmniLight3D.new()
	light.omni_range = 4.2
	light.omni_attenuation = 1.0
	light.light_specular = 0.2
	light.shadow_enabled = false
	light.visible = false
	add_child(light)
	folder()


func _exit_tree() -> void:
	if _job:
		_job.cancel = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	get_viewport().disable_3d = false


# ---------------------------------------------------------------- estado

static func has_free() -> bool: return FileAccess.file_exists(FREE)
static func channels() -> Array: return CHANNELS.filter(func(c: Array) -> bool: return c[0] != "libre" or has_free())
static func known(c: Variant) -> bool: return c is String and channels().any(func(x: Array) -> bool: return x[0] == c)


## Estado de la tele de una casa: {on, ch, vol}.
func state(id: String) -> Dictionary:
	var d: Dictionary
	if Life.estate.mine(id):
		var r := Life.estate.rec(id)
		if not r.get("tv") is Dictionary:
			r["tv"] = {}
		d = r.tv
	else:
		d = _ext.get_or_add(id, {})
	if not d.has("on"):
		d.merge({"on": false, "ch": "anime", "vol": 0.8})
	if not known(d.ch):
		d.ch = "anime"
	return d


func on() -> bool: return channel != ""
func texture() -> Texture2D: return _tex
func aspect() -> float: return _size.x / maxf(_size.y, 1.0)
func here() -> bool: return home != "" and not _quads.is_empty()


func power(id: String, v: bool, tell := true) -> void:
	var s := state(id)
	if s.on == v:
		return
	s.on = v
	Life.touch()
	AudioManager.at(world, "ui_tap", world.focus(), -8.0)
	_t = 0.0
	_scan()
	if tell:
		_tell(id)


func tune(id: String, ch: String, tell := true, i := 0) -> void:
	var s := state(id)
	s.ch = ch
	s.on = true
	Life.touch()
	_by_me = true
	_lent = ""
	_scan()
	if home == id:
		_play(ch, i)
	if tell:
		_tell(id)


## Canal siguiente o anterior.
func hop(d: int) -> void:
	if home == "":
		return
	var l := channels()
	var k := 0
	for i in l.size():
		if l[i][0] == state(home).ch:
			k = i
	tune(home, l[posmod(k + d, l.size())][0])


func skip(d := 1) -> void:
	_by_me = true
	_lent = ""
	_next(d, true)
	_tell(home)


func set_volume(v: float) -> void:
	if home != "":
		state(home).vol = clampf(v, 0.0, 1.0)
		Life.touch()


# ---------------------------------------------------------------- pantallas en la casa

func _where() -> Interior:
	if not is_instance_valid(world.insides):
		return null
	var it := world.insides.current()
	if it == null and world.insides.at == "":
		var best := 260.0
		for h: Interior in world._houses_near(world.focus()):      # desde el jardin se ve por la ventana
			var d := h.global_position.distance_squared_to(world.focus())
			if d < best and CityPlan.properties.has(h.id) and state(h.id).on:
				best = d
				it = h
	return it if it and (CityPlan.properties.has(it.id) or CityPlan.venues[it.id].type == "cine") else null      # en el cine, la pantalla es la misma tele en grande


func _scan() -> void:
	var it := _where()
	var l := []
	var sig := 0
	if it:
		sig = it.get_instance_id()
		for f: Dictionary in it.records:
			if SCREEN.has(f.id):
				var x := it.global_transform * Interior.xf_of(f)
				l.append([f, x])
				sig = hash([sig, f.id, x.origin.snappedf(0.001), snappedf(x.basis.get_euler().y, 0.001)])
	if sig != _sig:
		_sig = sig
		for q in _quads:
			q.queue_free()
		_quads.clear()
		for e: Array in l:
			var s: Array = SCREEN[e[0].id]
			var m := QuadMesh.new()
			m.size = Vector2(s[2], s[3])
			var q := MeshInstance3D.new()
			q.mesh = m
			q.material_override = _mat
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			q.layers = it.layer_of(e[0])
			q.visible = false
			add_child(q)
			q.global_transform = e[1] * Transform3D(Basis.IDENTITY, Vector3(s[0] + s[2] * 0.5, s[1] + s[3] * 0.5, s[4] + 0.004))
			q.set_meta("wide", float(s[2]) / float(s[3]))
			_quads.append(q)
	var was := home
	home = it.id if it and not _quads.is_empty() else ""
	if home != was and home != "" and _online():
		_ask.rpc(home)
	var want: String = state(home).ch if home != "" and state(home).on else ""
	if want != channel:
		_play(want, 0)


func nearest(p: Vector3) -> MeshInstance3D:
	var best: MeshInstance3D = null
	for q in _quads:
		if best == null or q.global_position.distance_squared_to(p) < best.global_position.distance_squared_to(p):
			best = q
	return best


func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.4
		_scan()
		_poll()
	var full: bool = world.ui != null and world.ui.page == "tele_full" and on()
	if full != _full:
		_full = full
		get_viewport().disable_3d = full      # en pantalla completa no hace falta dibujar la casa
	if channel == "":
		light.visible = false
		for q in _quads:
			q.visible = false
		return
	_snow = move_toward(_snow, 0.0, dt * 4.0)
	_open = move_toward(_open, 1.0, dt * 5.0)
	match channel:
		"gif": _gif(dt)
		"news":
			_glow = Color(0.30, 0.22, 0.48)
		_:
			var k := int(video.stream_position * 4.0)
			_glow = _luz[k % _luz.size()] if _luz.size() else Color(0.4, 0.4, 0.5)
	var ear := world.car_cam.global_position if world.fleet.driving else world.cam.global_position
	var q := nearest(ear)
	if q == null:
		return
	var d := q.global_position.distance_to(ear)
	var v := pow(clampf(1.0 - d / HEAR, 0.0, 1.0), 1.4) if not _full else 1.0
	if world.insides.at == "":
		v *= 0.12
	v *= float(state(home).vol)
	video.volume = v
	music.volume_linear = v * 0.6
	_mat.set_shader_parameter("snow", _snow)
	_mat.set_shader_parameter("open", _open)
	for s in _quads:
		s.visible = _tex != null
	var a := aspect() / float(q.get_meta("wide"))
	if absf(a - 1.0) < 0.04:
		a = 1.0
	_mat.set_shader_parameter("fit", Vector2(minf(a, 1.0), minf(1.0 / a, 1.0)))
	light.visible = not _full and d < 9.0 and world.insides.at != "" and GraphicsSettings.profile.get("probes", true)
	if light.visible:
		light.global_position = q.global_position + q.global_basis.z * 0.55
		light.light_cull_mask = q.layers | 2
		light.light_color = light.light_color.lerp(_glow * (1.0 / maxf(maxf(_glow.r, maxf(_glow.g, _glow.b)), 0.05)), minf(dt * 9.0, 1.0))
		light.light_energy = lerpf(light.light_energy, 0.15 + 1.1 * _glow.get_luminance(), minf(dt * 9.0, 1.0))


# ---------------------------------------------------------------- programacion

static func free_list() -> Array:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FREE)) if has_free() else null
	return d if d is Array else []


func playlist(ch: String) -> Array:
	match ch:
		"anime": return ANIME
		"lofi": return ["lofi"]
		"libre": return free_list().map(func(e: Dictionary) -> String: return "libre/" + String(e.id))
		"gif": return _files
	return []


func _stop() -> void:
	video.stop()
	video.stream = null
	music.stop()
	_clip = null
	_frame = -1
	_tex = null
	title = ""
	if is_instance_valid(news):
		news.queue_free()
	news = null


func _play(ch: String, i := 0, pos := 0.0) -> void:
	var was := channel
	_stop()
	channel = ch
	if ch == "":
		return
	if was == "":
		_open = 0.05
	_snow = 1.0
	item = i
	match ch:
		"news":
			news = NewsScreen.new()
			news.world = world
			add_child(news)
			_set_tex(news.get_texture(), Vector2(768, 432))
			title = "Noticiero"
			var s := "res://assets/tele/noticias.ogg"
			if ResourceLoader.exists(s):
				music.stream = load(s)
				(music.stream as AudioStreamOggVorbis).loop = true
				music.play()
		"gif":
			refresh()
			_load_gif()
		_:
			_video(pos)


func _set_tex(t: Texture2D, s: Vector2) -> void:
	_tex = t
	_size = s if s.x > 0.0 and s.y > 0.0 else Vector2(16, 9)
	_mat.set_shader_parameter("tex", t)


func _video(pos := 0.0) -> void:
	var l := playlist(channel)
	if l.is_empty():
		return
	item = posmod(item, l.size())
	var k: String = l[item]
	var path := "res://assets/tele/%s.ogv" % k
	if not ResourceLoader.exists(path):
		return
	_run_video(load(path), pos, channel == "lofi")
	title = NAMES.get(k, "")
	if channel == "libre":
		title = free_list()[item].nombre
	_luz = PackedColorArray()
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.get_basename() + ".json")) if FileAccess.file_exists(path.get_basename() + ".json") else null
	if j is Dictionary and j.get("luz") is String:
		for n in range(0, String(j.luz).length() - 5, 6):
			_luz.append(Color(String(j.luz).substr(n, 6)))


func _run_video(s: VideoStream, pos: float, loop: bool) -> void:
	video.stream = s
	video.loop = loop
	video.play()
	if pos > 0.5:
		video.stream_position = pos
	var t := video.get_video_texture()
	_set_tex(t, t.get_size() if t else Vector2(16, 9))


func _next(d := 1, by_hand := false) -> void:
	if channel in ["", "news"]:
		return
	var n := playlist(channel).size()
	if n == 0:
		return
	item = posmod(item + d, n)
	if by_hand:
		_snow = 1.0
	if channel == "gif":
		_load_gif()
		if not by_hand and _by_me and n > 1:
			_tell(home)
	else:
		_video()


# ---------------------------------------------------------------- Mis GIF

## Carpeta donde van los GIF. En iPhone se ve desde la app Archivos (En mi iPhone > Akai Yoru > tele).
static func folder() -> String:
	if not DirAccess.dir_exists_absolute(DIR + "/.cache"):
		DirAccess.make_dir_recursive_absolute(DIR + "/.cache")
		var f := FileAccess.open(DIR + "/LEEME.txt", FileAccess.WRITE)
		if f:
			f.store_string("Dejá acá los GIF (o fotos JPG, PNG, WEBP y videos OGV) que quieras ver en la tele del juego, en el canal \"Mis GIF\".\n")
	return DIR


static func files() -> Array:
	var o := []
	for f in DirAccess.get_files_at(folder()):
		if f.get_extension().to_lower() in ["gif", "ogv"] + PIC:
			o.append(f)
	o.sort()
	return o


func refresh() -> void:
	_files = files()
	StreetScreens.refresh()


## Tipo real del archivo segun sus primeros bytes ("" = no sirve).
static func kind_of(b: PackedByteArray) -> String:
	if GifClip.is_gif(b):
		return "gif"
	if b.slice(0, 3) == PackedByteArray([0xFF, 0xD8, 0xFF]):
		return "jpg"
	if b.slice(1, 4).get_string_from_ascii() == "PNG":
		return "png"
	if b.slice(0, 4).get_string_from_ascii() == "RIFF" and b.slice(8, 12).get_string_from_ascii() == "WEBP":
		return "webp"
	return "ogv" if b.slice(0, 4).get_string_from_ascii() == "OggS" else ""


## Guarda un archivo elegido en el telefono. Devuelve "" si salio bien.
func add(name_: String, b: PackedByteArray) -> String:
	if b.is_empty():
		return "No se pudo leer el archivo"
	if b.size() > GifClip.MAX_BYTES:
		return "Pesa más de 40 MB"
	var ext := kind_of(b)
	if ext == "":
		return "No es un GIF ni una foto"
	var n := name_.get_file().get_basename().validate_filename().replace("%", "").left(40).strip_edges()
	if n == "" or n.begins_with("."):
		n = "gif"
	var full := n + "." + ext
	var k := 2
	while FileAccess.file_exists(folder() + "/" + full):
		full = "%s %d.%s" % [n, k, ext]
		k += 1
	var f := FileAccess.open(DIR + "/" + full, FileAccess.WRITE)
	if f == null:
		return "No hay lugar en el teléfono"
	f.store_buffer(b)
	f.close()
	refresh()
	if channel == "gif":
		item = maxi(_files.find(full), 0)
		_load_gif()
	return ""


func erase(name_: String) -> void:
	if not name_ in files():
		return
	DirAccess.remove_absolute(DIR + "/" + name_)
	var c := _cache(name_)
	if FileAccess.file_exists(c):
		DirAccess.remove_absolute(c)
	refresh()
	if channel == "gif":
		_load_gif()


static func can_pick() -> bool: return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


## Selector de archivos del sistema (Android y computadora). En iPhone Godot no lo trae: se usa la app Archivos.
func pick(done: Callable) -> void:
	DisplayServer.file_dialog_show("Elegí GIF o fotos", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, PackedStringArray(["image/gif,image/jpeg,image/png,image/webp"]) if OS.get_name() == "Android" else PackedStringArray(["*.gif,*.jpg,*.png,*.webp,*.ogv;GIF y fotos"]), func(ok: bool, paths: PackedStringArray, _k: int) -> void:
		var bad := ""
		if ok:
			for p in paths:
				var e := add(p.uri_decode().get_file(), FileAccess.get_file_as_bytes(p))
				bad = e if e != "" else bad
		done.call_deferred(ok and paths.size() > 0, bad))


## Baja un GIF desde un enlace que pega el jugador. Si es una pagina, busca el GIF adentro.
func fetch(url: String, done: Callable, deep := false) -> void:
	url = url.strip_edges()
	if not url.begins_with("https://") or is_instance_valid(_http):
		done.call("Pegá un enlace que empiece con https://" if not is_instance_valid(_http) else "Ya hay una descarga en marcha")
		return
	_http = HTTPRequest.new()
	_http.body_size_limit = GifClip.MAX_BYTES
	_http.timeout = 60.0
	_http.use_threads = true
	add_child(_http)
	_http.request_completed.connect(func(r: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		_http.queue_free()
		_http = null
		if r != HTTPRequest.RESULT_SUCCESS or code != 200:
			done.call("No se pudo bajar (código %d)" % code)
			return
		var e := add(url.get_slice("?", 0).get_file().uri_decode(), b)
		if e.begins_with("No es") and not deep:
			var g := find_gif(b.get_string_from_utf8())
			if g != "":
				fetch(g, done, true)
				return
		done.call(e))
	if _http.request(url) != OK:
		_http.queue_free()
		_http = null
		done.call("El enlace no sirve")


static func find_gif(html: String) -> String:
	var x := RegEx.create_from_string("https:(?:\\\\?/){2}[^\"'\\s<>]+?\\.gif")
	var m := x.search(html)
	return m.get_string().replace("\\/", "/").replace("&amp;", "&") if m else ""


static func _cache(name_: String) -> String:
	var p := DIR + "/" + name_
	return "%s/.cache/%s.tv" % [DIR, ("%s %d" % [name_, FileAccess.get_file_as_bytes(p).size() if FileAccess.file_exists(p) else 0]).md5_text()]


func _load_gif() -> void:
	_clip = null
	_frame = -1
	_ft = 0.0
	_loops = 0.0
	_luz = PackedColorArray()
	video.stop()
	if _files.is_empty() and _lent == "":
		title = "Todavía no hay GIF"
		_set_tex(_card(), Vector2(768, 432))
		return
	var n := _lent
	if n == "":
		item = posmod(item, _files.size())
		n = _files[item]
	title = n.get_file().get_basename() if _lent == "" else "Lo que puso el otro teléfono"
	var ext := n.get_extension().to_lower()
	if ext == "ogv":
		var s := VideoStreamTheora.new()
		s.file = DIR + "/" + n
		_run_video(s, 0.0, false)
	elif ext in PIC:
		var im := Image.new()
		if im.load(DIR + "/" + n) == OK and not im.is_empty():
			if maxi(im.get_width(), im.get_height()) > 1024:
				var k := 1024.0 / maxi(im.get_width(), im.get_height())
				im.resize(maxi(1, int(im.get_width() * k)), maxi(1, int(im.get_height() * k)), Image.INTERPOLATE_LANCZOS)
			im.convert(Image.FORMAT_RGB8)
			_set_tex(ImageTexture.create_from_image(im), im.get_size())
			im.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			_glow = im.get_pixel(0, 0)
		else:
			last_error = "No se pudo abrir " + n
			_set_tex(_card(), Vector2(768, 432))
	else:
		_clip = GifClip.open(_cache(n))
		if _clip == null:
			_set_tex(_card(), Vector2(768, 432))
			_decode(n)


## Lee un GIF nuevo en otro hilo y guarda la version lista.
func _decode(n: String) -> void:
	if _task >= 0:
		return
	busy = n
	var g := GifClip.new()
	_job = g
	var src := DIR + "/" + n
	var dst := _cache(n)
	_task = WorkerThreadPool.add_task(func() -> void:
		if g.read(FileAccess.get_file_as_bytes(src)):
			g.save(dst))


func _poll() -> void:
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var g := _job
	var n := busy
	_job = null
	busy = ""
	var now := _lent if _lent != "" else String(_files[item]) if item < _files.size() else ""
	if channel != "gif" or now == "":
		return
	if now == n:
		if g.frames.size():
			_clip = g
			_frame = -1
			_ft = 0.0
		else:
			last_error = "%s: %s" % [n, g.error]
			title = g.error
	elif now.get_extension().to_lower() == "gif" and _clip == null:
		_decode(now)


func _gif(dt: float) -> void:
	_ft += dt
	if _clip == null:
		if _files.size() > 1 and _lent == "" and _by_me and _ft > 9.0 and busy == "" and not video.is_playing():
			_next()
		return
	var f := maxi(_frame, 0)
	var show_ := _frame < 0
	if show_:
		_ft = 0.0
	while _ft >= _clip.times[f]:
		_ft -= _clip.times[f]
		_loops += _clip.times[f]
		f += 1
		show_ = true
		if f >= _clip.frames.size():
			f = 0
			if _files.size() > 1 and _lent == "" and _by_me and _loops > 7.0:
				_next()
				return
	if show_ and f != _frame:
		_frame = f
		var im := Image.new()
		if im.load_jpg_from_buffer(_clip.frames[f]) == OK:
			if _tex is ImageTexture and _tex.get_size() == Vector2(im.get_size()) and (_tex as ImageTexture).get_format() == im.get_format():
				(_tex as ImageTexture).update(im)
			else:
				_set_tex(ImageTexture.create_from_image(im), im.get_size())
			_glow = _clip.tint[f]


func _card() -> Texture2D: return load("res://assets/tele/ajuste.webp")


# ---------------------------------------------------------------- con el otro telefono

func _online() -> bool: return world.net != null and world.net.share.on()


## GIF que estoy pasando, para que el otro telefono lo pida si no lo tiene: "nombre|bytes".
func _what() -> String:
	if channel != "gif" or _lent != "" or item >= _files.size():
		return ""
	return "%s|%d" % [_files[item], _bytes(DIR + "/" + String(_files[item]))]


static func _bytes(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f else 0


func _tell(id: String) -> void:
	if _online() and id != "":
		var s := state(id)
		_tv.rpc(id, s.on, s.ch, item if home == id else 0, video.stream_position if home == id and video.is_playing() else 0.0, _what() if home == id else "")


@rpc("any_peer", "reliable")
func _tv(id: String, v: bool, ch: String, i: int, pos: float, what: String) -> void:
	if not CityPlan.properties.has(id) or not known(ch) or not is_finite(pos):
		return
	if Life.estate.mine(id) and not Life.duo.shared(id) and home != id:      # solo quien esta de visita o comparte la casa
		return
	var s := state(id)
	s.on = v
	s.ch = ch
	if home != id:
		return
	_by_me = false
	if not v:
		_play("")
	elif ch == "gif":
		_follow(what)
	elif channel != ch or item != i:
		_play(ch, clampi(i, 0, 999), clampf(pos + 0.1, 0.0, 600.0))


## Alguien entra a una casa: le cuento que hay en la tele.
@rpc("any_peer", "reliable")
func _ask(id: String) -> void:
	if id == home and on():
		var s := state(id)
		_tv.rpc_id(multiplayer.get_remote_sender_id(), id, s.on, s.ch, item, video.stream_position if video.is_playing() else 0.0, _what())


const LEND := 12 * 1024 * 1024
const PIECE := 32 * 1024
func _follow(what: String) -> void:
	var name_ := what.get_slice("|", 0)
	var size := int(what.get_slice("|", 1)) if "|" in what else 0
	_lent = ""
	if name_ == "" or name_ != name_.get_file() or size < 1:
		_play("gif")
		return
	if name_ in files() and _bytes(DIR + "/" + name_) == size:      # tambien lo tengo
		_play("gif", files().find(name_))
		return
	var ext := name_.get_extension().to_lower()
	if size > LEND or not ext in ["gif"] + PIC:
		_play("gif")
		return
	var here_ := ".cache/otro_%s.%s" % [what.md5_text(), ext]
	if _bytes(DIR + "/" + here_) == size:
		_lent = here_
		_play("gif")
		return
	_get_ = {"from": multiplayer.get_remote_sender_id(), "name": name_, "size": size, "data": PackedByteArray(), "to": here_}
	_play("gif")
	title = "Recibiendo del otro teléfono…"
	_want_gif.rpc_id(_get_.from, name_, 0)


@rpc("any_peer", "reliable")
func _want_gif(name_: String, from: int) -> void:
	if not name_ in files() or from < 0:
		return
	var f := FileAccess.open(DIR + "/" + name_, FileAccess.READ)
	if f == null or f.get_length() > LEND or from >= f.get_length():
		return
	f.seek(from)
	for i in 8:
		var b := f.get_buffer(PIECE)
		if b.is_empty():
			break
		_gif_piece.rpc_id(multiplayer.get_remote_sender_id(), name_, from, b, i == 7)
		from += b.size()


@rpc("any_peer", "reliable")
func _gif_piece(name_: String, from: int, b: PackedByteArray, last: bool) -> void:
	if _get_.is_empty() or multiplayer.get_remote_sender_id() != _get_.from or name_ != _get_.name or from != _get_.data.size() or from + b.size() > _get_.size:
		return
	_get_.data.append_array(b)
	if _get_.data.size() == _get_.size:
		var g := _get_
		_get_ = {}
		if kind_of(g.data) == "" or kind_of(g.data) == "ogv":
			return
		var f := FileAccess.open(DIR + "/" + String(g.to), FileAccess.WRITE)
		if f == null:
			return
		f.store_buffer(g.data)
		f.close()
		_lent = g.to
		if channel == "gif":
			_load_gif()
	elif last:
		_want_gif.rpc_id(_get_.from, name_, _get_.data.size())
