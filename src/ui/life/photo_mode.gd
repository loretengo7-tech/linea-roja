class_name PhotoMode
extends Control
## Camara libre con zoom, exposicion y filtros. Guarda la imagen en la carpeta del juego.

const FILTERS := {"Normal": [1.06, 1.14, 1.0], "Vívido": [1.12, 1.45, 1.0], "Cine": [1.2, 0.85, 0.95], "Noir": [1.25, 0.0, 1.0], "Pastel": [0.88, 0.9, 1.12]}

var ui: LifeUI
var world: OpenWorld
var _cam: Camera3D
var _expo := 1.0
var _bars: Control


func begin() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam = get_viewport().get_camera_3d()
	world.cam.global_transform = _cam.global_transform
	world.cam.yaw = _cam.global_rotation.y
	world.cam.pitch = _cam.global_rotation.x
	world.cam.limit = AABB(_cam.global_position - Vector3.ONE * 25.0, Vector3.ONE * 50.0)
	world.cam.current = true
	world.cam.set_mode(WorldCamera.Mode.FREE)
	world.post.camera = world.cam
	_expo = world.sky.env.tonemap_exposure
	var m := UITheme.safe_margins(self)
	_bars = VBoxContainer.new()
	_bars.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_bars.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bars.offset_right = -m.z
	_bars.offset_left = -m.z
	_bars.offset_top = m.y
	add_child(_bars)
	var r := HBoxContainer.new()
	_bars.add_child(r)
	r.add_child(UITheme.button("Sacar foto", _shoot, true))
	r.add_child(UITheme.button("Salir", _end))
	for e: Array in [["Zoom", 15.0, 95.0, 62.0, func(v: float) -> void: world.cam.fov = v], ["Exposición", 0.4, 2.2, 1.0, func(v: float) -> void: world.sky.env.tonemap_exposure = _expo * v]]:
		var h := HBoxContainer.new()
		h.add_child(UITheme.label(e[0], 20))
		var s := HSlider.new()
		s.min_value = e[1]
		s.max_value = e[2]
		s.step = 0.01
		s.value = e[3]
		s.custom_minimum_size = Vector2(230, 40)
		s.value_changed.connect(e[4])
		h.add_child(s)
		_bars.add_child(h)
	var f := HBoxContainer.new()
	_bars.add_child(f)
	for k: String in FILTERS:
		var b := Chip.make(k, false, func() -> void:
			world.sky.env.adjustment_contrast = FILTERS[k][0]
			world.sky.env.adjustment_saturation = FILTERS[k][1]
			world.sky.env.adjustment_brightness = FILTERS[k][2], 0)
		b.add_theme_font_size_override("font_size", 19)
		f.add_child(b)


func _shoot() -> void:
	visible = false
	ui.foot.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://fotos")
	var p := "user://fotos/linea_roja_%d.png" % int(Time.get_unix_time_from_system())
	var im := get_viewport().get_texture().get_image()
	var ok := im != null and im.save_png(p) == OK
	visible = true
	ui.foot.visible = true
	AudioManager.ui("shutter", -4.0)
	Life.s.photos = int(Life.s.photos) + 1
	Life.deed.emit("photo", {})
	Life.notify("Foto guardada" if ok else "No se pudo guardar", "Carpeta fotos del juego (app Archivos)." if ok else "", "good" if ok else "bad")


func _end() -> void:
	world.sky.env.tonemap_exposure = _expo
	for k in [["adjustment_contrast", 0], ["adjustment_saturation", 1], ["adjustment_brightness", 2]]:
		world.sky.env.set(k[0], FILTERS.Normal[k[1]])
	world.cam.limit = AABB()
	world.cam.set_mode(WorldCamera.Mode.NEAR)
	world.cam.snap()
	_cam.current = true
	world.post.camera = _cam
	ui.end_photo()
	queue_free()
