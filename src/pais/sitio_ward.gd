class_name SitioWard
extends Ward
## Un sitio famoso suelto en el campo, visto como un barrio chico: asi usa las mismas piezas que los pueblos.

func _init(s: Dictionary) -> void:
	super("pais", {"name": s.n, "jp": s.jp, "origin": Vector3(s.o[0], s.o[1], s.o[2]), "brief": {"x": 1}, "hitos": s.hitos, "caminos": s.caminos, "tren": "kamakura", "vias": [], "orilla": [], "koi": []})
	data = {"agua": []}


func height(x: float, z: float) -> float: return Pais.height(x, z)
func is_open() -> bool: return true
func close() -> void: pass
func lanes() -> Array: return []      ## los caminos del sitio no son calles con carriles


## Asfalto solo sobre los caminos pavimentados del sitio (ahi la via va al ras).
func surface(p: Vector3) -> String:
	for c: Dictionary in info.get("caminos", []):
		if c.t != "asfalto":
			continue
		for i in range(0, c.p.size() - 3, 2):
			var q := Vector2(p.x - origin.x, p.z - origin.z)
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(c.p[i], c.p[i + 1]), Vector2(c.p[i + 2], c.p[i + 3]))) < float(c.w) * 0.5 + 1.0:
				return "asphalt"
	return "sidewalk"
