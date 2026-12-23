extends Control
## Fondo de color y texto que cambian en cada cuadro.

func _process(_d: float) -> void:
	queue_redraw()
	if Engine.get_process_frames() in [1, 2, 3, 10, 100]:
		print("CUADRO ", Engine.get_process_frames(), " a los ", Time.get_ticks_msec(), " ms, ", RenderingServer.get_current_rendering_driver_name())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.from_hsv(fmod(Time.get_ticks_msec() / 4000.0, 1.0), 0.8, 0.9))
	for i in 12:
		draw_circle(Vector2(size.x * i / 12.0, size.y * 0.5), 40.0, Color.from_hsv(i / 12.0, 1.0, 1.0))
