extends Node
## Cuadros de una coreografia. -- carpeta cual [cada cuantos cuadros] [cuerpo] [giro en grados]      Con --fixed-fps 60.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GraphicsSettings.level = 3
	var e := Ensayo.new()
	add_child(e)
	if a.size() > 3 and a[3] == "cuerpo": e.cerca = false; e._k = 1.0
	if a.size() > 4: e._giro = deg_to_rad(float(a[4]))
	seed(4)
	RenderingServer.render_loop_enabled = false      # exige --fixed-fps
	for i in 70: await get_tree().process_frame
	var cada := int(a[2]) if a.size() > 2 else 2
	if Rostro.ANIMOS.has(a[1]): e.animo(a[1])
	else: e.hacer(a[1])
	var ac := Actua.en(e.akari)
	var n := 0
	for i in 360:
		var foto := i % cada == 0
		RenderingServer.render_loop_enabled = foto
		await get_tree().process_frame
		if foto:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [a[0], n], 0.93)
			n += 1
			if cada > 3: print("%d %.2f" % [n - 1, ac.seg])
	get_tree().quit()
