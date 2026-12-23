class_name StepFX
extends Node3D
## Polvo al saltar, caer, frenar y rodar; con la calle mojada son gotas. Tres emisores que se turnan, nada mientras se camina.

var _pool: Array[CPUParticles3D] = []
var _i := 0
var _mist: StandardMaterial3D


func _ready() -> void:
	_mist = StandardMaterial3D.new()
	_mist.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mist.vertex_color_use_as_albedo = true
	_mist.albedo_texture = preload("res://assets/textures/smoke.png")
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.42
	q.material = _mist
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	for k in 3:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 9
		p.lifetime = 0.55
		p.mesh = q
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.22
		p.emission_ring_inner_radius = 0.1
		p.emission_ring_height = 0.02
		p.direction = Vector3.UP
		p.spread = 78.0
		p.gravity = Vector3(0, -0.4, 0)
		p.damping_min = 1.6
		p.damping_max = 2.4
		p.angle_max = 360.0
		p.color_ramp = ramp
		p.scale_amount_curve = grow
		p.layers = 4
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(p)
		_pool.append(p)


func puff(at: Vector3, k: float, surface: String, wet: float) -> void:
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.global_position = at + Vector3.UP * 0.05
	p.color = Color(0.75, 0.82, 0.9, 0.8) if wet > 0.4 else {"grass": Color(0.45, 0.42, 0.30), "sand": Color(0.80, 0.68, 0.48), "dirt": Color(0.55, 0.43, 0.32)}.get(surface, Color(0.68, 0.66, 0.63))
	p.initial_velocity_min = 0.7 * k
	p.initial_velocity_max = 1.9 * k
	p.scale_amount_min = 0.7 * k
	p.scale_amount_max = 1.2 * k
	p.restart()
