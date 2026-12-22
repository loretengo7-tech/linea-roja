class_name LifePages
extends RefCounted
## Base de los modulos de pantallas. Cada funcion publica es una pantalla: `func banco(a: Dictionary)`.

var ui: LifeUI
var world: OpenWorld


## Ejecuta y vuelve a dibujar la pantalla actual.
func act(f: Callable) -> Callable:
	return func() -> void:
		f.call()
		ui.refresh()


func set_arg(k: String, v: Variant) -> void:
	ui.args[k] = v
	ui.refresh()


func go(name_: String, pos: Vector3) -> void:
	world.set_target(name_, pos)
	ui.close()
	Life.notify("Destino marcado", name_)
