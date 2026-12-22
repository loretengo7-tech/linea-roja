class_name StatBar
## Barra de rendimiento de la ficha del auto.

static func make(name: String, value: float) -> Control:
	var h := HBoxContainer.new()
	var l := UITheme.label(name, 19)
	l.custom_minimum_size.x = 120
	h.add_child(l)
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size.y = 8
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("background", UITheme.box(Color(1, 1, 1, 0.12), 3, 0, UITheme.LINE, Vector2.ZERO))
	p.add_theme_stylebox_override("fill", UITheme.box(UITheme.TEXT, 3, 0, UITheme.LINE, Vector2.ZERO))
	h.add_child(p)
	return h
