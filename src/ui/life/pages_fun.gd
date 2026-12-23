class_name PagesFun
extends LifePages
## Gestos y bailes.


func moves(a: Dictionary) -> void:
	var b := ui.panel("Gestos y bailes", "Los bailes y las poses siguen hasta que te muevas", 0.52)
	var tab: String = a.get("tab", "Bailes")
	ui.tabs(b, Doing.MOVES.keys().map(func(k: String) -> Array: return [k, k]), tab, func(x: String) -> void: set_arg("tab", x))
	ui.buttons(b, Doing.MOVES[tab].map(func(m: Array) -> Array: return [m[0], func() -> void:
		ui.close()
		world.doing.move(m[1], m[2] if m.size() > 2 else "")]))
	if world.net.friends.is_empty():
		return
	for id: int in world.net.friends:
		ui.row(b, "Con " + world.net.friends[id].name, "Acercate para bailar juntos, abrazarse o ir de la mano", [["Opciones", func() -> void:
			ui.close()
			world.net.duo.use({"do": "menu", "id": id}), true]])
