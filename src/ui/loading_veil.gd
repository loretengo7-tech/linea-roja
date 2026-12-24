class_name LoadingVeil
extends CanvasLayer
## Pantalla de carga: cuadros del juego en movimiento, un consejo y una barra que dice de verdad cuanto falta.
## En las carreras muestra ademas el circuito y las condiciones.

const TIPS := [
	"El teléfono tiene un solo mapa: marcá un lugar de cualquier ciudad y el GPS te lleva por la autopista.",
	"En la bahía y la ciudad se maneja por la derecha. En Tokio, por la izquierda.",
	"En la autopista, cada túnel sale a un barrio: Shibuya, Akihabara o Tokio.",
	"Toda la historia se puede jugar de a dos: invitá desde el teléfono, en Historia.",
	"Desde la torre de Tokio se ve toda la bahía. De noche, mejor.",
	"Los puestos de ramen abren hasta tarde. Los tres de Shibuya tienen su propio caldo.",
	"Si seguís a alguien, no te acerques cuando se da vuelta.",
	"Los centros comerciales tienen patio de comidas, juegos y terraza.",
	"Llueve y el asfalto refleja: frená antes.",
	"En la isla Umihoshi hay encuentro de autos todas las noches.",
	"Con el auto detenido podés largar carreras de una ciudad a la otra.",
	"El tren sigue siendo la forma más rápida de cruzar la bahía.",
]

var _root: Control
var _bar: ColorRect
var _back: ColorRect
var _tip: Label
var _cine: Cinema
var _goal := 0.0
var _shown := 0.0
var _t := 0.0


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func cover(is_race: bool) -> void:
	_root = Control.new()
	_root.theme = UITheme.get_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.modulate.a = 0.0
	add_child(_root)
	_cine = Cinema.new()
	_cine.quiet = is_race
	_cine.side = 0.7      # deja lugar al consejo
	_root.add_child(_cine)
	var m := UITheme.safe_margins(_root)
	var x := 54.0 + m.x
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.86)])
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 64
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_top = 0.55
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	_root.add_child(shade)
	if is_race:
		var dim := ColorRect.new()
		dim.color = Color(UITheme.INK, 0.62)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_root.add_child(dim)
		var info := TrackRegistry.info(Game.race_config.track)
		var map := TrackMap.new()
		map.setup(TrackRegistry.data(info.id), Color(1, 1, 1, 0.16), 5.0)
		map.anchor_left = 0.45
		map.anchor_right = 0.97
		map.anchor_top = 0.08
		map.anchor_bottom = 0.92
		_root.add_child(map)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 0)
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.offset_bottom = -92 - m.w
		v.offset_left = x
		v.add_child(UITheme.label(info.name, 76, UITheme.TEXT, true))
		v.add_child(UITheme.label("%s, %s" % [Game.TIMES[Game.race_config.time].to_lower().capitalize(), Game.WEATHERS[Game.race_config.weather].to_lower()], 26, UITheme.MUTED))
		_root.add_child(v)
	else:
		var logo := TextureRect.new()
		logo.texture = load("res://assets/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		logo.position = Vector2(x - 6.0, 26.0 + m.y)
		logo.size = Vector2(300, 86)
		_root.add_child(logo)
		_tip = UITheme.label("", 23)
		_tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		_tip.offset_left = x
		_tip.offset_top = -104 - m.w
		_tip.offset_right = x + 820
		_tip.offset_bottom = -66 - m.w
		_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tip.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_root.add_child(_tip)
		_next_tip()
	for k in 2:
		var b := ColorRect.new()
		b.color = Color(1, 1, 1, 0.18) if k == 0 else UITheme.ACCENT
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		b.offset_left = x
		b.offset_right = x + (420 if k == 0 else 0)
		b.offset_top = -50 - m.w
		b.offset_bottom = -46 - m.w
		_root.add_child(b)
		if k: _bar = b
		else: _back = b
	for c in _root.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.mouse_filter = Control.MOUSE_FILTER_STOP      # nada de lo de abajo recibe toques
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.25)
	await tw.finished
	await get_tree().process_frame


var _said := -1
func _next_tip() -> void:
	_said = (_said + 1 + randi() % (TIPS.size() - 1)) % TIPS.size() if _said >= 0 else randi() % TIPS.size()
	_tip.text = TIPS[_said]
	_tip.modulate.a = 0.0
	_tip.create_tween().tween_property(_tip, "modulate:a", 1.0, 0.5)


## Cuanto va, de 0 a 1. Nunca retrocede.
func progress(p: float, _what := "") -> void: _goal = maxf(_goal, p)


func _process(dt: float) -> void:
	_t += dt
	if _bar:
		_goal = maxf(_goal, 0.10 * (1.0 - exp(-_t)))
		_shown = lerpf(_shown, _goal, 1.0 - exp(-dt * 7.0))
		_bar.offset_right = _bar.offset_left + 420.0 * _shown
	if _tip and _t > 6.5:
		_t = 0.0
		_next_tip()


func reveal() -> void:
	progress(1.0)
	for i in 4:   # Deja asentar la primera imagen (compilacion de pipelines) detras del telon
		await get_tree().process_frame
	GraphicsSettings.settle()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.5)
	await tw.finished
	queue_free()
