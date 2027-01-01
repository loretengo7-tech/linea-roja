extends Node
## Buses, musica, ambiente e interfaz. Los archivos estan en assets/audio y se reemplazan por otro con el mismo nombre.

const DIR := "res://assets/audio/"
const BUSES := {"Engine": "vol_engine", "FX": "vol_fx", "Ambient": "vol_ambient", "Music": "vol_music", "Voice": "vol_voice"}

var _music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _techo: AudioStreamPlayer
var _pared: AudioEffectLowPassFilter
var _ui: AudioStreamPlayer
var _habla: AudioStreamPlayer     ## voces de la historia, de a una
var _clave := ""
var radio := Radio.new()
var _cache := {}
var _music_name := ""
var _tw := {}
var _quiere := {}                 ## por reproductor: [sonido, volumen] al que va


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
	# La musica y el ambiente se corren solos mientras alguien habla
	for b: String in ["Music", "Ambient"]:
		var baja := AudioEffectCompressor.new()
		baja.threshold = -38.0
		baja.ratio = 2.2
		baja.attack_us = 30000.0
		baja.release_ms = 700.0
		baja.sidechain = "Voice"
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), baja)
	# Lo que suena afuera: desde adentro de una casa o de un auto llega apagado
	var af := AudioServer.bus_count
	AudioServer.add_bus(af)
	AudioServer.set_bus_name(af, "Outside")
	AudioServer.set_bus_send(af, "Ambient")
	_pared = AudioEffectLowPassFilter.new()
	_pared.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(af, _pared)
	AudioServer.set_bus_effect_enabled(af, 0, false)
	# Ruidos de adentro de las casas: pasan por la pared, o por la ventana abierta si hace calor
	var ca := AudioServer.bus_count
	AudioServer.add_bus(ca)
	AudioServer.set_bus_name(ca, "Casas")
	AudioServer.set_bus_send(ca, "Outside")
	_ventana = AudioEffectLowPassFilter.new()
	_ventana.cutoff_hz = 900.0
	AudioServer.add_bus_effect(ca, _ventana)
	# Eco del lugar: anden, tunel, terminal, callejon
	for b: String in ["FX", "Outside", "Voice"]:
		var e := AudioEffectReverb.new()
		e.wet = 0.0
		e.predelay_feedback = 0.15
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), e)
		_ecos.append([AudioServer.get_bus_index(b), AudioServer.get_bus_effect_count(AudioServer.get_bus_index(b)) - 1, e, {"FX": 1.0, "Outside": 0.8, "Voice": 0.45}[b]])
		AudioServer.set_bus_effect_enabled(_ecos[-1][0], _ecos[-1][1], false)
	_habla = _player("Voice")
	_habla.process_mode = Node.PROCESS_MODE_PAUSABLE
	_music = _player("Music")
	add_child(radio)
	_music.finished.connect(_menu)
	_ambient = _player("Ambient")
	_rain = _player("Outside")
	_techo = _player("Ambient")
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


## Voz grabada de un personaje (assets/voces). Corta la anterior y devuelve cuanto dura; 0 si no hay.
func voz(clave: String) -> float:
	_habla.stop()
	var r := "res://assets/voces/%s.ogg" % clave
	if not ResourceLoader.exists(r):
		return 0.0
	_habla.stream = load(r)
	_habla.play()
	_clave = clave
	return _habla.stream.get_length()


func hay_voz(clave: String) -> bool: return ResourceLoader.exists("res://assets/voces/%s.ogg" % clave)
func callar() -> void: _habla.stop()
func hablando() -> bool: return _habla.playing


## Por donde va la voz (0 a 1) y si en este instante suena: mueve los labios. -1 = no habla nadie.
func voz_va() -> float:
	if not _habla.playing or _habla.stream == null:
		return -1.0
	return clampf(_habla.get_playback_position() / maxf(_habla.stream.get_length(), 0.1), 0.0, 1.0)


## Que grabacion suena y en que segundo va, con la demora del parlante descontada: con eso se mueven los labios (Rostro.sigue).
func voz_clave() -> String: return _clave if _habla.playing else ""
func voz_seg() -> float: return maxf(_habla.get_playback_position() + minf(AudioServer.get_time_since_last_mix(), 0.05) - minf(AudioServer.get_output_latency(), 0.25), 0.0) if _habla.playing else -1.0


func voz_suena() -> bool: return AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Voice"), 0) > -34.0


## Volumen de la voz en este instante, 0 a 1.
func voz_fuerte() -> float: return clampf((AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Voice"), 0) + 36.0) / 28.0, 0.0, 1.0)


## Hay un tema puesto por la historia, el menu o la carrera.
func con_musica() -> bool: return _music_name != ""


## Musica de la historia: suena mientras dure la escena o el episodio; vacio = vuelve el silencio.
func play_story(name: String) -> void: play_music("" if name in ["", "no"] or not SaveSystem.setting("music_story") else "hist_" + name)


func play_ambient(name: String, db := -8.0) -> void:
	_swap(_ambient, sound("amb_" + name, true) if name != "" else null, db)


func set_rain(amount: float) -> void:
	_swap(_rain, sound("rain", true) if amount > 0.01 else null, linear_to_db(maxf(amount, 0.01)) - 7.0)


## Lluvia que pega en lo que uno tiene encima: "chapa" (adentro del auto), "paraguas" o "" (nada).
func set_techo(que: String, amount: float) -> void:
	var va := que != "" and amount > 0.1
	_swap(_techo, sound("lluvia_" + que, true) if va else null, linear_to_db(maxf(amount, 0.01)) - (11.0 if que == "chapa" else 14.0))


## Paredes entre el oido y la calle: 0 nada, 1 adentro de una casa.
func set_pared(k: float) -> void:
	var af := AudioServer.get_bus_index("Outside")
	_pared.cutoff_hz = move_toward(_pared.cutoff_hz, lerpf(20000.0, 850.0, pow(k, 0.35)) if k > 0.0 else 20000.0, 2600.0)
	AudioServer.set_bus_effect_enabled(af, 0, _pared.cutoff_hz < 19000.0)


var _ecos: Array = []            ## [bus, efecto, reverb, cuanto le toca]
var _ventana: AudioEffectLowPassFilter
func set_ventana(abierta: bool) -> void: _ventana.cutoff_hz = 3600.0 if abierta else 850.0


## Eco del lugar (Eco lo mide). Con cero se apaga el efecto: no gasta.
func set_eco(cuanto: float, tam := 0.6, blando := false) -> void:
	for e: Array in _ecos:
		var va := cuanto * float(e[3])
		if AudioServer.is_bus_effect_enabled(e[0], e[1]) != (va > 0.008): AudioServer.set_bus_effect_enabled(e[0], e[1], va > 0.008)
		var r: AudioEffectReverb = e[2]
		r.wet = va
		r.room_size = tam
		r.damping = 0.8 if blando else 0.35
	(AudioServer.get_bus_effect(AudioServer.get_bus_index("Engine"), 0) as AudioEffectReverb).wet = cuanto


func set_tunnel(amount: float) -> void:
	set_eco(amount * 0.28, 0.62)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(maxf(pow(SaveSystem.setting("vol_ambient"), 2.0), 0.0001)) - amount * 14.0)
	var rv := AudioServer.get_bus_effect(AudioServer.get_bus_index("Engine"), 0) as AudioEffectReverb
	rv.wet = amount * 0.32
	_ambient.pitch_scale = 1.0
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(maxf(pow(SaveSystem.setting("vol_ambient"), 2.0), 0.0001)) - amount * 14.0)


## Lleva `p` al sonido `s` a `db`. Se puede llamar en cada cuadro: si ya va para ahi no hace nada, y si solo cambia el volumen
## (entrar a una casa con lluvia) lo corre sin reiniciar el bucle.
func _swap(p: AudioStreamPlayer, s: AudioStream, db: float) -> void:
	var va: Array = _quiere.get(p, [null, 0.0])
	var en_eso: bool = _tw.has(p) and _tw[p].is_valid()
	if va[0] == s and (en_eso or p.playing == (s != null)) and (s == null or absf(va[1] - db) < 0.1):
		return
	var cambia: bool = en_eso and p.stream != s      # el anterior todavia se esta yendo
	_quiere[p] = [s, db]
	if va[0] == s and cambia:
		return      # al entrar toma el volumen nuevo
	if en_eso:
		_tw[p].kill()
	var tw := create_tween()
	_tw[p] = tw
	if s and p.stream == s and p.playing:
		tw.tween_property(p, "volume_db", db, 0.6)
		return
	if p.playing:
		tw.tween_property(p, "volume_db", -50.0, 0.5)
	tw.tween_callback(func() -> void:
		p.stop()
		p.stream = s
		if s:
			p.volume_db = -30.0
			p.play()
			_tw[p] = create_tween()
			_tw[p].tween_property(p, "volume_db", _quiere[p][1], 0.9))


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
