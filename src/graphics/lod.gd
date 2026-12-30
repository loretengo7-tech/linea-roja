class_name Lod
extends RefCounted
## Niveles de detalle para mallas armadas por codigo (las importadas ya los traen).

static var _done: Dictionary = {}


static func of(m: Mesh) -> Mesh:
	var am := m as ArrayMesh
	if am == null or DisplayServer.get_name() == "headless":
		return m
	if _done.has(am):
		return _done[am]
	_done[am] = am
	var tris := 0
	for s in am.get_surface_count():
		if am.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or RenderingServer.mesh_get_surface(am.get_rid(), s).has("lods"):
			return am
		tris += am.surface_get_array_index_len(s) / 3
	if tris < 240:
		return am
	var im := ImporterMesh.new()
	for s in am.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(s), [], {}, am.surface_get_material(s), am.surface_get_name(s), am.surface_get_format(s))
	im.generate_lods(60.0, 25.0, [])
	var out := im.get_mesh()
	out.resource_name = am.resource_name
	out.custom_aabb = am.custom_aabb
	_done[am] = out
	return out
