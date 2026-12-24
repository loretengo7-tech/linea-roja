class_name TouchControls
extends Control
## Controles tactiles multitouch dibujados a mano. Cada dedo queda asociado al control donde empezo.

signal pause_pressed
signal camera_pressed
signal reset_pressed

var throttle := 0.0
var brake := 0.0
var handbrake := false
var nitro := false
var steer := 0.0        ## -1, 0, 1 (botones)
var wheel := 0.0        ## -1..1 (volante)
var nitro_level := 1.0
var nitro_burning := false

var _zones := {}        ## nombre -> {c: centro, r: radio}
var _fingers := {}      ## indice -> nombre
var _wheel_last := Vector2.ZERO
var _press := {}        ## nombre -> 0..1 animado
var _style := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)
	SaveSystem.setting_changed.connect(func(k: String, _v: Variant) -> void:
		if k in ["steering", "swap_sides", "auto_accelerate"]:
			_layout())
	_layout()


func _layout() -> void:
	release_all()
	_style = SaveSystem.setting("steering")
	var m := UITheme.safe_margins(self)
	var w := size.x
	var h := size.y
	var swap: bool = SaveSystem.setting("swap_sides")
	var lx := func(x: float) -> float: return (w - m.z - x) if swap else (m.x + x)
	var rx := func(x: float) -> float: return (m.x + x) if swap else (w - m.z - x)
	var by := h - m.w
	_zones.clear()
	if _style == "buttons":
		_zones["left"] = {"c": Vector2(lx.call(96 if not swap else 296), by - 118), "r": 84.0}
		_zones["right"] = {"c": Vector2(lx.call(296 if not swap else 96), by - 118), "r": 84.0}
	elif _style == "wheel":
		_zones["wheel"] = {"c": Vector2(lx.call(176), by - 176), "r": 150.0}
	if _style == "tilt":   # Con inclinacion quedan libres los dos pulgares: freno a la izquierda
		_zones["brake"] = {"c": Vector2(lx.call(112), by - 118), "r": 86.0}
		_zones["handbrake"] = {"c": Vector2(lx.call(268), by - 84), "r": 52.0}
	else:
		_zones["brake"] = {"c": Vector2(rx.call(262), by - 98), "r": 74.0}
		_zones["handbrake"] = {"c": Vector2(rx.call(262), by - 250), "r": 50.0}
	_zones["throttle"] = {"c": Vector2(rx.call(98), by - 128), "r": 90.0}
	_zones["nitro"] = {"c": Vector2(rx.call(98), by - 300), "r": 58.0}
	_zones["pause"] = {"c": Vector2(w - m.z - 34, m.y + 38), "r": 32.0}
	_zones["camera"] = {"c": Vector2(w - m.z - 114, m.y + 38), "r": 32.0}
	_zones["reset"] = {"c": Vector2(w - m.z - 194, m.y + 38), "r": 32.0}
	queue_redraw()


func release_all() -> void:
	_fingers.clear()
	throttle = 0.0
	brake = 0.0
	steer = 0.0
	wheel = 0.0
	handbrake = false
	nitro = false


func _zone_at(p: Vector2) -> String:
	var best := ""
	var bd := 1.32       # Margen de toque alrededor del dibujo
	for k: String in _zones:
		var d: float = p.distance_to(_zones[k].c) / _zones[k].r
		if d < bd:
			bd = d
			best = k
	return best


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or Pc.on:
		return
	if e is InputEventScreenTouch:
		var p := _local(e.position)
		if e.pressed:
			var z := _zone_at(p)
			if z == "":
				return
			_fingers[e.index] = z
			match z:
				"pause": pause_pressed.emit()
				"camera": camera_pressed.emit()
				"reset": reset_pressed.emit()
				"wheel": _wheel_last = p
			Haptics.pulse(6, 0.25)
			if z in ["pause", "camera", "reset"]:
				_fingers.erase(e.index)
				_press[z] = 1.0
			get_viewport().set_input_as_handled()
		else:
			_fingers.erase(e.index)
		_refresh()
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		var p := _local(e.position)
		var z: String = _fingers[e.index]
		if z == "wheel":
			_turn_wheel(p)
		elif z in ["left", "right", "throttle", "brake", "handbrake", "nitro"]:
			# Deslizar el dedo entre controles vecinos los cambia sin levantarlo
			var n := _zone_at(p)
			if n != "" and n not in ["pause", "camera", "reset", "wheel"]:
				_fingers[e.index] = n
		_refresh()


const LOCK := 2.0          ## radianes de volante hasta el tope
const HUB := 0.34          ## cerca del centro no hay giro que seguir: vale el movimiento horizontal

## El aro acompaña al dedo como un volante de verdad: agarrado de arriba, de un costado o de abajo, gira lo que gira el dedo.
func _turn_wheel(p: Vector2) -> void:
	var c: Vector2 = _zones.wheel.c
	var r: float = _zones.wheel.r
	var a := _wheel_last - c
	var b := p - c
	if a.length() < r * HUB or b.length() < r * HUB:
		wheel += (p.x - _wheel_last.x) / (r * LOCK * 0.5)
	else:
		wheel += a.angle_to(b) / LOCK
	wheel = clampf(wheel, -1.0, 1.0)
	_wheel_last = p


func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _refresh() -> void:
	var on := _fingers.values()
	throttle = 1.0 if "throttle" in on else 0.0
	brake = 1.0 if "brake" in on else 0.0
	handbrake = "handbrake" in on
	nitro = "nitro" in on
	if nitro:
		throttle = 1.0
	steer = float("right" in on) - float("left" in on)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var on := _fingers.values()
	if "wheel" not in on:
		wheel = move_toward(wheel, 0.0, dt * 5.0)
	for k: String in _zones:
		_press[k] = move_toward(_press.get(k, 0.0), 1.0 if k in on else 0.0, dt * 9.0)
	queue_redraw()


func _draw() -> void:
	if Pc.on:
		return
	for k: String in _zones:
		var c: Vector2 = _zones[k].c
		var r: float = _zones[k].r
		var a: float = _press.get(k, 0.0)
		if k == "wheel":
			_draw_wheel(c, r, a)
			continue
		var fill := Color(0.04, 0.045, 0.05, 0.34).lerp(Color(UITheme.TEXT, 0.80), a)
		var ink := Color(UITheme.TEXT, 0.92).lerp(UITheme.INK, a)
		draw_circle(c, r, fill, true, -1, true)
		draw_arc(c, r, 0, TAU, 64, Color(UITheme.TEXT, 0.30 + 0.4 * a), 2.0, true)
		match k:
			"left": _arrow(c, r * 0.42, -1.0, ink)
			"right": _arrow(c, r * 0.42, 1.0, ink)
			"throttle": _pedal(c, r * 0.46, 3, ink)
			"brake": _pedal(c, r * 0.46, 2, ink)
			"handbrake":
				draw_arc(c, r * 0.40, 0, TAU, 32, ink, 3.0, true)
				var s := UITheme.font("cond").get_string_size("P", HORIZONTAL_ALIGNMENT_LEFT, -1, 27)
				draw_string(UITheme.font("cond"), c + Vector2(-s.x * 0.5, 9.5), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ink)
				for sd: float in [-1.0, 1.0]:
					draw_arc(c, r * 0.60, (0.0 if sd > 0 else PI) - 0.7, (0.0 if sd > 0 else PI) + 0.7, 16, ink, 3.0, true)
			"nitro":
				draw_arc(c, r + 7.0, -PI * 0.5, -PI * 0.5 + TAU * nitro_level, 64, UITheme.ACCENT if nitro_level > 0.12 else Color(UITheme.TEXT, 0.4), 5.0, true)
				var p := PackedVector2Array()
				for q: Vector2 in [Vector2(0.12, -0.62), Vector2(-0.36, 0.10), Vector2(-0.04, 0.10), Vector2(-0.14, 0.62), Vector2(0.38, -0.14), Vector2(0.06, -0.14)]:
					p.append(c + q * r)
				draw_colored_polygon(p, ink)
			"pause":
				for sd: float in [-1.0, 1.0]:
					draw_rect(Rect2(c + Vector2(sd * 6.0 - 2.5, -10), Vector2(5, 20)), ink)
			"camera":
				draw_rect(Rect2(c + Vector2(-13, -7), Vector2(26, 17)), ink, false, 2.5, true)
				draw_circle(c + Vector2(0, 1.5), 4.5, ink, false, 2.5, true)
				draw_line(c + Vector2(-5, -10), c + Vector2(5, -10), ink, 3.0, true)
			"reset":
				draw_arc(c, 11.0, -PI * 0.35, PI * 1.25, 32, ink, 2.6, true)
				var t := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * 11.0
				draw_colored_polygon(PackedVector2Array([t + Vector2(-7, -5), t + Vector2(4, -6), t + Vector2(2, 5)]), ink)


func _arrow(c: Vector2, r: float, d: float, ink: Color) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(-d * r * 0.45, -r), c + Vector2(d * r * 0.55, 0), c + Vector2(-d * r * 0.45, r)]), ink, 7.0, true)


## Pedal con ranuras, como los de aluminio.
func _pedal(c: Vector2, r: float, n: int, ink: Color) -> void:
	var w := r * (0.62 if n == 3 else 1.05)
	var h := r if n == 3 else r * 0.70
	var sb := UITheme.box(Color(0, 0, 0, 0), 9, 4, ink, Vector2.ZERO)
	draw_style_box(sb, Rect2(c - Vector2(w, h), Vector2(w, h) * 2.0))
	for i in n:
		var y := lerpf(-h * 0.52, h * 0.52, float(i) / (n - 1))
		draw_line(c + Vector2(-w * 0.52, y), c + Vector2(w * 0.52, y), ink, 4.0, true)


func _draw_wheel(c: Vector2, r: float, a: float) -> void:
	draw_circle(c, r, Color(0.04, 0.045, 0.05, 0.22), true, -1, true)
	var col := Color(UITheme.TEXT, 0.55 + 0.35 * a)
	draw_arc(c, r * 0.9, 0, TAU, 96, Color(0.03, 0.03, 0.035, 0.7), 24.0, true)
	draw_arc(c, r * 0.9, 0, TAU, 96, col, 3.0, true)
	var rot := wheel * LOCK
	for ang: float in [0.0, PI * 0.5, PI]:
		var d := Vector2.from_angle(ang + rot)
		draw_line(c + d * r * 0.22, c + d * r * 0.80, col, 13.0, true)
	draw_circle(c, r * 0.24, Color(0.03, 0.03, 0.035, 0.8), true, -1, true)
	draw_circle(c, r * 0.24, col, false, 3.0, true)
	draw_arc(c, r * 0.9, -PI * 0.5 + rot - 0.12, -PI * 0.5 + rot + 0.12, 12, UITheme.ACCENT, 20.0, true)
