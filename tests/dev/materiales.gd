extends Node
## Escribe data/shaders.tscn: un material por cada shader del juego y por cada combinacion de StandardMaterial3D o particulas que se crea
## por codigo. Nadie la carga: existe para que el exportador (shader_baker) deje compilado todo de antemano y no haya que hacerlo en el telefono.
## Repetir si se agregan shaders o materiales:  godot --headless --path . res://tests/dev/materiales.tscn

const OUT := "res://data/shaders.tscn"
const SKIP := ["resource_local_to_scene", "resource_path", "resource_name", "script", "render_priority", "next_pass"]
var _by := {}


func _ready() -> void:
	Life.dir = "user://materiales_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look("f")}, "libre")
	var w: OpenWorld = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	while not w.is_ready_to_show:
		await get_tree().process_frame
	await _look("ciudad")
	for id: String in ShibuyaPlan.WARDS:
		await w.teleport(ShibuyaPlan.arrival(id), 0.0)
		await _look(id)
	# Un interior de cada tipo
	var seen := {}
	for v: String in CityPlan.venues:
		if not seen.has(CityPlan.venues[v].type):
			seen[CityPlan.venues[v].type] = v
	for v: String in seen.values():
		await w.teleport(CityPlan.venues[v].out, 0.0)
		for i in 40:
			await get_tree().process_frame
		_walk(get_tree().root)
	print("interiores: ", _by.size())
	w.queue_free()
	await get_tree().process_frame
	for s: String in ["res://scenes/menu.tscn"]:
		var m: Node = load(s).instantiate()
		add_child(m)
		await get_tree().create_timer(0.5).timeout
		if m.has_method("studio"):
			m.studio(true)
		await _look("menu")
		m.queue_free()
	var root := Node3D.new()
	root.name = "Shaders"
	var n := 0
	for d: String in ["res://shaders/", Estilo.DIR]:      # los de siempre y las variantes anime
		for f in DirAccess.get_files_at(d):
			if f.get_extension() == "gdshader":
				var m := ShaderMaterial.new()
				m.shader = load(d + f)
				_put(root, m, f.get_basename() + ("" if d != Estilo.DIR else "_anime"))
				n += 1
	for k: String in _by:
		_put(root, _by[k], "m%d" % root.get_child_count())
	var p := PackedScene.new()
	p.pack(root)
	ResourceSaver.save(p, OUT)
	print("shaders propios: ", n, "  combinaciones de materiales: ", _by.size())
	get_tree().quit()


func _put(root: Node, m: Material, name_: String) -> void:
	var c: Node
	if m is ParticleProcessMaterial:
		c = GPUParticles3D.new()
		c.emitting = false
		c.process_material = m
	else:
		c = MeshInstance3D.new()
		c.material_override = m
	c.name = name_
	root.add_child(c)
	c.owner = root


func _look(what: String) -> void:
	await get_tree().create_timer(1.5).timeout
	var a := _by.size()
	_walk(get_tree().root)
	print(what, ": ", _by.size() - a, " nuevas")


func _walk(n: Node) -> void:
	if n is GeometryInstance3D:
		_add(n.material_override)
		_add(n.material_overlay)
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count():
				_add(n.get_active_material(i))
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			for i in n.multimesh.mesh.get_surface_count():
				_add(n.multimesh.mesh.surface_get_material(i))
		elif n is GPUParticles3D:
			_add(n.process_material)
			for q in n.draw_passes:
				var d: Mesh = n.get_draw_pass_mesh(q)
				for i in (d.get_surface_count() if d else 0):
					_add(d.surface_get_material(i))
	for c in n.get_children(true):
		_walk(c)


## Solo cuenta lo que cambia el shader: los interruptores y modos, no los colores ni las texturas.
func _add(m: Material) -> void:
	if m == null or m is ShaderMaterial:
		return
	var key := m.get_class()
	for p: Dictionary in m.get_property_list():
		if not p.usage & PROPERTY_USAGE_STORAGE or p.name in SKIP:
			continue
		if p.type == TYPE_BOOL or p.type == TYPE_INT and p.hint in [PROPERTY_HINT_ENUM, PROPERTY_HINT_FLAGS]:
			key += "|%s=%s" % [p.name, m.get(p.name)]
		elif p.type == TYPE_OBJECT and m is ParticleProcessMaterial:
			key += "|%s=%s" % [p.name, m.get(p.name) != null]
	if not _by.has(key):
		var c := m.duplicate() as Material
		c.next_pass = null
		if m is BaseMaterial3D:
			for p: Dictionary in c.get_property_list():
				if p.type == TYPE_OBJECT and p.usage & PROPERTY_USAGE_STORAGE and p.name != "script":
					c.set(p.name, null)
		_by[key] = c
	if m.next_pass:
		_add(m.next_pass)
