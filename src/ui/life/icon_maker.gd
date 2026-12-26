class_name IconMaker
extends SubViewport
## Fotografia los modelos del juego para usarlos como iconos de tiendas e inventario.

var _cache: Dictionary = {}
var _wait: Array = []
var _busy := false
var _mi: MeshInstance3D
var _cam: Camera3D


func _ready() -> void:
	size = Vector2i(160, 160)
	own_world_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_4X
	_mi = MeshInstance3D.new()
	add_child(_mi)
	_cam = Camera3D.new()
	_cam.fov = 26.0
	add_child(_cam)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.075, 0.082, 0.092)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	_cam.environment = e
	for r in [[Vector3(-45, 35, 0), 0.95, Color(1, 0.95, 0.88)], [Vector3(-15, -140, 0), 0.35, Color(1.0, 0.7, 0.55)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = r[0]
		l.light_energy = r[1]
		l.light_color = r[2]
		add_child(l)


## `kind`: item, furn, craft o car.
func rect(kind: String, id: String, px := 72.0) -> TextureRect:
	var t := TextureRect.new()
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := kind + "|" + id
	if _cache.has(k):
		t.texture = _cache[k]
	else:
		_wait.append([k, t])
		_run()
	return t


func _run() -> void:
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while not _wait.is_empty():
		var w: Array = _wait.pop_front()
		if not is_instance_valid(w[1]):
			continue
		if not _cache.has(w[0]):
			var kind: String = w[0].get_slice("|", 0)
			var id: String = w[0].get_slice("|", 1)
			_mi.mesh = {"item": Models.item, "furn": Models.furn, "craft": Models.craft, "car": TrafficKit.mesh}[kind].call(id)
			if _mi.mesh == null:
				continue
			var a := _mi.mesh.get_aabb()
			var c := a.get_center()
			var r := maxf(a.size.length() * 0.5, 0.02)
			var d := Vector3(0.55, 0.42, 1.0).normalized()
			_cam.near = r * 0.2
			_cam.far = r * 12.0
			_cam.look_at_from_position(c + d * r * 4.5, c)
			if _cache.is_empty():          # el primer cuadro del visor sale vacio
				render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
			render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			_cache[w[0]] = ImageTexture.create_from_image(get_texture().get_image())
		if is_instance_valid(w[1]):
			w[1].texture = _cache[w[0]]
	_busy = false
