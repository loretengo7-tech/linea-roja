extends SceneTree
func _init():
	var P = load("res://src/world/city_plan.gd")
	var t=Time.get_ticks_msec()
	P.ensure()
	print("ms ",Time.get_ticks_msec()-t," edificios ",P.buildings.size()," locales ",P.venues.size()," props ",P.properties.size())
	for id in P.properties:
		var p=P.properties[id]; print(id," ",p.origin.round()," piso ",p.floor," ",p.address," span ",snappedf(p.span,.1))
	var mx=0.0
	for b in P.buildings: mx=max(mx,b.h)
	print("alto max ",mx)
	var T=load("res://src/world/terrain.gd")
	print("mirador ",T.height(80,-1310)," ruta pts ",T.road.size())
	quit()
