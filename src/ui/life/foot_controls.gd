class_name FootControls
extends Control
## Controles tactiles a pie y para lanchas o helicoptero: palanca, arrastre de camara y botones.

var world: OpenWorld
var mode := "foot"            ## foot | craft | free
var stick := Vector2.ZERO
var lift := 0.0
var pad := 0.0                ## alto ocupado abajo (catalogo de decoracion)
var _fingers: Dictionary = {}
var _zones: Dictionary = {}
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _keys := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	SaveSystem.setting_changed.connect(func(k: String, _v: Variant) -> void:
		if k in ["touch_scale", "touch_alpha", "swap_sides"]:
			layout())
	layout()


func layout() -> void:
	release()
	var m := UITheme.safe_margins(self)
	var k: float = SaveSystem.setting("touch_scale")
	var swap: bool = SaveSystem.setting("swap_sides")
	var x := func(v: float) -> float: return (m.x + v) if swap else (size.x - m.z - v)
	var by := size.y - m.w - pad
	_origin = Vector2((size.x - m.z - 170 * k) if swap else (m.x + 170 * k), by - 150 * k)
	_zones = {}
	if mode == "foot":
		_zones = {"jump": [Vector2(x.call(78 * k), by - 88 * k), 60.0 * k], "sprint": [Vector2(x.call(212 * k), by - 74 * k), 48.0 * k], "crouch": [Vector2(x.call(74 * k), by - 214 * k), 42.0 * k]}
	elif mode in ["craft", "free"]:
		_zones = {"up": [Vector2(x.call(84 * k), by - 214 * k), 54.0 * k], "down": [Vector2(x.call(84 * k), by - 88 * k), 54.0 * k]}
	modulate.a = clampf(float(SaveSystem.setting("touch_alpha")), 0.15, 1.0)
	queue_redraw()


func release() -> void:
	_fingers.clear()
	_knob = Vector2.ZERO
	stick = Vector2.ZERO
	lift = 0.0
	if world and world.walker:
		world.walker.move = Vector2.ZERO
		world.walker.sprint = false


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		var p := _local(e.position)
		if e.pressed:
			var z := ""
			for k: String in _zones:
				if p.distance_to(_zones[k][0]) < _zones[k][1] * 1.2:
					z = k
			if z == "":
				var left := p.x < size.x * 0.42
				if SaveSystem.setting("swap_sides"):
					left = p.x > size.x * 0.58
				z = "stick" if left and p.y > size.y * 0.32 and not "stick" in _fingers.values() else "look"
				if z == "stick":
					_origin = p
			_fingers[e.index] = z
			match z:
				"jump": world.walker.want_jump = true
				"crouch": world.walker.crouched = not world.walker.crouched
				"sprint": world.walker.sprint = not world.walker.sprint
			if z not in ["stick", "look"]:
				Haptics.pulse(6, 0.25)
		else:
			if _fingers.get(e.index, "") == "stick":
				_knob = Vector2.ZERO
				world.walker.sprint = false
			_fingers.erase(e.index)
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		if _fingers[e.index] == "stick":
			_knob = (_local(e.position) - _origin).limit_length(92.0) / 92.0
			queue_redraw()
		elif _fingers[e.index] == "look":
			world.cam.drag(e.relative)
		get_viewport().set_input_as_handled()


func _local(p: Vector2) -> Vector2: return get_global_transform_with_canvas().affine_inverse() * p


func _process(_dt: float) -> void:
	if world == null or not is_visible_in_tree():
		return
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	stick = k.limit_length(1.0) if k != Vector2.ZERO else (_knob if _knob.length() > 0.14 else Vector2.ZERO)
	var on := _fingers.values()
	lift = float("up" in on or Input.is_physical_key_pressed(KEY_SPACE)) - float("down" in on or Input.is_physical_key_pressed(KEY_CTRL))
	match mode:
		"foot":
			world.walker.move = Vector2(stick.x, -stick.y)      # en pantalla arriba es -y; para el personaje, adelante es +y
			if k != Vector2.ZERO:
				world.walker.sprint = Input.is_physical_key_pressed(KEY_SHIFT)
		"craft": world.craft.input = Vector3(stick.x, lift, -stick.y)
		"free": world.cam.free_move = Vector3(stick.x, lift, -stick.y)


func _draw() -> void:
	var ink := Color(1, 1, 1, 0.9)
	draw_circle(_origin, 92, Color(0.04, 0.05, 0.06, 0.32))
	draw_arc(_origin, 92, 0, TAU, 56, Color(1, 1, 1, 0.35), 2.0, true)
	draw_circle(_origin + _knob * 92.0, 38, Color(1, 1, 1, 0.55 if _knob == Vector2.ZERO else 0.85))
	var on := _fingers.values()
	for k: String in _zones:
		var c: Vector2 = _zones[k][0]
		var r: float = _zones[k][1]
		var act: bool = k in on or (k == "sprint" and world and world.walker and world.walker.sprint) or (k == "crouch" and world and world.walker and world.walker.crouched)
		draw_circle(c, r, UITheme.ACCENT if act else Color(0.04, 0.05, 0.06, 0.42))
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.0, true)
		var s := r * 0.42
		match k:
			"jump", "up": _chev(c, s, -1.0, ink)
			"down", "crouch": _chev(c, s, 1.0, ink)
			"sprint":
				for q in [-0.55, 0.35]:
					draw_polyline(PackedVector2Array([c + Vector2(q - 0.3, -0.8) * s, c + Vector2(q + 0.5, 0) * s, c + Vector2(q - 0.3, 0.8) * s]), ink, 5.0, true)


func _chev(c: Vector2, s: float, d: float, ink: Color) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.45 * d), c + Vector2(0, s * 0.55 * d), c + Vector2(s, -s * 0.45 * d)]), ink, 5.0, true)
	if d > 0:
		draw_line(c + Vector2(-s, s * 0.95), c + Vector2(s, s * 0.95), ink, 5.0, true)
