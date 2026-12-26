class_name PowerCut
extends CanvasLayer
## Toma cinematografica de la tecnica definitiva: plano del cuerpo juntando energia, primer plano de la cara con los ojos encendidos
## y el nombre de la tecnica, y vuelta al juego justo cuando sale. Usa al personaje de verdad, con lo que lleva puesto.

signal done
const BODY := 0.70
const FACE := 0.85

var world: OpenWorld
var on := false
var _cam := Camera3D.new()
var _back := MeshInstance3D.new()
var _bm := ShaderMaterial.new()
var _luz := OmniLight3D.new()                   ## la cara se ve clara aunque sea de noche
var _ui := Control.new()
var _t := 0.0
var _shot := -1
var _c := Color.WHITE
var _name := ""
var _jp := ""
var _anim := ""
var _head := -1
var _prev: Camera3D
var _side := 1.0
var _font_jp: Font


func setup(w: OpenWorld) -> void:
	world = w
	layer = 30
	process_priority = 40
	visible = false
	_font_jp = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	w.add_child(_cam)
	_cam.near = 0.04
	_cam.cull_mask = 0xFFFFF
	var q := QuadMesh.new()
	q.size = Vector2(6.4, 3.8)
	_back.mesh = q
	_bm.shader = preload("res://shaders/tecnica_fondo.gdshader")
	_back.material_override = _bm
	_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_back.visible = false
	_cam.add_child(_back)
	_back.position = Vector3(0, 0, -2.6)
	_luz.omni_range = 2.2
	_luz.omni_attenuation = 0.6
	_luz.shadow_enabled = false
	_luz.light_energy = 1.9
	_luz.light_color = Color(1.0, 0.97, 0.94)
	_luz.position = Vector3(0.45, 0.35, 0.1)
	_luz.visible = false
	_cam.add_child(_luz)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.draw.connect(_draw_ui)
	_ui.gui_input.connect(func(e: InputEvent) -> void:      # un toque la corta
		if on and _t > 0.25 and (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			_t = BODY + FACE)
	add_child(_ui)


func play(title: String, jp: String, c: Color, anim: String) -> void:
	_c = c
	_name = title
	_jp = jp
	_anim = anim
	_t = 0.0
	_shot = -1
	on = true
	visible = true
	_side = 1.0 if randf() < 0.5 else -1.0
	var w := world.walker
	w.locked = true
	world.ui.visible = false      # nada encima de la cara
	w.velocity = Vector3.ZERO
	w.human.visible = true
	_head = w.human.skeleton.find_bone("Bip01 Head")
	_prev = get_viewport().get_camera_3d()
	_bm.set_shader_parameter("color", c)
	AudioManager.at(world, "magia_carga", w.global_position, 4.0, 0.75, 60.0)
	_step()
	_cam.make_current()


func _process(dt: float) -> void:
	if not on:
		return
	_t += dt / maxf(Engine.time_scale, 0.01)
	if _t >= BODY + FACE or world.walker.mode != Walker.Mode.FOOT:
		_end()
		return
	_step()
	_ui.queue_redraw()


func _end() -> void:
	on = false
	visible = false
	_back.visible = false
	_luz.visible = false
	_eyes(0.0)
	world.walker.locked = false
	world.ui.visible = true
	world.walker.human.visible = not world.walker.first_person
	if is_instance_valid(_prev):
		_prev.make_current()
	done.emit()


func _step() -> void:
	var w := world.walker
	var h := w.human
	var fw := Vector3(-sin(w.facing), 0, -cos(w.facing))
	var r := Vector3(-fw.z, 0, fw.x)
	var base := w.get_global_transform_interpolated().origin
	var s := 0 if _t < BODY else 1
	if s != _shot:
		_shot = s
		if s == 0:
			h.play(_anim)
			h.anim.speed_scale = 1.0
			world.fx.ring(base + Vector3.UP * 0.1, 2.6, _c, 0.7)
			world.fx.stars(base + Vector3.UP * 0.8, 1.6, _c)
		else:
			AudioManager.at(world, "espada_saca", base, 2.0, 1.25)
			world.fx.stars(base + Vector3.UP * 1.0, 1.6, _c)
	if s == 0:      # desde abajo, girando hacia el frente
		var k := smoothstep(0.0, 1.0, _t / BODY)
		var a := lerpf(1.15, 0.55, k) * _side
		var d := lerpf(2.9, 2.2, k)
		var at := base + fw * cos(a) * d + r * sin(a) * d + Vector3.UP * lerpf(0.35, 0.75, k)
		_look(at, base + Vector3.UP * lerpf(0.95, 1.15, k), 44.0, -0.10 * _side * k)
		_back.visible = false
		_luz.visible = false
		if Engine.get_process_frames() % 5 == 0:
			world.fx.sparks(base + Vector3(randf() - 0.5, 0.1, randf() - 0.5), 1.3, _c)
	else:
		var k := (_t - BODY) / FACE
		var e := eyes_at()
		var a := lerpf(0.42, 0.34, k) * _side
		var d := lerpf(0.78, 0.66, 1.0 - pow(1.0 - k, 3.0))
		var f := _facing()
		var rr := Vector3(-f.z, 0, f.x).normalized()
		_look(e + (f * cos(a) + rr * sin(a)) * d + Vector3.UP * -0.03, e + rr * 0.05 * _side + Vector3.DOWN * 0.012, 30.0, 0.07 * _side)
		_back.visible = true
		_luz.visible = true
		_bm.set_shader_parameter("t", _t)
		_bm.set_shader_parameter("at", Vector2(0.5 - 0.06 * _side, 0.45))
		_eyes(smoothstep(0.12, 0.35, k))


func _facing() -> Vector3:
	var sk := world.walker.human.skeleton
	var b := sk.global_transform.basis * sk.get_bone_global_pose(_head).basis * sk.get_bone_global_rest(_head).basis.inverse()
	var f := (b * Vector3(0, 0, 1)).normalized()
	f.y = clampf(f.y, -0.25, 0.25)
	return f.normalized()


## Punto entre los ojos.
func eyes_at() -> Vector3:
	var h := world.walker.human
	var p := h.skeleton.global_transform * h.skeleton.get_bone_global_pose(_head)
	return p.origin + p.basis.x.normalized() * 0.075 * float(h.look.get("height", 1.0)) + _facing() * 0.06


func _look(at: Vector3, to: Vector3, fov: float, roll: float) -> void:
	_cam.global_position = at
	_cam.look_at(to, Vector3.UP)
	_cam.rotate_object_local(Vector3.BACK, roll)
	_cam.fov = fov


func _eyes(k: float) -> void:
	world.walker.human.eyes_lit(Color(_c, k))


func _draw_ui() -> void:
	var z := _ui.size
	var u := z.y / 720.0
	var bar := 74.0 * u * smoothstep(0.0, 0.18, _t)
	_ui.draw_rect(Rect2(0, 0, z.x, bar), Color.BLACK)
	_ui.draw_rect(Rect2(0, z.y - bar, z.x, bar), Color.BLACK)
	if _shot < 1:
		_ui.draw_rect(Rect2(Vector2.ZERO, z), Color(1, 1, 1, smoothstep(0.12, 0.0, _t) * 0.8))
		return
	var k := (_t - BODY) / FACE
	# destello en el ojo
	var p := _cam.unproject_position(eyes_at() + _cam.global_basis.x * 0.031 * -_side)
	var g := sin(clampf((k - 0.15) / 0.45, 0.0, 1.0) * PI)
	if g > 0.01:
		for q: Array in [[Vector2.RIGHT, 170.0, 3.4], [Vector2.DOWN, 80.0, 3.0]]:
			var v: Vector2 = q[0]
			var n := Vector2(-v.y, v.x) * float(q[2]) * u
			var l: Vector2 = v * float(q[1]) * u * g
			_ui.draw_colored_polygon(PackedVector2Array([p - l, p + n, p + l, p - n]), Color(_c.lerp(Color.WHITE, 0.7), g))
	# nombre: entra de costado sobre una franja inclinada
	var e := 1.0 - pow(1.0 - clampf(k / 0.22, 0.0, 1.0), 3.0)
	var left := _side < 0.0
	var y := z.y * 0.70
	var x := lerpf(-z.x * 0.6 if left else z.x * 1.6, 0.0, e)
	_ui.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 62 * u), Vector2(x + z.x, y - 98 * u), Vector2(x + z.x, y + 26 * u), Vector2(x, y + 62 * u)]), Color(0.02, 0.02, 0.04, 0.82))
	_ui.draw_line(Vector2(x, y - 62 * u), Vector2(x + z.x, y - 98 * u), _c, 4.0 * u, true)
	_ui.draw_line(Vector2(x, y + 62 * u), Vector2(x + z.x, y + 26 * u), _c, 4.0 * u, true)
	var al := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
	var ox := x + 90.0 * u * (1.0 if left else -1.0) + k * 26.0 * u * (1.0 if left else -1.0)
	_ui.draw_set_transform(Vector2(ox, y), -0.022)
	_ui.draw_string(_font_jp, Vector2(0, 4 * u), _jp, al, z.x, int(62 * u), Color.WHITE)
	_ui.draw_string(UITheme.font("num"), Vector2(0, 40 * u), _name.to_upper(), al, z.x, int(28 * u), _c.lerp(Color.WHITE, 0.35))
	_ui.draw_set_transform(Vector2.ZERO)
	_ui.draw_rect(Rect2(Vector2.ZERO, z), Color(1, 1, 1, smoothstep(0.10, 0.0, k) * 0.9 + smoothstep(0.90, 1.0, k)))
