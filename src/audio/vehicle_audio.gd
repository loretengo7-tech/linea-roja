class_name VehicleAudio
extends Node3D
## Sonido de un auto. El jugador suena en 2D con ocho capas de motor; los rivales, en 3D con tres.

const RPMS := [1000.0, 2600.0, 4600.0, 7000.0]

var v: Vehicle
var full := false
var _layers := []        ## [player, rpm, on]
var _skid: Node
var _gravel: Node
var _roll: Node
var _wind: Node
var _nitro: Node
var _one: Array[Node] = []
var _one_i := 0
var _load := 0.0
var _rpm := 1000.0
var _nitro_was := false
var _back_t := 0.0
var _scrape: Node


func setup(vehicle: Vehicle, is_player: bool) -> void:
	v = vehicle
	full = is_player
	var voice := v.config.engine_voice
	for r in 4:
		for on: bool in [true, false]:
			if not full and (not on or r == 0):
				continue
			var p := _make("engine_%s_%d_%s" % [voice, int(RPMS[r]), "on" if on else "off"], "Engine", true)
			_layers.append([p, RPMS[r], on])
	_skid = _make("skid", "FX", true)
	if full:
		_gravel = _make("gravel", "FX", true)
		_roll = _make("roll", "FX", true)
		_wind = _make("wind", "FX", true)
		_nitro = _make("nitro", "FX", true)
		_scrape = _make("scrape", "FX", true)
	for i in 3 if full else 1:
		_one.append(_make("", "FX", false))
	v.impact.connect(_on_impact)
	v.drive_train.shifted.connect(_on_shift)


func _make(name: String, bus: String, looped: bool) -> Node:
	var p: Node
	if full:
		p = AudioStreamPlayer.new()
	else:
		var q := AudioStreamPlayer3D.new()
		q.unit_size = 7.0
		q.max_distance = 110.0
		q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		q.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
		p = q
	p.bus = bus
	add_child(p)
	if name != "":
		p.stream = AudioManager.sound(name, looped)
		p.volume_db = -80.0
		p.play(randf() * 0.5)
	return p


func _shot(name: String, db: float, pitch := 1.0) -> void:
	var p: Node = _one[_one_i]
	_one_i = (_one_i + 1) % _one.size()
	p.stream = AudioManager.sound(name)
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _on_impact(s: float, _p: Vector3, _n: Vector3) -> void:
	if s > 1.6:
		_shot("crash_%d" % (0 if s < 3.5 else (1 if s < 7.0 else 2)), clampf(-20.0 + s * 2.2, -18.0, 0.0))


func _on_shift(up: bool) -> void:
	if full:
		_shot("shift", -15.0, 1.0 if up else 0.85)
	if up and v.drive_train.rpm > v.config.redline * 0.85 and randf() < 0.55:
		_shot("backfire", -11.0 if full else -8.0)


func _gain(p: Node, g: float, db := 0.0) -> void:
	p.volume_db = linear_to_db(maxf(g, 0.0001)) + db


func _process(dt: float) -> void:
	var d := v.drive_train
	_rpm = lerpf(_rpm, d.rpm, 1.0 - exp(-dt * 26.0))
	_load = lerpf(_load, d.load_factor, 1.0 - exp(-dt * 14.0))
	# Normaliza el regimen al rango grabado: el corte de cada motor cae cerca de 7600 rpm del banco de sonidos
	var r := _rpm / v.config.redline * 7600.0
	for l: Array in _layers:
		var c: float = l[1]
		var i := RPMS.find(c)
		var lo: float = RPMS[i - 1] if i > 0 else 0.0
		var hi: float = RPMS[i + 1] if i < 3 else 20000.0
		var g := 0.0
		if r < c:
			g = clampf((r - lo) / (c - lo), 0.0, 1.0) if i > (0 if full else 1) else 1.0
		else:
			g = clampf(1.0 - (r - c) / (hi - c), 0.0, 1.0) if i < 3 else 1.0
		g = sqrt(g)
		if full:
			g *= sqrt(_load) if l[2] else sqrt(1.0 - _load) * 0.8
		else:
			g *= 0.4 + 0.6 * _load
		var p: Node = l[0]
		p.pitch_scale = clampf(r / c * v.config.engine_pitch, 0.3, 3.0)
		_gain(p, g, (-6.5 if full else -3.0) + v.config.exhaust_volume_db)
	var skid := 0.0
	var loose := 0.0
	for w in v.wheels:
		if w.grounded:
			if w.surface in ["asphalt", "curb", "sidewalk"]:
				skid = maxf(skid, w.slip)
			else:
				loose = 1.0
	var sp := absf(v.speed)
	skid *= smoothstep(1.5, 6.0, v.linear_velocity.length()) * lerpf(1.0, 0.45, v.wetness)
	_gain(_skid, clampf(skid * 0.8, 0.0, 1.0), -9.0)
	_skid.pitch_scale = lerpf(0.86, 1.12, clampf(sp / 50.0, 0.0, 1.0))
	if not full:
		return
	_gain(_gravel, loose * clampf(sp / 18.0, 0.0, 1.0), -8.0)
	_gain(_roll, clampf(sp / 60.0, 0.0, 1.0) * (1.0 + v.wetness), -16.0)
	_roll.pitch_scale = 0.7 + sp / 90.0
	_gain(_wind, pow(clampf(sp / 85.0, 0.0, 1.0), 1.8), -9.0)
	_wind.pitch_scale = 0.8 + sp / 170.0
	_gain(_nitro, 1.0 if v.nitro_active else 0.0, -9.0)
	_gain(_scrape, clampf(sp / 20.0, 0.0, 1.0) if v.get_contact_count() > 0 and sp > 3.0 else 0.0, -12.0)
	if v.nitro_active and not _nitro_was:
		_shot("nitro_start", -6.0)
	_nitro_was = v.nitro_active
	# Petardeo al soltar el gas arriba de vueltas
	_back_t -= dt
	if _load < 0.2 and d.rpm > v.config.redline * 0.7 and _back_t < 0.0 and randf() < dt * 3.0:
		_back_t = 0.25
		_shot("backfire", -17.0)
