extends Node
## Fotos del menu. -- salida [pantalla] [segundos...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.apply()
	var m: Node = load("res://scenes/menu.tscn").instantiate() if ResourceLoader.exists("res://scenes/menu.tscn") else null
	add_child(m)
	if a.size() > 1 and a[1] != "main": m.screens.open(a[1])
	if a.size() > 3:
		m.noche.queue_free()
	var t := 0.0
	var k := 0
	for q: String in (a[2] if a.size() > 2 else "3").split(","):
		await get_tree().create_timer(float(q) - t).timeout
		t = float(q)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], k])
		k += 1
	print("#draws %d mem %d MB video %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), OS.get_static_memory_usage() >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20])
	get_tree().quit()
