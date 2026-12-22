class_name Switch
extends Control
## Interruptor.

signal toggled(on: bool)

var on := false
var _k := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(76, 48)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	_k = 1.0 if on else 0.0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if Rect2(Vector2.ZERO, size).has_point(e.position):
			on = not on
			AudioManager.ui()
			Haptics.pulse(8, 0.3)
			toggled.emit(on)
			accept_event()


func _process(dt: float) -> void:
	var g := 1.0 if on else 0.0
	if _k != g:
		_k = move_toward(_k, g, dt * 7.0)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(4, 7), Vector2(68, 34))
	draw_style_box(UITheme.box(Color(1, 1, 1, 0.14).lerp(UITheme.ACCENT, _k), 17), r)
	draw_circle(Vector2(lerpf(21, 55, _k), 24), 13.0, UITheme.TEXT, true, -1, true)
