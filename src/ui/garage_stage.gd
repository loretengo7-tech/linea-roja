class_name GarageStage
extends Node3D
## Estudio 3D: piso reflectante, tiras de luz y camara orbital tactil.

const YAW_HOME := 0.62

var visual: VehicleVisual
var car_id := ""
var free_look := false          ## solo el garaje deja girar con el dedo
var offset_x := 0.0             ## corre el auto para dejar lugar a la interfaz
var _pivot: Node3D
var _cam: Camera3D
var _attr: CameraAttributesPractical
var _yaw := YAW_HOME
var _pitch := 0.13
var _dist := 6.4
var _yaw_v := 0.0
var _touches := {}
var _pinch := 0.0
var _ox := 0.0
var _idle := 0.0
var _probe: ReflectionProbe


func _ready() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = preload("res://assets/sky/ferndale_studio_04_1k.hdr")
	pan.energy_multiplier = 0.75
	sky.sky_material = pan
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.022, 0.024, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, -40, 0)
	key.light_energy = 1.5
	key.light_color = Color(1.0, 0.96, 0.9)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 16.0
	key.shadow_blur = 2.2
	add_child(key)
	_build_room()
	_pivot = Node3D.new()
	add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 33.0
	_cam.near = 0.1
	_cam.far = 80.0
	_attr = CameraAttributesPractical.new()
	_attr.dof_blur_far_enabled = GraphicsSettings.profile.dof
	_attr.dof_blur_far_distance = 9.5
	_attr.dof_blur_far_transition = 7.0
	_attr.dof_blur_amount = 0.05
	_cam.attributes = _attr
	add_child(_cam)
	_cam.current = true
	RenderingServer.global_shader_parameter_set("wetness", 0.0)


func _build_room() -> void:
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(44, 44)
	floor_m.mesh = pm
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/studio_floor.gdshader")
	fm.set_shader_parameter("nr_tex", preload("res://assets/textures/concrete_nr.png"))
	fm.set_shader_parameter("albedo_tex", preload("res://assets/textures/concrete_albedo.png"))
	floor_m.material_override = fm
	add_child(floor_m)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.10, 0.105, 0.115)
	wall_mat.albedo_texture = preload("res://assets/textures/concrete_albedo.png")
	wall_mat.uv1_scale = Vector3(6, 2, 1)
	wall_mat.roughness = 0.8
	var wall := MeshInstance3D.new()   # Cilindro que cierra el fondo
	var cy := CylinderMesh.new()
	cy.top_radius = 15.0
	cy.bottom_radius = 15.0
	cy.height = 9.0
	cy.flip_faces = true
	cy.radial_segments = 64
	cy.cap_top = false
	cy.cap_bottom = false
	wall.mesh = cy
	wall.position.y = 4.5
	wall.material_override = wall_mat
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1.0, 0.97, 0.92) * 5.0
	for i in 5:   # Tiras de techo: son las que dibujan las lineas de luz sobre la carroceria
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.06, 9.0)
		b.mesh = bm
		b.material_override = lm
		b.position = Vector3((i - 2) * 2.3, 4.6, 0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1.0, 0.16, 0.05) * 3.0
	var ln := MeshInstance3D.new()   # Linea roja a lo largo de la pared
	var tm := CylinderMesh.new()
	tm.top_radius = 14.9
	tm.bottom_radius = 14.9
	tm.height = 0.07
	tm.flip_faces = true
	tm.radial_segments = 64
	tm.cap_top = false
	tm.cap_bottom = false
	ln.mesh = tm
	ln.material_override = red
	ln.position.y = 1.5
	add_child(ln)
	_probe = ReflectionProbe.new()
	_probe.size = Vector3(30, 12, 30)
	_probe.position.y = 1.2
	_probe.origin_offset = Vector3(0, 0.2, 0)
	_probe.cull_mask = 1
	_probe.interior = true
	_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe.ambient_color = Color(0.75, 0.80, 0.9)
	_probe.ambient_color_energy = 0.16
	add_child(_probe)


func show_car(id: String) -> void:
	if car_id == id and visual:
		return
	car_id = id
	if visual:
		visual.queue_free()
	var cfg := VehicleRegistry.config(id)
	visual = VehicleVisual.new()
	_pivot.add_child(visual)
	visual.setup(cfg, SaveSystem.car_custom(id))
	visual.set_headlights(true, false)
	for g in visual._glow_sprites:
		g.visible = false
	for k in 2:
		visual.pose_wheel(k, 0.0, -0.32, 0.0)
	visual.position.z = 0.0
	visual.scale = Vector3.ONE * 0.985
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(visual, "scale", Vector3.ONE, 0.35)


func reset_view() -> void:
	_yaw = YAW_HOME
	_pitch = 0.13
	_dist = 6.4


func _unhandled_input(e: InputEvent) -> void:
	if not free_look:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
		_pinch = 0.0
	elif e is InputEventScreenDrag and _touches.has(e.index):
		_touches[e.index] = e.position
		_idle = 0.0
		if _touches.size() == 1:
			_yaw_v = -e.relative.x * 0.0052
			_yaw += _yaw_v
			_pitch = clampf(_pitch + e.relative.y * 0.0032, 0.02, 0.75)
		elif _touches.size() == 2:
			var p := _touches.values()
			var d: float = (p[0] as Vector2).distance_to(p[1])
			if _pinch > 0.0:
				_dist = clampf(_dist * _pinch / d, 3.9, 8.5)
			_pinch = d


func _process(dt: float) -> void:
	_idle += dt
	if _touches.is_empty():
		_yaw += _yaw_v
		_yaw_v *= exp(-dt * 4.0)
		if _idle > 2.5:
			_yaw += dt * 0.055
	_ox = lerpf(_ox, offset_x, 1.0 - exp(-dt * 6.0))
	var c := Vector3(0, 0.62, 0)
	var dir := Vector3(sin(_yaw + PI) * cos(_pitch), sin(_pitch), cos(_yaw + PI) * cos(_pitch))
	_cam.global_position = c + dir * _dist
	_cam.look_at(c)
	_cam.h_offset = -_ox
