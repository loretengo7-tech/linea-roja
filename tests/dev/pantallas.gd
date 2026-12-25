extends Node
## Prueba de los carteles que se mueven: los GIF propios entran en la lamina, los archivos rotos no rompen nada y, sin archivos, no queda nada prendido.
## Uso: godot --headless --path . res://tests/dev/pantallas.tscn

var bad := 0


func t(name_: String, ok: bool) -> void:
	print("OK   " if ok else "MAL  ", name_)
	bad += 0 if ok else 1


func _ready() -> void:
	var old := Tele.files()
	var put := ["zz_p1.png", "zz_p2.jpg", "zz_roto.gif", "zz_roto.png"]
	var im := Image.create(300, 500, false, Image.FORMAT_RGBA8)
	im.fill(Color.RED)
	im.save_png(Tele.folder() + "/" + put[0])
	im.fill(Color.BLUE)
	im.save_jpg(Tele.folder() + "/" + put[1])
	for n in [2, 3]:
		FileAccess.open(Tele.folder() + "/" + put[n], FileAccess.WRITE).store_string("GIF89a no es un GIF")
	var r := StreetScreens.sheet(put)
	t("entran las dos imagenes sanas y se saltean las rotas (%d)" % r[1], r[1] == 2)
	t("cada una en su fila", r[0].get_pixel(700, 60).r > 0.9 and r[0].get_pixel(700, 200).b > 0.9)
	var m := StreetScreens.material()
	for i in 120:
		await get_tree().process_frame
	t("el material muestra los propios (%s)" % m.get_shader_parameter("mios_n"), int(m.get_shader_parameter("mios_n")) >= 1)
	for n in put:
		DirAccess.remove_absolute(Tele.folder() + "/" + n)
	StreetScreens.refresh()
	for i in 60:
		await get_tree().process_frame
	t("al sacarlos vuelve a lo de antes", int(m.get_shader_parameter("mios_n")) == 0 or not old.is_empty())
	print("pantallas: ", "todo bien" if bad == 0 else "%d mal" % bad)
	get_tree().quit(bad)
