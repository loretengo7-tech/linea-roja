class_name Ensayo
extends Node3D
## Akari sola, de cerca, para ver sus gestos y repetirlos. Con el dedo se la gira.


var akari: Human
var cam: Camera3D
var cerca := true
var _k := 0.0
var _giro := 0.0
var _x := 0.0
var _toca := false


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.33, 0.46)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.77, 0.98)
	env.ambient_light_energy = 0.70
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.93, 0.85)
	sol.light_energy = 1.15
	sol.rotation = Vector3(-0.55, PI + 0.55, 0)
	add_child(sol)
	akari = Human.create(StoryRun.look_of("akari").duplicate(true))
	add_child(akari)
	akari.play("idle", 1.0, 0.0)
	cam = Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	var r := Rostro.en(akari)
	r.poner("sereno", 1.0, 0.02)
	r.mira = cam
	r.fijo = 1.0
	Actua.en(akari)
	_camara(1.0)
	cam.current = true


func hacer(que: String, ritmo := 1.0) -> void:
	var a := Actua.en(akari)
	a.ritmo = ritmo
	Rostro.en(akari).poner("sereno", 1.0, 0.3)
	Cuerpo.en(akari).poner("sereno")
	a.hacer(que)


func animo(que: String) -> void:
	var a := Actua.en(akari)
	if a.que != "":
		a.corta()
	Rostro.en(akari).poner(que, 1.0, 0.4)
	Cuerpo.en(akari).poner(que)


func _camara(dt: float) -> void:
	_k = lerpf(_k, 0.0 if cerca else 1.0, 1.0 - exp(-6.0 * dt))
	var y := lerpf(1.40, 0.84, _k)
	_x = lerpf(_x, (akari.skeleton.global_transform * akari.skeleton.get_bone_global_pose(akari.skeleton.find_bone("Bip01 Neck"))).origin.x, 1.0 - exp(-1.2 * dt))      # la camara acompaña despacio el cambio de peso
	cam.look_at_from_position(Vector3(_x, y + 0.04, -lerpf(1.45, 4.4, _k)), Vector3(_x, y, 0))
	akari.rotation.y = lerp_angle(akari.rotation.y, _giro, 1.0 - exp(-10.0 * dt))


func _process(dt: float) -> void: _camara(minf(dt, 0.1))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		_toca = e.pressed
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and _toca):
		_giro = wrapf(_giro + e.relative.x * 0.008, -PI, PI)
