class_name ArmsWheel
extends Control
## Rueda de armas: se abre manteniendo apretado el boton, se elige arrastrando y se suelta. Mientras esta abierta el tiempo va mas lento
## (solo si no hay nadie conectado).

static var _sheet: Texture2D
var world: OpenWorld
var _list: Array = []
var _on := -1
var _dir := Vector2.ZERO


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load("res://assets/ui/armas.png")
	return _sheet


## Puño cerrado de frente: cuatro nudillos, el pulgar cruzado y la muñeca.
static func fist(n: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	var dark := Color(0.05, 0.06, 0.08, 0.85)
	n.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.62, 0.55) * s, c + Vector2(0.62, 0.55) * s, c + Vector2(0.52, 1.25) * s, c + Vector2(-0.52, 1.25) * s]), ink)
	n.draw_line(c + Vector2(-0.62, 0.95) * s, c + Vector2(0.62, 0.95) * s, dark, s * 0.10, true)
	for i in 4:
		var x := (i - 1.5) * 0.52
		var y := -0.62 - (0.10 if i in [1, 2] else 0.0)
		n.draw_circle(c + Vector2(x, y) * s, s * 0.27, ink)
		n.draw_circle(c + Vector2(x, 0.18) * s, s * 0.27, ink)
		n.draw_rect(Rect2(c + Vector2(x - 0.27, y) * s, Vector2(0.54, 0.18 - y) * s), ink)
	n.draw_rect(Rect2(c + Vector2(-0.95, 0.1) * s, Vector2(1.9, 0.5) * s), ink)
	for i in 3:
		var x := (i - 1.0) * 0.52
		n.draw_line(c + Vector2(x, -0.82) * s, c + Vector2(x, 0.08) * s, dark, s * 0.09, true)
	n.draw_line(c + Vector2(-0.72, 0.30) * s, c + Vector2(0.42, 0.22) * s, dark, s * 0.46, true)      # pulgar, con su borde
	n.draw_circle(c + Vector2(0.42, 0.22) * s, s * 0.23, dark)
	n.draw_line(c + Vector2(-0.80, 0.32) * s, c + Vector2(0.38, 0.22) * s, ink, s * 0.30, true)
	n.draw_circle(c + Vector2(0.40, 0.22) * s, s * 0.15, ink)


## Autito de costado para el boton de robar.
static func car(n: CanvasItem, c: Vector2, s: float, ink: Color) -> void:
	n.draw_colored_polygon(PackedVector2Array([c + Vector2(-1.25, 0.35) * s, c + Vector2(-1.2, -0.15) * s, c + Vector2(-0.72, -0.25) * s, c + Vector2(-0.38, -0.78) * s, c + Vector2(0.45, -0.78) * s, c + Vector2(0.80, -0.22) * s, c + Vector2(1.22, -0.05) * s, c + Vector2(1.25, 0.35) * s]), ink)
	n.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.52, -0.24) * s, c + Vector2(-0.28, -0.62) * s, c + Vector2(0.36, -0.62) * s, c + Vector2(0.60, -0.24) * s]), Color(0.05, 0.06, 0.08, 0.85))
	for x: float in [-0.68, 0.70]:
		n.draw_circle(c + Vector2(x, 0.38) * s, s * 0.32, Color(0.05, 0.06, 0.08, 0.95))
		n.draw_circle(c + Vector2(x, 0.38) * s, s * 0.22, ink)


## Dibujo simple de cada tipo de poder.
static func sign(n: CanvasItem, kind: String, c: Vector2, s: float, ink: Color) -> void:
	match kind:
		"slash":
			for i in 3:
				n.draw_arc(c + Vector2(-s * 1.1 + i * s * 0.55, s * 0.5), s * 1.5, -1.25, -0.25, 14, ink, 4.0, true)
		"rush":
			for i in 3:
				n.draw_polyline(PackedVector2Array([c + Vector2(-1.0 + i * 0.65, -0.8) * s, c + Vector2(-0.4 + i * 0.65, 0) * s, c + Vector2(-1.0 + i * 0.65, 0.8) * s]), ink, 4.5, true)
		"pull":
			for i in 3:
				n.draw_arc(c + Vector2((i - 1) * s * 0.75, (i - 1) * -s * 0.55), s * 0.42, 0, TAU, 20, ink, 4.0, true)
		"beam":
			n.draw_line(c + Vector2(-1.1, 0.75) * s, c + Vector2(1.1, -0.75) * s, ink, 9.0, true)
			n.draw_line(c + Vector2(-1.1, 0.15) * s, c + Vector2(0.3, -0.8) * s, ink, 3.0, true)
			n.draw_line(c + Vector2(-0.3, 0.8) * s, c + Vector2(1.1, -0.15) * s, ink, 3.0, true)
		"shield": n.draw_polyline(PackedVector2Array([c + Vector2(0, -1.05) * s, c + Vector2(0.95, -0.6) * s, c + Vector2(0.75, 0.45) * s, c + Vector2(0, 1.1) * s, c + Vector2(-0.75, 0.45) * s, c + Vector2(-0.95, -0.6) * s, c + Vector2(0, -1.05) * s]), ink, 4.5, true)
		"fly":
			for d: float in [-1.0, 1.0]:
				n.draw_polyline(PackedVector2Array([c + Vector2(0, 0.6) * s, c + Vector2(0.5 * d, -0.5) * s, c + Vector2(1.3 * d, -0.8) * s, c + Vector2(0.95 * d, 0.0) * s, c + Vector2(0.45 * d, 0.45) * s, c + Vector2(0, 0.6) * s]), ink, 4.0, true)
		"ball":
			n.draw_circle(c, s * 0.62, ink)
			n.draw_arc(c, s * 0.98, 0.4, 2.6, 16, ink, 4.0, true)
		"ring":
			n.draw_arc(c, s * 1.0, 0, TAU, 32, ink, 4.5, true)
			n.draw_arc(c, s * 0.5, 0, TAU, 24, ink, 4.5, true)
		"leap":
			n.draw_polyline(PackedVector2Array([c + Vector2(-0.8, -0.1) * s, c + Vector2(0, -0.95) * s, c + Vector2(0.8, -0.1) * s]), ink, 5.0, true)
			n.draw_line(c + Vector2(0, -0.9) * s, c + Vector2(0, 0.6) * s, ink, 5.0, true)
			n.draw_line(c + Vector2(-0.8, 1.0) * s, c + Vector2(0.8, 1.0) * s, ink, 5.0, true)
		"cone":
			for i in 3:
				n.draw_arc(c + Vector2(-s, 0), s * (0.7 + i * 0.62), -0.6, 0.6, 14, ink, 4.5, true)
		"slow":
			n.draw_arc(c, s * 1.0, 0, TAU, 32, ink, 4.0, true)
			n.draw_polyline(PackedVector2Array([c + Vector2(0, -0.62) * s, c, c + Vector2(0.45, 0.25) * s]), ink, 4.5, true)
		"blink":
			n.draw_circle(c + Vector2(0.65, 0) * s, s * 0.42, ink)
			for i in 3:
				n.draw_circle(c + Vector2(-0.15 - i * 0.5, 0) * s, s * (0.22 - i * 0.05), Color(ink, ink.a * (0.7 - i * 0.18)))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	_list = world.arsenal.owned()
	_on = _list.find(world.arsenal.cur())
	_dir = Vector2.ZERO
	visible = true
	if world.net.friends.is_empty() and world.powers.slow <= 0.0:
		Engine.time_scale = 0.25
	queue_redraw()


## Hacia donde apunta el dedo o el mouse, medido desde el centro.
func point(d: Vector2) -> void:
	if d.length() < 40.0 or _list.is_empty():
		return
	var i := posmod(roundi((d.angle() + PI * 0.5) / TAU * _list.size()), _list.size())
	if i != _on:
		_on = i
		AudioManager.ui()
		queue_redraw()


func turn(k: int) -> void:
	_on = posmod(_on + k, _list.size())
	queue_redraw()


func pick() -> void:
	close()
	if _on >= 0 and _on < _list.size():
		world.arsenal.choose(_list[_on])


func close() -> void:
	visible = false
	if world.powers.slow <= 0.0:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	if visible:
		Engine.time_scale = 1.0


func _draw() -> void:
	var o := size * 0.5
	var n := _list.size()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, 0.45))
	var r0 := 96.0
	var r1 := minf(size.y * 0.44, 250.0)
	for i in n:
		var a := -PI * 0.5 + TAU * i / n
		var half := TAU / n * 0.5 - 0.02 if n > 1 else PI
		var p := PackedVector2Array()
		for k in 15:
			p.append(o + Vector2.from_angle(a - half + 2.0 * half * k / 14.0) * r1)
		for k in 15:
			p.append(o + Vector2.from_angle(a + half - 2.0 * half * k / 14.0) * r0)
		draw_colored_polygon(p, Color(0.75, 0.05, 0.10, 0.82) if i == _on else Color(0.05, 0.06, 0.09, 0.78))
		var c := o + Vector2.from_angle(a) * (r0 + r1) * 0.5
		var d: Dictionary = Arsenal.LIST[_list[i]]
		if d.row >= 0:
			draw_texture_rect_region(sheet(), Rect2(c - Vector2(56, 32), Vector2(112, 56)), Rect2(0, d.row * 128, 256, 128))
		elif _list[i] == "poderes":
			draw_colored_polygon(HeatHud.star(c, 30.0), world.powers.color())
		else:
			fist(self, c, 22.0, Color.WHITE)
	if _on >= 0 and _on < n:
		var d: Dictionary = Arsenal.LIST[_list[_on]]
		var f := UITheme.font("num")
		var sub := ""
		if d.has("mag"):
			sub = "%d / %d" % [int(Arsenal.data().mag.get(_list[_on], 0)), int(Arsenal.data().own.get(_list[_on], 0))]
		elif _list[_on] == "poderes":
			sub = Powers.KITS[world.powers.kit()].name
		draw_string(preload("res://assets/fonts/noto-sans-jp-rotulos.otf"), o + Vector2(-90, -14), d.jp, HORIZONTAL_ALIGNMENT_CENTER, 180, 28)
		draw_string(f, o + Vector2(-90, 14), d.name, HORIZONTAL_ALIGNMENT_CENTER, 180, 20)
		draw_string(f, o + Vector2(-90, 40), sub, HORIZONTAL_ALIGNMENT_CENTER, 180, 18, Color(1, 1, 1, 0.7))
