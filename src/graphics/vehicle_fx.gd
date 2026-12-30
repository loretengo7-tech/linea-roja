class_name VehicleFX
extends Node3D
## Humo, polvo, agua, chispas y llamas de escape de un auto. Todo reservado al crear: nada se instancia en carrera.

static var _smoke_mat: ShaderMaterial
var v: Vehicle
var _smoke: Array[GPUParticles3D] = []
var _spray: GPUParticles3D
var _sparks: GPUParticles3D
var _flames: Array[MeshInstance3D] = []
var _flame_light: OmniLight3D
var _pop := 0.0
var _chapuzon: Array[GPUParticles3D] = []
var _piedras: Array[GPUParticles3D] = []
var _spark_t := 0.0
var _full := false
var _smoke_cols := {"asphalt": Color(0.82, 0.82, 0.84, 0.32), "curb": Color(0.82, 0.82, 0.84, 0.32), "sidewalk": Color(0.8, 0.8, 0.8, 0.3),
	"grass": Color(0.42, 0.36, 0.24, 0.35), "dirt": Color(0.60, 0.48, 0.34, 0.45), "sand": Color(0.86, 0.66, 0.45, 0.5)}
var _tint := 1.0


func setup(vehicle: Vehicle, is_player: bool, night: bool) -> void:
	v = vehicle
	_full = is_player
	_tint = 0.16 if night else 1.0
	var k: float = GraphicsSettings.profile.particles * (1.0 if is_player else 0.5)
	for i in 2:
		var p := _puffs(maxi(6, int(34 * k)), 0.95)
		p.position = Vector3(v.wheels[2 + i].local.x, 0.12, v.config.axle_r + 0.2)
		add_child(p)
		_smoke.append(p)
	if true:      # siempre armado: la lluvia puede empezar con el auto ya en marcha
		_spray = _puffs(maxi(8, int(46 * k)), 0.5)
		_spray.position = Vector3(0, 0.25, v.config.size.z * 0.5 - 0.1)
		var pm := _spray.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(v.config.half_track_r, 0.1, 0.2)
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 4.0
		pm.color = Color(0.72, 0.76, 0.82, 0.22) * Color(_tint, _tint, _tint, 1.0)
		add_child(_spray)
	if is_player and GraphicsSettings.level > 0:
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var ch := _lluvia_de(int(90 * k), 0.62, Color(0.80, 0.86, 0.92, 0.55), Vector2(0.022, 0.17), true)
			var cm := ch.process_material as ParticleProcessMaterial
			cm.direction = Vector3(s, 0.75, 0.25)
			cm.spread = 17.0
			cm.initial_velocity_min = 2.6
			cm.initial_velocity_max = 6.2
			ch.position = Vector3(s * v.config.half_track_r * 1.12, 0.10, v.config.axle_f)
			add_child(ch)
			_chapuzon.append(ch)
			var pi := _lluvia_de(int(26 * k), 0.75, Color(0.16, 0.135, 0.11, 1.0), Vector2(0.030, 0.026), false)
			var pm2 := pi.process_material as ParticleProcessMaterial
			pm2.direction = Vector3(0, 0.55, 1)
			pm2.spread = 24.0
			pm2.initial_velocity_min = 2.0
			pm2.initial_velocity_max = 6.5
			pm2.scale_min = 0.4
			pm2.scale_max = 1.7
			pi.position = Vector3(s * v.config.half_track_r, 0.08, v.config.axle_r + 0.15)
			add_child(pi)
			_piedras.append(pi)
	_sparks = _make_sparks(int(24 * k) + 6)
	add_child(_sparks)
	v.impact.connect(_on_impact)
	for e in v.config.exhausts:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.85)
		q.center_offset = Vector3(0, 0.42, 0)
		m.mesh = q
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/flame.gdshader")
		sm.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
		m.material_override = sm
		m.position = e
		m.rotation_degrees.x = 90.0
		m.layers = 4
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_flames.append(m)
	if is_player and GraphicsSettings.profile.lights > 0:
		_flame_light = OmniLight3D.new()
		_flame_light.position = Vector3(0, 0.5, v.config.size.z * 0.5 + 0.5)
		_flame_light.omni_range = 5.0
		_flame_light.light_color = Color(0.45, 0.6, 1.0)
		_flame_light.light_energy = 0.0
		_flame_light.visible = false
		add_child(_flame_light)
	v.drive_train.shifted.connect(func(up: bool) -> void:
		if up and v.drive_train.rpm > v.config.redline * 0.85:
			_pop = 0.13)


func _puffs(amount: int, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.amount_ratio = 1.0
	p.layers = 4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 10, 40))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.5, 1)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0, 0.9, 0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -50.0
	pm.angular_velocity_max = 50.0
	pm.scale_min = 0.75
	pm.scale_max = 1.35
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.28))
	sc.add_point(Vector2(1, 1.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.12, Color(1, 1, 1, 1.0))
	gr.add_point(0.45, Color(1, 1, 1, 0.5))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	pm.anim_offset_min = 0.0
	pm.anim_offset_max = 1.0
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	if _smoke_mat == null:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/humo.gdshader")
		m.set_shader_parameter("dibujo", preload("res://assets/textures/smoke.png"))
		m.set_shader_parameter("hojas", 2.0)
		m.render_priority = 3
		_smoke_mat = m
	q.material = _smoke_mat
	p.draw_pass_1 = q
	return p


## Gotas o piedritas que salen despedidas y caen.
static func _lluvia_de(amount: int, life: float, c: Color, tam: Vector2, estira: bool) -> GPUParticles3D:
	var p := _make_sparks(maxi(8, amount))
	p.lifetime = life
	p.explosiveness = 0.0
	var pm := p.process_material as ParticleProcessMaterial
	pm.particle_flag_align_y = estira
	pm.angle_min = 0.0 if estira else -180.0
	pm.angle_max = 0.0 if estira else 180.0
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.1 if estira else 0.9
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if estira else BaseMaterial3D.BILLBOARD_PARTICLES
	if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.draw_pass_1 = q
	return p


## Donde se junta agua: manchones fijos de unos metros, para que el chapuzon salga siempre en el mismo lugar.
static func hay_charco(p: Vector3) -> bool:
	var a := sin(p.x * 0.31 + sin(p.z * 0.17) * 2.0) * sin(p.z * 0.27 + sin(p.x * 0.13) * 2.0)
	return a > 0.45 or Riada.nivel > 0.01 and Riada.hondo(p) > 0.3


static func _make_sparks(amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 0.35
	p.local_coords = false
	p.emitting = false
	p.layers = 4
	p.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 8, 24))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, 1)
	pm.spread = 38.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(5.0, 2.4, 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	return p


func _on_impact(s: float, point: Vector3, _n: Vector3) -> void:
	if s > 2.0:
		_sparks.global_position = point
		_spark_t = 0.18


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_squared_to(v.global_position) < 90.0 * 90.0
	var sp := v.linear_velocity.length()
	for i in 2:
		var w := v.wheels[2 + i]
		var loose := w.surface in ["grass", "sand", "dirt"]
		var amt := clampf((w.slip - 0.18) * 1.7, 0.0, 1.0) * smoothstep(2.0, 7.0, sp) * (1.0 - v.wetness * 0.85)
		if loose:
			amt = maxf(amt, clampf(sp / 22.0, 0.0, 1.0) * (1.0 - v.wetness * 0.7))
		if v.drive_train.gear == 1 and sp < 7.0 and w.slip_long > 0.2:
			amt = maxf(amt, 0.7)
		var p := _smoke[i]
		p.emitting = near and w.grounded and amt > 0.06
		if p.emitting:
			p.set_instance_shader_parameter("suelo", w.contact.y)
			p.amount_ratio = lerpf(0.35, 1.0, amt)
			var c: Color = _smoke_cols[w.surface]
			c.a *= lerpf(0.35, 1.0, amt)
			(p.process_material as ParticleProcessMaterial).color = Color(c.r * _tint, c.g * _tint, c.b * _tint, c.a)
	if _spray:
		if v.wheels[2].grounded: _spray.set_instance_shader_parameter("suelo", v.wheels[2].contact.y)
		_spray.emitting = near and sp > 9.0 and v.wheels[2].grounded and v.wetness > 0.25
		_spray.amount_ratio = clampf(sp / 45.0, 0.2, 1.0)
	for i in _chapuzon.size():
		var w := v.wheels[i]
		var c := _chapuzon[i]
		var barro := v.wetness > 0.35 and sp > 3.0 and w.grounded and w.surface in ["dirt", "grass", "gravel"]      # la rueda levanta barro
		c.emitting = near and (barro or v.wetness > 0.45 and sp > 4.5 and w.grounded and w.surface in ["asphalt", "curb"] and hay_charco(w.contact))
		if c.emitting: ((c.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = Color(0.13, 0.085, 0.05, 0.85) if barro else Color(0.36, 0.30, 0.22, 0.6) if Riada.nivel > 0.01 and Riada.hondo(w.contact) > 0.3 else Color(0.80, 0.86, 0.92, 0.55)
		if c.emitting:
			c.amount_ratio = clampf(sp / 22.0, 0.25, 1.0)
			c.speed_scale = 1.0
			(c.process_material as ParticleProcessMaterial).initial_velocity_max = clampf(2.4 + sp * 0.22, 3.0, 9.0)
		var r := v.wheels[2 + i]
		_piedras[i].emitting = r.grounded and v.wetness < 0.8 and r.surface in ["dirt", "gravel", "grass", "sand"] and (absf(r.slip_long) > 0.12 or v.throttle > 0.6 and sp > 1.5 or sp > 13.0)
	_spark_t -= dt
	var scraping := v.get_contact_count() > 0 and sp > 12.0 and _spark_t > -0.4
	_sparks.emitting = near and (_spark_t > 0.0 or scraping)
	_pop -= dt
	var f := 1.0 if v.nitro_active else (0.45 if _pop > 0.0 else 0.0)
	for m in _flames:
		m.visible = f > 0.0 and near
		if m.visible:
			m.scale = Vector3(1, f * randf_range(0.85, 1.2), 1)
			m.set_instance_shader_parameter("heat", 1.0 if v.nitro_active else 0.0)
	if _flame_light:
		_flame_light.visible = f > 0.0
		_flame_light.light_energy = f * randf_range(1.6, 2.6)
		_flame_light.light_color = Color(0.45, 0.6, 1.0) if v.nitro_active else Color(1.0, 0.6, 0.25)
