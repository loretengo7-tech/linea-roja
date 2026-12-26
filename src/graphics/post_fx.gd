class_name PostFX
extends CanvasLayer
## Acabado de pantalla completa: movimiento, calor, rayos de sol, nitidez, lente y grano. En calidad baja se apaga entero.

var heat := 0.0
var camera: Camera3D
var target: Node3D
var car_size := Vector3(2, 1.3, 4.6)
var suspended := false
var sun: DirectionalLight3D          ## para los rayos; nulo = sin rayos
var sun_power := 0.0
var _rect: ColorRect
var _m: ShaderMaterial
var _prev := Projection.IDENTITY
var _has_prev := false


func _init() -> void:
	layer = 0
	process_priority = 20
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = preload("res://shaders/post.gdshader")
	_m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	_rect.material = _m
	add_child(_rect)


func _process(dt: float) -> void:
	var blur := GraphicsSettings.motion_blur_enabled() and not suspended
	var hot := heat if GraphicsSettings.look > 0 and not suspended else 0.0
	var fine: bool = GraphicsSettings.profile.post and not suspended
	_rect.visible = (blur or hot > 0.0 or fine) and camera != null
	if not _rect.visible:
		_has_prev = false
		return
	var xf := camera.get_camera_transform()
	var vp := camera.get_camera_projection() * Projection(xf.affine_inverse())
	var size := _rect.size
	# Obturador de ~1/100 s sin importar los cuadros por segundo
	_m.set_shader_parameter("strength", clampf(0.010 / maxf(dt, 0.004), 0.0, 1.0) if blur and _has_prev else 0.0)
	_m.set_shader_parameter("inv_view_proj", vp.inverse())
	_m.set_shader_parameter("prev_view_proj", _prev if _has_prev else vp)
	_m.set_shader_parameter("cam", xf.origin)
	_m.set_shader_parameter("heat", hot)
	_m.set_shader_parameter("sharp", GraphicsSettings.sharpness() if fine else 0.0)
	_m.set_shader_parameter("lens", 1.0 if fine and GraphicsSettings.look > 1 else 0.0)
	_m.set_shader_parameter("vignette", 0.34 if fine else 0.0)
	var ray := Vector3.ZERO
	if fine and GraphicsSettings.look > 1 and sun and sun_power > 0.02:
		var to := xf.origin + sun.global_basis.z * 2000.0
		var facing := -xf.basis.z.dot(sun.global_basis.z)
		if facing > 0.15 and not camera.is_position_behind(to):
			var sp := camera.unproject_position(to) / size
			var off := maxf(absf(sp.x - 0.5), absf(sp.y - 0.5))
			ray = Vector3(sp.x, sp.y, sun_power * smoothstep(1.1, 0.5, off))
	_m.set_shader_parameter("shaft", ray)
	var fwd := -xf.basis.z
	var far := xf.origin + Vector3(fwd.x, 0, fwd.z).normalized() * 1000.0
	_m.set_shader_parameter("horizon", camera.unproject_position(far).y / size.y if not camera.is_position_behind(far) else -1.0)
	if target:
		_m.set_shader_parameter("ground_y", target.global_position.y)
		if not (camera is RaceCamera and (camera as RaceCamera).mode > 1 and not suspended):
			# lo que ocupa en pantalla su caja, girada como el: visto de frente o de costado tampoco se borronea
			var tr := target.get_global_transform_interpolated()
			var lo := Vector2(INF, INF)
			var hi := -lo
			for i in 8:
				var q := tr * (Vector3(0.5 if i & 1 else -0.5, 1.0 if i & 2 else 0.0, 0.5 if i & 4 else -0.5) * car_size)
				if camera.is_position_behind(q): q = xf.origin + (q - xf.origin).slide(fwd) + fwd * 0.3
				var u := camera.unproject_position(q) / size
				lo = lo.min(u)
				hi = hi.max(u)
			lo = lo.max(Vector2(-0.5, -0.5))
			hi = hi.min(Vector2(1.5, 1.5))
			var me := (hi - lo).max(Vector2(0.001, 0.001)) * 0.5
			_m.set_shader_parameter("car_rect", Vector4((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, me.x, me.y))
		else:
			_m.set_shader_parameter("car_rect", Vector4(0.5, 1.05, 0.55, 0.38))   # Vistas a bordo: capo y tablero
	_prev = vp
	_has_prev = true
