class_name SitioWard
extends Ward
## Un sitio famoso suelto en el campo, visto como un barrio chico: asi usa las mismas piezas que los pueblos.

func _init(s: Dictionary) -> void:
	super("pais", {"name": s.n, "jp": s.jp, "origin": Vector3(s.o[0], s.o[1], s.o[2]), "brief": {"x": 1}, "hitos": s.hitos, "vias": [], "orilla": [], "koi": []})
	data = {"agua": []}


func height(x: float, z: float) -> float: return Pais.height(x, z)
func is_open() -> bool: return true
func close() -> void: pass
