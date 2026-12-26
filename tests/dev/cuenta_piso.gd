extends Node
## Cuenta lo sembrado en un casillero: -- x z
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Estilo.anime = true
	GraphicsSettings.level = 1
	Pais.ensure()
	var d := PaisDetalle.new()
	d.preparar()
	print("nivel ", GraphicsSettings.level)
	for t in range(0, a.size(), 2):
		var x := float(a[t])
		var z := float(a[t + 1])
		var r := Rect2(floorf(x / 128.0) * 128.0, floorf(z / 128.0) * 128.0, 128, 128)
		var e := {}
		var t0 := Time.get_ticks_msec()
		d.sembrar(r, 0, e)
		var n := {}
		var tris := 0
		for s: Dictionary in e.piso:
			for id: String in s:
				n[id] = n.get(id, 0) + s[id].size() / 16
				tris += s[id].size() / 16 * (d.mallas[id].surface_get_array_index_len(0) / 3)
		print(r, " ms ", Time.get_ticks_msec() - t0, " tris ", tris, " ", n)
	for id: String in Models.MANCHAS:
		print(id, " ", Models.mancha(id).surface_get_array_index_len(0) / 3)
	get_tree().quit()
