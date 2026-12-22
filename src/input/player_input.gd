class_name PlayerInput
extends Node
## Junta tactil, inclinacion, teclado y mando en las entradas del auto del jugador.

signal reset_pressed
signal camera_pressed
signal pause_pressed

var vehicle: Vehicle
var touch: TouchControls
var enabled := true
var _steer := 0.0
var _tilt_zero := Vector3.ZERO
var _tilt := 0.0


func _ready() -> void:
	process_physics_priority = -6
	calibrate_tilt()


## Toma la posicion actual del telefono como centro.
func calibrate_tilt() -> void:
	_tilt_zero = Input.get_accelerometer()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_R: reset_pressed.emit()
			KEY_C: camera_pressed.emit()
			KEY_ESCAPE: pause_pressed.emit()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_START: pause_pressed.emit()
			JOY_BUTTON_Y: camera_pressed.emit()
			JOY_BUTTON_BACK: reset_pressed.emit()


func _tilt_value() -> float:
	var g := Input.get_accelerometer()
	if g.length_squared() < 1.0:
		return 0.0
	# Giro alrededor del eje de la pantalla, valido en las dos orientaciones apaisadas
	var a := atan2(g.x, Vector2(g.y, g.z).length())
	var z := atan2(_tilt_zero.x, maxf(Vector2(_tilt_zero.y, _tilt_zero.z).length(), 0.1))
	var x := a - clampf(z, -0.35, 0.35)
	var dead: float = SaveSystem.setting("tilt_deadzone")
	x = signf(x) * maxf(absf(x) - dead, 0.0)
	return clampf(x / 0.46 * float(SaveSystem.setting("sensitivity")), -1.0, 1.0)


func _physics_process(dt: float) -> void:
	if vehicle == null or not enabled:
		return
	var thr := 0.0
	var brk := 0.0
	var hb := false
	var nit := false
	var want := 0.0
	var direct := false
	var sens: float = SaveSystem.setting("sensitivity")
	if touch and touch.is_visible_in_tree():
		thr = touch.throttle
		brk = touch.brake
		hb = touch.handbrake
		nit = touch.nitro
		match String(SaveSystem.setting("steering")):
			"tilt":
				_tilt = lerpf(_tilt, _tilt_value(), 1.0 - exp(-dt * 16.0))
				want = _tilt
				direct = true
			"wheel":
				want = clampf(touch.wheel * sens, -1.0, 1.0)
				direct = true
			_:
				want = touch.steer
		if SaveSystem.setting("auto_accelerate") and brk < 0.1:
			thr = 1.0
	var kx := float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
	if kx != 0.0:
		want = kx
		direct = false
	thr = maxf(thr, float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)))
	brk = maxf(brk, float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)))
	hb = hb or Input.is_physical_key_pressed(KEY_SPACE)
	nit = nit or Input.is_physical_key_pressed(KEY_SHIFT)
	if not Input.get_connected_joypads().is_empty():
		var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(jx) > 0.08:
			want = signf(jx) * pow(absf(jx), 1.5)
			direct = true
		thr = maxf(thr, Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT))
		brk = maxf(brk, Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT))
		hb = hb or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
		nit = nit or Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	if direct:
		_steer = lerpf(_steer, want, 1.0 - exp(-dt * 20.0))
	else:
		# Botones: rampa progresiva, mas lenta a alta velocidad; volver al centro es mas rapido
		var k := clampf(absf(vehicle.speed) / 70.0, 0.0, 1.0)
		var rate := lerpf(4.6, 2.5, k) * sens
		if want == 0.0 or signf(want) != signf(_steer):
			rate *= 1.9
		_steer = move_toward(_steer, want, rate * dt)
	vehicle.steer = _steer
	vehicle.throttle = clampf(thr, 0.0, 1.0)
	vehicle.brake = clampf(brk, 0.0, 1.0)
	vehicle.handbrake = hb
	vehicle.nitro_on = nit
