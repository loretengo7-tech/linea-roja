extends Node
## Lo que se adelanta en el menu: cuanto tarda, y que cerrar el juego a mitad de camino no lo cuelga.
## -- [segundos antes de cerrar] [suave]   (sin numero: hasta terminar)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var most := float(a[0]) if a.size() else 60.0
	var t0 := Time.get_ticks_msec()
	Warm.begin()
	print("begin ", Time.get_ticks_msec() - t0, " ms")
	var via := false
	var worst := 0
	while (Time.get_ticks_msec() - t0) / 1000.0 < most and (Warm.busy() or not via):
		var t := Time.get_ticks_usec()
		Warm.pump()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		if not via and WorkerThreadPool.is_task_completed(Warm._task):
			via = true
			print("autopista ", Time.get_ticks_msec() - t0, " ms")
		await get_tree().process_frame
	print("todo ", Time.get_ticks_msec() - t0, " ms, listo ", not Warm.busy(), ", peor cuadro %.1f ms" % (worst / 1000.0))
	if a.size() > 1:      # como el boton de salir
		await Warm.finish(get_tree())
	get_tree().quit()
