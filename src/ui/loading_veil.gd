class_name LoadingVeil
extends CanvasLayer
## Pantalla de carga: cuadros del juego en movimiento, un consejo y una barra que dice de verdad cuanto falta.
## En las carreras muestra ademas el circuito y las condiciones.

const TIPS := [
	"Akari solo se deja ver por quien lleva el hilo. Si alguien te mira raro cuando le hablás, es por eso.",
	"Toda la historia se puede jugar de a dos: invitá desde el teléfono, en Historia.",
	"El lugar de la misión queda marcado en el mapa, con el camino y una columna de luz.",
	"Todo Japón está unido: se puede ir de un pueblo a otro caminando, en tren o por la ruta.",
	"De noche cierran casi todas las tiendas. Buscá las que dicen 24 h.",
	"En los pueblos la vida cuesta menos, y hay terrenos para construir tu casa.",
	"Los puestos de ramen abren hasta tarde, y cada uno tiene su propio caldo.",
	"Yoru no es un gato cualquiera. Si se queda mirando un lugar, vale la pena acercarse.",
	"Hay farolitos que nadie prende hace años.",
	"Después de comer algo rico, sentate un rato en un banco. Nadie te apura.",
	"El tren es la forma más rápida de cruzar el país. Y la más linda.",
	"El viento mueve los furin cuando alguien está por llegar.",
]

var _root: Control
var _hilo: Control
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
		var alto := TextureRect.new()      # el cielo de dia no se come el titulo
		var ga := GradientTexture2D.new()
		ga.gradient = Gradient.new()
		ga.gradient.colors = PackedColorArray([Color(0.09, 0.01, 0.06, 0.72), Color(0.09, 0.01, 0.06, 0.0)])
		ga.fill = GradientTexture2D.FILL_RADIAL
		ga.fill_from = Vector2(0.12, 0.0)
		ga.fill_to = Vector2(0.62, 0.0)
		alto.texture = ga
		alto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		alto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_root.add_child(alto)
		var t := HiloMenu.titulo(72)
		t.position = Vector2(x - 2.0, 24.0 + m.y)
		_root.add_child(t)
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
	_hilo = Control.new()      # la barra es el hilo rojo, que se va atando
	_hilo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hilo.offset_left = x
	_hilo.offset_right = x + 440.0
	_hilo.offset_top = -62 - m.w
	_hilo.offset_bottom = -34 - m.w
	_hilo.draw.connect(_dibuja)
	_root.add_child(_hilo)
	for c in _root.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.mouse_filter = Control.MOUSE_FILTER_STOP      # nada de lo de abajo recibe toques
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.25)
	await tw.finished
	await get_tree().process_frame


var _onda := 0.0
func _dibuja() -> void:
	var p := PackedVector2Array()
	for i in 45:
		var u := i / 44.0
		p.append(Vector2(u * 430.0, 14.0 + sin(u * 11.0 + _onda * 1.3) * 3.2 * sin(u * PI)))
	_hilo.draw_polyline(p, Color(1, 0.93, 0.88, 0.22), 1.4, true)
	var n := clampi(int(_shown * 44.0), 1, 44)
	var h := p.slice(0, n)
	h.append(p[n].lerp(p[mini(n + 1, 44)], fmod(_shown * 44.0, 1.0)) if n < 44 else p[44])
	_hilo.draw_polyline(h, Color(1.0, 0.12, 0.14, 0.18), 9.0, true)
	_hilo.draw_polyline(h, HiloMenu.ROJO, 2.6, true)
	HiloMenu.monito(_hilo, h[-1], 6.0, 0.5 + 0.5 * sin(_onda * 2.4))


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
	if _hilo:
		_goal = maxf(_goal, 0.10 * (1.0 - exp(-_t)))
		_shown = lerpf(_shown, _goal, 1.0 - exp(-dt * 7.0))
		_onda += dt
		_hilo.queue_redraw()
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
