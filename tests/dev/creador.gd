extends Node
## Creador de personaje: godot --path . res://tests/dev/creador.tscn -- salida.png sexo pestaña [conjunto pelo [accesorios [giro]]]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := 0.25
	var p := CreatorPanel.new()
	p.look = Gente.look("prota_" + a[1])
	if a.size() > 4:
		p.look.merge({"a_body": a[3], "a_de": p.look.outfit, "a_hair": a[4], "hair": 6}, true)
	if a.size() > 5:
		p.look.acc = a[5].split(",")
		giro = float(a[6]) if a.size() > 6 else 0.25
	p._tab = a[2]
	add_child(p)
	p._human.rotation.y = giro
	for i in 14:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
