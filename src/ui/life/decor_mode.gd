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
var _kids: Array = []           ## lo que esta apoyado en el mueble elegido: [nodo, lugar relativo, registro como estaba]
var _bar: HBoxContainer
var _cat: HBoxContainer
var _name: Label
var _group := "Living"
var _drag := -1
var _agarre := Vector3.ZERO    ## del dedo al centro del mueble
var _ghost_ok := true
var _box: MeshInstance3D
var _was := 0
var level := 0                 ## piso que se decora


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
	it.holding = true
	it.edit()
	level = clampi(floori((it.to_local(world.walker.global_position).y + 0.6) / it.grid.step), 0, it.grid.levels() - 1)
	_limit()
	world.walker.human.visible = false
	var m := UITheme.safe_margins(self)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = m.x
	top.offset_right = -m.z
	top.offset_top = m.y
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	_name = UITheme.label("Tocá un mueble para elegirlo y arrastralo, o sumá uno del catálogo.", 22)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_name.add_theme_constant_override("outline_size", 8)
	top.add_child(_name)
	if it.grid.levels() > 1:
		top.add_child(UITheme.button("Cambiar de piso", _floor_up))
	top.add_child(UITheme.button("Paredes y pisos", _walls))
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


## La camara se mueve por el piso que se esta decorando.
func _limit() -> void:
	var g := it.grid
	var a := it.world(g.x0, g.floor_y(level) + 0.4, g.z0)
	var b := it.world(g.x0 + g.nx, g.floor_y(level) + g.h + 0.3, g.z0 + g.nz)
	world.cam.limit = AABB(a, b - a).abs()


func _floor_up() -> void:
	_cancel_fresh()
	level = (level + 1) % it.grid.levels()
	_limit()
	world.cam.free_pos.y = it.global_position.y + it.grid.floor_y(level) + 1.9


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
	if not Life.estate.depot().is_empty():
		tabs.add_child(_chip("Depósito (%d)" % Life.estate.depot().size(), _group == "@", func() -> void:
			_group = "@"
			_catalog()))
	elif _group == "@":
		_group = "Living"
	for c: String in cats:
		tabs.add_child(_chip(c, c == _group, func() -> void:
			_group = c
			_catalog()))
	var row := _strip(v, 128)
	var list: Array = Life.data.furniture.keys().filter(func(k: String) -> bool: return Life.data.furniture[k].cat == _group)
	if _group == "@":
		list = []
		for e: Dictionary in Life.estate.depot():
			if not e.id in list:
				list.append(e.id)
	for id: String in list:
		if not Life.data.furniture.has(id):
			continue
		var f: Dictionary = Life.data.furniture[id]
		var free := _stored(id) >= 0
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
		for t: Array in [[f.name, UITheme.TEXT], ["Tuyo" if free else Life.money(f.price), UITheme.GOOD]]:
			var l := UITheme.label(t[0], 16, t[1])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			q.add_child(l)
		row.add_child(b)


## Lugar del mueble en el deposito, o -1.
func _stored(id: String) -> int:
	var d := Life.estate.depot()
	for i in d.size():
		if d[i].id == id:
			return i
	return -1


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
	var h := it.global_position.y + it.grid.floor_y(level) + y
	if d.y > -0.02:
		return Vector3.INF
	var p := o + d * ((h - o.y) / d.y)
	return it.global_transform.affine_inverse() * p


func _add(id: String) -> void:
	_cancel_fresh()
	var p := _floor_at(size * Vector2(0.5, 0.5))
	if not p.is_finite() or not _room(p):
		p = it.to_local(world.walker.global_position)
	var f := {"id": id, "x": p.x, "z": p.z, "rot": 0.0, "y": it.grid.floor_y(level) + _height_of(id), "tint": "", "bought": true}
	var n := it.add_piece(f)
	fresh = true
	_select(n)


func _height_of(id: String) -> float:
	var a := Models.furn_box(id)
	if a.position.y < -0.1:
		return it.grid.h
	return 0.75 if a.size.y < 0.62 and id in ["lamp_table", "lamp_desk", "microwave", "coffee_machine", "plant_small", "plant_cactus", "vase", "vase_flowers", "speaker", "smart_hub", "toaster", "fruit_bowl", "photo_frames", "bonsai", "bust", "daruma", "katana", "books_stack", "globe", "record_player", "teddy"] and a.position.y < 0.1 else 0.0


func _select(n: Node3D) -> void:
	sel = n
	_drag = -1
	_old = (n.get_meta("rec") as Dictionary).duplicate() if n else {}
	_kids = []
	if n and not fresh:
		var inv := Interior.xf_of(_old).affine_inverse()
		var on := HomeSets.riders(n.get_meta("rec"), it.records)
		for q: Node3D in it.furniture:
			if is_instance_valid(q) and q != n and q.get_meta("rec") in on:
				_kids.append([q, inv * Interior.xf_of(q.get_meta("rec")), (q.get_meta("rec") as Dictionary).duplicate()])
	for c in _bar.get_children():
		c.queue_free()
	if n == null:
		_name.text = "Tocá un mueble para elegirlo y arrastralo, o sumá uno del catálogo."
		_box.visible = false
		return
	var f: Dictionary = n.get_meta("rec")
	var info: Dictionary = Life.data.furniture.get(f.id, {"name": f.id, "price": 0})
	var mine := _stored(f.id) >= 0
	_name.text = info.name + ("" if not fresh else "  ·  del depósito" if mine else "  ·  " + Life.money(info.price))
	for e: Array in [["Colocar" + (" y pagar" if fresh and not mine else ""), _confirm], ["↺", _turn.bind(1)], ["↻", _turn.bind(-1)], ["Subir", _lift.bind(0.1)], ["Bajar", _lift.bind(-0.1)], ["Grilla: " + ("sí" if grid else "no"), func() -> void:
		grid = not grid
		_select_keep()], ["Color", _color], ["Cancelar", _cancel]]:
		_bar.add_child(_chip(e[0], e[0].begins_with("Colocar"), e[1]))
	if not fresh:
		_bar.add_child(_chip("Guardar", false, _stash))
		_bar.add_child(_chip("Vender " + Life.money(float(info.price) * _back(f)), false, _sell))
	_update_box()


## Lo que venia con la casa se paga mucho menos que lo comprado.
static func _back(f: Dictionary) -> float: return 0.45 if f.get("bought", false) else 0.12


func _stash() -> void:
	var f: Dictionary = sel.get_meta("rec")
	Life.estate.depot().append({"id": f.id, "tint": f.get("tint", ""), "bought": f.get("bought", false)})
	_take_away(f)
	_catalog()


func _take_away(f: Dictionary) -> void:
	for e: Array in _kids:      # lo que tenia encima va al deposito
		if is_instance_valid(e[0]):
			var q: Dictionary = e[0].get_meta("rec")
			Life.estate.depot().append({"id": q.id, "tint": q.get("tint", ""), "bought": q.get("bought", false)})
			it.records.erase(q)
			world.net.duo.erased(pid, q)
			it.furniture.erase(e[0])
			e[0].queue_free()
	if not _kids.is_empty():
		_kids = []
		_catalog()
	it.records.erase(f)
	world.net.duo.erased(pid, f)
	it.furniture.erase(sel)
	sel.queue_free()
	_save()
	_select(null)


func _select_keep() -> void:
	var o := _old
	var k := _kids
	_select(sel)
	_old = o
	_kids = k


func _place() -> void:
	sel.transform = Interior.xf_of(sel.get_meta("rec"))
	for e: Array in _kids:
		if is_instance_valid(e[0]):
			var x: Transform3D = sel.transform * (e[1] as Transform3D)
			var q: Dictionary = e[0].get_meta("rec")
			q.x = snappedf(x.origin.x, 0.001)
			q.y = snappedf(x.origin.y, 0.001)
			q.z = snappedf(x.origin.z, 0.001)
			q.rot = snappedf(rad_to_deg(x.basis.get_euler().y), 0.1)
			e[0].transform = Interior.xf_of(q)
	if not fresh:
		world.net.duo.piece(pid, sel.get_meta("rec"), true)
	_update_box()


func _turn(d: int) -> void:
	var f: Dictionary = sel.get_meta("rec")
	f.rot = fposmod(float(f.rot) + d * (45.0 if grid else 15.0), 360.0)
	_place()


func _lift(d: float) -> void:
	var f: Dictionary = sel.get_meta("rec")
	var y := it.grid.floor_y(level)
	f.y = clampf(snappedf(float(f.y) + d, 0.05), y, y + it.grid.h)
	_place()


func _room(p: Vector3) -> bool:
	return it.grid.cell(level, floori(p.x - it.grid.x0), floori(p.z - it.grid.z0)) in range(0, 999) or it.grid.cell(level, floori(p.x - it.grid.x0), floori(p.z - it.grid.z0)) == HomeGrid.TERR


static func _rect(f: Dictionary) -> AABB:
	return Interior.xf_of(f) * Models.furn_box(f.id)


## Entra en un ambiente y no se encima con otro mueble.
func _fits() -> bool:
	var f: Dictionary = sel.get_meta("rec")
	var a := _rect(f)
	for q in [a.position, a.end, Vector3(a.position.x, 0, a.end.z), Vector3(a.end.x, 0, a.position.z)]:
		if not _room(q.lerp(a.get_center(), 0.06)):
			return false
	if a.size.y < 0.06 or Models.furn_box(f.id).position.y < -0.1:
		return true
	var b := a.grow(-0.04)
	for n: Node3D in it.furniture:
		if n == sel or not is_instance_valid(n):
			continue
		var o: Dictionary = n.get_meta("rec")
		if Models.furn_box(o.id).size.y < 0.06 or not Life.data.furniture.has(o.id) or _kids.any(func(e: Array) -> bool: return e[0] == n):
			continue
		if not HomeSets.riders(o, [f]).is_empty():      # apoyado en un estante o una mesa
			continue
		if _rect(o).intersects(b):
			return false
	return true


func _update_box() -> void:
	_ghost_ok = _fits()
	var a := Models.furn_box(sel.get_meta("rec").id)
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
		var k := _stored(f.id)
		if k >= 0:
			f.bought = Life.estate.depot()[k].get("bought", true)
			Life.estate.depot().remove_at(k)
			_catalog()
		elif not Life.bank.pay(Life.data.furniture[f.id].price, "Mueble: " + Life.data.furniture[f.id].name):
			return
		it.records.append(f)
		fresh = false
		Life.deed.emit("furnish", {"id": f.id})
		Life.gain("style", 5.0)
	AudioManager.ui("ui_tap", -4.0)
	world.net.duo.piece(pid, f)
	for e: Array in _kids:
		if is_instance_valid(e[0]) and e[0].get_meta("rec") != e[2]:
			world.net.duo.piece(pid, e[0].get_meta("rec"))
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
	for e: Array in _kids:
		if is_instance_valid(e[0]):
			(e[0].get_meta("rec") as Dictionary).merge(e[2], true)
			e[0].transform = Interior.xf_of(e[2])
	world.net.duo.piece(pid, f, true)


## Se lo llevo la otra persona mientras estaba elegido.
func lost() -> void:
	sel = null
	_kids = []
	fresh = false
	_select(null)


func _cancel() -> void: _cancel_fresh()


func _sell() -> void:
	var f: Dictionary = sel.get_meta("rec")
	Life.bank.earn(float(Life.data.furniture.get(f.id, {}).get("price", 0)) * _back(f), "Venta de mueble", "cash")
	_take_away(f)


func _color() -> void:
	var o := [["Original", _tint.bind("")]]
	for e: Array in [["Blanco", "d9d6cf"], ["Crema", "cdbd9f"], ["Beige", "a8906d"], ["Gris claro", "a3a6a8"], ["Gris oscuro", "3d4146"], ["Negro", "17181b"], ["Rojo", "a81f14"], ["Bordó", "5a1720"], ["Naranja", "c4601f"], ["Terracota", "9c5236"], ["Mostaza", "b8862b"], ["Verde", "2e6b45"], ["Verde salvia", "7d9079"], ["Turquesa", "2f8f8a"], ["Celeste", "7fa9c4"], ["Azul", "1f4f8f"], ["Azul noche", "16253f"], ["Violeta", "5a3a8f"], ["Lila", "9a86b8"], ["Rosa", "c46a86"], ["Rosa pálido", "d3a3a3"], ["Madera clara", "a57d4f"], ["Madera oscura", "3d2817"]]:
		o.append([e[0], _tint.bind(e[1])])
	ui.choose("Color y material", "", o)


func _tint(c: String) -> void:
	sel.get_meta("rec").tint = c
	Interior.tint_piece(sel.get_node("M"), c)


## Paredes y pisos de toda la vivienda.
func _walls() -> void:
	ui.choose("Terminaciones", "Se aplican a toda la propiedad.", [["Pintar las paredes · ¥9.000", _paints], ["Cambiar el piso", _floors_menu], ["Dejar las del estilo", _finish.bind("", "", 0)]])


func _paints() -> void:
	var o := []
	for n: String in HomeStyles.TINTS:
		o.append([n, _finish.bind("wall", HomeStyles.TINTS[n], 60)])
	ui.choose("Pintar paredes", "", o)


func _floors_menu() -> void:
	var o := []
	var m2 := it.grid.area()
	for k: String in HomeStyles.FLOORS:
		var c: int = int(HomeStyles.PRICE.get(k, 25)) * m2 / 4
		o.append(["%s · %s" % [HomeStyles.FLOORS[k], Life.money(c)], _finish.bind("floor", k, c)])
	ui.choose("Cambiar el piso", "Los baños conservan su revestimiento.", o)


func _finish(k: String, v: String, cost: int) -> void:
	if cost > 0 and not Life.bank.pay(cost, "Terminaciones"):
		return
	_cancel_fresh()
	var c: Dictionary = Life.estate.rec(pid).colors
	if k == "":
		c.clear()
	else:
		c[k] = v
	Life.estate.rec(pid)["ct"] = LifeDuo.now()
	world.insides.set_colors(pid, c)
	world.net.duo.push()
	it = world.insides.current()
	it.holding = true
	it.edit()


# Los toques llegan desde FootControls, que queda por delante para mover la camara.

## Apoya el dedo: si cae sobre el mueble elegido, lo agarra.
func grab(i: int, q: Vector2) -> bool:
	if _drag >= 0 or not is_instance_valid(sel) or not _over(q):
		return false
	_drag = i
	var p := _floor_at(q, _alto())
	var f: Dictionary = sel.get_meta("rec")
	_agarre = Vector3(float(f.x) - p.x, 0.0, float(f.z) - p.z) if p.is_finite() else Vector3.ZERO
	if _agarre.length() > 2.5:      # agarrado de arriba y visto casi de costado: que siga al dedo sin quedar lejos
		_agarre = _agarre.limit_length(2.5)
	return true


func drag(i: int, q: Vector2) -> bool:
	if i != _drag:
		return false
	if is_instance_valid(sel):
		var p := _floor_at(q, _alto()) + _agarre
		if p.is_finite() and p.length() < 60.0:
			var f: Dictionary = sel.get_meta("rec")
			f.x = snappedf(p.x, 0.25 if grid else 0.01)
			f.z = snappedf(p.z, 0.25 if grid else 0.01)
			_place()
	return true


func drop(i: int) -> bool:
	if i != _drag:
		return false
	_drag = -1
	return true


## Toque corto: elige el mueble que esta debajo. Con uno sin pagar en la mano no cambia.
func tap(q: Vector2) -> void:
	var n := _hit(q)
	if n == null or n == sel or fresh:
		return
	if sel:
		_cancel_fresh()
	_select(n)


func _alto() -> float: return float(sel.get_meta("rec").y) - it.grid.floor_y(level)


## El dedo esta sobre el mueble elegido, aunque lo tape otro; los chicos tienen margen.
func _over(q: Vector2) -> bool:
	var a := Models.furn_box(sel.get_meta("rec").id)
	var x := sel.global_transform.affine_inverse()
	if a.grow(0.08).intersects_ray(x * world.cam.project_ray_origin(q), x.basis * world.cam.project_ray_normal(q)) != null:
		return true
	var c := sel.global_transform * a.get_center()
	return not world.cam.is_position_behind(c) and world.cam.unproject_position(c).distance_to(q) < 60.0


func _hit(q: Vector2) -> Node3D:
	var o := world.cam.project_ray_origin(q)
	var d := world.cam.project_ray_normal(q)
	var best: Node3D = null
	var bd := 40.0
	for n: Node3D in it.furniture:
		if not is_instance_valid(n):
			continue
		var x := n.global_transform.affine_inverse()
		var a := Models.furn_box(n.get_meta("rec").id).grow(0.03)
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
	it.holding = false
	it.pack_up()
	world.cam.limit = AABB()
	world.cam.set_mode(_was)
	world.cam.snap()
	world.walker.human.visible = true
	Life.save_game()
	ui.end_decor()
