extends Node
## Planos de la apertura para el trailer, cuadro por cuadro y sin textos ni franjas.
## -- <carpeta> "escalera/abajo:0.2:4.3,neon/vuela:0.5:1.4"   (escenario/plano : desde : cuantos segundos)
const FPS := 24.0
var s: Apertura


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://test_trailer.json"
	Life.dir = "user://trailer_"
	SaveSystem.data.settings.quality = 3
	GraphicsSettings.apply()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Gente.look(OS.get_environment("YO") if OS.has_environment("YO") else Gente.PROTA[0])}, "vida")
	s = load("res://scenes/apertura.tscn").instantiate()
	add_child(s)
	if not s.is_ready_to_show:
		await s.ready_to_show
	s.quieta = true
	s._pantalla.visible = false
	for q: String in a[1].split(","):
		var p := q.split(":")
		var n := p[0].split("/")
		for i in Apertura.PLANOS.size():
			if Apertura.PLANOS[i][1] == n[0] and Apertura.PLANOS[i][2] == n[1]:
				await _toma(a[0].path_join(p[3] if p.size() > 3 else p[0].replace("/", "_")), float(Apertura.PLANOS[i][0]), float(p[1]), float(p[2]), p.size() > 4)
	get_tree().quit()


func _toma(dir: String, base: float, desde: float, dura: float, blanca := false) -> void:      # blanca: la luna todavia sin ponerse roja
	DirAccess.make_dir_recursive_absolute(dir)
	var v := get_viewport()
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_4X
	v.disable_3d = true
	var x := 0.0      # lo anterior corre sin dibujar, para que gestos, pelo e hilo lleguen como en vivo
	while x < desde:
		s._a(base + x)
		await get_tree().process_frame
		x += 1.0 / FPS
	v.disable_3d = false
	var t0 := Time.get_ticks_msec()
	var n := int(round(dura * FPS))
	for i in n:
		s._a(base + desde + i / FPS)
		if blanca: s._muelle.roja(0.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_jpg("%s/%04d.jpg" % [dir, i], 0.97)
	print("#toma %s %d cuadros, %d ms cada uno" % [dir.get_file(), n, (Time.get_ticks_msec() - t0) / n])
