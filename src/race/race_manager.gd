class_name RaceManager
extends Node
## Reglas: semaforo, checkpoints, vueltas, posiciones, sanciones y final. No conoce la interfaz: avisa por señales.

signal state_changed(state: State)
signal countdown(n: int)            ## 3, 2, 1, 0 = largada
signal checkpoint(e: Entrant, index: int, split: float)
signal checkpoint_missed(e: Entrant)
signal lap_done(e: Entrant, time: float, valid: bool, record: bool)
signal wrong_way(on: bool)
signal finished(e: Entrant)

enum State { GRID, COUNTDOWN, RACING, FINISHED }

const GATE_MARGIN := 3.5      ## metros de tolerancia fuera del asfalto
const PENALTY := 3.0

var state := State.GRID
var track: TrackData
var entrants: Array[Entrant] = []
var player: Entrant
var laps := 3
var mode := "race"
var clock := 0.0
var _count := 0.0
var _count_n := 4
var _wrong := false


func setup(t: TrackData, m: String, lap_count: int) -> void:
	track = t
	mode = m
	laps = lap_count
	process_physics_priority = 5


func add(v: Vehicle, name: String, is_player: bool, ai: AIDriver) -> Entrant:
	var e := Entrant.new()
	e.vehicle = v
	e.name = name
	e.is_player = is_player
	e.ai = ai
	entrants.append(e)
	if is_player:
		player = e
	return e


func has_lap_limit() -> bool:
	return mode != "free"


## Coloca los autos en la grilla. El jugador larga ultimo contra la IA: hay que ganarla.
func place_grid() -> void:
	clock = 0.0
	state = State.GRID
	var slot := 0
	var ordered := entrants.filter(func(e: Entrant) -> bool: return not e.is_player)
	ordered.append(player)
	for e: Entrant in ordered:
		var d := RaceGrid.slot_distance(slot)
		var v := e.vehicle
		v.track = track
		v.frozen = false
		v.controls_enabled = false
		v.nitro = 1.0
		v.place_on_track(track.length - d, RaceGrid.slot_lateral(slot, track.half_width[0]))
		e.last_s = v.track_coord.x
		e.progress = e.last_s - track.length
		e.next_gate = 0
		e.lap = 0
		e.lap_start = 0.0
		e.lap_times.clear()
		e.best_lap = 0.0
		e.penalty = 0.0
		e.missed = 0
		e.lap_valid = true
		e.finished = false
		e.total_time = 0.0
		if e.ai:
			e.ai.reset()
		slot += 1
	_rank()
	state_changed.emit(state)


func start_countdown() -> void:
	state = State.COUNTDOWN
	_count = 0.0
	_count_n = 4
	state_changed.emit(state)


func _physics_process(dt: float) -> void:
	if state == State.COUNTDOWN:
		_count += dt
		var n := 3 - int(_count / 0.95)
		if n != _count_n and n >= 0:
			_count_n = n
			countdown.emit(n)
			if n == 0:
				_go()
	elif state == State.RACING or state == State.FINISHED:
		clock += dt
		for e in entrants:
			_advance(e, dt)
		_rank()


func _go() -> void:
	state = State.RACING
	clock = 0.0
	for e in entrants:
		e.vehicle.controls_enabled = true
	state_changed.emit(state)


func _advance(e: Entrant, dt: float) -> void:
	var v := e.vehicle
	var s := v.track_coord.x
	var ds := s - e.last_s
	if ds > track.length * 0.5:
		ds -= track.length
	elif ds < -track.length * 0.5:
		ds += track.length
	e.last_s = s
	e.progress += ds
	if e.finished:
		return
	# Limites: vuelta invalida con todo el auto afuera
	var i := v.track_index
	if absf(v.track_coord.y) > track.half_width[i] + 1.1 + v.config.size.x * 0.5:
		e.lap_valid = false
	var n := track.checkpoints.size()
	while e.progress >= (e.next_gate / n) * track.length + track.checkpoints[e.next_gate % n]:
		_pass_gate(e, absf(v.track_coord.y) <= track.half_width[i] + GATE_MARGIN and ds < 25.0)
		if e.finished:
			return
	if e.is_player:
		var back := v.linear_velocity.dot(track.forward(i)) < -3.0 and v.drive_train.gear > 0
		var facing := -v.global_basis.z.dot(track.forward(i)) < -0.3
		e.wrong_way = e.wrong_way + dt if back or (facing and absf(v.speed) > 3.0) else 0.0
		var w := e.wrong_way > 0.9
		if w != _wrong:
			_wrong = w
			wrong_way.emit(w)


func _pass_gate(e: Entrant, ok: bool) -> void:
	var n := track.checkpoints.size()
	var k := e.next_gate % n
	e.next_gate += 1
	if not ok:
		e.missed += 1
		e.lap_valid = false
		if has_lap_limit():
			e.penalty += PENALTY
		checkpoint_missed.emit(e)
	if k != 0:
		checkpoint.emit(e, k, clock - e.lap_start)
		return
	if e.lap > 0:
		var t := clock - e.lap_start
		e.lap_times.append(t)
		var valid := e.lap_valid
		var rec := false
		if valid and (e.best_lap == 0.0 or t < e.best_lap):
			e.best_lap = t
			if e.is_player:
				rec = SaveSystem.submit_best_lap(track.id, e.vehicle.config.id, t)
		lap_done.emit(e, t, valid, rec)
	if has_lap_limit() and e.lap >= laps:
		_finish(e)
		return
	e.lap += 1
	# La primera vuelta cuenta desde el semaforo; las siguientes, desde la linea
	e.lap_start = clock if e.lap > 1 else 0.0
	e.lap_valid = true


func _finish(e: Entrant) -> void:
	e.finished = true
	e.total_time = clock + e.penalty
	if e.is_player:
		state = State.FINISHED
		state_changed.emit(state)
	finished.emit(e)


func _rank() -> void:
	var o := ranking()
	for i in o.size():
		o[i].position = i + 1


func ranking() -> Array[Entrant]:
	var o := entrants.duplicate()
	o.sort_custom(func(a: Entrant, b: Entrant) -> bool: return a.sort_key() < b.sort_key())
	return o


## La posicion del jugador es definitiva cuando nadie en pista puede ya mejorar su tiempo con sancion.
func player_result_settled() -> bool:
	return player.finished and clock >= player.total_time


## Diferencia con otro auto, en segundos, a la velocidad actual.
func gap_seconds(a: Entrant, b: Entrant) -> float:
	return absf(a.progress - b.progress) / maxf(absf(a.vehicle.speed), 12.0)
