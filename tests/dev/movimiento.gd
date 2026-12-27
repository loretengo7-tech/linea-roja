extends Node3D
## Fotos reproducibles de la misma pose y fase. -- directorio caso
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("7a93b5")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("c8d4f0")
	w.environment.ambient_light_energy = 0.7
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	add_child(l)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 30.0
	seed(135)
	var caso := a[1]
	var h := Human.create(StoryRun.look_of("akari").duplicate(true), true)
	add_child(h)
	var v := Vuelo.en(h)
	if v:
		v._t = 2.0
		print("Prendas ", v._g.size())
	var gesto := {"salto":"jump_run","vertical":"jump_up","viento":"a_run","choque":"drive"}[caso] as String
	h.play(gesto, 0.0, 0.0)
	h.anim.seek(0.305 if caso != "viento" else 0.12, true)
	var punto := Vector3(0, 1.0, 0)
	var ojo := Vector3(3.37, 0.20, -2.1)
	if caso == "choque":
		punto.y = 1.08
		ojo = Vector3(2.3, 0.12, -1.15)
	if caso == "viento":
		ojo = Vector3(3.27, 0.15, -1.3)
		punto.y = 1.14
		v.viento = Vector3(3, 0, -4)

	for i in (32 if caso == "viento" else 12):
		if caso == "viento": h.position.z += 0.095
		if caso == "choque" and i == 5 and h.has_method("impacto"):
			h.call("impacto", Vector3(0.4, 0.0, 1.0), 12.0)
		c.look_at_from_position(h.position + punto + ojo, h.position + punto)
		await get_tree().process_frame
	print("Pose ",h.current)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0]+"/"+caso+".png")
	get_tree().quit()
