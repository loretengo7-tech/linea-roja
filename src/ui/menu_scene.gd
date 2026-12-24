extends Node3D
## Menu principal: el auto elegido en un estudio y la interfaz encima. Las pantallas se arman por codigo en MenuScreens.

signal ready_to_show

var is_ready_to_show := false
var stage: GarageStage            ## el estudio 3D del garaje: se arma recien cuando hace falta
var cine: Cinema
var screens: MenuScreens


func _ready() -> void:
	if OS.has_feature("prueba"):
		_heartbeat()
	var back := CanvasLayer.new()
	back.layer = 0
	add_child(back)
	Estilo.cambio.connect(func() -> void:      # el estudio del garaje es otro en cada estilo
		if stage and is_instance_valid(stage):
			stage.queue_free()
			stage = null)
	cine = Cinema.new()
	cine.side = 1.0
	back.add_child(cine)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	screens = MenuScreens.new()
	screens.menu = self
	layer.add_child(screens)
	screens.setup()
	AudioManager.play_ambient("")
	AudioManager.play_music("music_menu" if SaveSystem.setting("music_menu") else "")
	for i in 3:
		await get_tree().process_frame
	# Una linea para diagnosticar desde el registro del telefono
	print("AKAI YORU menu listo | %s %s | %s %s | calidad %d | %.1f s" % [OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), GraphicsSettings.level, Time.get_ticks_msec() / 1000.0])
	is_ready_to_show = true
	Updater.menu_ok()
	ready_to_show.emit()
	if OS.has_feature("prueba"):
		_self_shot()
	await get_tree().create_timer(0.7).timeout      # con el menu ya a la vista
	Warm.begin()


func _process(_dt: float) -> void: Warm.pump()


## Estudio 3D con el auto elegido, o los cuadros del juego de fondo.
func studio(on: bool) -> void:
	if on and stage == null:
		stage = GarageStage.new()
		add_child(stage)
		stage.show_car(Game.race_config.car)
	get_viewport().disable_3d = not on
	cine.visible = not on
	cine.set_process(not on)


func _exit_tree() -> void: get_viewport().disable_3d = false


## Solo en el APK de prueba: cuanto tarda cada uno de los primeros cuadros.
func _heartbeat() -> void:
	for i in 40:
		print("CUADRO ", i, " a los ", Time.get_ticks_msec(), " ms")
		await get_tree().process_frame


## Solo en el APK de prueba: el emulador no puede mostrar Vulkan, asi que el juego manda su propia imagen al registro.
func _self_shot() -> void:
	await get_tree().create_timer(2.0).timeout      # el menu aparece de a poco desde negro
	for i in 2:
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(640, int(640.0 * im.get_height() / im.get_width()))
	var b := Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.6))
	for i in range(0, b.length(), 900):
		print("FOTO:", b.substr(i, 900))
	print("FOTO FIN")
