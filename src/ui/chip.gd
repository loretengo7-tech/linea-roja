class_name Chip
## Boton de seleccion entre opciones cortas.

static func make(text: String, on: bool, action: Callable, min_w := 0.0) -> Button:
	var b := UITheme.button(text, action)
	b.custom_minimum_size = Vector2(maxf(min_w, 92), 52)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 23)
	if on:
		b.add_theme_stylebox_override("normal", UITheme.box(UITheme.TEXT))
		b.add_theme_stylebox_override("hover", UITheme.box(UITheme.TEXT))
		b.add_theme_color_override("font_color", UITheme.INK)
		b.add_theme_color_override("font_hover_color", UITheme.INK)
	return b
