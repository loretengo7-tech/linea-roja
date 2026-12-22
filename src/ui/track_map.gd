class_name TrackMap
extends Control
## Silueta del circuito. En carrera agrega los puntos de los autos (minimapa).

var color := Color.WHITE
var width := 4.0
var cars: Array[Vehicle] = []
var player: Vehicle
var _pts := PackedVector2Array()
var _raw := PackedVector2Array()
var _o := Vector2.ZERO
var _k := 1.0
var _lo := Vector2.ZERO


func setup(t: TrackData, c: Color, w: float) -> void:
	color = c
	width = w
	_raw.clear()
	for i in range(0, t.count, 3):
		_raw.append(Vector2(t.pos[i].x, t.pos[i].z))
	_raw.append(_raw[0])
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
		_fit()


func _fit() -> void:
	if _raw.is_empty() or size.x < 2.0:
		return
	var r := Rect2(_raw[0], Vector2.ZERO)
	for p in _raw:
		r = r.expand(p)
	var pad := width * 1.5
	_k = minf((size.x - pad * 2.0) / r.size.x, (size.y - pad * 2.0) / r.size.y)
	_lo = r.position
	_o = (size - r.size * _k) * 0.5
	_pts.clear()
	for p in _raw:
		_pts.append((p - _lo) * _k + _o)
	queue_redraw()


func to_map(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - _lo) * _k + _o


func _draw() -> void:
	if _pts.size() < 2:
		return
	if not cars.is_empty():
		draw_polyline(_pts, Color(0, 0, 0, 0.45), width + 4.0, true)
	draw_polyline(_pts, color, width, true)
	var d := (_pts[1] - _pts[0]).normalized().orthogonal() * (width + 3.0)
	draw_line(_pts[0] - d, _pts[0] + d, UITheme.ACCENT, 3.0, true)
	for c in cars:
		if c != player:
			draw_circle(to_map(c.global_position), 4.5, Color(0.05, 0.05, 0.06), true, -1, true)
			draw_circle(to_map(c.global_position), 3.4, UITheme.TEXT, true, -1, true)
	if player:
		draw_circle(to_map(player.global_position), 6.5, Color(0.05, 0.05, 0.06), true, -1, true)
		draw_circle(to_map(player.global_position), 5.0, UITheme.ACCENT, true, -1, true)
