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


# ---------------------------------------------------------------- muebles (furniture.bin: cada uno se lee al usarlo)

## Muebles propios, modelos de dominio publico (tools/import_libs.py) tanda japonesa (tools/models/furniture_japan.py) mercaderia de tiendas (tools/productos.py)
## y muebles de estilo anime (tools/muebles_anime.py), que reemplazan a los propios del mismo nombre. Los productos de tienda salen de tools/compras.py
const FURN := ["res://assets/models/furniture.bin", "res://assets/models/furniture_libs.bin", "res://assets/models/furniture_japan.bin", "res://assets/models/furniture_tiendas.bin", "res://assets/models/furniture_anime.bin", "res://assets/models/furniture_compras.bin", "res://assets/models/furniture_historia.bin"]
static var _furn_at: Dictionary = {}      ## id -> [desde, comprimido, crudo, [[rol, vertices, indices]], aabb, archivo]
static var _furn_mesh: Dictionary = {}
static var lite := false      ## calidad baja o media: en las gondolas solo se dibuja la primera fila (lo fija GraphicsSettings)
static var _furn_raw: Dictionary = {}
static var _lock := Mutex.new()


static func _furn_index() -> Dictionary:
	if _furn_at.is_empty():
		var all := {}
		for k in FURN.size():
			var f := FileAccess.open(FURN[k], FileAccess.READ)
			if f == null:
				continue
			var n := f.get_32()
			var d: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
			for id: String in d:
				d[id][0] = int(d[id][0]) + 4 + n
				d[id].append(k)
				all[id] = d[id]
		_furn_at = all
	return _furn_at


## Vertices de un mueble en memoria: [[rol, posiciones, normales, colores, uv, indices], ...]. Se puede llamar desde otro hilo.
static func furn_data(id: String) -> Array:
	_lock.lock()
	if not _furn_raw.has(id):
		var out := []
		var over := "res://assets/models/custom/%s.glb" % id
		if ResourceLoader.exists(over):
			var m := _first(over)
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var k: int = a[Mesh.ARRAY_VERTEX].size()
				var c := PackedColorArray()
				var u := PackedVector2Array()
				c.resize(k)
				c.fill(Color.WHITE)
				u.resize(k)
				out.append([WorldMaterials.role_of(m.surface_get_material(s)), a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] else c, a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] else u, a[Mesh.ARRAY_INDEX]])
		elif _furn_index().has(id):
			var e: Array = _furn_at[id]
			var f := FileAccess.open(FURN[e[5]], FileAccess.READ)
			f.seek(int(e[0]))
			var b := f.get_buffer(int(e[1])).decompress(int(e[2]), FileAccess.COMPRESSION_DEFLATE)
			var o := 0
			for s: Array in e[3]:
				var n := int(s[1])
				var k := int(s[2])
				out.append([s[0], b.slice(o, o + n * 12).to_vector3_array(), b.slice(o + n * 12, o + n * 24).to_vector3_array(), b.slice(o + n * 24, o + n * 40).to_color_array(), b.slice(o + n * 40, o + n * 48).to_vector2_array(), b.slice(o + n * 48, o + n * 48 + k * 4).to_int32_array()])
				o += n * 48 + k * 4
		if id == "curtain_open": _cortina(out)
		_furn_raw[id] = out
	var r: Array = _furn_raw[id]      # se lee con el cerrojo puesto: otro hilo puede estar vaciando la lista
	_lock.unlock()
	return r


## Las cortinas de casa se inflan con la brisa: el alfa del color guarda cuanto cuelga cada punto (0 arriba, 63/255 abajo; HomePack le suma hacia donde miran).
static func _cortina(d: Array) -> void:
	for s: Array in d:
		if s[0] != "tint": continue
		s[0] = "cortina"
		var v: PackedVector3Array = s[1]
		var c: PackedColorArray = s[3]
		var nn: PackedVector3Array = s[2]
		var izq := {}      # el paño derecho traia las dos caras cruzadas, y con eso su sombra horneada en negro: se toma la del izquierdo
		for i in v.size():
			if v[i].x < 0.0: izq[Vector4i(roundi(v[i].x * -200.0), roundi(v[i].y * 50.0), roundi((v[i].z + (0.004 if nn[i].z < 0.0 else 0.0)) * 200.0), int(nn[i].z > 0.0))] = c[i]
		for i in v.size():
			if v[i].x > 0.0: c[i] = izq.get(Vector4i(roundi(v[i].x * 200.0), roundi(v[i].y * 50.0), roundi((v[i].z + (0.004 if nn[i].z > 0.0 else 0.0)) * 200.0), int(nn[i].z > 0.0)), c[i])
		for i in c.size(): c[i].a = roundf(clampf((2.40 - v[i].y) / 2.40, 0.0, 1.0) * 63.0) / 255.0
		s[3] = c
		var ix: PackedInt32Array = s[5]      # y se descruzan
		var ya := {}
		for i in range(0, ix.size(), 3):
			var de := 1.0 if (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]]).z > 0.0 else -1.0
			for k in 3:
				if v[ix[i + k]].x > 0.0 and not ya.has(ix[i + k]):
					ya[ix[i + k]] = true
					v[ix[i + k]].z += de * 0.004
		s[1] = v


## Olvida los vertices ya usados (la malla de la placa sigue viva).
static func furn_trim() -> void:
	_lock.lock()
	_furn_raw.clear()
	_lock.unlock()


## Se consulta miles de veces al calcular un local, tambien desde otros hilos: por eso se guarda y lleva su propio cerrojo.
static var _boxes: Dictionary = {}
static var _box_lock := Mutex.new()
static func furn_box(id: String) -> AABB:
	_box_lock.lock()
	if not _boxes.has(id):
		var e: Variant = _furn_index().get(id)
		if e == null or ResourceLoader.exists("res://assets/models/custom/%s.glb" % id):
			_boxes[id] = furn(id).get_aabb()
		else:
			var a: Array = e[4]
			_boxes[id] = AABB(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]))
	var b: AABB = _boxes[id]
	_box_lock.unlock()
	return b


static func furn(id: String) -> Mesh:
	if lite and id.begins_with("gd_"):
		return _furn(id, true)
	return _furn(id, false)


static func furn_ready(id: String) -> bool: return _furn_mesh.has(id + ("~" if lite and id.begins_with("gd_") else ""))


static func _furn(name_: String, few: bool) -> Mesh:
	var id := name_ + ("~" if few else "")
	if not _furn_mesh.has(id):
		var d := furn_data(name_)
		if few:
			d = d.filter(func(s: Array) -> bool: return s[0] != "goods2")
		if d.is_empty():
			push_error("Falta el mueble %s" % id)
			return BoxMesh.new()
		if name_.begins_with("jp_noren") and Tela.hay():      # el paño, con pliegues y viento
			d = Tela.vestir(d)
		var m := ArrayMesh.new()
		var ro := []
		for s: Array in d:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = s[1]
			a[Mesh.ARRAY_NORMAL] = s[2]
			a[Mesh.ARRAY_COLOR] = s[3]
			a[Mesh.ARRAY_TEX_UV] = s[4]
			if s.size() > 6:
				a[Mesh.ARRAY_TEX_UV2] = s[6]
			a[Mesh.ARRAY_INDEX] = s[5]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(m.get_surface_count() - 1, WorldMaterials.get_role(s[0]))
			ro.append(s[0])
		_roles[m.get_instance_id()] = ro
		_furn_mesh[id] = m
	return _furn_mesh[id]


## Triangulos de un mueble, sin leer sus vertices.
static func furn_tris(id: String) -> int:
	var n := 0
	for q: Array in _furn_index().get(id, [0, 0, 0, []])[3]:
		n += int(q[2]) / 3
	return n


static func has_furn(id: String) -> bool: return _furn_index().has(id) or ResourceLoader.exists("res://assets/models/custom/%s.glb" % id)
static func furn_ids() -> Array: return _furn_index().keys()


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
## Producto: de los objetos propios o de los muebles y platos (cm_ jp_ ph_, y cp_ = los de tools/compras.py).
static func item(id: String) -> Mesh: return furn(id) if not pack("items").has(id) and has_furn(id) else mesh("items", id)
static func has_item(id: String) -> bool: return pack("items").has(id) or has_furn(id)
static func craft(id: String) -> Mesh: return mesh("craft", id)


## Al cambiar de estilo: los arboles y plantas se vuelven a armar cuando se pidan de nuevo.
static func olvidar() -> void:
	for d: Dictionary in [_trees, _lejos, _bosque, _roji, _manchas]:
		d.clear()


## Arbol cercano (malla) y lejano (dos planos cruzados).
static func tree(id: String) -> Array:
	if Estilo.arboles and _real(id) != null:
		return [_real(id + "_l" if arbol_liviano else id), _real(id + "_l")]
	if LEJOS_B.has(id):
		return [bosque(id), lejano(id)]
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
		if Estilo.mundo:
			_arboles_anime()
			return _trees[id]
		_bloom("sakura", "broad_b", Color(1.0, 0.70, 0.80, 0.94))
		_bloom("ginkgo", "broad_a", Color(0.95, 0.70, 0.14, 0.86))
		_bloom("momiji", "broad_b", Color(0.86, 0.22, 0.12, 0.92))
	return _trees[id]


## Arbol muy lejano: un cuadro que mira a la camara con el arbol ya pintado (tools/estilo/lejos.gd). Lado de cada celda, en metros.
const LEJOS := {"broad_a": 12.1, "broad_b": 10.53, "sakura": 10.53, "ginkgo": 12.1, "momiji": 10.53, "bush_a": 4.16, "pine_a": 16.07, "pine_b": 21.42}
const LEJOS_B := {"sugi": 19.76, "sugi_b": 26.0, "cipres": 14.56, "haya": 15.08, "zelkova": 12.0, "arbolito": 5.82, "kaki": 6.45, "karamatsu": 13.52, "pino_rojo": 13.52, "pino_joven": 7.28, "abeto": 9.36, "abedul": 11.44, "abedul_b": 8.32, "abedul_o": 10.4, "roble_o": 8.84, "seco": 7.28}
const REAL_LEJOS := {"broad_a": 11.45, "broad_b": 8.95, "haya": 15.1, "zelkova": 11.45, "arbolito": 5.83, "kaki": 6.46, "sakura": 9.07, "momiji": 7.93, "ginkgo": 12.49, "abedul": 11.45, "abedul_b": 8.33, "abedul_o": 10.41, "roble_o": 8.85, "bush_a": 3.06, "pine_a": 13.52, "pine_b": 18.72, "sugi": 19.76, "sugi_b": 26.0, "cipres": 14.56, "karamatsu": 13.52, "pino_rojo": 13.52, "pino_joven": 7.28, "abeto": 9.36}
static var _lejos: Dictionary = {}
static func lejano(id: String) -> Mesh:
	var real: bool = Estilo.arboles and REAL_LEJOS.has(id)
	if not real and not Estilo.mundo and not LEJOS_B.has(id):
		return tree(id)[1]
	if not _lejos.has(id):
		var otra := LEJOS_B.has(id)      # las especies de tools/bosque.py tienen su propia hoja
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/arbol_lejos.gdshader")
		m.set_shader_parameter("tex", load("res://assets/real/lejos.png" if real else "res://assets/anime/%s/lejos.png" % ("bosque" if otra else "plantas")))
		m.set_shader_parameter("claro", 0.74 if real else 1.0)
		var i := 0
		var med: Dictionary = REAL_LEJOS if real else LEJOS_B if otra else LEJOS
		var alto := 1.0 / 6.0 if real else 0.25 if otra else 0.5
		for k: String in med:
			var b := MeshBuffer.new()
			var l: float = med[k]
			var u := Vector2(i % 4, i / 4) * Vector2(0.25, alto)
			var pie: float = 0.0 if real else PIE.get(k, 0.0)
			var a := b.vert(Vector3(-l * 0.5, -pie, 0), Vector3.BACK, u + Vector2(0.002, alto - 0.001))
			b.vert(Vector3(l * 0.5, -pie, 0), Vector3.BACK, u + Vector2(0.248, alto - 0.001))
			b.vert(Vector3(l * 0.5, l - pie, 0), Vector3.BACK, u + Vector2(0.248, 0.002))
			b.vert(Vector3(-l * 0.5, l - pie, 0), Vector3.BACK, u + Vector2(0.002, 0.002))
			b.quad(a, a + 1, a + 2, a + 3)
			_lejos[k] = mesh_from({m: b})
			(_lejos[k] as ArrayMesh).custom_aabb = AABB(Vector3(-l, 0, -l) * 0.5, Vector3(l, l, l))
			i += 1
	return _lejos[id]


## Copas de ramilletes (tools/estilo/arboles.py) en lugar de las hojas realistas; pinos y palmeras quedan.
const HOJAS := {      # sombra, medio, claro y punta
	"broad_a": ["1d5054", "327a4a", "62a046", "a6c85c"], "broad_b": ["1d4c56", "2f7452", "579a4c", "9cc566"], "bush_a": ["1b4a4a", "2b6c46", "529042", "8fb856"],
	"sakura": ["c870a0", "e68fb4", "f5adc8", "ffd8e4"], "ginkgo": ["9a4726", "cc7622", "e8a42e", "f6d060"], "momiji": ["7a1f2c", "b8322a", "e0562e", "f79a4a"]}
static func _arboles_anime() -> void:
	var r := (load("res://assets/anime/plantas/arboles.glb") as PackedScene).instantiate()
	for id: String in HOJAS:
		var de: String = {"sakura": "broad_b", "ginkgo": "broad_a", "momiji": "broad_b"}.get(id, id)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/arbol_anime.gdshader")
		m.set_shader_parameter("tex", load("res://assets/anime/plantas/hojas.png"))
		for i in 4:
			m.set_shader_parameter(["sombra", "medio", "claro", "punta"][i], Color(HOJAS[id][i]))
		var o := []
		for q: String in ["", "_l"]:
			var h := ((r.find_child(de + q, true, false) as MeshInstance3D).mesh as Mesh).duplicate() as Mesh
			h.surface_set_material(0, m)
			o.append(h)
		_trees[id] = o
	r.free()


## Mata de bambu: cañas segmentadas que se abren arriba y penachos de hojas. [de cerca, de lejos]
static var _bambu: Array = []
static func bambu() -> Array:
	if _bambu.is_empty():
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/arbol_anime.gdshader")
		mt.set_shader_parameter("tex", load("res://assets/anime/plantas/hojas.png"))
		mt.set_shader_parameter("sway", 0.11)
		for i in 4:
			mt.set_shader_parameter(["sombra", "medio", "claro", "punta"][i], Color(["2c5a3a", "4f8a3c", "86b84a", "c4dc72"][i]))
		for far: bool in [false, true]:
			var r := RandomNumberGenerator.new()
			r.seed = 5
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var put := func(v: Vector3, n: Vector3, uv: Vector2, c: float) -> void:
				st.set_color(Color(c, 1.0, 0.0))
				st.set_normal(n)
				st.set_uv(uv)
				st.add_vertex(v)
			for c in 3 if far else 6:
				var a := r.randf() * TAU
				var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.15, 1.1)
				var top := o * 1.9 + Vector3.UP * r.randf_range(8.5, 11.5)
				var w := 0.07 if far else 0.05
				for s in 3 if far else 4:
					var n0 := Vector3(cos(s * TAU / 3.0), 0, sin(s * TAU / 3.0))
					var n1 := Vector3(cos((s + 1) * TAU / 3.0), 0, sin((s + 1) * TAU / 3.0))
					if s == 3:
						continue
					for q: Array in [[o + n0 * w, n0], [o + n1 * w, n1], [top + n1 * w * 0.4, n1], [o + n0 * w, n0], [top + n1 * w * 0.4, n1], [top + n0 * w * 0.4, n0]]:
						put.call(q[0], q[1], Vector2(2.0, 0.0), 0.75)
				for k in 4 if far else 9:
					var t := r.randf_range(0.42, 1.0)
					var p := o.lerp(top, t)
					var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 0.15), r.randf_range(-1, 1)).normalized()
					var side := d.cross(Vector3.UP).normalized() * (1.0 if far else 0.62)
					var l := d * (2.1 if far else 1.35)
					var nn := (Vector3.UP + d * 0.5).normalized()
					for q: Array in [[p - side, Vector2(0, 1)], [p + side, Vector2(1, 1)], [p + side + l, Vector2(1, 0)], [p - side, Vector2(0, 1)], [p + side + l, Vector2(1, 0)], [p - side + l, Vector2(0, 0)]]:
						put.call(q[0], nn, q[1], 0.35 + t * 0.6)
			st.set_material(mt)
			_bambu.append(st.commit())
	return _bambu


## Coche del tren: el de la punta o uno del medio (tools/tren_modelo.py). La franja lleva el color de la linea.
static var _train: Dictionary = {}
static func train(head: bool) -> Mesh:
	var id := "cabecera" if head else "vagon"
	if not _train.has(id):
		var m := _first("res://assets/anime/tren/%s.glb" % id)
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/tren_tex.gdshader")
		s.set_shader_parameter("tex", load("res://assets/anime/tren/%s.webp" % id))
		m.surface_set_material(0, s)
		_train[id] = m
	return _train[id]


static func train_inside() -> Mesh:
	if not _train.has("interior"):
		var m := _first("res://assets/anime/tren/interior.glb")
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/pueblo_tex.gdshader")
		m.surface_set_material(0, s)
		_train["interior"] = m
	return _train["interior"]


## Piezas de Hoshimi-cho: las propias (pueblo.glb, un solo material) y los edificios con textura.
static var _pueblo: Dictionary = {}
static var pueblo_mat: ShaderMaterial
static func pueblo(id: String) -> Mesh:
	const DIR := "res://assets/anime/pueblo/"
	if _pueblo.is_empty():
		pueblo_mat = ShaderMaterial.new()
		pueblo_mat.shader = load("res://shaders/pueblo.gdshader")
		pueblo_mat.set_shader_parameter("mat_c", load("res://assets/textures/interior_c.webp"))
		for g: String in ["pueblo", "campo"]:
			var r := (load(DIR + g + ".glb") as PackedScene).instantiate()
			for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
				n.mesh.surface_set_material(0, pueblo_mat)
				_pueblo[String(n.name)] = n.mesh
			r.free()
	if not _pueblo.has(id):
		var m := _first(DIR + id + ".glb")
		for q in m.get_surface_count():
			var k := m.surface_get_material(q).resource_name
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/pueblo_tex.gdshader")
			if k != "c":
				s.set_shader_parameter("con_tex", true)
				s.set_shader_parameter("tex", load(DIR + "%s_%s.webp" % [id, k.trim_prefix("t")]))
				s.set_shader_parameter("luces", id == "inakaya" or id == "expendedora")
			m.surface_set_material(q, s)
		_pueblo[id] = m
	return _pueblo[id]


## Objetos de la cultura japonesa (tools/objetos_japon.py): un solo material para todos.
static var _japon: Dictionary = {}
static func japon(id: String) -> Mesh:
	if _japon.is_empty():
		_hoja("japon")
	if not _japon.has(id):
		_hoja("lugares")
	if not _japon.has(id):
		_hoja("fiesta")
	return _japon[id]


## El avion de Akai Yoru Air (tools/avion.py), con las partes que se pidan: cuerpo, alas, tren, cabina.
static var _aire: Dictionary = {}
static func avion(partes: Array) -> MeshInstance3D:
	if _aire.is_empty():
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/pueblo_tex.gdshader")
		s.set_shader_parameter("con_tex", true)
		s.set_shader_parameter("tex", load("res://assets/anime/avion/avion.webp"))
		var m := _first("res://assets/anime/avion/avion.glb")
		for q in m.get_surface_count():
			_aire[m.surface_get_material(q).resource_name] = m.surface_get_arrays(q)
		_aire[""] = s
	var k := ArrayMesh.new()
	for p: String in partes:
		k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _aire[p])
		k.surface_set_material(k.get_surface_count() - 1, _aire[""])
	var n := MeshInstance3D.new()
	n.mesh = k
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if "alas" in partes:
		n.add_child(_luces_avion())
	return n


## Roja en la punta izquierda, verde en la derecha, blanca en la cola, destellos en las puntas y baliza roja arriba y abajo.
static var _nav: ArrayMesh
static func _luces_avion() -> MeshInstance3D:
	if _nav == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
		for l: Array in [[Vector3(-25.96, 6.66, 9.35), Color(1, 0.06, 0.04), 0.0, 0.0], [Vector3(26.0, 6.66, 9.35), Color(0.04, 1, 0.25), 0.0, 0.0], [Vector3(0, 5.6, 24.0), Color(1, 0.96, 0.88), 0.0, 0.0],
				[Vector3(-25.96, 6.7, 9.75), Color(1, 1, 1), 0.0, 1.0], [Vector3(26.0, 6.7, 9.75), Color(1, 1, 1), 0.0, 1.0], [Vector3(0, 7.0, 1.0), Color(1, 0.05, 0.03), 0.45, 2.0], [Vector3(0, 1.5, 2.0), Color(1, 0.05, 0.03), 0.95, 2.0]]:
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				v.append(l[0]); c.append(l[1]); uv.append(Vector2(l[2], l[3])); uv2.append(e)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2
		_nav = ArrayMesh.new()
		_nav.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/luz_avion.gdshader")
		_nav.surface_set_material(0, s)
	var n := MeshInstance3D.new()
	n.mesh = _nav
	n.extra_cull_margin = 4.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n


## Una hoja entera: un material y una malla por objeto. "lugares" son los animales, botes y castillos de los sitios famosos.
## Lo que leen `japon` y `roji` la primera vez, para pedirlo antes en otro hilo. Vacio si ya se armaron.
static func hojas() -> Array:
	var o := []
	for f: String in HOJAS_JP:
		if not _hechas.has(f): o.append_array(["res://shaders/pueblo_tex.gdshader", "res://assets/anime/japon/%s.glb" % f, "res://assets/anime/japon/%s.webp" % f])
	if _roji.is_empty():
		o.append_array(["res://shaders/pueblo.gdshader", "res://shaders/bosque.gdshader", "res://assets/textures/interior_c.webp", "res://assets/anime/roji/verde.webp"])
		for g: String in ["roji", "barrio", "verde"]: o.append("res://assets/anime/roji/%s.glb" % g)
	return o


const HOJAS_JP := ["japon", "lugares", "fiesta"]
static var _hechas: Dictionary = {}


## Deja armadas las piezas japonesas de a una hoja por cuadro.
static func arma_hojas(air: Pausa = null) -> void:
	for f: String in HOJAS_JP:
		if _hechas.has(f): continue
		if air and air.corto(): await air.sigue
		if not _hechas.has(f): _hoja(f)
	if air and air.corto(): await air.sigue
	roji("ropa")


static func _hoja(f: String) -> void:
	if _hechas.has(f): return
	_hechas[f] = true
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/pueblo_tex.gdshader")
	s.set_shader_parameter("con_tex", true)
	s.set_shader_parameter("tex", load("res://assets/anime/japon/%s.webp" % f))
	var m := _first("res://assets/anime/japon/%s.glb" % f)
	for q in m.get_surface_count():
		var k := ArrayMesh.new()
		k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(q))
		k.surface_set_material(0, Tela.carpas(s) if m.surface_get_material(q).resource_name == "koinobori" else s)
		if m.surface_get_material(q).resource_name == "koinobori": k.custom_aabb = k.get_aabb().grow(3.0)      # se mueven
		_japon[m.surface_get_material(q).resource_name] = k


## Estos troncos vienen con las raices en punta: van hundidos hasta donde el tronco es ancho, si no parecen flotar.
const PIE := {"sugi": 0.70, "sugi_b": 0.70, "cipres": 0.70, "haya": 0.45, "zelkova": 0.45, "arbolito": 0.22, "kaki": 0.22}
## Arboles del estilo realista (tools/arboles_real.py): hojas y cortezas de fotos. `id` de cerca, `id_l` de lejos; null si esa especie no esta.
static var arbol_liviano := false      ## Android, o un telefono al que se le cerro el juego: los de 500 triangulos en lugar de los de 2000 a 3000
static var _reales: Dictionary = {}
static var _reales_lock := Mutex.new()
static func _real(id: String) -> Mesh:
	_reales_lock.lock()      # tambien los piden los hilos que arman terreno
	if _reales.is_empty():
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/arbol_real.gdshader")
		s.set_shader_parameter("tex", load("res://assets/real/arboles.webp"))
		for f: String in ["arboles", "fractal"]:      # tools/estilo/arboles_scn.gd y tools/estilo/fractal.gd
			var r := (load("res://assets/real/%s.scn" % f) as PackedScene).instantiate()
			for n: MeshInstance3D in r.get_children():
				n.mesh.surface_set_material(0, s)
				_reales[String(n.name)] = n.mesh
			r.free()
	_reales_lock.unlock()
	return _reales.get(id)


## El bosque (tools/bosque.py): arboles, plantas, hongos, troncos, piedras y plantas de agua, todos con el mismo material.
static var _bosque: Dictionary = {}
static func bosque(id: String) -> Mesh:
	if Estilo.arboles and id == "mata":      # la mata pintada desentona entre plantas reales
		id = "helecho"
	if Estilo.arboles and _real(id) != null:
		return _real(id + "_l" if arbol_liviano else id)
	if _bosque.is_empty():
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/bosque.gdshader")
		s.set_shader_parameter("tex", load("res://assets/anime/bosque/bosque.webp"))
		s.set_shader_parameter("real", 0.0 if Estilo.mundo else 1.0)
		var m := _first("res://assets/anime/bosque/bosque.glb")
		for q in m.get_surface_count():
			var k := ArrayMesh.new()
			var nom: String = m.surface_get_material(q).resource_name
			var f := m.surface_get_arrays(q)
			if PIE.has(nom):
				var v: PackedVector3Array = f[Mesh.ARRAY_VERTEX]
				for i in v.size():
					v[i].y -= PIE[nom]
				f[Mesh.ARRAY_VERTEX] = v
			k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
			k.surface_set_material(0, s)
			_bosque[nom] = k
		s.set_shader_parameter("rocas", load("res://assets/anime/bosque/rocas.webp"))      # piedras de rio escaneadas (tools/rocas.py) en el lugar de las angulosas
		s.set_shader_parameter("rocas_n", load("res://assets/anime/bosque/rocas_n.webp"))
		var ro := (load("res://assets/anime/bosque/rocas.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in ro.find_children("*", "MeshInstance3D", true, false):
			var f := n.mesh.surface_get_arrays(0)
			var blanco := PackedColorArray()
			blanco.resize((f[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			blanco.fill(Color(1, 1, 1, 0))      # no las mueve el viento
			f[Mesh.ARRAY_COLOR] = blanco
			f[Mesh.ARRAY_TANGENT] = null
			var k := ArrayMesh.new()
			k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)
			k.surface_set_material(0, s)
			_bosque[String(n.name)] = k
		ro.free()
	return _bosque[id]


## Manchones de sotobosque: varias piezas del bosque ya juntas en una sola malla, para sembrar mucho con pocas llamadas de dibujo.
## Cada pieza: [cual, x, z, giro, tamaño].
const MANCHAS := {
	"sombra": [["helecho", -0.9, 0.3, 0.4, 0.95], ["helecho", 1.0, -0.8, 2.1, 0.75], ["hojas", 0.2, 0.2, 0.0, 1.1], ["rama", 0.4, 1.3, 0.7, 0.6], ["hongo", -0.2, -1.2, 1.0, 1.1], ["canto", 1.5, 0.7, 0.3, 0.8]],
	"claro": [["pasto_b", -1.0, -0.6, 0.0, 1.0], ["pasto_c", 0.8, 0.9, 1.4, 1.1], ["pasto", 1.2, -0.9, 2.6, 1.2], ["florcita", -0.4, 1.1, 0.3, 1.1], ["planta_b", -1.4, 0.9, 2.0, 0.8], ["yuyo", 0.2, -0.2, 0.5, 1.2], ["mata", 1.9, 0.2, 0.0, 0.6]],
	"hojarasca": [["hojas", -0.8, 0.0, 0.3, 1.2], ["hojas", 1.1, 0.6, 2.2, 1.0], ["pasto_seco", 0.3, -1.1, 0.8, 0.9], ["pasto_seco", -1.5, 1.0, 2.4, 0.8], ["rama", 0.8, 1.4, 0.9, 0.55], ["hongo", -0.4, -0.7, 0.0, 1.2], ["hongo", -0.1, -0.9, 1.0, 0.8], ["planta_e", 1.6, -0.6, 1.2, 1.0]],
	"piedras": [["roca_c", -0.7, 0.2, 0.5, 1.0], ["canto_b", 0.6, -0.5, 1.7, 1.0], ["canto", 0.2, 0.9, 2.9, 0.9], ["planta_c", 0.9, 0.6, 0.3, 0.9], ["pasto", -1.4, -0.7, 1.1, 1.0], ["helecho", -1.5, 0.9, 0.2, 0.7], ["planta_d", 0.0, -1.4, 0.8, 1.0]],
	"matorral": [["mata", -0.8, 0.4, 0.0, 0.9], ["mata", 1.0, -0.5, 1.6, 0.65], ["planta_a", 0.4, 1.1, 0.8, 1.0], ["planta_a", -0.9, -1.2, 2.5, 0.8], ["pasto_b", 1.6, 1.0, 0.4, 0.9]],
	"tocon": [["tocon_c", 0.0, 0.0, 0.0, 0.8], ["hongos", 0.55, 0.35, 0.4, 0.7], ["pasto_c", -0.8, 0.6, 1.0, 0.8], ["hojas", 0.5, -0.8, 1.9, 0.9], ["planta_d", 0.9, -0.5, 0.2, 1.0], ["planta_b", -0.9, -0.7, 2.2, 0.7]],
	"tronco": [["tronco_musgo", 0.0, 0.0, 0.0, 1.0], ["helecho", 1.3, 1.1, 0.6, 0.8], ["hongos", -0.6, 0.95, 0.0, 0.9], ["planta_c", -1.8, -0.7, 1.3, 1.0], ["hojas", 0.8, -1.3, 0.0, 0.9]],
	"derribado": [["caido", 0.0, 0.0, 0.0, 1.0], ["helecho", -2.0, 0.9, 1.0, 0.8], ["mata", 2.4, 1.0, 0.5, 0.6], ["pasto_c", 0.6, -0.9, 0.0, 0.9], ["hongos", -0.8, 0.5, 2.0, 0.7]],
	"rocas": [["roca_b", 0.0, 0.0, 0.0, 1.0], ["roca_d", 1.4, 0.7, 1.1, 0.8], ["roca", -1.1, 0.9, 0.4, 0.8], ["helecho", 0.6, 1.5, 0.2, 0.8], ["planta_b", -1.3, -0.8, 1.9, 0.8], ["pasto", 1.9, -0.6, 0.7, 1.0]],
	"ribera": [["roca", -0.6, 0.3, 0.8, 0.8], ["canto_c", 0.7, -0.4, 0.2, 0.8], ["canto_b", 1.5, 0.5, 2.0, 0.9], ["canto", -1.5, -0.5, 1.0, 1.0], ["pasto_b", 0.2, 1.0, 0.0, 1.1], ["planta_c", -1.2, 1.1, 0.5, 0.9]],
	"juncal": [["espadana", 0.0, 0.0, 0.0, 1.0], ["junco", 0.9, 0.5, 1.0, 1.0], ["pasto_b", -0.7, 0.5, 0.0, 1.5], ["pasto", 0.4, -0.8, 1.7, 1.6]],
	"nenufares": [["loto_hoja", 0.0, 0.0, 0.0, 1.5], ["loto_hoja", 1.6, 0.6, 2.0, 1.2], ["loto_hoja", -1.2, 1.1, 4.0, 1.1], ["loto", 0.55, 0.95, 0.0, 1.25], ["loto_hoja", 0.5, -1.5, 1.1, 1.1]],
}
static var _manchas: Dictionary = {}
static func mancha(id: String) -> Mesh:
	if not _manchas.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in MANCHAS[id]:
			var y := 0.03 if q[0] == "hojas" else 0.0
			st.append_from(bosque(q[0]), 0, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * float(q[4])), Vector3(q[1], y, q[2])))
		var m := st.commit()
		m.surface_set_material(0, bosque("rama").surface_get_material(0))
		_manchas[id] = m
	return _manchas[id]


static func japon_ids() -> Array:
	japon("toro")
	return _japon.keys()


## Piezas de los pasillos japoneses (tools/roji.py), con el mismo material pintado que Hoshimi-cho.
static var _roji: Dictionary = {}
static func roji(id: String) -> Mesh:
	if _roji.is_empty():
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/pueblo.gdshader")
		s.set_shader_parameter("mat_c", load("res://assets/textures/interior_c.webp"))
		var h := ShaderMaterial.new()      # cercos, enredaderas y canteros: hojas pintadas en verde.webp
		h.shader = load("res://shaders/bosque.gdshader")
		h.set_shader_parameter("jardin", true)
		h.set_shader_parameter("tex", load("res://assets/anime/roji/verde.webp"))
		h.set_shader_parameter("real", 0.0 if Estilo.mundo else 1.0)
		for g: String in ["roji", "barrio", "verde"]:
			var r := (load("res://assets/anime/roji/%s.glb" % g) as PackedScene).instantiate()
			for n: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
				n.mesh.surface_set_material(0, h if g == "verde" else s)
				_roji[String(n.name)] = n.mesh
			r.free()
		var t := s.duplicate() as ShaderMaterial
		t.set_shader_parameter("tendida", 1.0)
		_roji["ropa"] = Tela.partir(_roji["ropa"], 2)
		_roji["ropa"].surface_set_material(0, t)
		var ac := s.duplicate() as ShaderMaterial      # el ventilador gira en los que estan prendidos
		ac.set_shader_parameter("aspas", 0.12)
		_roji["aire"].surface_set_material(0, ac)
	return _roji[id]


## Cuantos aires acondicionados estan prendidos, 0 a 1: muchos en verano y en invierno, casi ninguno en primavera.
static func aires(k: float) -> void: (roji("aire").surface_get_material(0) as ShaderMaterial).set_shader_parameter("aspas", k)
static func aires_a(estacion: int, h: float) -> float:
	var noche := h > 23.5 or h < 6.0
	return [0.55, 0.10, 0.85, 0.12][estacion] * (0.75 if noche else 1.0)


## El mismo arbol con la copa florecida.
static func _bloom(id: String, from: String, c: Color) -> void:
	var o := []
	for m: Mesh in _trees[from]:
		var n := m.duplicate() as Mesh
		for s in n.get_surface_count():
			var mt := n.surface_get_material(s) as ShaderMaterial
			if mt and mt.shader and mt.shader.resource_path.ends_with("foliage.gdshader"):
				var q := mt.duplicate() as ShaderMaterial
				q.set_shader_parameter("bloom", c)
				n.surface_set_material(s, q)
		o.append(n)
	_trees[id] = o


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
