class_name HeatHud
extends Control
## Estrellas de busqueda, barra de arresto y borde rojo al recibir un golpe.

var world: OpenWorld
var _t := 0.0
var _pain := 0.0
var _dir := 0.0
var _was := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func pain(from: Vector3) -> void:
	_pain = 1.0
	var d := from - world.focus()
	_dir = wrapf(atan2(-d.x, -d.z) - world.cam.yaw, -PI, PI)
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	var h := world.heat
	if h == null:
		return
	if _pain > 0.0:
		_pain = maxf(0.0, _pain - dt * 1.6)
		queue_redraw()
	var s := "%d/%s/%.2f/%d" % [h.stars, h.call_t > 0.0, h.arrest, int(_t * 5.0) if h.stars > 0 and not h.seen or h.call_t > 0.0 else 0]
	if s != _was:
		_was = s
		queue_redraw()


static func star(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 10:
		p.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.42))
	return p


func _draw() -> void:
	var h := world.heat
	if h == null:
		return
	var m := UITheme.safe_margins(self)
	var mid := size.x * 0.5
	if h.stars > 0 or h.call_t > 0.0:
		var blink := int(_t * 5.0) % 2 == 0
		for i in 5:
			var c := Vector2(mid + (i - 2) * 38.0, m.y + 92.0)
			var full := i < h.stars
			draw_colored_polygon(star(c + Vector2(0, 2), 18.0), Color(0, 0, 0, 0.55))
			var col := Color(1, 1, 1, 0.22)
			if full:
				col = Color("ffd23a") if h.seen or blink else Color(1, 1, 1, 0.45)
			elif h.call_t > 0.0 and i == h.stars and blink:
				col = Color(1, 0.8, 0.3, 0.6)
			draw_colored_polygon(star(c, 16.0), col)
		if h.stars > 0 and not h.seen:      # cuanto falta para que abandonen
			var w := 190.0
			draw_rect(Rect2(mid - w * 0.5, m.y + 114.0, w, 5), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(mid - w * 0.5, m.y + 114.0, w * clampf(1.0 - h.lost / h.need, 0.0, 1.0), 5), Color(0.6, 0.85, 1.0, 0.9))
	if h.arrest > 0.02:
		var f := UITheme.font("num")
		var w := 260.0
		var y := size.y * 0.62
		draw_string_outline(f, Vector2(mid - 160, y - 10), "¡Te están deteniendo! Alejate", HORIZONTAL_ALIGNMENT_CENTER, 320, 22, 6, Color(0, 0, 0, 0.8))
		draw_string(f, Vector2(mid - 160, y - 10), "¡Te están deteniendo! Alejate", HORIZONTAL_ALIGNMENT_CENTER, 320, 22)
		draw_rect(Rect2(mid - w * 0.5, y, w, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(mid - w * 0.5, y, w * h.arrest, 12), Color(1, 0.3, 0.25))
	if _pain > 0.0:
		var c := Color(0.9, 0.08, 0.06, _pain * 0.42)
		var z := Color(c, 0.0)
		var e := 110.0
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, e), Vector2(0, e)]), PackedColorArray([c, c, z, z]))
		draw_polygon(PackedVector2Array([Vector2(0, size.y - e), Vector2(size.x, size.y - e), size, Vector2(0, size.y)]), PackedColorArray([z, z, c, c]))
		var o := size * 0.5
		var a := Vector2.UP.rotated(-_dir)
		draw_arc(o, 130.0, a.angle() - 0.35, a.angle() + 0.35, 16, Color(1, 0.25, 0.2, _pain), 7.0, true)
