class_name DecorMode
extends Control
## Decoracion: camara libre dentro de la casa, catalogo, arrastre sobre el piso, giro, color, venta y guardado.

var ui: LifeUI
var world: OpenWorld
var it: Interior
var pid := ""
var sel: Node3D
var fresh := false              ## el seleccionado todavia no se pago
var grid := true
var _old := {}
var _bar: HBoxContainer
var _cat: HBoxContainer
var _name: Label
var _group := "Living"
var _drag := -1
var _ghost_ok := true
var _box: MeshInstance3D
var _was := 0


func begin() -> bool:
	it = world.insides.current()
	pid = world.insides.at
	if it == null or not Life.estate.has_key(pid):
		Life.notify("Entrá a una propiedad tuya", "Solo podés decorar tu casa.", "warn")
		return false
	if not Life.duo.allowed(pid, "decor"):
		Life.notify("Falta permiso para decorar", "%s te lo da desde el teléfono, app Juntos." % Life.duo.d().name, "warn")
		return false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_was = world.cam.mode
	world.cam.set_mode(WorldCamera.Mode.FREE)
	world.cam.free_pos = world.walker.global_position + Vector3.UP * 1.9
	world.cam.pitch = -0.55
	world.cam.free_speed = 3.4
	var h: float = it.plan.h
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for r: Array in it.plan.rooms:
		lo = lo.min(it.world(r[0], 0.4, r[1]).min(it.world(r[0] + r[2], 0.4, r[1] + r[3])))
		hi = hi.max(it.world(r[0], h, r[1]).max(it.world(r[0] + r[2], h, r[1] + r[3])))
	world.cam.limit = AABB(lo, hi - lo + Vector3(0, 0.6 if h < 3.5 else -0.3, 0))
	world.walker.human.visible = false
	var m := UITheme.safe_margins(self)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = m.x
	top.offset_right = -m.z
	top.offset_top = m.y
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	_name = UITheme.label("Tocá un mueble para moverlo o elegí uno del catálogo.", 22)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_name.add_theme_constant_override("outline_size", 8)
	top.add_child(_name)
	top.add_child(UITheme.button("Paredes", _walls))
	top.add_child(UITheme.button("Listo", finish, true))
	_bar = HBoxContainer.new()
	_bar.position = Vector2(m.x, m.y + 78)
	_bar.add_theme_constant_override("separation", 8)
	add_child(_bar)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.9), 0, 0, UITheme.LINE, Vector2(m.x, 8)))
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)
	_cat = HBoxContainer.new()
	p.add_child(_cat)
	_catalog()
	_box = MeshInstance3D.new()
	_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_box)
	return true


func _catalog() -> void:
	for c in _cat.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cat.add_child(v)
	var cats := {}
	for f: Dictionary in Life.data.furniture.values():
		cats[f.cat] = true
	var tabs := _strip(v, 50)
	for c: String in cats:
		tabs.add_child(_chip(c, c == _group, func() -> void:
			_group = c
			_catalog()))
	var row := _strip(v, 128)
	for id: String in Life.data.furniture:
		var f: Dictionary = Life.data.furniture[id]
		if f.cat != _group:
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(132, 124)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(_add.bind(id))
		var q := VBoxContainer.new()
		q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.alignment = BoxContainer.ALIGNMENT_CENTER
		q.add_theme_constant_override("separation", -2)
		b.add_child(q)
		var i := ui.icons.rect("furn", id, 66)
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		q.add_child(i)
		for t: Array in [[f.name, UITheme.TEXT], [Life.money(f.price), UITheme.GOOD]]:
			var l := UITheme.label(t[0], 16, t[1])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			q.add_child(l)
		row.add_child(b)


func _strip(v: Container, h: float) -> HBoxContainer:
	var s := ScrollContainer.new()
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.custom_minimum_size.y = h
	s.scroll_deadzone = 12
	v.add_child(s)
	var b := HBoxContainer.new()
	s.add_child(b)
	return b


func _chip(t: String, on: bool, f: Callable) -> Button:
	var b := Chip.make(t, on, f, 0)
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", 19)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b


## Punto del piso bajo el dedo.
func _floor_at(q: Vector2, y := 0.0) -> Vector3:
	var c := world.cam
	var o := c.project_ray_origin(q)
	var d := c.project_ray_normal(q)
	var h := it.global_position.y + y
	if d.y > -0.02:
		return Vector3.INF
	var p := o + d * ((h - o.y) / d.y)
	return it.global_transform.affine_inverse() * p


func _add(id: String) -> void:
	_cancel_fresh()
	var p := _floor_at(size * Vector2(0.5, 0.5))
	if not p.is_finite() or not _room(p):
		p = it.to_local(world.walker.global_position)
	var f := {"id": id, "x": p.x, "z": p.z, "rot": 0.0, "y": _height_of(id), "tint": "", "bought": true}
	var n := it.add_piece(f)
	fresh = true
	_select(n)


func _height_of(id: String) -> float:
	var a := Models.furn(id).get_aabb()
	return 0.75 if a.size.y < 0.62 and id in ["lamp_table", "microwave", "coffee_machine", "plant_small", "vase", "speaker", "smart_hub"] and a.position.y < 0.1 else 0.0


func _select(n: Node3D) -> void:
	sel = n
	_old = (n.get_meta("rec") as Dictionary).duplicate() if n else {}
	for c in _bar.get_children():
		c.queue_free()
	if n == null:
		_name.text = "Tocá un mueble para moverlo o elegí uno del catálogo."
		_box.visible = false
		return
	var f: Dictionary = n.get_meta("rec")
	var info: Dictionary = Life.data.furniture.get(f.id, {"name": f.id, "price": 0})
	_name.text = info.name + ("  ·  " + Life.money(info.price) if fresh else "")
	for e: Array in [["Colocar" + (" y pagar" if fresh else ""), _confirm], ["↺", _turn.bind(1)], ["↻", _turn.bind(-1)], ["Subir", _lift.bind(0.1)], ["Bajar", _lift.bind(-0.1)], ["Grilla: " + ("sí" if grid else "no"), func() -> void:
		grid = not grid
		_select_keep()], ["Color", _color], ["Cancelar", _cancel]]:
		_bar.add_child(_chip(e[0], e[0].begins_with("Colocar"), e[1]))
	if not fresh:
		_bar.add_child(_chip("Vender " + Life.money(float(info.price) * 0.45), false, _sell))
	_update_box()


func _select_keep() -> void:
	var o := _old
	_select(sel)
	_old = o


func _place() -> void:
	sel.transform = Interior.xf_of(sel.get_meta("rec"))
	if not fresh:
		world.net.duo.piece(pid, sel.get_meta("rec"), true)
	_update_box()


func _turn(d: int) -> void:
	var f: Dictionary = sel.get_meta("rec")
	f.rot = fposmod(float(f.rot) + d * (45.0 if grid else 15.0), 360.0)
	_place()


func _lift(d: float) -> void:
	var f: Dictionary = sel.get_meta("rec")
	f.y = clampf(snappedf(float(f.y) + d, 0.05), 0.0, float(it.plan.h) - 0.3)
	_place()


func _room(p: Vector3) -> bool:
	for r: Array in it.plan.rooms:
		if p.x > r[0] and p.x < r[0] + r[2] and p.z > r[1] and p.z < r[1] + r[3]:
			return true
	return false


static func _rect(f: Dictionary) -> AABB:
	return Interior.xf_of(f) * Models.furn(f.id).get_aabb()


## Entra en un ambiente y no se encima con otro mueble.
func _fits() -> bool:
	var f: Dictionary = sel.get_meta("rec")
	var a := _rect(f)
	for q in [a.position, a.end, Vector3(a.position.x, 0, a.end.z), Vector3(a.end.x, 0, a.position.z)]:
		if not _room(q.lerp(a.get_center(), 0.06)):
			return false
	if f.id.begins_with("rug") or f.id.begins_with("lamp_ceiling"):
		return true
	var b := a.grow(-0.04)
	for n: Node3D in it.furniture:
		if n == sel or not is_instance_valid(n):
			continue
		var o: Dictionary = n.get_meta("rec")
		if String(o.id).begins_with("rug") or not Life.data.furniture.has(o.id):
			continue
		if _rect(o).intersects(b):
			return false
	return true


func _update_box() -> void:
	_ghost_ok = _fits()
	var a := Models.furn(sel.get_meta("rec").id).get_aabb()
	var m := BoxMesh.new()
	m.size = a.size + Vector3.ONE * 0.05
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.3, 1, 0.5, 0.22) if _ghost_ok else Color(1, 0.2, 0.15, 0.35)
	m.material = mat
	_box.mesh = m
	_box.visible = true
	_box.global_transform = sel.global_transform * Transform3D(Basis.IDENTITY, a.get_center())


func _confirm() -> void:
	if not _ghost_ok:
		Life.notify("No entra ahí", "Se superpone con otro mueble o con la pared.", "bad")
		return
	var f: Dictionary = sel.get_meta("rec")
	if fresh:
		if not Life.bank.pay(Life.data.furniture[f.id].price, "Mueble: " + Life.data.furniture[f.id].name):
			return
		it.records.append(f)
		fresh = false
		Life.deed.emit("furnish", {"id": f.id})
		Life.gain("style", 5.0)
	AudioManager.ui("ui_tap", -4.0)
	world.net.duo.piece(pid, f)
	_save()
	_select(null)


func _save() -> void:
	Life.estate.rec(pid)["furniture"] = it.records
	Life.estate.rec(pid)["started"] = true
	Life.touch()


func _cancel_fresh() -> void:
	if fresh and is_instance_valid(sel):
		it.furniture.erase(sel)
		sel.queue_free()
	elif is_instance_valid(sel):
		_restore()
	fresh = false
	_select(null)


func _restore() -> void:
	var f: Dictionary = sel.get_meta("rec")
	for k: String in _old:
		f[k] = _old[k]
	sel.transform = Interior.xf_of(f)
	Interior.tint_piece(sel.get_node("M"), String(f.tint))
	world.net.duo.piece(pid, f, true)


## Se lo llevo la otra persona mientras estaba elegido.
func lost() -> void:
	sel = null
	fresh = false
	_select(null)


func _cancel() -> void: _cancel_fresh()


func _sell() -> void:
	var f: Dictionary = sel.get_meta("rec")
	Life.bank.earn(float(Life.data.furniture.get(f.id, {}).get("price", 0)) * 0.45, "Venta de mueble", "cash")
	it.records.erase(f)
	world.net.duo.erased(pid, f)
	it.furniture.erase(sel)
	sel.queue_free()
	_save()
	_select(null)


func _color() -> void:
	var o := [["Original", _tint.bind("")]]
	for e: Array in [["Blanco", "d9d6cf"], ["Negro", "17181b"], ["Rojo", "a81f14"], ["Azul", "1f4f8f"], ["Verde", "2e6b45"], ["Mostaza", "b8862b"], ["Rosa", "c46a86"], ["Violeta", "5a3a8f"], ["Madera clara", "a57d4f"], ["Madera oscura", "3d2817"]]:
		o.append([e[0], _tint.bind(e[1])])
	ui.choose("Color y material", "", o)


func _tint(c: String) -> void:
	sel.get_meta("rec").tint = c
	Interior.tint_piece(sel.get_node("M"), c)


func _walls() -> void:
	var o := []
	for e: Array in [["Blanco cálido", "d8d0c4"], ["Gris", "7d828a"], ["Grafito", "2a2d33"], ["Azul noche", "22334f"], ["Verde salvia", "76876f"], ["Terracota", "a5603f"], ["Arena", "bda37a"], ["Rosa viejo", "b98a88"]]:
		o.append([e[0] + " · $60", func() -> void:
			if Life.bank.pay(60.0, "Pintura de paredes"):
				_cancel_fresh()
				var c: Dictionary = Life.estate.rec(pid).colors
				c["wall"] = e[1]
				Life.estate.rec(pid)["ct"] = LifeDuo.now()
				world.insides.set_colors(pid, c)
				world.net.duo.push()
				it = world.insides.current()])
	ui.choose("Pintar paredes", "Se aplica a toda la propiedad.", o)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _drag < 0:
			var n := _hit(e.position)
			if n and (n == sel or not fresh):
				if n != sel:
					if sel:
						_cancel_fresh()
					_select(n)
				_drag = e.index
				get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == _drag:
			_drag = -1
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == _drag and is_instance_valid(sel):
		var f: Dictionary = sel.get_meta("rec")
		var p := _floor_at(e.position, float(f.y))
		if p.is_finite() and p.length() < 60.0:
			f.x = snappedf(p.x, 0.25 if grid else 0.01)
			f.z = snappedf(p.z, 0.25 if grid else 0.01)
			_place()
		get_viewport().set_input_as_handled()


func _hit(q: Vector2) -> Node3D:
	var o := world.cam.project_ray_origin(q)
	var d := world.cam.project_ray_normal(q)
	var best: Node3D = null
	var bd := 40.0
	for n: Node3D in it.furniture:
		if not is_instance_valid(n):
			continue
		var x := n.global_transform.affine_inverse()
		var a := Models.furn(n.get_meta("rec").id).get_aabb().grow(0.03)
		var h: Variant = a.intersects_ray(x * o, x.basis * d)
		if h != null:
			var l: float = (n.global_transform * (h as Vector3)).distance_to(o)
			if String(n.get_meta("rec").id).begins_with("rug"):
				l += 1.5
			if l < bd:
				bd = l
				best = n
	return best


func finish() -> void:
	_cancel_fresh()
	_save()
	_box.queue_free()
	it.furnish(it.records)
	world.cam.limit = AABB()
	world.cam.set_mode(_was)
	world.cam.snap()
	world.walker.human.visible = true
	Life.save_game()
	ui.end_decor()
