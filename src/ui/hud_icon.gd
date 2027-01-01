class_name HudIcon
extends Button
## Boton redondo del HUD: vidrio oscuro translucido con un icono de trazo y el nombre en chiquito debajo.

var id := ""
var caption := ""
var _r := 25.0


static func make(i: String, name_: String, action: Callable, r := 25.0) -> HudIcon:
	var b := HudIcon.new()
	b.id = i
	b.caption = name_
	b.name = "Icono_" + i
	b._r = r
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(r * 2.0 + (42.0 if Pc.on and name_ != "" else 10.0), r * 2.0 + (20.0 if name_ != "" else 4.0))
	for k: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		AudioManager.ui()
		Haptics.pulse(8, 0.3)
		action.call())
	b.button_down.connect(b.queue_redraw)
	b.button_up.connect(b.queue_redraw)
	return b


func _draw() -> void:
	var c := Vector2(size.x * 0.5, _r + 2.0)
	var down := is_pressed()
	draw_circle(c, _r, Color(1, 1, 1, 0.30) if down else Color(0.03, 0.035, 0.05, 0.50))
	draw_arc(c, _r - 0.8, 0, TAU, 48, Color(1, 1, 1, 0.55 if down else 0.22), 1.6, true)
	var w := Color(1, 1, 1, 0.95)
	var s := _r / 25.0
	draw_set_transform(c, 0.0, Vector2(s, s))
	match id:
		"camera":
			_box(Rect2(-12, -7, 24, 16), w)
			draw_polyline([Vector2(-5, -7), Vector2(-3, -11), Vector2(3, -11), Vector2(5, -7)], w, 2.2, true)
			draw_arc(Vector2(0, 1), 4.6, 0, TAU, 28, w, 2.2, true)
		"moves":
			draw_circle(Vector2(0, -10), 3.4, w)
			draw_polyline([Vector2(-10, -9), Vector2(-5, -3), Vector2(5, -3), Vector2(11, -11)], w, 2.6, true)
			draw_line(Vector2(0, -4), Vector2(0, 4), w, 4.4, true)
			draw_polyline([Vector2(-7, 13), Vector2(-3, 8), Vector2(0, 3), Vector2(5, 7), Vector2(4, 13)], w, 2.6, true)
		"bag":
			_box(Rect2(-9.5, -7, 19, 19), w)
			draw_arc(Vector2(0, -7), 5, PI, TAU, 16, w, 2.2, true)
			draw_line(Vector2(-9.5, 2), Vector2(9.5, 2), w, 2.0, true)
			draw_line(Vector2(0, 0), Vector2(0, 5), w, 2.6, true)
		"phone":
			_box(Rect2(-7, -12.5, 14, 25), w)
			draw_line(Vector2(-2.4, 9), Vector2(2.4, 9), w, 2.0, true)
			draw_line(Vector2(-1.6, -9.6), Vector2(1.6, -9.6), w, 1.6, true)
		"quest":      # el cuaderno de misiones, con su hilo
			_box(Rect2(-9.5, -11.5, 19, 23), w)
			draw_line(Vector2(-4.6, -11), Vector2(-4.6, 11), Color(1, 1, 1, 0.6), 1.6, true)
			draw_polyline([Vector2(-0.6, -5), Vector2(6, -5)], w, 2.0, true)
			draw_polyline([Vector2(-0.6, 0), Vector2(6, 0)], w, 2.0, true)
			draw_polyline([Vector2(3, 6), Vector2(3, 11.5), Vector2(6, 15), Vector2(9, 12)], HiloMenu.ROJO, 2.2, true)
			draw_circle(Vector2(3, 6), 2.4, HiloMenu.ROJO)
		"menu":
			for y in [-7, 0, 7]:
				draw_line(Vector2(-10, y), Vector2(10, y), w, 2.6, true)
		"engine":
			draw_arc(Vector2(0, 1), 9.5, -PI * 0.5 + 0.62, PI * 1.5 - 0.62, 32, w, 2.6, true)
			draw_line(Vector2(0, -12), Vector2(0, -1), w, 2.6, true)
		"lights":
			draw_arc(Vector2(2, 0), 8.0, -PI * 0.5, PI * 0.5, 20, w, 2.4, true)
			draw_line(Vector2(2, -8), Vector2(2, 8), w, 2.4, true)
			for y in [-6, 0, 6]:
				draw_line(Vector2(-12, y + 2), Vector2(-2, y), w, 2.0, true)
		"l": draw_colored_polygon([Vector2(-11, 0), Vector2(0, -9), Vector2(0, -4), Vector2(10, -4), Vector2(10, 4), Vector2(0, 4), Vector2(0, 9)], w)
		"r": draw_colored_polygon([Vector2(11, 0), Vector2(0, -9), Vector2(0, -4), Vector2(-10, -4), Vector2(-10, 4), Vector2(0, 4), Vector2(0, 9)], w)
		"h":
			draw_polyline([Vector2(0, -11), Vector2(11, 8), Vector2(-11, 8), Vector2(0, -11), Vector2(2, -7.5)], w, 2.4, true)
			draw_polyline([Vector2(0, -4), Vector2(5, 4.6), Vector2(-5, 4.6), Vector2(0, -4), Vector2(1, -2.2)], w, 1.8, true)
		"radio":
			_box(Rect2(-12, -5, 24, 16), w)
			draw_line(Vector2(-8, -5), Vector2(6, -13), w, 2.0, true)
			draw_arc(Vector2(-5, 3), 3.8, 0, TAU, 20, w, 2.0, true)
			draw_line(Vector2(3, 0), Vector2(9, 0), w, 2.0, true)
			draw_line(Vector2(3, 6), Vector2(9, 6), w, 2.0, true)
		"horn":
			draw_colored_polygon([Vector2(-10, -3), Vector2(-4, -3), Vector2(4, -10), Vector2(4, 10), Vector2(-4, 3), Vector2(-10, 3)], w)
			draw_arc(Vector2(4, 0), 5, -1.0, 1.0, 12, w, 2.0, true)
			draw_arc(Vector2(4, 0), 9, -0.9, 0.9, 14, w, 2.0, true)
	draw_set_transform(Vector2.ZERO)
	if caption != "":
		var f := UITheme.font("body_b")
		var fs := 14
		var tw := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := Vector2(size.x * 0.5 - tw * 0.5, _r * 2.0 + 17.0)
		draw_string_outline(f, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6))
		draw_string(f, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))


func _box(r: Rect2, w: Color) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1, 1, 1, 0.10)
	b.border_color = w
	b.set_border_width_all(2)
	b.set_corner_radius_all(4)
	b.anti_aliasing_size = 0.7
	draw_style_box(b, r)
