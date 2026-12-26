extends Node
## Calles donde puede quedar un auto pedido desde la llegada de cada lugar: -- zona,...
func _ready() -> void:
	ShibuyaPlan.ensure()
	var a := OS.get_cmdline_user_args()
	for z: String in (a[0].split(",") if a.size() else ShibuyaPlan.infos.keys()):
		ShibuyaPlan.use(z)
		var p := ShibuyaPlan.arrival(z)
		var o := {}
		for s: Dictionary in ShibuyaPlan.of(p).lanes():
			for q: Vector3 in s.pts:
				var k := "ancha" if s.w >= 7.5 else "media" if s.w >= 5.4 else "angosta" if s.w >= 3.4 else "peatonal"
				o[k] = snappedf(minf(o.get(k, INF), q.distance_to(p)), 1)
		print("CALLES ", z, " ", o)
		if a.size() < 1: continue
		for s: Dictionary in ShibuyaPlan.of(p).lanes():
			var n := {"n": s.pts.size(), "w": s.w, "d": INF, "fuera": 0, "cruce": 0}
			for q: Vector3 in s.pts:
				n.d = snappedf(minf(n.d, q.distance_to(p)), 1)
				if not ShibuyaPlan.inside(q, 6.0): n.fuera += 1
				if ShibuyaPlan.on_crossing(q, 4.0): n.cruce += 1
			if n.d < 120.0 and s.w >= 3.4: print("  ", n)
	get_tree().quit()
