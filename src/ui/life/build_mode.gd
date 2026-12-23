class_name BuildMode
extends Control
## Editor de la casa propia: se dibuja el plano con el dedo sobre una grilla de 1 m, se ve en 3D sobre el terreno y se construye.

const HUE := {"living": "c98f4e", "lounge": "b98556", "dining": "b8763f", "kitchen": "4f8f83", "bed": "5b76a8", "kid": "7c8fd0", "bath": "4a9fb8", "hall": "7d7a74", "study": "7f6aa6", "laundry": "5f8a96", "closet": "8d6f86", "gym": "a35d4c", "game": "8a4f9e", "tatami": "8b9a55", "garage": "5d6268", "music": "a04f6e", "otaku": "b0578f", "dojo": "9a7b45"}
const HOLES := {"front": "Entrada", "door": "Puerta", "double": "Puerta doble", "arch": "Arco", "none": "Sin pared", "win": "Ventana", "glass": "Ventanal", "patio": "Puerta al jardín", "high": "Ventana alta", "garage": "Portón", "shoji": "Shoji"}
const BEGIN := {"tiny": "Container", "house": "Clásica", "townhouse": "Dos plantas", "patio_house": "Con patio", "modern_house": "Moderna", "machiya": "Japonesa", "villa": "Villa", "cabin": "Cabaña", "beach_house": "Playa", "mansion": "Mansión"}

var ui: LifeUI
var world: OpenWorld
var pid := ""
var d := {}
var level := 0
var tool := "room"             ## room, erase, deck, hole, stairs, finish, move
var kind := "living"
var hole := "door"
var dir := "s"
var tab := "Ambientes"
var _undo: Array = []
var _plan: Control
var _side: VBoxContainer
var _info: Label
var _cost: Label
var _floors: HBoxContainer
var _head: Control
var _from := Vector2i(-1, -1)
var _to := Vector2i(-1, -1)
var _edge: Array = []
var _zoom := 1.0
var _pan := Vector2.ZERO
var _touch := {}
var _pinch := 0.0
var _show: Interior
var _back: Control
var _was := 0


func begin() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var r := Life.estate.rec(pid)
	d = HomeDesign.clean(r.get("draft", r.get("design", {}))) if not r.get("draft", r.get("design", {})).is_empty() else {}
	if d.is_empty():
		d = HomeDesign.blank()
	_head = Control.new()
	_head.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head)
	var bg := ColorRect.new()
	bg.color = Color("11161c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(bg)
	var m := UITheme.safe_margins(self)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.INK, 0.96), 0, 0, UITheme.LINE, Vector2(12, 8)))
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = m.x + 390
	_head.add_child(side)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", int(m.x) - 10)
	sm.add_theme_constant_override("margin_top", int(m.y))
	side.add_child(sm)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 6)
	sm.add_child(_side)
	_plan = Control.new()
	_plan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_plan.offset_left = m.x + 398
	_plan.offset_right = -m.z
	_plan.offset_top = m.y + 76
	_plan.offset_bottom = -m.w - 78
	_plan.clip_contents = true
	_plan.draw.connect(_draw_plan)
	_plan.gui_input.connect(_on_input)
	_head.add_child(_plan)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = m.x + 398
	top.offset_right = -m.z
	top.offset_top = m.y + 4
	top.add_theme_constant_override("separation", 6)
	_head.add_child(top)
	_floors = HBoxContainer.new()
	_floors.add_theme_constant_override("separation", 4)
	top.add_child(_floors)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	top.add_child(UITheme.button("Deshacer", undo))
	top.add_child(UITheme.button("Completar puertas y ventanas", auto))
	top.add_child(UITheme.button("Salir", leave))
	var foot := HBoxContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_left = m.x + 398
	foot.offset_right = -m.z
	foot.offset_bottom = -m.w - 2
	foot.add_theme_constant_override("separation", 8)
	_head.add_child(foot)
	_info = UITheme.label("", 20, UITheme.MUTED)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_info)
	_cost = UITheme.label("", 30, UITheme.TEXT, true)
	_cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_cost)
	foot.add_child(UITheme.button("Ver en 3D", preview))
	foot.add_child(UITheme.button("Construir", confirm, true))
	_menu()
	_changed(false)
	if HomeDesign.area(d) == 0:
		ui.choose("Tu casa desde cero", "Podés dibujarla entera en la grilla o partir de un plano y cambiarle todo.", [["Dibujar desde cero", func() -> void: pass], ["Partir de un plano", _begin_from]])


func _begin_from() -> void:
	var o := []
	for t: String in BEGIN:
		o.append([BEGIN[t], func() -> void:
			keep()
			d = HomeDesign.from_plan(t)
			level = 0
			_changed()
			_menu()])
	ui.choose("Partir de un plano", "Después podés mover, sacar o agregar lo que quieras.", o)


# ---------------------------------------------------------------- panel

func _menu() -> void:
	for c in _side.get_children():
		c.queue_free()
	_side.add_child(UITheme.label("Mi casa", 34, UITheme.TEXT, true))
	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 5)
	tabs.add_theme_constant_override("v_separation", 5)
	for t: String in ["Ambientes", "Aberturas", "Materiales", "Exterior"]:
		tabs.add_child(_pick(t, t == tab, func() -> void:
			tab = t
			tool = {"Ambientes": "room", "Aberturas": "hole", "Materiales": "finish", "Exterior": "move"}[t]
			_menu()))
	_side.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.add_child(sc)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	sc.add_child(g)
	match tab:
		"Ambientes":
			for k: String in HomeGrid.KINDS:
				if HUE.has(k):
					g.add_child(_pick(HomeGrid.KINDS[k], tool == "room" and kind == k, func() -> void:
						tool = "room"
						kind = k
						_menu(), Color(HUE[k])))
			g.add_child(_pick("Terraza", tool == "deck", _use.bind("deck"), Color("9b8a6c")))
			g.add_child(_pick("Borrar", tool == "erase", _use.bind("erase"), Color("d0402a")))
			for e: Array in [["s", "Escalera ↓"], ["n", "Escalera ↑"], ["e", "Escalera →"], ["w", "Escalera ←"]]:
				g.add_child(_pick(e[1], tool == "stairs" and dir == e[0], func() -> void:
					tool = "stairs"
					dir = e[0]
					_menu(), Color("e0d8c8")))
		"Aberturas":
			for k: String in HOLES:
				g.add_child(_pick(HOLES[k], hole == k and tool == "hole", func() -> void:
					tool = "hole"
					hole = k
					_menu()))
		"Materiales":
			g.columns = 1
			g.add_child(_text("Tocá un ambiente del plano para cambiarle piso, paredes, color o uso."))
			g.add_child(UITheme.label("Estilo general", 22))
			for k: String in HomeStyles.S:
				g.add_child(_pick(HomeStyles.S[k].name, d.style == k, func() -> void:
					keep()
					d.style = k
					_changed()
					_menu()))
		"Exterior":
			g.columns = 1
			for k: String in HomeDesign.ROOFS:
				g.add_child(_pick(HomeDesign.ROOFS[k], d.roof == k, func() -> void:
					keep()
					d.roof = k
					_changed()
					_menu()))
			g.add_child(_pick("Pileta: " + ("sí" if d.has("pool") else "no"), d.has("pool"), func() -> void:
				keep()
				if d.has("pool"):
					d.erase("pool")
				else:
					d["pool"] = HomeDesign.pool_for(d)
				_changed()
				_menu()))
			g.add_child(_pick("Chimenea: " + ("sí" if d.get("chimney", false) else "no"), d.get("chimney", false), func() -> void:
				keep()
				d["chimney"] = not d.get("chimney", false)
				_changed()
				_menu()))
			g.add_child(_pick("Entregar amueblada: " + ("no" if d.get("empty", false) else "sí"), not d.get("empty", false), func() -> void:
				keep()
				d["empty"] = not d.get("empty", false)
				_changed()
				_menu()))
			g.add_child(UITheme.button("Partir de un plano", _begin_from))
			g.add_child(UITheme.button("Empezar de nuevo", func() -> void:
				keep()
				d = HomeDesign.blank(d.style)
				level = 0
				_changed()))


func _text(t: String) -> Label:
	var l := UITheme.label(t, 20, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 330
	return l


func _use(t: String) -> void:
	tool = t
	_menu()


func _pick(t: String, on: bool, f: Callable, c := Color(0, 0, 0, 0)) -> Button:
	var b := UITheme.button(t, f)
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 22)
	b.clip_text = true
	for k in ["normal", "hover"]:
		var s := UITheme.box(UITheme.TEXT if on else UITheme.RAISED, 6, 0, UITheme.LINE, Vector2(12, 6))
		if c.a > 0.0:
			s.border_width_left = 8
			s.border_color = c
		b.add_theme_stylebox_override(k, s)
	if on:
		b.add_theme_color_override("font_color", UITheme.INK)
		b.add_theme_color_override("font_hover_color", UITheme.INK)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


# ---------------------------------------------------------------- cambios

func keep() -> void:
	_undo.append(d.duplicate(true))
	if _undo.size() > 40:
		_undo.pop_front()


func undo() -> void:
	if not _undo.is_empty():
		d = _undo.pop_back()
		level = mini(level, d.levels.size() - 1)
		_changed()
		_menu()


func auto() -> void:
	keep()
	HomeDesign.auto_open(d)
	_changed()


## Precio de esta obra: lo nuevo menos lo que ya se habia pagado.
func price() -> float:
	var furn := 0.0 if d.get("empty", false) else HomeDesign.area(d) * 190.0
	return maxf(1500.0, HomeDesign.cost(d) - float(Life.estate.rec(pid).get("built", 0.0)) * 0.7 + furn)


func _changed(save := true) -> void:
	if d.has("pool"):
		d["pool"] = HomeDesign.pool_for(d)
	for c in _floors.get_children():
		c.queue_free()
	for l in d.levels.size():
		_floors.add_child(Chip.make("Piso %d" % (l + 1), l == level, func() -> void:
			level = l
			_changed(false)))
	if d.levels.size() < HomeDesign.LEVELS:
		_floors.add_child(UITheme.button("+", func() -> void:
			keep()
			HomeDesign.add_level(d)
			level = d.levels.size() - 1
			_changed()))
	if d.levels.size() > 1:
		_floors.add_child(UITheme.button("−", func() -> void:
			keep()
			HomeDesign.drop_level(d)
			level = mini(level, d.levels.size() - 1)
			_changed()))
	var e := HomeDesign.errors(d)
	_info.text = "%d m²   ·   %s" % [HomeDesign.area(d), "Listo para construir." if e.is_empty() else e[0]]
	_info.add_theme_color_override("font_color", UITheme.GOOD if e.is_empty() else UITheme.ACCENT)
	_cost.text = Life.money(price())
	_plan.queue_redraw()
	if save:
		Life.estate.rec(pid)["draft"] = d.duplicate(true)
		Life.touch()


# ---------------------------------------------------------------- plano

func _k() -> float: return minf(_plan.size.x / (HomeDesign.NX + 1.0), _plan.size.y / (HomeDesign.NZ + 1.4)) * _zoom
func _o() -> Vector2: return (_plan.size - Vector2(HomeDesign.NX, HomeDesign.NZ) * _k()) * 0.5 + _pan
## En el plano la calle queda abajo, asi se dibuja como se ve la casa de frente.
func _xy(x: float, z: float) -> Vector2: return _o() + Vector2(HomeDesign.NX - x, HomeDesign.NZ - z) * _k()
func _grid_of(p: Vector2) -> Vector2:
	var q := (p - _o()) / _k()
	return Vector2(HomeDesign.NX - q.x, HomeDesign.NZ - q.y)


func _box(x: int, z: int, w := 1, h := 1) -> Rect2: return Rect2(_xy(x + w, z + h), Vector2(w, h) * _k())


func _draw_plan() -> void:
	var k := _k()
	var c := _plan
	var f := UITheme.font("cond")
	c.draw_rect(Rect2(_o(), Vector2(HomeDesign.NX, HomeDesign.NZ) * k), Color("1c2a22"))
	if level > 0:      # sombra del piso de abajo
		for z in HomeDesign.NZ:
			for x in HomeDesign.NX:
				if HomeDesign.cell(d, level - 1, x, z) in HomeDesign.LETTERS:
					c.draw_rect(_box(x, z), Color(1, 1, 1, 0.07))
	for x in HomeDesign.NX + 1:
		c.draw_line(_xy(x, 0), _xy(x, HomeDesign.NZ), Color(1, 1, 1, 0.05 if x % 5 else 0.12))
	for z in HomeDesign.NZ + 1:
		c.draw_line(_xy(0, z), _xy(HomeDesign.NX, z), Color(1, 1, 1, 0.05 if z % 5 else 0.12))
	var mid := {}
	for z in HomeDesign.NZ:
		for x in HomeDesign.NX:
			var ch := HomeDesign.cell(d, level, x, z)
			if ch in HomeDesign.LETTERS:
				c.draw_rect(_box(x, z).grow(0.4), Color(HUE.get(d.rooms[ch].k, "888888")).darkened(0.25))
				if not mid.has(ch):
					mid[ch] = []
				mid[ch].append(Vector2(x + 0.5, z + 0.5))
			elif ch == "_":
				c.draw_rect(_box(x, z).grow(0.4), Color("6f6047"))
			elif ch == "#":
				var r := _box(x, z)
				c.draw_rect(r, Color("0c0f13"))
				c.draw_line(r.position, r.end, Color(1, 1, 1, 0.25), 1.5)
	# Muros y aberturas
	for ax in 2:
		for z in HomeDesign.NZ + (1 if ax == 0 else 0):
			for x in HomeDesign.NX + (1 if ax == 1 else 0):
				var a := HomeDesign.cell(d, level, x, z)
				var b := HomeDesign.cell(d, level, x - (1 if ax == 1 else 0), z - (1 if ax == 0 else 0))
				if a == b or not (a in HomeDesign.LETTERS or b in HomeDesign.LETTERS):
					continue
				var i := HomeDesign.opening_at(d, level, ax, x, z)
				if i < 0:
					c.draw_line(_xy(x, z), _xy(x + (1 if ax == 0 else 0), z + (1 if ax == 1 else 0)), Color("f0ece2"), maxf(4.0, k * 0.14), true)
	for e: Array in d.open:
		if int(e[0]) == level:
			_draw_hole(e, k)
	for s: Array in d.stairs:
		var rc := HomeGrid.stair_rect(s)
		if int(s[0]) == level:
			c.draw_rect(_box(rc.position.x, rc.position.y, rc.size.x, rc.size.y), Color("2a2f35"))
			for q in int(s[4]) * 2:
				var u := q * 0.5
				if s[3] in ["n", "s"]:
					c.draw_line(_xy(rc.position.x, rc.position.y + u), _xy(rc.end.x, rc.position.y + u), Color("d8cfbd"), 1.5)
				else:
					c.draw_line(_xy(rc.position.x + u, rc.position.y), _xy(rc.position.x + u, rc.end.y), Color("d8cfbd"), 1.5)
			var v: Vector2 = {"n": Vector2(0, -1), "s": Vector2(0, 1), "e": Vector2(1, 0), "w": Vector2(-1, 0)}[String(s[3])]
			var m := Vector2(rc.position) + Vector2(rc.size) * 0.5
			var p0 := m - v * 1.6
			var p1 := m + v * 1.8
			c.draw_line(_xy(p0.x, p0.y), _xy(p1.x, p1.y), UITheme.ACCENT, 3.0, true)
			c.draw_circle(_xy(p1.x, p1.y), 6.0, UITheme.ACCENT)
	for ch: String in mid:
		var t := Vector2.ZERO
		for v: Vector2 in mid[ch]:
			t += v
		t /= mid[ch].size()
		var best: Vector2 = mid[ch][0]
		for v: Vector2 in mid[ch]:
			if v.distance_squared_to(t) < best.distance_squared_to(t):
				best = v
		var name_: String = HomeGrid.KINDS.get(d.rooms[ch].k, "")
		var sz := int(clampf(k * 0.55, 13.0, 26.0))
		var w := f.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var p := _xy(best.x, best.y)
		if mid[ch].size() >= 3:
			c.draw_string_outline(f, p + Vector2(-w * 0.5, sz * 0.1), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(0, 0, 0, 0.55))
			c.draw_string(f, p + Vector2(-w * 0.5, sz * 0.1), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UITheme.TEXT)
			c.draw_string(f, p + Vector2(-14, sz * 1.05), "%d m²" % mid[ch].size(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.8), Color(UITheme.TEXT, 0.7))
	c.draw_string(f, _xy(HomeDesign.NX * 0.5 + 1.6, -0.75), "CALLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UITheme.MUTED)
	if _from.x >= 0 and tool in ["room", "deck", "erase"]:
		var r := _rect()
		c.draw_rect(_box(r.position.x, r.position.y, r.size.x, r.size.y), Color(UITheme.ACCENT, 0.35))
		c.draw_rect(_box(r.position.x, r.position.y, r.size.x, r.size.y), UITheme.ACCENT, false, 3.0)
		c.draw_string(UITheme.font("num"), _box(r.position.x, r.position.y, r.size.x, r.size.y).get_center() - Vector2(28, -10), "%d × %d" % [r.size.x, r.size.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	if not _edge.is_empty():
		c.draw_line(_xy(_edge[1], _edge[2]), _xy(_edge[1] + (1 if _edge[0] == 0 else 0), _edge[2] + (1 if _edge[0] == 1 else 0)), UITheme.ACCENT, 8.0)


func _draw_hole(e: Array, k: float) -> void:
	var c := _plan
	var ax: int = e[1]
	var a := _xy(e[2], e[3])
	var b := _xy(int(e[2]) + (int(e[4]) if ax == 0 else 0), int(e[3]) + (int(e[4]) if ax == 1 else 0))
	var n := (b - a).orthogonal().normalized()
	match String(e[5]):
		"win", "high", "glass", "patio", "pass":
			var col := Color("7fd0ff")
			c.draw_line(a, b, Color("f0ece2"), maxf(4.0, k * 0.14))
			c.draw_line(a + (b - a) * 0.06, b - (b - a) * 0.06, col, maxf(5.0, k * 0.18))
			if e[5] == "patio":
				c.draw_line(a + n * 5, a.lerp(b, 0.55) + n * 5, col, 3.0)
				c.draw_line(a.lerp(b, 0.45) - n * 5, b - n * 5, col, 3.0)
		"none":
			c.draw_dashed_line(a, b, Color(1, 1, 1, 0.35), 2.0, 8.0)
		"garage":
			c.draw_line(a, b, Color("ffc86a"), maxf(5.0, k * 0.2))
		"gap", "arch":
			c.draw_circle(a, 4.0, Color("f0ece2"))
			c.draw_circle(b, 4.0, Color("f0ece2"))
		_:
			var col := UITheme.ACCENT if e[5] == "front" else Color("ffc86a")
			var leaf := (b - a).length() * (0.5 if e[5] == "double" else 1.0)
			c.draw_line(a, a + n * leaf * 0.9, col, 3.5, true)
			c.draw_arc(a, leaf * 0.9, (b - a).angle(), n.angle(), 14, Color(col, 0.7), 2.0, true)
			if e[5] == "double":
				c.draw_line(b, b + n * leaf * 0.9, col, 3.5, true)


func _rect() -> Rect2i: return Rect2i(_from, Vector2i.ONE).merge(Rect2i(_to, Vector2i.ONE))


func _on_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			if _touch.size() == 1:
				_down(e.position)
			elif _touch.size() == 2:      # dos dedos: mover y acercar
				_from = Vector2i(-1, -1)
				_edge = []
				_pinch = _spread()
				_plan.queue_redraw()
		else:
			if _touch.size() == 1 and _touch.has(e.index):
				_up(e.position)
			_touch.erase(e.index)
	elif e is InputEventScreenDrag and _touch.has(e.index):
		if _touch.size() == 1:
			_touch[e.index] = e.position
			_move(e.position, e.relative)
		else:
			_touch[e.index] = e.position
			var s := _spread()
			if _pinch > 10.0:
				_zoom = clampf(_zoom * s / _pinch, 1.0, 3.0)
			_pinch = s
			_pan = (_pan + e.relative / _touch.size()) if _zoom > 1.01 else Vector2.ZERO
			_plan.queue_redraw()
	_plan.accept_event()


func _spread() -> float:
	var v := _touch.values()
	return (v[0] as Vector2).distance_to(v[1]) if v.size() > 1 else 0.0


func _cell_of(p: Vector2) -> Vector2i:
	var g := _grid_of(p)
	return Vector2i(clampi(floori(g.x), 0, HomeDesign.NX - 1), clampi(floori(g.y), 0, HomeDesign.NZ - 1))


func _down(p: Vector2) -> void:
	if tool in ["room", "deck", "erase"]:
		_from = _cell_of(p)
		_to = _from
	elif tool == "hole":
		_edge = _edge_of(p)
	_plan.queue_redraw()


func _move(p: Vector2, rel: Vector2) -> void:
	if _from.x >= 0:
		_to = _cell_of(p)
	elif tool == "hole":
		_edge = _edge_of(p)
	elif tool == "move" and _zoom > 1.01:
		_pan += rel
	_plan.queue_redraw()


func _up(p: Vector2) -> void:
	match tool:
		"room", "deck", "erase":
			if _from.x >= 0:
				var r := _rect()
				_from = Vector2i(-1, -1)
				put(r)
		"hole":
			_edge = []
			tap_edge(_edge_of(p))
		"stairs":
			var c := _cell_of(p)
			keep()
			var why := HomeDesign.stairs_at(d, level, c.x, c.y, dir)
			if why != "":
				d = _undo.pop_back()
				Life.notify("Ahí no entra la escalera", why, "warn")
			_changed()
		"finish":
			var c := _cell_of(p)
			var ch := HomeDesign.cell(d, level, c.x, c.y)
			if ch in HomeDesign.LETTERS:
				_finish(ch)
	_plan.queue_redraw()


## Pinta el rectangulo con la herramienta actual. Si arranca dentro de un ambiente del mismo tipo, lo agranda.
func put(r: Rect2i) -> void:
	keep()
	var key := {"erase": ".", "deck": "_"}.get(tool, "") as String
	if tool == "room":
		var ch := HomeDesign.cell(d, level, _to.x if _to.x >= 0 else r.position.x, _to.y if _to.y >= 0 else r.position.y)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var q := HomeDesign.cell(d, level, x, z)
				if key == "" and q in HomeDesign.LETTERS and d.rooms[q].k == kind:
					key = q
		if key == "" and ch in HomeDesign.LETTERS and r.size == Vector2i.ONE:      # un toque cambia el uso
			d.rooms[ch] = {"k": kind}
			_changed()
			return
	HomeDesign.paint(d, level, r, key, kind)
	_changed()


## Borde mas cercano al dedo donde la abertura elegida tiene sentido: [eje, x, z]
func _edge_of(p: Vector2) -> Array:
	var g := _grid_of(p)
	var best := []
	var bd := 1.3
	for ax in 2:
		for dz in range(-1, 3):
			for dx in range(-1, 3):
				var x := floori(g.x) + dx
				var z := floori(g.y) + dz
				if x < 0 or z < 0 or x > HomeDesign.NX or z > HomeDesign.NZ:
					continue
				var m := Vector2(x + (0.5 if ax == 0 else 0.0), z + (0.5 if ax == 1 else 0.0))
				var dd := m.distance_to(g)
				if dd < bd and (HomeDesign.can_open(d, level, ax, x, z, hole) or HomeDesign.opening_at(d, level, ax, x, z) >= 0):
					bd = dd
					best = [ax, x, z]
	return best


func tap_edge(e: Array) -> void:
	if e.is_empty():
		Life.notify("Tocá una pared", "Esa abertura no va en ese lugar.", "warn")
		return
	keep()
	if not HomeDesign.open_at(d, level, e[0], e[1], e[2], hole):
		d = _undo.pop_back()
	_changed()


func _finish(ch: String) -> void:
	var r: Dictionary = d.rooms[ch]
	var set_ := func(k: String, v: String) -> void:
		keep()
		if v == "":
			d.rooms[ch].erase(k)
		else:
			d.rooms[ch][k] = v
		_changed()
	var pick := func(k: String, names: Dictionary) -> void:
		var o := [["Del estilo", func() -> void: set_.call(k, "")]]
		for v: String in names:
			o.append([names[v], func() -> void: set_.call(k, v)])
		ui.choose(HomeGrid.KINDS[r.k], "", o)
	var tints := {}
	for n: String in HomeStyles.TINTS:
		tints[HomeStyles.TINTS[n]] = n
	var uses := {}
	for k: String in HUE:
		uses[k] = HomeGrid.KINDS[k]
	ui.choose(HomeGrid.KINDS[r.k], "Piso: %s   ·   Pared: %s" % [HomeStyles.FLOORS.get(r.get("floor", ""), "del estilo"), HomeStyles.WALLS.get(r.get("wall", ""), "del estilo")], [
		["Cambiar el piso", func() -> void: pick.call("floor", HomeStyles.FLOORS)], ["Cambiar las paredes", func() -> void: pick.call("wall", HomeStyles.WALLS)], ["Color de pared", func() -> void: pick.call("tint", tints)],
		["Cambiar el uso", func() -> void: pick.call("k", uses)]])


# ---------------------------------------------------------------- vista 3D

func _make() -> Dictionary: return HomePlans.plan("own", d.style, hash(pid + d.style) & 0xFFFFFF, HomeDesign.clean(d))


func preview() -> void:
	if HomeDesign.area(d) < 12:
		Life.notify("Dibujá algo primero", "", "warn")
		return
	var pr: Dictionary = CityPlan.properties[pid]
	var old: Interior = world.insides.houses.get(pid)
	if old:
		old.visible = false
	var p := _make()
	_show = Interior.new()
	world.insides.add_child(_show)
	_show.setup(pid, p, Insides.xf_of(pr))
	_show.raise_shell(true)
	_show.furnish([] if d.get("empty", false) else HomeFurnish.make(p.grid, p.style, p.seed))
	_show.settle()
	_show.set_lights(world.sky.dark())
	_was = world.cam.mode
	world.cam.set_mode(WorldCamera.Mode.FREE)
	world.cam.limit = AABB()
	var x := Insides.xf_of(pr)
	var c := x * Vector3(0, 2.0, 5.0)
	world.cam.free_pos = x * Vector3(-13.0, 7.5, -14.0)
	var v := c - world.cam.free_pos
	world.cam.yaw = atan2(-v.x, -v.z)
	world.cam.pitch = atan2(v.y, Vector2(v.x, v.z).length())
	_head.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = VBoxContainer.new()
	var m := UITheme.safe_margins(self)
	_back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_back.offset_right = -m.z
	_back.offset_top = m.y + 6
	_back.add_child(UITheme.button("Volver al plano", end_preview, true))
	add_child(_back)
	ui._apply()


func showing() -> bool: return _show != null


func end_preview() -> void:
	if _show:
		_show.queue_free()
		_show = null
		world.cam.set_mode(_was)
		world.cam.behind()
		var old: Interior = world.insides.houses.get(pid)
		if old:
			old.visible = true
	if _back:
		_back.queue_free()
		_back = null
	_head.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	ui._apply()


# ---------------------------------------------------------------- obra

func confirm() -> void:
	var e := HomeDesign.errors(d)
	if not e.is_empty():
		var o := [["Completar puertas y ventanas", auto]] if HomeDesign.area(d) >= 12 else []
		ui.choose("Todavía falta algo", "\n".join(e.slice(0, 5)), o)
		return
	ui.choose("¿Construir la casa?", "%d m² en %d piso%s por %s. %s" % [HomeDesign.area(d), d.levels.size(), "s" if d.levels.size() > 1 else "", Life.money(price()), "Los muebles que compraste pasan al depósito." if not Life.estate.empty_lot(pid) else "Después podés volver a cambiarla cuando quieras."], [["Construir", build]])


func build() -> void:
	if not Life.bank.pay(price(), "Obra: " + Life.estate.info(pid).name):
		return
	var r := Life.estate.rec(pid)
	var c := float(HomeDesign.cost(d))
	var inside := world.insides.at == pid
	end_preview()
	await ui.fade(func() -> void:
		r["built"] = c
		r.erase("draft")
		Life.estate.build(pid, HomeDesign.clean(d))
		if Life.s.home == "" or not CityPlan.properties.has(Life.s.home):
			Life.s.home = pid
		world.insides.rebuild(pid)
		world.insides.free_drive()
		var pr: Dictionary = CityPlan.properties[pid]
		if inside or world.walker.global_position.distance_to(pr.origin) < 24.0:
			world.walker.place(Insides.xf_of(pr) * Vector3(0, 0.2, -7.0), float(pr.yaw) + PI)
			world.cam.behind()
		AudioManager.ui("cash", -6.0), 0.9)
	Life.notify("¡Casa terminada!", "%s ya tiene tu diseño." % Life.estate.info(pid).name, "good")
	Life.deed.emit("build_home", {"id": pid})
	Life.save_game()
	if world.net and world.net.duo:
		world.net.duo.push()
	ui.end_build()


func leave() -> void:
	end_preview()
	Life.save_game()
	ui.end_build()
