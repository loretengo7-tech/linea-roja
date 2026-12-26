extends Node
## La escena final corriendo sola (reloj propio) con una partida: al terminar tiene que volver al mundo.
func _ready() -> void:
	SaveSystem.path = "user://test_final.json"
	Life.dir = "user://final_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "vida")
	await get_tree().process_frame
	get_tree().root.add_child.call_deferred(load("res://tests/dev/final_vivo_ojo.gd").new())
	Game.change_scene.call_deferred("res://scenes/final.tscn")
