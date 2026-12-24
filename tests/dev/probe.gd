extends Node
## Consultas sueltas con el juego cargado: godot --headless --path . res://tests/dev/probe.tscn -- alto x z x z ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] == "alto":
		for i in range(1, a.size() - 1, 2):
			print(a[i], ",", a[i + 1], " -> ", snappedf(Terrain.height(float(a[i]), float(a[i + 1])), 0.01))
	get_tree().quit()
