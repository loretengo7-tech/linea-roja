extends Node
## Version de escritorio: el mouse gira la camara y dispara, las teclas aparecen en los botones y el mando tambien sirve a pie y en los menus.
## En el telefono solo funciona el mando a pie; lo demas queda apagado.

const HINTS := [["Moverse", "W A S D"], ["Mirar", "Mouse"], ["Correr / saltar / agacharse", "Shift / Espacio / C"], ["Usar lo que tenés adelante", "E, F, Y"], ["Soltar el mouse", "Alt (mantener)"], ["Teléfono, mochila, mapa", "P, I, M"], ["Gestos, cámara, menú", "J, V, Esc"],
	["Sacar armas o poderes", "X"], ["Atacar / apuntar", "Clic izquierdo / derecho"], ["Recargar o tercer poder", "R"], ["Técnica definitiva", "B"], ["Cambiar arma", "Rueda o Q (mantener)"],
	["Manejar", "W A S D, Espacio freno de mano, Shift nitro"], ["Luces, bocina, motor, radio", "L, H, G, N"], ["Giros", "Q, T"], ["Enderezar el auto / cámara", "R / C"], ["Pantalla completa", "F11"]]
const PAD := [["Moverse / mirar", "Palancas"], ["Saltar / agacharse", "A / B"], ["Usar", "X, Y"], ["Atacar / apuntar", "RT / LT"], ["Sacar arma / cambiar", "RB / LB"], ["Correr / técnica definitiva", "Apretar palanca izquierda / derecha"], ["Mapa, teléfono, mochila, recargar", "Cruceta"], ["Menú", "Start"], ["En los menús", "La palanca mueve el puntero, A elige, B cierra"]]

var on := OS.has_feature("akai_pc") or "--pc" in OS.get_cmdline_user_args()
var held := false                 ## el mouse esta tomado por el juego
var _world: OpenWorld            ## se anota solo al arrancar
var _look := Vector2.ZERO
var _rt := false
var _lt := false
var _cur := Vector2.ZERO
var _padding := false             ## lo ultimo que se uso fue el mando
var _click := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -50
	if not on or DisplayServer.get_name() == "headless":
		return
	get_window().min_size = Vector2i(960, 540)
	apply_window()
	SaveSystem.setting_changed.connect(func(k: String, _v: Variant) -> void:
		if k in ["fullscreen", "vsync"]:
			apply_window())


func apply_window() -> void:
	if not on or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if SaveSystem.setting("fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if SaveSystem.setting("vsync") else DisplayServer.VSYNC_DISABLED)


func world() -> OpenWorld: return _world if is_instance_valid(_world) and _world.ready_ok and Life.active else null


## Texto de un boton con la tecla que lo aprieta.
func key(t: String, k: String) -> String: return "%s   [%s]" % [t, k] if on and not _padding else t


func _playing(w: OpenWorld) -> bool:
	return w != null and w.ui != null and not w.ui.blocked() and not get_tree().paused and w.ui.mode != ""


func _process(dt: float) -> void:
	var w := world()
	var play := _playing(w)
	if on:
		var take := play and not Input.is_key_pressed(KEY_ALT) and (get_window().has_focus() or DisplayServer.get_name() == "headless")
		if take != held:
			held = take
			Input.emulate_touch_from_mouse = not take
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if take else Input.MOUSE_MODE_VISIBLE
			if not take and w and w.arsenal:
				w.arsenal.release(0)
				w.arsenal.aim(false)
	if Input.get_connected_joypads().is_empty():
		return
	if play:
		_pad_play(w, dt)
	elif on:
		_pad_menu(dt)


func _axis(x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, x), Input.get_joy_axis(0, y))
	var l := v.length()
	return Vector2.ZERO if l < 0.16 else v / l * clampf((l - 0.16) / 0.8, 0.0, 1.0)


func _pad_play(w: OpenWorld, dt: float) -> void:
	var v := _axis(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if v != Vector2.ZERO:
		v *= v.length() * 720.0 * dt * (0.55 if w.arsenal and w.arsenal.aiming else 1.0)
		_turn(w, v)
	if w.ui.mode != "foot":
		return
	var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	var lt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	if rt != _rt:
		_rt = rt
		if rt: w.arsenal.press(0)
		else: w.arsenal.release(0)
	if lt != _lt:
		_lt = lt
		_second(w, lt)


func _second(w: OpenWorld, down: bool) -> void:
	if w.arsenal.gun():
		w.arsenal.aim(down)
	elif down:
		w.arsenal.press(1)


func _turn(w: OpenWorld, v: Vector2) -> void:
	if w.ui.mode == "car" and w.fleet.driving:
		w.car_cam.turn_view(v)
	else:
		w.cam.drag(v)


## Con el mando en un menu: la palanca mueve el puntero y A hace clic.
func _pad_menu(dt: float) -> void:
	var v := _axis(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var vp := get_viewport()
	if v != Vector2.ZERO:
		_cur = vp.get_mouse_position() + v * v.length() * 900.0 * dt
		_cur = _cur.clamp(Vector2.ZERO, vp.get_visible_rect().size)
		vp.warp_mouse(_cur)
	var s := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(s) > 0.3 and Engine.get_process_frames() % 4 == 0:
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_DOWN if s > 0.0 else MOUSE_BUTTON_WHEEL_UP
			e.pressed = down
			e.factor = absf(s)
			e.position = vp.get_screen_transform() * vp.get_mouse_position()
			e.global_position = e.position
			Input.parse_input_event(e)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		_padding = true
	elif e is InputEventKey or e is InputEventMouseMotion and e.relative.length() > 3.0:
		_padding = false
	if on and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		SaveSystem.set_setting("fullscreen", not SaveSystem.setting("fullscreen"))
		get_viewport().set_input_as_handled()
		return
	var w := world()
	if e is InputEventJoypadButton:
		_pad_button(w, e)
		return
	if not held or w == null:
		return
	if e is InputEventMouseMotion:
		var k := get_viewport().get_visible_rect().size.y / maxf(get_window().size.y, 1.0)
		if w.ui.foot.wheel and w.ui.foot.wheel.visible:
			_look = (_look + e.relative * k).limit_length(150.0)
			w.ui.foot.wheel.point(_look)
		else:
			_turn(w, e.relative * k * float(SaveSystem.setting("mouse_sens")))
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton:
		if w.ui.mode == "foot" and not (w.powers.cut and w.powers.cut.on):
			match e.button_index:
				MOUSE_BUTTON_LEFT:
					if not e.pressed: w.arsenal.release(0)
					elif w.arsenal.out: w.arsenal.press(0)
				MOUSE_BUTTON_RIGHT:
					if w.arsenal.out: _second(w, e.pressed)
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					if e.pressed and w.arsenal.out:
						w.arsenal.cycle(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.physical_keycode == KEY_Q and w.ui.mode == "foot" and not e.echo:
		var wh: ArmsWheel = w.ui.foot.wheel
		if e.pressed and w.insides.at == "":
			_look = Vector2.ZERO
			wh.open()
		elif wh.visible:
			wh.pick()
		get_viewport().set_input_as_handled()


func _pad_button(w: OpenWorld, e: InputEventJoypadButton) -> void:
	if not _playing(w):
		if not on:
			return
		if e.button_index == JOY_BUTTON_A:
			var vp := get_viewport()
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = e.pressed
			m.position = vp.get_screen_transform() * vp.get_mouse_position()
			m.global_position = m.position
			Input.parse_input_event(m)
		elif e.button_index == JOY_BUTTON_B and e.pressed:
			Game.go_back()
		get_viewport().set_input_as_handled()
		return
	if not e.pressed:
		return
	var car: bool = w.ui.mode == "car"
	match e.button_index:
		JOY_BUTTON_DPAD_UP: w.ui._toggle("map")
		JOY_BUTTON_DPAD_LEFT: w.ui._toggle("phone")
		JOY_BUTTON_DPAD_RIGHT: w.ui._toggle("inventory")
		JOY_BUTTON_START when not car: w.ui.open("menu")
		JOY_BUTTON_B when car: w.use_prompt(0)
	if w.ui.mode != "foot":
		return
	match e.button_index:
		JOY_BUTTON_A: w.walker.want_jump = true
		JOY_BUTTON_B: w.walker.crouched = not w.walker.crouched
		JOY_BUTTON_X: w.use_prompt(0)
		JOY_BUTTON_Y: w.use_prompt(1)
		JOY_BUTTON_LEFT_STICK: w.walker.sprint = not w.walker.sprint
		JOY_BUTTON_RIGHT_STICK: w.arsenal.press(3)
		JOY_BUTTON_RIGHT_SHOULDER: w.arsenal.draw(not w.arsenal.out)
		JOY_BUTTON_LEFT_SHOULDER: w.arsenal.cycle(1)
		JOY_BUTTON_DPAD_DOWN: w.arsenal.press(2)
		JOY_BUTTON_BACK: w.cam.next()
