extends Node
## Buses, musica, ambiente e interfaz. Los archivos estan en assets/audio y se reemplazan por otro con el mismo nombre.

const DIR := "res://assets/audio/"
const BUSES := {"Engine": "vol_engine", "FX": "vol_fx", "Ambient": "vol_ambient", "Music": "vol_music", "Voice": "vol_voice"}

var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _cache := {}
var _music_name := ""
var _tw := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in BUSES:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, lim)
	# Reverberacion corta del motor, se activa dentro de los tuneles
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.62
	rv.damping = 0.35
	rv.wet = 0.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Engine"), rv)
	_music = _player("Music")
	_music.finished.connect(_menu)
	_ambient = _player("Ambient")
	_rain = _player("Ambient")
	_ui = _player("FX")
	_ui.max_polyphony = 4
	SaveSystem.setting_changed.connect(_on_setting)
	apply_volumes()


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _on_setting(key: String, _v: Variant) -> void:
	if key.begins_with("vol_"):
		apply_volumes()
	elif key == "menu_song":
		_menu()


## Pone el tema del menu que toca.
func _menu() -> void:
	if _music_name != "music_menu":
		return
	var fijo := int(SaveSystem.setting("menu_song"))
	_tema = fijo - 1 if fijo > 0 else (_tema + 1) % MENU.size()
	_swap(_music, sound(MENU[_tema], fijo > 0), -6.0)


func apply_volumes() -> void:
	_bus_volume("Master", SaveSystem.setting("vol_master"))
	for b: String in BUSES:
		_bus_volume(b, SaveSystem.setting(BUSES[b]))


func _bus_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, v < 0.01)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))


## Carga un sonido por nombre (sin extension). Con `looped` queda en bucle sin costura.
func sound(name: String, looped := false) -> AudioStream:
	var key := name + ("*" if looped else "")
	if _cache.has(key):
		return _cache[key]
	var s: AudioStream
	for ext: String in [".wav", ".ogg", ".mp3"]:
		if ResourceLoader.exists(DIR + name + ext):
			s = load(DIR + name + ext)
			break
	if s == null:
		push_warning("Falta el sonido %s" % name)
		return null
	if looped:
		s = s.duplicate()
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		else:
			s.set("loop", true)
	_cache[key] = s
	return s


func ui(name: String = "ui_tap", db := -8.0) -> void:
	_ui.stream = sound(name)
	_ui.volume_db = db
	_ui.play()


## Temas del menu: van rotando, o queda siempre el elegido en Ajustes.
const MENU := ["music_menu", "music_menu_2", "music_menu_3", "music_menu_4"]
var _tema := -1


func play_music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	if name == "music_menu":
		_tema = -1
		_menu()
		return
	_swap(_music, sound(name, true) if name != "" else null, -6.0)


## Musica de la historia: suena mientras dure la escena o el episodio; vacio = vuelve el silencio.
func play_story(name: String) -> void: play_music("" if name in ["", "no"] or not SaveSystem.setting("music_story") else "hist_" + name)


func play_ambient(name: String, db := -8.0) -> void:
	_swap(_ambient, sound("amb_" + name, true) if name != "" else null, db)


func set_rain(amount: float) -> void:
	_swap(_rain, sound("rain", true) if amount > 0.01 else null, linear_to_db(maxf(amount, 0.01)) - 7.0)


func set_tunnel(amount: float) -> void:
	var rv := AudioServer.get_bus_effect(AudioServer.get_bus_index("Engine"), 0) as AudioEffectReverb
	rv.wet = amount * 0.32
	_ambient.pitch_scale = 1.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(maxf(pow(SaveSystem.setting("vol_ambient"), 2.0), 0.0001)) - amount * 14.0)


func _swap(p: AudioStreamPlayer, s: AudioStream, db: float) -> void:
	if p.stream == s and p.playing:
		return
	if _tw.has(p) and _tw[p].is_valid():
		_tw[p].kill()
	var tw := create_tween()
	_tw[p] = tw
	if p.playing:
		tw.tween_property(p, "volume_db", -50.0, 0.5)
	tw.tween_callback(func() -> void:
		p.stop()
		p.stream = s
		if s:
			p.volume_db = -30.0
			p.play())
	if s:
		tw.tween_property(p, "volume_db", db, 0.9)


## Sonido puntual en el mundo; se libera solo.
func at(parent: Node, name: String, p: Vector3, db := 0.0, pitch := 1.0, dist := 26.0) -> void:
	if not ResourceLoader.exists("res://assets/audio/%s.wav" % name) or not parent.is_inside_tree():
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = sound(name)
	a.bus = "Voice" if name in ["dog", "cat", "bird", "gasp"] or name.begins_with("voice_") else "FX"
	a.volume_db = db
	a.pitch_scale = pitch * randf_range(0.95, 1.05)
	a.max_distance = dist
	a.unit_size = 4.0
	parent.add_child(a)
	a.global_position = p
	a.play()
	a.finished.connect(a.queue_free)
