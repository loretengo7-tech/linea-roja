class_name Oclusores
extends Node3D
## Paredes de los edificios de un barrio que le dicen al motor que lo que queda detras no hace falta dibujarlo (muebles de calle, gente, autos, carteles).
## Salen de tools/oclusores.gd: son las mismas paredes de la sombra, que ya vienen abiertas en las puertas de los locales.
## La busqueda cuesta procesador aunque no haya nada que tape: se prende solo donde hay paredes y mientras se esta en la calle.

const AREA := 6.0          ## metros cuadrados: los paños mas chicos no tapan nada y ocupan memoria

static var _puestos := {}


static func archivo(id: String) -> String: return "res://assets/%s/oclusores.res" % id
static func files(id: String) -> Array: return [archivo(id)].filter(func(f: String) -> bool: return ResourceLoader.exists(f))


## Una pared que ya no es la del barrio esconderia cosas a la vista: la pieza que cambio desde que se corrio la herramienta no se pone.
static func firma(m: Mesh) -> Array:
	var b := m.get_aabb()
	return [m.surface_get_array_len(0), m.surface_get_array_index_len(0), b.position.snappedf(0.01), b.size.snappedf(0.01)]


static func de(id: String, pack: ShibPack) -> Oclusores:
	var o := Oclusores.new()
	o.name = "Oclusores"
	if ResourceLoader.exists(archivo(id)):
		var d: Dictionary = (load(archivo(id)) as ShibPack).parts
		for k: String in d:
			if not pack.parts.has(k) or d[k][1] != firma(pack.parts[k]):
				push_warning("oclusores de %s: %s cambio, falta correr tools/oclusores.gd" % [id, k])
				continue
			var n := OccluderInstance3D.new()
			n.occluder = d[k][0]
			o.add_child(n)
	return o


func _enter_tree() -> void: _puestos[self] = true
func _exit_tree() -> void: _puestos.erase(self)


## Hay algo que tape alrededor de la camara.
static func hay() -> bool:
	for o: Oclusores in _puestos:
		if o.get_child_count() > 0 and o.is_visible_in_tree():
			return true
	return false


static func prender(v: Viewport, si: bool) -> void:
	if v.use_occlusion_culling != si:
		v.use_occlusion_culling = si
