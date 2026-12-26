class_name FootControls
extends Control
## Controles tactiles a pie y para lanchas o helicoptero: palanca, arrastre de camara y botones.

var world: OpenWorld
var mode := "foot"            ## foot | craft | free
var stick := Vector2.ZERO
var lift := 0.0
var pad := 0.0                ## alto ocupado abajo (catalogo de decoracion)
var _fingers: Dictionary = {}
var _tap := {}                 ## dedo -> donde apoyo, mientras no se movio
var _zones: Dictionary = {}
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _keys := {}
var _armed := false
var _knob_pad := Vector2.ZERO    ## palanca del mando
var _was_pad := false
var _hold := 0.0                 ## cuanto lleva apretado el boton de armas
var wheel: ArmsWheel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	SaveSystem.setting_changed.connect(func(k: String, _v: Variant) -> void:
		if k in ["touch_scale", "touch_alpha", "swap_sides"]:
			layout())
	layout()


func layout() -> void:
	release()
	var m := UITheme.safe_margins(self)
	var k: float = SaveSystem.setting("touch_scale")
	var swap: bool = SaveSystem.setting("swap_sides")
	var x := func(v: float) -> float: return (m.x + v) if swap else (size.x - m.z - v)
	var by := size.y - m.w - pad
	_origin = Vector2((size.x - m.z - 170 * k) if swap else (m.x + 170 * k), by - 150 * k)
	_zones = {}
	if _pasajero():
		pass
	elif mode == "foot":
		_zones = {"jump": [Vector2(x.call(78 * k), by - 88 * k), 60.0 * k], "sprint": [Vector2(x.call(212 * k), by - 74 * k), 48.0 * k], "crouch": [Vector2(x.call(74 * k), by - 214 * k), 42.0 * k]}
		if world and world.arsenal and world.insides.at == "" and mode == "foot":
			_armed = world.arsenal.out
			if _armed:
				_zones["b0"] = [Vector2(x.call(198 * k), by - 196 * k), 56.0 * k]
				_zones["weapon"] = [Vector2(x.call(74 * k), by - 312 * k), 38.0 * k]
				if world.arsenal.cur() == "poderes" or world.arsenal.gun():
					_zones["b1"] = [Vector2(x.call(180 * k), by - 316 * k), 42.0 * k]
					_zones["b2"] = [Vector2(x.call(290 * k), by - 254 * k), 36.0 * k]
				if world.arsenal.cur() == "poderes":
					_zones["b3"] = [Vector2(x.call(288 * k), by - 370 * k), 44.0 * k]
				_zones["off"] = [Vector2(x.call(74 * k), by - 400 * k), 34.0 * k]
			else:
				_zones["fist"] = [Vector2(x.call(198 * k), by - 196 * k), 56.0 * k]
				if world.arsenal.owned().size() > 1:
					_zones["weapon"] = [Vector2(x.call(74 * k), by - 312 * k), 38.0 * k]
			if _car() != null:
				_zones["car"] = [Vector2(x.call((400 if _armed else 316) * k), by - 150 * k), 46.0 * k]
	elif mode in ["craft", "free"]:
		_zones = {"up": [Vector2(x.call(84 * k), by - 214 * k), 54.0 * k], "down": [Vector2(x.call(84 * k), by - 88 * k), 54.0 * k]}
	modulate.a = clampf(float(SaveSystem.setting("touch_alpha")), 0.15, 1.0)
	queue_redraw()


func release() -> void:
	_fingers.clear()
	_tap.clear()
	_knob = Vector2.ZERO
	stick = Vector2.ZERO
	lift = 0.0
	if world and world.walker:
		world.walker.move = Vector2.ZERO
		world.walker.sprint = false


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if Pc.on and mode == "foot":
		return
	if e is InputEventScreenTouch:
		var p := _local(e.position)
		if e.pressed:
			var z := ""
			for k: String in _zones:
				if p.distance_to(_zones[k][0]) < _zones[k][1] * 1.2:
					z = k
			var decor: DecorMode = world.ui.decor
			if z == "" and decor and decor.grab(e.index, e.position):      # el dedo esta sobre el mueble elegido: lo arrastra
				get_viewport().set_input_as_handled()
				return
			_tap[e.index] = e.position
			if z == "":
				var left := p.x < size.x * 0.42
				if SaveSystem.setting("swap_sides"):
					left = p.x > size.x * 0.58
				z = "stick" if not _pasajero() and left and p.y > size.y * 0.32 and not "stick" in _fingers.values() else "look"
				if z == "stick":
					_origin = p
			_fingers[e.index] = z
			match z:
				"jump": world.walker.want_jump = true
				"crouch": world.walker.crouched = not world.walker.crouched
				"sprint": world.walker.sprint = not world.walker.sprint
				"weapon": _hold = 0.001
				"fist": world.arsenal.punch()
				"off": world.arsenal.draw(false)
				"car":
					var near: Variant = _car()
					if near != null:
						world.use_prompt(world.prompts.find(near))
				"b0", "b1", "b2", "b3": world.arsenal.press(int(z.right(1)))
			if z not in ["stick", "look"]:
				Haptics.pulse(6, 0.25)
		else:
			if world.ui.decor:
				if world.ui.decor.drop(e.index):
					get_viewport().set_input_as_handled()
					return
				if _tap.has(e.index) and _fingers.get(e.index, "") in ["stick", "look"]:      # toque corto: elige ese mueble
					world.ui.decor.tap(e.position)
			_tap.erase(e.index)
			if _fingers.get(e.index, "") == "stick":
				_knob = Vector2.ZERO
				world.walker.sprint = false
			elif _fingers.get(e.index, "") == "weapon":
				if wheel and wheel.visible:
					wheel.pick()
				else:
					world.arsenal.draw(not world.arsenal.out)
				_hold = 0.0
			elif _fingers.get(e.index, "") == "fist":
				world.arsenal.release(0)
			elif _fingers.get(e.index, "").begins_with("b"):
				world.arsenal.release(int(_fingers[e.index].right(1)))
			_fingers.erase(e.index)
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif e is InputEventScreenDrag and world.ui.decor and world.ui.decor.drag(e.index, e.position):
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and _fingers.has(e.index):
		if _tap.has(e.index) and e.position.distance_to(_tap[e.index]) > 16.0:
			_tap.erase(e.index)
		if _fingers[e.index] == "stick":
			_knob = (_local(e.position) - _origin).limit_length(92.0) / 92.0
			queue_redraw()
		elif _fingers[e.index] == "weapon":
			if wheel and wheel.visible:
				wheel.point(_local(e.position) - size * 0.5)
		elif _fingers[e.index] in ["look", "b0", "b1"]:      # con el dedo en disparar tambien se apunta
			world.cam.drag(e.relative)
		get_viewport().set_input_as_handled()


func _local(p: Vector2) -> Vector2: return get_global_transform_with_canvas().affine_inverse() * p


func _process(dt: float) -> void:
	if world == null or not is_visible_in_tree():
		if wheel and wheel.visible:
			wheel.visible = false
		return
	if _hold > 0.0:
		_hold += dt / maxf(Engine.time_scale, 0.01)
		if _hold > 0.28 and wheel and not wheel.visible:
			wheel.open()
			Haptics.pulse(12, 0.4)
	if mode == "foot" and world.arsenal and _look_of() != _shown:
		_shown = _look_of()
		if "stick" in _fingers.values() or not _fingers.is_empty():      # cambiar los botones sin soltar los dedos apoyados
			var f := _fingers.duplicate()
			var kn := _knob
			var og := _origin
			layout()
			_fingers = f
			_knob = kn
			_origin = og
		else:
			layout()
	if mode == "foot" and _armed:
		queue_redraw()
	var k := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if k == Vector2.ZERO and not Input.get_connected_joypads().is_empty():
		_knob_pad = Pc._axis(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		if mode == "foot" and _knob_pad == Vector2.ZERO and _was_pad:
			world.walker.sprint = false
		_was_pad = _knob_pad != Vector2.ZERO
	stick = k.limit_length(1.0) if k != Vector2.ZERO else _knob_pad if _knob_pad != Vector2.ZERO else (_knob if _knob.length() > 0.14 else Vector2.ZERO)
	var on := _fingers.values()
	lift = float("up" in on or Input.is_physical_key_pressed(KEY_SPACE)) - float("down" in on or Input.is_physical_key_pressed(KEY_CTRL))
	match mode:
		"foot":
			world.walker.move = Vector2(stick.x, -stick.y)      # en pantalla arriba es -y; para el personaje, adelante es +y
			if k != Vector2.ZERO:
				world.walker.sprint = Input.is_physical_key_pressed(KEY_SHIFT)
		"craft": world.craft.input = Vector3(stick.x, lift, -stick.y)
		"free": world.cam.free_move = Vector3(stick.x, lift, -stick.y)


## Lo que cambia los botones de armas.
var _shown := ""
func _look_of() -> String: return "%s/%s/%s/%s" % [world.arsenal.out, world.arsenal.cur(), world.insides.at == "", world.powers.kit()] + ("car" if _car() != null else "") + ("viaja" if _pasajero() else "")


## De pasajero en taxi, tren o avion: no hay nada que manejar, solo se mira.
func _pasajero() -> bool: return mode == "foot" and world != null and world.ride != null and world.ride.on


## Hay un auto ajeno al alcance: el aviso para robarlo.
func _car() -> Variant:
	if world.insides.at != "":
		return null
	for e: Dictionary in world.prompts:
		if e.act == "steal_car":
			return e
	return null


func _label(c: Vector2, r: float, s: String) -> void:
	var f := get_theme_default_font()
	var n := maxi(13, int(r * 0.34))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, n).x
	draw_string_outline(f, c + Vector2(-w * 0.5, r + n * 0.9), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(0, 0, 0, 0.65))
	draw_string(f, c + Vector2(-w * 0.5, r + n * 0.9), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(1, 1, 1, 0.95))


func _draw() -> void:
	if Pc.on or _pasajero():
		return
	var ink := Color(1, 1, 1, 0.9)
	draw_circle(_origin, 92, Color(0.04, 0.05, 0.06, 0.32))
	draw_arc(_origin, 92, 0, TAU, 56, Color(1, 1, 1, 0.35), 2.0, true)
	draw_circle(_origin + _knob * 92.0, 38, Color(1, 1, 1, 0.55 if _knob == Vector2.ZERO else 0.85))
	var on := _fingers.values()
	for k: String in _zones:
		var c: Vector2 = _zones[k][0]
		var r: float = _zones[k][1]
		var act: bool = k in on or (k == "sprint" and world and world.walker and world.walker.sprint) or (k == "crouch" and world and world.walker and world.walker.crouched)
		draw_circle(c, r, UITheme.ACCENT if act else Color(0.04, 0.05, 0.06, 0.42))
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.0, true)
		var s := r * 0.42
		match k:
			"fist":
				ArmsWheel.fist(self, c, r * 0.52, ink)
				_label(c, r, "Pegar")
			"off":
				for d: float in [-1.0, 1.0]:
					draw_line(c + Vector2(-0.8, -0.8 * d) * s, c + Vector2(0.8, 0.8 * d) * s, ink, 5.0, true)
				_label(c, r, "Apagar" if world.arsenal.cur() == "poderes" else "Guardar")
			"car":
				ArmsWheel.car(self, c, r * 0.5, UITheme.ACCENT if not act else ink)
				_label(c, r, "Robar")
			"weapon":
				var row: int = Arsenal.LIST[world.arsenal.cur()].row
				if row >= 0:
					var w := r * 1.5
					draw_texture_rect_region(ArmsWheel.sheet(), Rect2(c - Vector2(w, w * 0.5) * 0.5, Vector2(w, w * 0.5)), Rect2(0, row * 128, 256, 128))
				elif world.arsenal.cur() == "poderes":
					draw_colored_polygon(HeatHud.star(c, r * 0.55), world.powers.color())
				else:
					ArmsWheel.fist(self, c, r * 0.5, ink)
			"b3":
				var full := world.powers.ult >= 100.0
				var cc := world.powers.color()
				draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * world.powers.ult / 100.0, 40, cc, 5.0, true)
				if full:
					draw_arc(c, r + 5.0 + sin(Time.get_ticks_msec() * 0.008) * 3.0, 0, TAU, 40, Color(cc, 0.6), 3.0, true)
				for i in 8:
					var a := i * TAU / 8.0
					var l := r * (0.62 if i % 2 == 0 else 0.36)
					var v := Vector2(cos(a), sin(a))
					var n := Vector2(-v.y, v.x) * r * 0.10
					draw_colored_polygon(PackedVector2Array([c - n, c + v * l, c + n]), cc if full else Color(1, 1, 1, 0.35))
			"b0", "b1", "b2":
				if world.arsenal.cur() == "poderes" and world.powers.kit() != "":
					var i := int(k.right(1))
					var pw: Array = Powers.KITS[world.powers.kit()].p[i]
					var ready: bool = world.powers.wait[i] <= 0.0 and world.powers.mana >= float(pw[2])
					if world.powers.active(i):      # prendido: el mismo boton lo apaga
						draw_circle(c, r, Color(world.powers.color(), 0.55))
						_label(c, r, "Apagar")
					ArmsWheel.sign(self, pw[0], c, s, world.powers.color() if ready else Color(1, 1, 1, 0.35))
					if world.powers.wait[i] > 0.0:
						draw_arc(c, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - world.powers.wait[i] / float(pw[3])), 40, world.powers.color(), 5.0, true)
				elif k == "b1":
					draw_arc(c, s, 0, TAU, 32, ink, 3.5, true)
					for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
						draw_line(c + d * s * 0.5, c + d * s * 1.45, ink, 3.5, true)
				elif k == "b2":
					draw_arc(c, s, -PI * 0.3, PI * 1.35, 28, ink, 4.0, true)
					draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s * 1.3), c + Vector2(s * 1.0, -s * 0.75), c + Vector2(s * 0.15, -s * 0.35)]), ink)
				elif world.arsenal.gun():
					for q in 3:
						var o := c + Vector2((q - 1) * s * 0.72, 0)
						draw_rect(Rect2(o + Vector2(-s * 0.22, -s * 0.2), Vector2(s * 0.44, s * 0.95)), ink)
						draw_circle(o + Vector2(0, -s * 0.25), s * 0.22, ink)
				else:
					ArmsWheel.fist(self, c, r * 0.5, ink)
			"jump", "up": _chev(c, s, -1.0, ink)
			"down", "crouch": _chev(c, s, 1.0, ink)
			"sprint":
				for q in [-0.55, 0.35]:
					draw_polyline(PackedVector2Array([c + Vector2(q - 0.3, -0.8) * s, c + Vector2(q + 0.5, 0) * s, c + Vector2(q - 0.3, 0.8) * s]), ink, 5.0, true)


func _chev(c: Vector2, s: float, d: float, ink: Color) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.45 * d), c + Vector2(0, s * 0.55 * d), c + Vector2(s, -s * 0.45 * d)]), ink, 5.0, true)
	if d > 0:
		draw_line(c + Vector2(-s, s * 0.95), c + Vector2(s, s * 0.95), ink, 5.0, true)
