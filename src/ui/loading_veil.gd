class_name LoadingVeil
extends CanvasLayer
## Telon entre escenas. En carreras muestra circuito y condiciones mientras se carga.

var _root: Control
var _bar: ColorRect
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
	var bg := ColorRect.new()
	bg.color = UITheme.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	if is_race:
		var info := TrackRegistry.info(Game.race_config.track)
		var map := TrackMap.new()
		map.setup(TrackRegistry.data(info.id), Color(1, 1, 1, 0.10), 5.0)
		map.anchor_left = 0.45
		map.anchor_right = 0.97
		map.anchor_top = 0.08
		map.anchor_bottom = 0.92
		_root.add_child(map)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 0)
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.offset_bottom = -84
		v.offset_left = 90
		v.add_child(UITheme.label(info.name, 76, UITheme.TEXT, true))
		v.add_child(UITheme.label("%s, %s" % [Game.TIMES[Game.race_config.time].to_lower().capitalize(), Game.WEATHERS[Game.race_config.weather].to_lower()], 26, UITheme.MUTED))
		_root.add_child(v)
	_bar = ColorRect.new()
	_bar.color = UITheme.ACCENT
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bar.offset_left = 90
	_bar.offset_right = 90
	_bar.offset_top = -52
	_bar.offset_bottom = -49
	_root.add_child(_bar)
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.22)
	await tw.finished
	await get_tree().process_frame


func _process(dt: float) -> void:
	_t += dt
	if _bar:
		_bar.offset_right = 90 + 320.0 * (1.0 - exp(-_t * 0.9))


func reveal() -> void:
	for i in 3:   # Deja asentar la primera imagen (compilacion de pipelines) detras del telon
		await get_tree().process_frame
	GraphicsSettings.settle()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	await tw.finished
	queue_free()
