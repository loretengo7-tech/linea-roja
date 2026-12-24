extends Node
## Donde queda cada estacion y su ascensor.
func _ready() -> void:
	ShibuyaPlan.ensure()
	CityPlan.ensure()
	Terrain.ensure()
	for z: String in RailLine.STATIONS:
		var l := RailLine.new()
		add_child(l)
		if z == "": l.setup(Vector3.ZERO, [RailLine.city_rail()], null, RailLine.STATIONS[z])
		else:
			var w: Ward = ShibuyaPlan.wards[z]
			l.setup(w.origin, w.data.rails, w, RailLine.STATIONS[z])
		var u: float = l.station.u
		var p := l.spot(u, RailLine.OUT)
		print(z, " largo ", l.tracks[0].len, " centro ", p.origin - l.origin, " extremos ", l.spot(u - 48, 6).origin - l.origin, l.spot(u + 48, 6).origin - l.origin, " ascensor u ", l._lift_u(), " off ", (l._lift_at() - l.spot(l._lift_u(), 0).origin).length(), " pie ", l.lift_low - l.origin, " arriba ", l.lift_top - l.origin)
	get_tree().quit()
