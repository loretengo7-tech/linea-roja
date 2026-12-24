extends Node
## Vuelca los edificios de la ciudad ([x, z, ancho, fondo, alto]) para hornear cuanto cielo se ve desde cada calle.
##   godot --headless res://tests/dev/edificios.tscn -- /ruta/edificios.json   y luego   python3 tools/shibuya/cielo.py ciudad /ruta/edificios.json


func _ready() -> void:
	CityPlan.ensure()
	var o := []
	for b: Dictionary in CityPlan.buildings:
		o.append([b.c.x, b.c.z, b.w, b.d, b.h])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	f.close()
	print("edificios ", o.size())
	get_tree().quit()
