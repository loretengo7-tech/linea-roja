class_name GarageStage
extends Node3D
## Estudio 3D: piso reflectante, tiras de luz y camara orbital tactil. En el estilo anime es una azotea al atardecer.

const YAW_HOME := 0.62

var visual: VehicleVisual
var car_id := ""
var free_look := false          ## solo el garaje deja girar con el dedo
var offset_x := 0.0             ## corre el auto para dejar lugar a la interfaz
var _pivot: Node3D
var _cam: Camera3D
var _dof: DepthOfField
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
	pan.energy_multiplier = 1.3
	sky.sky_material = pan
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.022, 0.024, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.12
	if Estilo.anime:
		env.background_color = Color(0.40, 0.20, 0.34)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.72, 0.62, 0.95)
		env.ambient_light_energy = 0.85
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.adjustment_contrast = 1.04
		pan.energy_multiplier = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, -40, 0)
	key.light_energy = 2.8
	key.light_color = Color(1.0, 0.96, 0.9)
	key.shadow_enabled = true
	if Estilo.anime:
		key.rotation_degrees = Vector3(-34, -52, 0)
		key.light_energy = 1.35
		key.light_color = Color(1.0, 0.80, 0.62)
	key.directional_shadow_max_distance = 16.0
	key.shadow_blur = 2.2
	add_child(key)
	if Estilo.anime:
		_build_roof()
	else:
		_build_room()
	_probe_room()
	_pivot = Node3D.new()
	add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 33.0
	_cam.near = 0.1
	_cam.far = 140.0
	add_child(_cam)
	_dof = DepthOfField.attach(_cam)
	_dof.skip_ground()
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
	lm.albedo_color = Color(1.0, 0.97, 0.92) * 9.0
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


func _probe_room() -> void:
	_probe = ReflectionProbe.new()
	_probe.size = Vector3(30, 12, 30)
	_probe.position.y = 1.2
	_probe.origin_offset = Vector3(0, 0.2, 0)
	_probe.cull_mask = 1
	_probe.interior = true
	_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe.ambient_color = Color(0.75, 0.80, 0.9)
	_probe.ambient_color_energy = 0.34
	if Estilo.anime:
		_probe.interior = false
		_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(_probe)


func _build_roof() -> void:
	var f := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26, 26)
	f.mesh = pm
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/garage_piso.gdshader")
	f.material_override = fm
	add_child(f)
	var sky := MeshInstance3D.new()
	var cy := SphereMesh.new()
	cy.radius = 60.0
	cy.height = 120.0
	cy.flip_faces = true
	sky.mesh = cy
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/garage_fondo.gdshader")
	sm.set_shader_parameter("cielo", load("res://assets/estilo/cielo_tarde.webp"))
	sky.material_override = sm
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.13, 0.10, 0.20)
	rail.roughness = 1.0
	rail.metallic_specular = 0.0
	var base := StandardMaterial3D.new()
	base.albedo_color = Color(0.46, 0.38, 0.52)
	base.roughness = 1.0
	base.metallic_specular = 0.0
	for side in 4:      # pretil y baranda de la azotea
		var t := Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
		_slab(t * Vector3(0, 0.22, -13.0), Vector3(26.3, 0.44, 0.3), side, base)
		for y: float in [0.80, 1.10]:
			_slab(t * Vector3(0, y, -13.0), Vector3(26.3, 0.045, 0.045), side, rail)
		var posts := MultiMesh.new()
		posts.transform_format = MultiMesh.TRANSFORM_3D
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.72, 0.05)
		posts.mesh = b
		posts.instance_count = 14
		for i in 14:
			posts.set_instance_transform(i, Transform3D(t.basis, t * Vector3(-13.0 + i * 2.0, 0.78, -13.0)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = posts
		mi.material_override = rail
		add_child(mi)


func _slab(at: Vector3, size: Vector3, side: int, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.rotation.y = side * PI / 2.0
	mi.material_override = m
	add_child(mi)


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
	_dof.focus(_dist + 3.2, 7.0, 0.008)
