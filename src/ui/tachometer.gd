class_name Tachometer
extends Control
## Cuentavueltas: marcas reales segun el corte de cada motor, velocidad y marcha.

var vehicle: Vehicle
var _rpm := 0.0
const A0 := deg_to_rad(158.0)
const A1 := deg_to_rad(382.0)


func _process(dt: float) -> void:
	if vehicle:
		_rpm = lerpf(_rpm, vehicle.drive_train.rpm, 1.0 - exp(-dt * 22.0))
		queue_redraw()


func _draw() -> void:
	if vehicle == null:
		return
	var c := Vector2(size.x * 0.5, size.y * 0.64)
	var r := minf(size.x * 0.5, size.y * 0.62) - 8.0
	var top := ceilf(vehicle.config.redline / 1000.0 + 0.4) * 1000.0
	var red := vehicle.config.redline * 0.93
	var ang := func(x: float) -> float: return lerpf(A0, A1, clampf(x / top, 0.0, 1.0))
	draw_circle(c, r + 8.0, Color(0.03, 0.033, 0.038, 0.42), true, -1, true)
	draw_arc(c, r - 5.0, A0, A1, 72, Color(UITheme.TEXT, 0.16), 9.0, true)
	draw_arc(c, r - 5.0, ang.call(red), A1, 24, Color(UITheme.ACCENT, 0.55), 9.0, true)
	var a: float = ang.call(_rpm)
	var hot := _rpm > red
	draw_arc(c, r - 5.0, A0, a, 72, UITheme.ACCENT if hot else UITheme.TEXT, 9.0, true)
	var f := UITheme.font("cond")
	for k in int(top / 1000.0) + 1:
		var d := Vector2.from_angle(ang.call(k * 1000.0))
		var col := UITheme.ACCENT if k * 1000.0 >= red else Color(UITheme.TEXT, 0.75)
		draw_line(c + d * (r - 13.0), c + d * (r - 20.0), col, 2.0, true)
		if int(top) <= 8000 or k % 2 == 0:
			draw_string(f, c + d * (r - 32.0) + Vector2(-8, 6), str(k), HORIZONTAL_ALIGNMENT_CENTER, 16, 16, col)
	var mph: bool = SaveSystem.setting("units") == "mph"
	var v := vehicle.kmh() * (0.621371 if mph else 1.0)
	var n := UITheme.font("num")
	draw_string(n, c + Vector2(-100, 18), str(int(v)), HORIZONTAL_ALIGNMENT_CENTER, 200, 74, UITheme.TEXT)
	draw_string(f, c + Vector2(-60, 38), "mph" if mph else "km/h", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, UITheme.MUTED)
	var g := vehicle.drive_train.gear
	draw_string(n, c + Vector2(-40, 76), "R" if g < 0 else ("N" if g == 0 or not vehicle.controls_enabled else str(g)), HORIZONTAL_ALIGNMENT_CENTER, 80, 38, UITheme.ACCENT if hot else UITheme.TEXT)
