extends Node
var n := 0
var antes := ""
func _process(_d: float) -> void:
	n += 1
	var c := get_tree().current_scene
	var q: String = String(c.name) if c else "nada"
	if q != antes:
		antes = q
		print("escena ", q, " en ", n / 60.0, " s")
		if q == "OpenWorld": get_tree().quit()
	if n > 60 * 330: print("no volvio, en ", q); get_tree().quit()
