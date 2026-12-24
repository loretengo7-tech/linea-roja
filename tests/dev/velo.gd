extends Node
## Capturas de la pantalla de carga: -- carpeta "0,2,7"   (cuadros a mostrar)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for k: String in a[1].split(","):
		Cinema._at = int(k)
		var v := LoadingVeil.new()
		get_tree().root.add_child.call_deferred(v)
		await get_tree().process_frame
		await v.cover(false)
		v.progress(0.62)
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/velo_%s.png" % [a[0], k])
		v.free()
	get_tree().quit()
