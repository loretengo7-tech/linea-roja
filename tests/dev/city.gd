extends Node3D
## Uso: -- salida hora clima x,y,z x,y,z(mira) [fov]
func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var t := Time.get_ticks_msec()
	var c := CityBuilder.new()
	add_child(c)
	c.build()
	print("#city ms ", Time.get_ticks_msec() - t)
	for cls in ["res://src/world/city_sectors.gd", "res://src/world/outskirts.gd"]:
		if ResourceLoader.exists(cls):
			var n: Node3D = load(cls).new()
			add_child(n)
			n.build_now(_v(a[3]))
	var pk := {}
	for n in get_children():
		if n is CitySectors:
			for e in n.parked: n.field.add("p_"+e[0], TrafficKit.mesh(e[0]), e[1], 1, e[2])
			n.update(_v(a[3]))
	print("#total ms ", Time.get_ticks_msec() - t)
	var s := WorldSky.new()
	add_child(s)
	s.snap(float(a[1]), a[2])
	var cam := Camera3D.new()
	cam.fov = float(a[5]) if a.size() > 5 else 60.0
	cam.far = 3500
	add_child(cam)
	cam.look_at_from_position(_v(a[3]), _v(a[4]))
	for i in 14:
		s.follow(cam.global_transform, Vector3.ZERO, Vector3(cam.position.x, 0, cam.position.z))
		await get_tree().process_frame
	print("#draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prim ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
