extends Node
## Cuantos programas de la placa se preparan en pleno juego (cada uno es un tiron en el telefono) y en que momento.
## xvfb-run godot --path . --resolution 480x270 --rendering-method mobile --fixed-fps 10 res://tests/dev/tuberias.tscn -- [nivel]
const T := {"malla": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, "superficie": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"al dibujar": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, "afinado": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION, "2D": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS}
var w: OpenWorld
var was := {}


func note(what: String) -> void:
	var o := []
	for k: String in T:
		var n := RenderingServer.get_rendering_info(T[k])
		o.append("%s +%d" % [k, n - int(was.get(k, 0))])
		was[k] = n
	printerr("TUB %-34s %s" % [what, ", ".join(o)])


func secs(n: int) -> void:
	for i in n: await get_tree().process_frame


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://tub.json"
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.quality = -1
	GraphicsSettings.adaptive = false
	Life.dir = "user://tub_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = 660.0
	note("arranque")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	note("mundo listo")
	await secs(12)
	note("ciudad, primeros cuadros")
	w.teleport(ShibuyaPlan.arrival("akihabara"))
	await secs(20)
	note("Akihabara")
	await secs(25)
	note("Akihabara, quieto")
	if a.size() and a[0] == "partes":      # quien obliga a preparar todo de nuevo
		var g := GraphicsSettings
		for q: Array in [["mapa", w.shib.map.apply_quality], ["cielo", w.sky.apply_quality], ["bordes", g._apply_aa], ["escala", func() -> void: g._set_scale(g.scale - 0.08)],
				["filtro de sombra", func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(g.SOFT[g.look])], ["atlas de sombra", func() -> void: RenderingServer.directional_shadow_atlas_set_size(g.profile.shadow_size, true)],
				["detalle", func() -> void: get_tree().root.mesh_lod_threshold += 0.5], ["texturas", func() -> void: get_tree().root.anisotropic_filtering_level = g.ANISO[g.look]],
				["aviso", func() -> void: g.profile_changed.emit()], ["todo", g.apply], ["noche", func() -> void: Life.s.minutes = 1290.0], ["lluvia", func() -> void: Life.s.weather = "rain"], ["otra vez mapa", w.shib.map.apply_quality], ["otra vez aviso", func() -> void: g.profile_changed.emit()], ["otra vez todo", g.apply]]:
			q[1].call()
			await secs(14 if q[0] in ["noche", "lluvia"] else 5)
			note(q[0])
		w.ui.close()
		get_tree().quit()
		return
	var way: PackedVector3Array = w.graph_of("akihabara").route(w.focus(), w.focus() + Vector3(-120, 0, 160))
	for i in 40:
		w.walker.global_position = way[mini(i, way.size() - 1)] + Vector3.UP * 0.2
		w.walker.velocity = Vector3.ZERO
		w.cam.yaw += 0.3
		await get_tree().process_frame
	note("Akihabara, caminando y mirando")
	Life.s.minutes = 1290.0
	await secs(12)
	note("se hizo de noche")
	Life.s.weather = "rain"
	await secs(12)
	note("llueve")
	for l: int in [1, 0, 1]:
		GraphicsSettings._drop = GraphicsSettings.auto_level() - l
		GraphicsSettings.apply()
		await secs(6)
		note("el ajuste solo pasa a nivel %d (mira %d)" % [GraphicsSettings.level, GraphicsSettings.look])
	w.teleport(ShibuyaPlan.arrival("shibuya"))
	await secs(25)
	note("Shibuya")
	Life.s.minutes = 1440.0 * Life.day() + 660.0
	for z: String in ["osaka", "fuji", "ginzan"]:
		w._prepare(z)
		while not w.ward_ready(z):
			w.shib.work(6.0)
			await get_tree().process_frame
		w.teleport(ShibuyaPlan.arrival(z))
		await secs(25)
		note(z)
		w.cam.yaw += 2.0
		await secs(12)
		note(z + ", mirando a otro lado")
	w.ui.close()
	Life.delete_game(0)
	get_tree().quit()
