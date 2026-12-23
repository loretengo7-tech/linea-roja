class_name Models
extends RefCounted
## Acceso por nombre a las mallas de los catalogos GLB. Reemplazar un modelo = reemplazar la malla con el mismo nombre
## o dejar un archivo assets/models/custom/<nombre>.glb, que tiene prioridad.

static var _packs: Dictionary = {}
static var _trees: Dictionary = {}


static func pack(file: String) -> Dictionary:
	if not _packs.has(file):
		var out := {}
		var root := (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
		for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var id := String(n.name)
			var over := "res://assets/models/custom/%s.glb" % id
			var src: Mesh = _first(over) if ResourceLoader.exists(over) else n.mesh
			var ro := []
			for q in src.get_surface_count():
				ro.append(WorldMaterials.role_of(src.surface_get_material(q)))
			_roles[src.get_instance_id()] = ro
			out[id] = WorldMaterials.bind(src)
		root.free()
		_packs[file] = out
	return _packs[file]


static func _first(path: String) -> Mesh:
	var r := (load(path) as PackedScene).instantiate()
	var m: Mesh = (r.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	r.free()
	return m


static func mesh(file: String, id: String) -> Mesh:
	var p := pack(file)
	if not p.has(id):
		push_error("Falta el modelo %s/%s" % [file, id])
		return BoxMesh.new()
	return p[id]


## Rol de material de cada superficie, para poder tenir muebles.
static var _roles: Dictionary = {}
static func furn_roles(m: Mesh) -> Array: return _roles.get(m.get_instance_id(), [])


static func street(id: String) -> Mesh: return mesh("street", id)
static func furn(id: String) -> Mesh: return mesh("furniture", id)
static func has_furn(id: String) -> bool: return pack("furniture").has(id)
static func item(id: String) -> Mesh: return mesh("items", id)
static func craft(id: String) -> Mesh: return mesh("craft", id)


## Arbol cercano (malla) y lejano (dos planos cruzados).
static func tree(id: String) -> Array:
	if _trees.is_empty():
		var root := (load("res://assets/models/props.glb") as PackedScene).instantiate()
		var sizes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/trees.json"))
		for k: String in sizes:
			var n := root.find_child(k, true, false) as MeshInstance3D
			if n == null:
				continue
			var m := n.mesh
			for s in m.get_surface_count():
				var nm := m.surface_get_material(s).resource_name
				var p := "res://assets/materials/%s.tres" % nm.trim_prefix("LR_")
				if ResourceLoader.exists(p):
					m.surface_set_material(s, load(p))
			var b := MeshBuffer.new()
			var w: float = sizes[k].w * 0.5
			var h: float = sizes[k].h
			for a in 2:
				var x := Vector3(w, 0, 0).rotated(Vector3.UP, a * PI * 0.5)
				var i := b.vert(-x, Vector3.UP, Vector2(0, 1))
				b.vert(x, Vector3.UP, Vector2(1, 1))
				b.vert(x + Vector3.UP * h, Vector3.UP, Vector2(1, 0))
				b.vert(-x + Vector3.UP * h, Vector3.UP, Vector2(0, 0))
				b.quad(i, i + 1, i + 2, i + 3)
			var im := ArrayMesh.new()
			im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
			var ip := "res://assets/materials/imp_%s.tres" % k
			im.surface_set_material(0, load(ip) if ResourceLoader.exists(ip) else m.surface_get_material(m.get_surface_count() - 1))
			_trees[k] = [m, im]
		root.free()
	return _trees[id]


## MultiMesh a partir de una lista de transformaciones. `extra`: colores y datos por instancia opcionales.
static func multi(m: Mesh, xf: Array, colors: Array = [], custom: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = m
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, custom[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	return n


static func mesh_from(buffers: Dictionary) -> ArrayMesh:
	var am := ArrayMesh.new()
	for m: Material in buffers:
		var b: MeshBuffer = buffers[m]
		if not b.empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.arrays())
			am.surface_set_material(am.get_surface_count() - 1, m)
	return am


static func box_shape(body: CollisionObject3D, size: Vector3, xf: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.transform = xf
	body.add_child(c)
	return c
