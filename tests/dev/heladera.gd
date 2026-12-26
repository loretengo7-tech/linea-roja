extends Control
## La heladera abierta con cosas adentro y una hoja con todos los productos.  xvfb-run godot ... res://tests/dev/heladera.tscn -- carpeta
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dir := OS.get_cmdline_user_args()[0]
	Life.new_game(3, {"name": "A", "surname": "V", "look": Look.default_look()}, "libre")
	Life.s.inv["fridge_x"] = []
	for e: Array in [["water", 3], ["cola", 4], ["juice", 2], ["beer", 2], ["eggs", 2], ["cheese", 1], ["bread", 1], ["sushi_set", 1], ["bento", 2], ["cake", 1], ["meat", 1], ["fish", 1], ["tomato", 3], ["lettuce", 1], ["fruit", 4], ["onigiri", 2], ["d_pasta", 1], ["ramen", 1], ["milk", 1], ["chocolate", 1], ["tomato", 1]]:
		if Life.data.items.has(e[0]):
			Life.s.inv["fridge_x"].append({"id": e[0], "n": e[1], "exp": Life.s.minutes + 3000.0})
	var v := FridgeView.new()
	v.caja = "fridge_x"
	v.size = Vector2(1000, 560)
	add_child(v)
	v.sync(true)
	for i in 8: await get_tree().process_frame
	get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 1000, 560)).save_png(dir + "/heladera0.png")
	v.toca(v._cam.unproject_position(v._cosas.values()[4][0].global_position + Vector3(0, 0.02, 0.18)))
	Life.s.inv["fridge_x"].remove_at(7)
	v.sync()
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 1000, 560)).save_png(dir + "/heladera1.png")
	v.queue_free()
	if OS.get_cmdline_user_args().size() > 1:
		get_tree().quit()
		return
	var ic := IconMaker.new()
	add_child(ic)
	var g := GridContainer.new()
	g.columns = 16
	add_child(g)
	for k: String in Life.data.items:
		var b := VBoxContainer.new()
		b.add_child(ic.rect("item", Life.data.items[k].mesh, 98))
		var t := Label.new()
		t.text = k.left(12)
		t.add_theme_font_size_override("font_size", 10)
		b.add_child(t)
		g.add_child(b)
	while ic._busy: await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir + "/productos.png")
	get_tree().quit()
