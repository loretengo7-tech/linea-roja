class_name ReplayPlayer
extends Node3D
## Repeticion cinematografica: reproduce lo grabado y alterna camaras de pista, de seguimiento y a bordo.

signal ended

var race: Node3D
var rec: RaceRecorder
var time := 0.0
var length := 0.0
var cam: Camera3D
var attr: CameraAttributesPractical
var _spin: Array[float] = []
var _shot := -1
var _shot_t := 0.0
var _shot_pos := Vector3.ZERO
var _fov := 40.0
var _look := Vector3.ZERO
var _ui: CanvasLayer
var _bar: HSlider
var _drag := false
var _player_i := 0


func setup(r: Node3D) -> void:
	race = r
	rec = r.recorder
	length = rec.duration()
	_player_i = r.cars.find(r.player)
	for c: Vehicle in r.cars:
		c.frozen = true
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		c.visual.visible = true
		_spin.append(0.0)
		c.nitro_on = false
	cam = Camera3D.new()
	cam.far = 2600.0
	cam.near = 0.1
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	attr = CameraAttributesPractical.new()
	cam.attributes = attr
	add_child(cam)
	cam.current = true
	r.post.camera = cam
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	var root := Control.new()
	root.theme = UITheme.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	var m := UITheme.safe_margins(root)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = m.x + 10
	row.offset_right = -m.z - 10
	row.offset_top = -86
	row.offset_bottom = -26
	row.add_theme_constant_override("separation", 22)
	_bar = HSlider.new()
	_bar.max_value = length
	_bar.step = 0.05
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.drag_started.connect(func() -> void: _drag = true)
	_bar.drag_ended.connect(func(_c: bool) -> void:
		_drag = false
		time = _bar.value
		_next_shot())
	row.add_child(UITheme.button("Cambiar cámara", _next_shot))
	row.add_child(_bar)
	row.add_child(UITheme.button("Salir", func() -> void: ended.emit()))
	root.add_child(row)
	_next_shot()


func finish() -> void:
	for c: Vehicle in race.cars:
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		c.frozen = false
		c.linear_velocity = -c.global_basis.z * maxf(c.speed, 0.0)
		c.angular_velocity = Vector3.ZERO
		c.reset_physics_interpolation()


func _next_shot() -> void:
	_shot = (_shot + 1) % 6
	_shot_t = 0.0
	var t: TrackData = race.track.data
	var s := RaceRecorder.sample(rec.tracks[_player_i], time)
	if s.is_empty():
		return
	var i := t.nearest(s.xf.origin)
	var ahead := t.wrap_index(i + int(clampf(s.speed * 1.9, 14.0, 110.0) / TrackData.STEP))
	var side := -1.0 if _shot % 2 == 0 else 1.0
	var kind := t.kind[ahead]
	var off := t.half_width[ahead] + (1.6 if kind == 0 else 0.4)
	_shot_pos = t.pos[ahead] + t.right[ahead] * side * minf(off, t.half_width[ahead] + maxf(t.shoulder_l[ahead] - 0.5, 0.4)) + Vector3.UP * (0.75 if _shot == 2 else (3.4 if kind != 1 else 2.6))
	_look = s.xf.origin
	_fov = 40.0


func _process(dt: float) -> void:
	if not _drag:
		time += dt
		_bar.set_value_no_signal(time)
	else:
		time = _bar.value
	if time >= length:
		time = 0.0
		_next_shot()
	_shot_t += dt
	for k in race.cars.size():
		var c: Vehicle = race.cars[k]
		var s := RaceRecorder.sample(rec.tracks[k], time)
		if s.is_empty():
			continue
		c.global_transform = s.xf
		c.speed = s.speed
		c.linear_velocity = -s.xf.basis.z * s.speed
		c.steer_angle = s.steer
		c.brake_light = s.brake
		c.nitro_active = s.nitro
		c.drive_train.rpm = s.rpm
		c.drive_train.load_factor = 0.15 if s.brake else 0.85
		c.track_index = race.track.data.nearest(s.xf.origin, c.track_index, 30)
		_spin[k] += s.speed / c.config.radius_r * dt
		for w in 4:
			c.wheels[w].slip = s.slip
			c.wheels[w].grounded = true
			c.visual.pose_wheel(w, 0.0, s.steer if w < 2 else 0.0, _spin[k])
		c.visual.set_brake(s.brake)
	_camera(dt)


func _camera(dt: float) -> void:
	var p: Vehicle = race.player
	var xf := p.global_transform
	var b := xf.basis
	var c := xf.origin + Vector3.UP * 0.55
	match _shot:
		0, 2, 4:   # Al costado de la pista con zoom
			cam.global_position = _shot_pos
			_look = _look.lerp(c, 1.0 - exp(-dt * 9.0))
			var d := _shot_pos.distance_to(c)
			_fov = lerpf(_fov, clampf(rad_to_deg(2.0 * atan(4.6 / maxf(d, 2.0))), 9.0, 62.0), 1.0 - exp(-dt * 4.0))
			cam.fov = _fov
			cam.look_at(_look + (c - _look) * 0.5)
			if _shot_t > 1.5 and d > 75.0 and (c - _shot_pos).dot(-b.z) > 0.0:
				_next_shot()
		1:   # Baja, junto a la rueda delantera
			cam.global_transform = Transform3D(Basis.looking_at((-b.z * 1.0 - b.x * -0.12).normalized(), Vector3.UP), xf * Vector3(-p.config.size.x * 0.5 - 0.42, 0.55, 0.55))
			cam.fov = 66.0
			if _shot_t > 5.0:
				_next_shot()
		3:   # Orbita lenta
			var a := _shot_t * 0.42 + 0.7
			cam.global_position = c + Vector3(sin(a), 0.22, cos(a)) * 5.6
			cam.look_at(c)
			cam.fov = 46.0
			if _shot_t > 7.0:
				_next_shot()
		5:   # Desde adelante
			var q := xf * Vector3(1.0, 0.72, -5.4)
			cam.global_position = q if _shot_t < 0.05 else cam.global_position.lerp(q, 1.0 - exp(-dt * 14.0))
			cam.look_at(c)
			cam.fov = 40.0
			if _shot_t > 5.0:
				_next_shot()
	var dist := cam.global_position.distance_to(c)
	attr.dof_blur_far_enabled = GraphicsSettings.profile.dof
	attr.dof_blur_far_distance = dist + 9.0
	attr.dof_blur_far_transition = 22.0 + dist
	attr.dof_blur_amount = 0.06
