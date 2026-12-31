class_name Compania
extends Node3D
## Akari cuando va con quien juega: lo sigue por el mismo camino, sube al auto, mira alrededor y cada tanto comenta el lugar.
## Durante los episodios aparece sola; despues del final se la llama por telefono.

const CERCA := 1.55
var world: OpenWorld
var run: StoryRun
var h: Human
var quiere := false               ## tiene que estar
var _prestada := false            ## la esta usando una escena
var _auto: Node3D                 ## va sentada en este vehiculo
var _quieta := 0.0
var _charla := 60.0
var _dicho := {}
var _trabada := 0.0
var _v := 0.0
var desde := Vector3.INF                 ## donde quedo parada al terminar una escena


func setup(r: StoryRun) -> void:
	run = r
	world = r.world


func _exit_tree() -> void:
	if is_instance_valid(h):
		h.queue_free()


func prestar(si: bool, visible_ := true) -> void:
	_prestada = si
	if si:
		_baja()
	elif h:
		h.visible = visible_
		h.play("idle")
		_quieta = 0.0


func con(p: Vector3) -> bool: return is_instance_valid(h) and h.visible and not _prestada and _auto == null and h.global_position.distance_to(p) < 2.6


func _debe() -> bool:
	if run.on:
		return run.con_akari
	return Life.story.rec().get("llamada", false) and Life.story.over() and world.insides.at == "" 


## Se cambio de ropa: vuelve a aparecer en el mismo lugar con lo nuevo.
func cambiarse() -> void:
	if _prestada or not is_instance_valid(h):
		return
	if _auto:
		_baja()
	desde = h.global_position
	h.queue_free()
	h = null


func _process(dt: float) -> void:
	if world == null or not world.ready_ok:
		return
	quiere = _debe()
	if _prestada:
		return
	if not quiere:
		if is_instance_valid(h):
			h.queue_free()
			h = null
			_auto = null
		return
	if not is_instance_valid(h):
		if not world.solid_at(world.focus()):
			return
		h = run.crear("akari")
		h.global_position = run._floor(desde if desde.is_finite() and desde.distance_to(world.focus()) < 14.0 else world.trail_near(world.walker.global_position, 1.6))
		desde = Vector3.INF
		return
	var v := world.fleet.driving
	if v:
		if _auto != v.visual:
			_baja()
			_auto = v.visual
			h.get_parent().remove_child(h)
			_auto.add_child(h)
			h.transform = v.visual.seat_for(h, true)
			h.play("sit", 1.0, 0.0)
		_hablar(dt)
		return
	if _auto:
		_baja()
	var w := world.walker
	h.visible = w.mode != Walker.Mode.HIDDEN and not world.ride.on and world.craft.piloting == null
	if not h.visible:
		h.global_position = w.global_position
		return
	_andar(dt, w)
	_hablar(dt)


func _baja() -> void:
	if not is_instance_valid(h):
		return
	if h.get_parent() != world:
		var p := h.global_position if h.is_inside_tree() else world.focus()
		h.get_parent().remove_child(h)
		world.add_child(h)
		h.rotation = Vector3.ZERO
		h.scale = Vector3.ONE
		h.global_position = run._floor(p)
		h.play("idle", 1.0, 0.0)
	_auto = null


func _andar(dt: float, w: Walker) -> void:
	var p := h.global_position
	var a := w.global_position
	var lejos := p.distance_to(a)
	if lejos > 24.0 or _trabada > 2.5 or absf(p.y - a.y) > 5.0 and lejos < 8.0:
		h.global_position = run._floor(world.trail_near(a, 2.2))
		_trabada = 0.0
		return
	var to := world.trail_next(p, CERCA)
	var d := (to - p) * Vector3(1, 0, 1)
	var quiero := 0.0
	if lejos > CERCA + (0.15 if _v > 0.1 else 0.9) and d.length() > 0.08:
		quiero = 7.2 if lejos > 8.0 else 4.6 if lejos > 3.8 else clampf(Vector2(w.velocity.x, w.velocity.z).length(), 1.3, 2.2)
	_v = move_toward(_v, quiero, dt * 9.0)
	if _v > 0.1 and d.length() > 0.02:
		var antes := p
		p += d.normalized() * minf(_v * dt, d.length())
		p.y = lerpf(p.y, maxf(run._floor(p + Vector3.UP * 0.4).y, minf(to.y, p.y) - 0.5), 1.0 - exp(-dt * 12.0))
		h.global_position = p
		_trabada = _trabada + dt if antes.distance_to(p) < _v * dt * 0.2 and lejos > 4.0 else 0.0
		h.rotation.y = lerp_angle(h.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0))
		h.locomote(_v)
		_quieta = 0.0
		if h.rostro:
			h.rostro.mira = null
	else:
		_quieta += dt
		var m := (a - p) * Vector3(1, 0, 1)
		if m.length() > 0.2:
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-m.x, -m.z), 1.0 - exp(-dt * 4.0))
		if _quieta > 7.0 and _quieta < 7.0 + dt * 1.5:
			h.play("manos_atras" if randf() < 0.3 else Ocio.elige(_az)[0], 1.0, 0.35)
		elif _quieta < 0.3 or _quieta > 17.0:
			h.play("idle")
			_quieta = 0.3 if _quieta > 17.0 else _quieta
		if h.rostro and lejos < 5.0:
			h.rostro.mira = a + Vector3.UP * 1.55


var _az := RandomNumberGenerator.new()
## Comentarios del lugar, sin repetir hasta agotarlos.
func _hablar(dt: float) -> void:
	if run.holds() or run._busy != "" or world.ui.blocked():
		return
	_charla -= dt
	if _charla < 0.0:
		_charla = randf_range(75.0, 130.0)
		var l := frase()
		if l != "":
			dice(l)


func frase_lista() -> bool: return _quieta > 1.5 and Life.story.book().has("charla")


func frase() -> String:
	var b: Dictionary = Life.story.book().charla
	var z := world.zone if world.zone != "" else "neon"
	var l: Array = b.get(("d:" if Life.story.over() else "") + z, [])
	if l.is_empty():
		l = b.get("d:" if Life.story.over() else "", [])
	if l.is_empty():
		return ""
	var i := int(_dicho.get(z, 0))
	_dicho[z] = i + 1
	return l[i % l.size()]


func dice(t: String) -> void:
	run.panel.caption("Akari", t, maxf(2.2 + t.length() * 0.055, run._voice("akari", t) + 0.5))
	if h and _auto == null and _v < 0.1:
		h.play("talk")
		_quieta = 1.0
	var r := Rostro.en(h) if h else null
	if r:
		r.poner("dulce")
