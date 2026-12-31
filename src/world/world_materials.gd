class_name WorldMaterials
extends RefCounted
## Materiales por rol (W_<rol> en los GLB). Compartidos: miles de objetos usan una decena de materiales.

static var _cache: Dictionary = {}
static var _lock := Mutex.new()


static func role_of(m: Material) -> String:
	var n := m.resource_name if m else ""
	return n.substr(2) if n.begins_with("W_") else ""


static func for_slot(m: Material, tint := Color(0, 0, 0, 0)) -> Material:
	var r := role_of(m)
	return m if r == "" else get_role(r, tint)


static func get_role(role: String, tint := Color(0, 0, 0, 0)) -> Material:
	_lock.lock()      # tambien los piden los hilos que arman geometria
	var m := _role(role, tint)
	_lock.unlock()
	return m


static func _role(role: String, tint: Color) -> Material:
	var use_tint := tint.a > 0.0 and role in ["tint", "cortina", "fabric", "leather", "wood", "paint", "emit", "marble"]
	var key := role + (tint.to_html() if use_tint else "")
	if _cache.has(key):
		return _cache[key]
	var out: Material
	match role:
		"emit", "screen":
			var e := ShaderMaterial.new()
			e.shader = preload("res://shaders/glow_surface.gdshader")
			e.set_shader_parameter("energy", 1.6 if role == "screen" else 3.2)
			if use_tint:
				e.set_shader_parameter("tint", tint)
			out = e
		"glass":
			var g := StandardMaterial3D.new()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.albedo_color = Color(0.55, 0.68, 0.72, 0.22)
			g.roughness = 0.04
			g.metallic_specular = 0.8
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			out = g
		"shell":
			var h := ShaderMaterial.new()
			h.shader = preload("res://shaders/interior.gdshader")
			_mats(h)
			out = h
		"art":
			var t := StandardMaterial3D.new()
			t.albedo_texture = preload("res://assets/textures/art.png")
			t.vertex_color_use_as_albedo = true
			t.roughness = 0.82
			t.metallic_specular = 0.25
			out = t
		"photo", "photo2", "photocut", "muebles":      # modelos fotorrealistas: textura de un atlas comun, rugosidad y metal en el color del vertice
			var q := ShaderMaterial.new()
			q.shader = load("res://shaders/photo.gdshader") if role != "photocut" else load("res://shaders/photo_cut.gdshader")
			q.set_shader_parameter("tex", load("res://assets/textures/" + {"photo": "photo.webp", "photo2": "photo2.webp", "muebles": "muebles.webp", "photocut": "photocut.png"}[role]))
			out = q
		"goods", "goods2":      # mercaderia de las tiendas (tools/productos.py)
			var g := ShaderMaterial.new()
			g.shader = load("res://shaders/goods.gdshader")
			g.set_shader_parameter("tex", load("res://assets/textures/productos.webp"))
			out = g
		"japan":
			var j := StandardMaterial3D.new()
			j.albedo_texture = load("res://assets/textures/art_jp.webp")
			j.vertex_color_use_as_albedo = true
			j.roughness = 0.7
			j.metallic_specular = 0.3
			out = j
		"tela":
			out = Tela.material()
		"japanlit":      # el mismo dibujo con luz propia: faroles, cartas luminosas, pantallas
			var l := StandardMaterial3D.new()
			l.albedo_texture = load("res://assets/textures/art_jp.webp")
			l.vertex_color_use_as_albedo = true
			l.emission_enabled = true
			l.emission_texture = load("res://assets/textures/art_jp.webp")
			l.emission_energy_multiplier = 1.0
			out = l
		"glassdark":
			var d := StandardMaterial3D.new()
			d.albedo_color = Color(0.012, 0.015, 0.02)
			d.roughness = 0.04
			d.metallic_specular = 0.8
			out = d
		"water":
			var w := ShaderMaterial.new()
			w.shader = preload("res://shaders/pool.gdshader")
			w.set_shader_parameter("n_tex", preload("res://assets/textures/water_normal.png"))
			out = w
		_:
			var s := ShaderMaterial.new()
			s.shader = preload("res://shaders/surface.gdshader")
			var p: Array = {
				"matte": [0.0, 0.78, 0.0, 0], "gloss": [0.0, 0.26, 0.35, 0], "metal": [0.88, 0.36, 0.0, 0], "chrome": [1.0, 0.08, 0.0, 0],
				"fabric": [0.0, 0.92, 0.0, 1], "tint": [0.0, 0.7, 0.0, 1], "cortina": [0.0, 0.7, 0.0, 1], "wood": [0.0, 0.48, 0.15, 2], "marble": [0.0, 0.12, 0.5, 3], "leather": [0.0, 0.42, 0.15, 4],
				"rubber": [0.0, 0.86, 0.0, 0], "paint": [0.35, 0.3, 0.9, 0],
			}.get(role, [0.0, 0.7, 0.0, 0])
			s.set_shader_parameter("metallic", p[0])
			s.set_shader_parameter("roughness", p[1])
			s.set_shader_parameter("clear", p[2])
			s.set_shader_parameter("kind", p[3])
			_mats(s)
			if role == "cortina": s.set_shader_parameter("cuelga", 1.0)
			if use_tint:
				s.set_shader_parameter("tint", tint)
			out = s
	_cache[key] = out
	return out


## Copia de una malla con materiales que de noche reciben la luz de la calle (los de los muebles no la reciben: estan adentro).
static var _outside: Dictionary = {}
static func street(mesh: Mesh) -> Mesh:
	var out: Mesh = mesh.duplicate()
	for s in out.get_surface_count():
		var m := out.surface_get_material(s) as ShaderMaterial
		if m == null or m.shader != preload("res://shaders/surface.gdshader"):
			continue
		if not _outside.has(m):
			_outside[m] = m.duplicate()
			_outside[m].set_shader_parameter("street", 1.0)
		out.surface_set_material(s, _outside[m])
	return out


static func _mats(m: ShaderMaterial) -> void:
	m.set_shader_parameter("mat_c", preload("res://assets/textures/interior_c.webp"))
	m.set_shader_parameter("mat_n", preload("res://assets/textures/interior_n.webp"))


## Copia de una malla con los materiales del juego ya puestos (apta para MultiMesh).
static func bind(mesh: Mesh) -> Mesh:
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, for_slot(mesh.surface_get_material(s)))
	return mesh
