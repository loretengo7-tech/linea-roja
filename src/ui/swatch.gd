class_name Swatch
extends Control
## Muestra de color seleccionable.

signal picked

var color := Color.WHITE
var selected := false


func _init() -> void:
	custom_minimum_size = Vector2(62, 52)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
		AudioManager.ui()
		Haptics.pulse(8, 0.3)
		picked.emit()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	draw_style_box(UITheme.box(color, 7, 1, Color(1, 1, 1, 0.22), Vector2.ZERO), r)
	if selected:
		draw_style_box(UITheme.box(Color(0, 0, 0, 0), 9, 3, UITheme.TEXT, Vector2.ZERO), Rect2(Vector2.ZERO, size))
