extends Node3D
## Menu principal: el auto elegido en un estudio y la interfaz encima. Las pantallas se arman por codigo en MenuScreens.

signal ready_to_show

var is_ready_to_show := false
var stage: GarageStage
var screens: MenuScreens


func _ready() -> void:
	stage = GarageStage.new()
	add_child(stage)
	stage.show_car(Game.race_config.car)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	screens = MenuScreens.new()
	layer.add_child(screens)
	screens.setup(stage)
	AudioManager.play_ambient("")
	AudioManager.play_music("music_menu" if SaveSystem.setting("music_menu") else "")
	for i in 3:
		await get_tree().process_frame
	# Una linea para diagnosticar desde el registro del telefono
	print("AKAI YORU menu listo | %s %s | %s %s | calidad %d | %.1f s" % [OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), GraphicsSettings.level, Time.get_ticks_msec() / 1000.0])
	is_ready_to_show = true
	ready_to_show.emit()
