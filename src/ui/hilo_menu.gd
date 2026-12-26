class_name HiloMenu
extends Control
## El hilo rojo del menu: sale de la muneca de Akari, cruza la pantalla y ata cada opcion con un nudo.
## Al tocar una opcion el hilo tiembla y el nudo se enciende.

const ROJO := Color("#ff3b38")
const PAPEL := Color("#fff1e2")

var desde := func() -> Vector2: return Vector2.ZERO      ## punta suelta, en la pantalla
var nudos: Array[Control] = []                            ## las opciones, de arriba hacia abajo
var _t := 0.0
var _tiron := 0.0
var _luz: Array[float] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func serif(tam: int, texto := "", c := PAPEL) -> Label:
	var l := UITheme.label(texto, tam, c, true)
	l.add_theme_font_override("font", load("res://assets/fonts/shippori-mincho-600.woff2"))
	return l


## Una opcion: texto grande con serifa y, si hace falta, un renglon chico abajo.
## El nombre del juego, como en el cartel: 赤い夜 grande y AKAI YORU abajo, bien separado.
static func titulo(tam: int) -> VBoxContainer:
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", -int(tam * 0.05))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(serif(tam, "赤い夜"))
	var r := UITheme.label("AKAI YORU", int(tam * 0.255), Color("#ffd9c6"))
	var ff := FontVariation.new()
	ff.base_font = UITheme.font("cond")
	ff.spacing_glyph = int(tam * 0.145)
	r.add_theme_font_override("font", ff)
	t.add_child(r)
	return t


## Un moñito rojo en `p`.
static func monito(c: CanvasItem, p: Vector2, r: float, k := 0.0) -> void:
	for q in 4:
		c.draw_circle(p, r + 5.0 + q * 5.0 * (0.6 + k), Color(1.0, 0.30, 0.16, 0.07 + 0.12 * k))
	for s: float in [-1.0, 1.0]:
		c.draw_arc(p + Vector2(s * r * 0.95, -r * 0.35), r * 0.72, 0.0, TAU, 14, ROJO, 2.2, true)
		c.draw_line(p, p + Vector2(s * r * 0.9, r * 1.7), ROJO, 2.0, true)
	c.draw_circle(p, r * 0.42 + k * 2.0, ROJO.lerp(Color("#ffd9a0"), k))


func opcion(texto: String, al_tocar: Callable, principal := false, detalle := "") -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", load("res://assets/fonts/shippori-mincho-600.woff2"))
	b.add_theme_font_size_override("font_size", 52 if principal else 33)
	b.custom_minimum_size = Vector2(420, 78 if principal else 58)
	for e: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", PAPEL if principal else Color(PAPEL, 0.86))
	b.add_theme_color_override("font_hover_color", PAPEL)
	b.add_theme_color_override("font_pressed_color", Color("#ffb38a"))
	b.add_theme_color_override("font_hover_pressed_color", Color("#ffb38a"))
	b.add_theme_color_override("font_shadow_color", Color(0.05, 0.0, 0.03, 0.65))
	b.add_theme_constant_override("shadow_offset_y", 2)
	b.button_down.connect(func() -> void: _tiron = 1.0)
	b.pressed.connect(al_tocar)
	if detalle != "":
		b.custom_minimum_size.y += 26
		var l := UITheme.label(detalle, 21, Color(PAPEL, 0.72))
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_bottom = 2
		l.offset_left = 3
		b.add_child(l)
	nudos.append(b)
	_luz.append(0.0)
	return b


func _process(dt: float) -> void:
	_t += dt
	_tiron = maxf(0.0, _tiron - dt * 1.6)
	for i in nudos.size():
		var on: bool = nudos[i].is_hovered() and not DisplayServer.is_touchscreen_available() or nudos[i].button_pressed
		_luz[i] = lerpf(_luz[i], 1.0 if on else 0.0, 1.0 - exp(-dt * 12.0))
	queue_redraw()


func _nudo(i: int) -> Vector2:
	var b := nudos[i]
	var fs := b.get_theme_font_size("font_size")
	var alto := b.size.y - (26.0 if b.get_child_count() else 0.0)
	return b.global_position - global_position + Vector2(-30.0 + sin(_t * 0.8 + i * 1.7) * 1.4, alto * 0.5 + fs * 0.06)


func _draw() -> void:
	if nudos.is_empty() or nudos[0].size.y < 1.0:
		return
	var c := Curve2D.new()
	c.bake_interval = 6.0
	var n: Array[Vector2] = []
	for i in nudos.size(): n.append(_nudo(i))
	var ult := n[-1]
	var a: Vector2 = desde.call() - global_position
	# de arriba (fuera de la pantalla) baja por los nudos
	c.add_point(Vector2(n[0].x + 26.0, -20.0), Vector2.ZERO, Vector2(-6, 60))
	for i in n.size():
		var s := 9.0 * (1.0 if i % 2 else -1.0)
		c.add_point(n[i], Vector2(s, -20), Vector2(-s, 20))
	if a != -global_position:
		var piso := maxf(ult.y, a.y) + 58.0 + sin(_t * 0.7) * 7.0
		c.add_point(Vector2(lerpf(ult.x, a.x, 0.30), piso), Vector2(-150, -4), Vector2(150, 4))
		c.add_point(a, Vector2(-(a.x - ult.x) * 0.16, 74.0 + sin(_t * 0.9) * 8.0), Vector2.ZERO)
	var p := c.get_baked_points()
	var tot := float(p.size())
	for i in p.size():
		var u := i / tot
		p[i] += Vector2(sin(u * 21.0 + _t * 1.1) * 1.6 + sin(u * 90.0 + _t * 38.0) * 3.4 * _tiron, sin(u * 17.0 - _t * 0.9) * 2.0)
	draw_polyline(p, Color(1.0, 0.12, 0.14, 0.16), 11.0, true)
	draw_polyline(p, Color(ROJO, 0.95), 2.6, true)
	for i in n.size():
		monito(self, n[i], 6.0 if i else 7.5, _luz[i])
