extends Node
## Foto de la pantalla de carga. -- salida [segundos,...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var v := LoadingVeil.new()
	add_child(v)
	v.cover(false)
	var t := 0.0
	var k := 0
	for q: String in a[1].split(","):
		await get_tree().create_timer(float(q) - t).timeout
		t = float(q)
		v.progress(0.3 + k * 0.3)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], k])
		k += 1
	get_tree().quit()
