extends Node
func _ready() -> void:
	for id in ["pine_a", "pine_b", "broad_a", "sakura", "momiji"]:
		var t := Models.tree(id)
		print("#", id, " ", [_n(t[0]), _n(t[1])], t[0].get_aabb().size)
	var b := Models.bambu()
	print("#bambu ", [_n(b[0]), _n(b[1])], b[0].get_aabb().size)
	get_tree().quit()
func _n(m: Mesh) -> int:
	var k := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		k += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return k
