class_name TrafficKit
extends RefCounted
## Modelos livianos de trafico: una malla y un material por tipo.

const PAINTS := [Color(0.02, 0.022, 0.026), Color(0.55, 0.56, 0.57), Color(0.30, 0.31, 0.33), Color(0.72, 0.72, 0.70), Color(0.30, 0.02, 0.02), Color(0.02, 0.06, 0.20), Color(0.10, 0.12, 0.13), Color(0.42, 0.20, 0.03), Color(0.03, 0.14, 0.11), Color(0.20, 0.03, 0.22)]
static var _m: Dictionary = {}
static var _info: Dictionary = {}
static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/traffic_car.gdshader")
	return _mat


static func has(id: String) -> bool:
	return not info(id).is_empty() or FileAccess.file_exists("res://vehicles/%s/atlas.png" % id)


static func info(id: String) -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/traffic.json"))
	return _info.get(id, {})


static func mesh(id: String) -> Mesh:
	if _m.is_empty():
		var r := (load("res://assets/models/traffic.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var m := n.mesh
			for s in m.get_surface_count():
				m.surface_set_material(s, material())
			_m[String(n.name).trim_suffix("_T")] = m
		r.free()
		var k := (load("res://assets/models/traffic_pack.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			var pid := String(n.name).trim_suffix("_T")
			var pm := ShaderMaterial.new()
			pm.shader = load("res://shaders/pack_traffic.gdshader")
			pm.set_shader_parameter("atlas", load("res://vehicles/%s/atlas.png" % pid))
			pm.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
			for s in n.mesh.get_surface_count():
				n.mesh.surface_set_material(s, pm)
			_m[pid] = n.mesh
		k.free()
	return _m[id]
