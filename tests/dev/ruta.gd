extends Node
## Alturas de las calzadas de la autopista cerca de una x: tests/dev/ruta.tscn -- x
func _ready() -> void:
	var x := float(OS.get_cmdline_user_args()[0])
	CityPlan.ensure()
	ShibuyaPlan.ensure()
	ViaPlan.ensure()
	for k: String in ViaPlan.roads:
		var r: Dictionary = ViaPlan.roads[k]
		for i in r.pts.size():
			if absf(r.pts[i].x - x) < 6.0:
				var e := ShibGraph._even(r.pts)
				print(k, " u ", snappedf(r.at[i], 1), " ", r.pts[i].snappedf(0.1), " _even ", ShibGraph.along(e, r.at[i]).origin.snappedf(0.1))
	get_tree().quit()
