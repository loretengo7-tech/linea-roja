class_name Shibuya
extends Node3D
## Un barrio de Tokio con los volumenes reales de PLATEAU: calles, edificios, carteles, pantallas, horizonte y colisiones.
## Es autonomo: lo usan el mundo abierto y la carrera nocturna. Arma el barrio que este puesto en ShibuyaPlan.cur.

var ward: Ward
var pack: ShibPack
var _light: Texture2D
var _light_cpu: Image
var _keep: Texture2D      ## el cielo visto desde la calle: si se suelta, al volver a la zona hay que leerlo otra vez en plena calle
var _neon: Texture2D
var facade: ShaderMaterial
var facade_far: ShaderMaterial    ## la misma fachada sin interiores ni detalle fino, para lo que esta a mas de una cuadra
var ground: ShaderMaterial
var sign_mat: ShaderMaterial
var replica_mat: ShaderMaterial
var anim_mat: ShaderMaterial
var _shade: StandardMaterial3D
var _wet := false
var relieves: Relieves            ## balcones, toldos y aires de las casas
var unido := false                ## alrededor esta el pais (src/pais), no hace falta horizonte de utileria
var _solids: Dictionary = {}      ## parte -> StaticBody3D


func build() -> void:
	prepare()
	raise(0, 1)


## Sombreadores y texturas de `_materials`: el primer barrio los leia en el momento, 50 ms en un solo cuadro.
const COMUNES := ["res://shaders/shib_facade.gdshader", "res://shaders/shib_facade_lite.gdshader", "res://shaders/shib_facade_far.gdshader", "res://shaders/shib_ground.gdshader", "res://shaders/shib_ground_lite.gdshader",
	"res://shaders/shib_sign.gdshader", "res://shaders/shib_replica.gdshader", "res://shaders/shib_anim.gdshader", "res://assets/textures/concrete_albedo.png", "res://assets/textures/greeble.png", "res://assets/textures/noise.png",
	"res://assets/textures/asphalt_albedo.png", "res://assets/textures/asphalt_nh.png", "res://assets/textures/grass_albedo.png"]


## Lo pesado que conviene leer en otro hilo antes de armar el barrio.
func files() -> Array:
	var dir := "res://assets/%s/" % ward.id
	var all := [dir + "mallas.res", dir + "luz.png", dir + "cielo.png", dir + "neon.png", dir + "carteles.png", Estilo.vitrinas()]
	return all + [dir + "replicas.webp", dir + "fachadas.webp", dir + "despejado.res", dir + "rayas.res"].filter(func(f: String) -> bool: return ResourceLoader.exists(f)) + StreetScreens.files() + COMUNES


func prepare(air: Pausa = null) -> void:
	name = "Shibuya"
	position = ShibuyaPlan.cur.origin
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ShibuyaPlan.ensure()
	ward = ShibuyaPlan.cur
	var dir := "res://assets/%s/" % ward.id
	_neon = load(dir + "neon.png")
	_light = load(dir + "luz.png")      # se guarda: si nadie la retiene, la placa la suelta y todo queda a oscuras
	_light_cpu = CityGlow.small_light(ward.id)
	_keep = load(dir + "cielo.png")
	pack = load(dir + "mallas.res")
	if ResourceLoader.exists(dir + "despejado.res"):      # las mismas piezas sin las casas que tapaban una ruta (tools/shibuya/despejar.gd)
		pack.parts.merge(load(dir + "despejado.res").parts, true)
	if ResourceLoader.exists(dir + "rayas.res"):      # avenidas con las rayas centradas en su cantero (tools/shibuya/ejes.gd)
		pack.parts.merge(load(dir + "rayas.res").parts, true)
	_lineas(dir + "lineas.bin")
	await _materials(air)
	_see = pack.parts.get("vista", {})
	if not _see.is_empty():
		for i in _see.names.size():
			_bit[_see.names[i]] = i
	relieves = Relieves.new(ward.id)
	add_child(relieves)
	if air and air.corto(): await air.sigue
	apply_quality()
	if not GraphicsSettings.profile_changed.is_connected(apply_quality):
		GraphicsSettings.profile_changed.connect(apply_quality)


## La raya blanca de los callejones, alisada y sin meterse en las bocas de los pasajes (tools/shibuya/lineas.gd): solo los vertices que cambian.
func _lineas(ruta: String) -> void:
	if not FileAccess.file_exists(ruta): return
	var f := FileAccess.open_compressed(ruta, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var o: Dictionary = f.get_var() if f else {}
	for k: String in o:
		var m: ArrayMesh = pack.parts.get(k)
		if m == null: continue
		for t: Array in o[k]:
			m.surface_update_vertex_region(0, int(t[0]) * 12, (t[1] as PackedVector3Array).to_byte_array())
			m.surface_update_attribute_region(0, int(t[0]) * 8, (t[2] as PackedVector2Array).to_byte_array())


## Agrega una parte de las mallas: la `i` de `n`.
func raise(i: int, n: int, air: Pausa = null) -> void:
	var all: Array = pack.parts.keys()
	for k: String in all.slice(all.size() * i / n, all.size() * (i + 1) / n):
		if air and air.corto(): await air.sigue
		var kind := k.get_slice("_", 0)
		if kind == "solido":
			_solid(k)
		if unido and (kind in ["campo", "campoN", "campoS", "monte"] or kind.begins_with("lejos")):      # alrededor esta el pais de verdad
			continue
		if kind in ["solido", "sombra", "vista"]:
			continue
		var m := MeshInstance3D.new()
		m.name = k
		m.mesh = pack.parts[k]
		var lado := kind.right(1) if kind.right(1) in ["N", "S"] else ""      # horizonte que ocupa el lugar del barrio de al lado
		m.material_override = {"edif": facade, "lejos": facade_far, "cartel": sign_mat, "replica": replica_mat, "anim": anim_mat, "suelo": ground, "campo": ground, "monte": ground}[kind.trim_suffix(lado)]
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "cartel" or kind == "anim":
			m.visibility_range_end = 330.0
		elif kind == "replica":
			m.visibility_range_end = 480.0
		add_child(m)
		_cells.append([m, m.mesh.get_aabb(), _bit.get(k, -1), lado])
		if kind == "edif":      # la sombra la dan las caras de atras: las de adelante se rayaban a si mismas
			_fachadas.append(_cells.back())
			var h := MeshInstance3D.new()
			h.name = k + "_sombra"
			h.mesh = pack.parts["sombra" + k.trim_prefix("edif")]
			h.material_override = _shade
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			h.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			add_child(h)
	if i == n - 1 and not aside:
		light()


## El mapa de luz es uno solo para todos los materiales: lo pone el barrio que se esta mostrando.
func light() -> void:
	aside = false
	RenderingServer.global_shader_parameter_set("shib_light", _light)
	var alto: Array = ward.info.get("alto", [-24.0, 64.0])
	RenderingServer.global_shader_parameter_set("shib_alt", Vector2(alto[0], alto[1]))
	RenderingServer.global_shader_parameter_set("shib_snow", float(ward.info.get("nieve", 0.0)))
	RenderingServer.global_shader_parameter_set("shib_neon", _neon)
	RenderingServer.global_shader_parameter_set("shib_at", Vector2(ward.origin.x - 544.0, ward.origin.z - 512.0))
	CityGlow.ward_light(_light_cpu, Vector2(ward.origin.x - 544.0, ward.origin.z - 512.0))
	CityGlow.open_sky(ward.id, Rect2(ward.origin.x - 544.0, ward.origin.z - 512.0, 1024.0, 1024.0))


## Se muestra como barrio de al lado: su luz va en el segundo mapa.
var aside := false
func light_aside() -> void:
	aside = true
	RenderingServer.global_shader_parameter_set("shib_light2", _light)
	RenderingServer.global_shader_parameter_set("shib_at2", Vector2(ward.origin.x - 544.0, ward.origin.z - 512.0))


## Apaga el horizonte del lado `s` ("N", "S" o ""): ahi esta el barrio vecino de verdad.
var _off := ""
func open_side(s: String) -> void:
	if s != _off:
		_off = s
		_row = -2
		_seen_at = Vector3.INF


## Poner un sombreador en un material lleva hasta 15 ms: de a uno por cuadro.
func _materials(air: Pausa = null) -> void:
	facade = ShaderMaterial.new()
	facade.shader = load("res://shaders/shib_facade.gdshader")
	for k: Array in [["concrete_tex", "concrete_albedo"], ["greeble_tex", "greeble"], ["noise_tex", "noise"]]:
		facade.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	facade.set_shader_parameter("shop_tex", load(Estilo.vitrinas()))
	var fach := "res://assets/%s/fachadas.webp" % ward.id
	if ResourceLoader.exists(fach):
		facade.set_shader_parameter("fachada_tex", load(fach))
	if air and air.corto(): await air.sigue
	facade_far = facade.duplicate()
	facade_far.shader = load("res://shaders/shib_facade_far.gdshader")
	_shade = StandardMaterial3D.new()
	_shade.cull_mode = BaseMaterial3D.CULL_FRONT
	if air and air.corto(): await air.sigue
	ground = ShaderMaterial.new()
	ground.shader = load("res://shaders/shib_ground.gdshader")
	ground.set_shader_parameter("calle_shibuya", ward.id == "shibuya")
	for k: Array in [["albedo_tex", "asphalt_albedo"], ["nh_tex", "asphalt_nh"], ["noise_tex", "noise"], ["grass_tex", "grass_albedo"]]:
		ground.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	if air and air.corto(): await air.sigue
	sign_mat = ShaderMaterial.new()
	sign_mat.shader = load("res://shaders/shib_sign.gdshader")
	sign_mat.set_shader_parameter("atlas", load("res://assets/%s/carteles.png" % ward.id))
	if air and air.corto(): await air.sigue
	anim_mat = StreetScreens.material()
	if air and air.corto(): await air.sigue
	var rep := "res://assets/%s/replicas.webp" % ward.id
	if ResourceLoader.exists(rep):      # edificios copiados a mano (tools/shibuya/replicas.py)
		replica_mat = ShaderMaterial.new()
		replica_mat.shader = load("res://shaders/shib_replica.gdshader")
		replica_mat.set_shader_parameter("atlas", load(rep))


## Abre la fachada a la altura de un departamento, para que desde su balcon se vea el interior. -1 la cierra.
var _cut: Array = []
func open_facade(b: int, xf := Transform3D.IDENTITY, lo := Vector3.ZERO, hi := Vector3.ZERO) -> void:
	for n: MeshInstance3D in _cut:
		n.material_override = facade
	_cut.clear()
	_seen_at = Vector3.INF
	if b < 0:
		return
	var m := facade.duplicate() as ShaderMaterial
	m.shader = load("res://shaders/shib_facade_cut.gdshader")
	m.set_shader_parameter("cut_inv", Projection(xf.affine_inverse()))
	m.set_shader_parameter("cut_lo", lo)
	m.set_shader_parameter("cut_hi", hi)
	var at := global_transform.affine_inverse() * xf.origin
	for n in get_children():
		if n is MeshInstance3D and String(n.name).begins_with("edif") and not String(n.name).ends_with("_sombra") and (n as MeshInstance3D).mesh.get_aabb().grow(12.0).has_point(at):
			n.material_override = m
			_cut.append(n)


# ---------------------------------------------------------------- lo que se dibuja desde donde esta la camara

var _cells: Array = []            ## [malla, caja, bit de vista, lado]
var _fachadas: Array = []      ## referencias a las celdas que cambian de material
var _bit: Dictionary = {}
var _see: Dictionary = {}
var _seen_at := Vector3.INF
var _row := -2

## Esconde lo que tapan los edificios (tools/shibuya/vista.py lo calcula de antemano para cada baldosa de calle) y le pone a cada
## manzana la fachada que corresponde a su distancia. Desde un balcon o volando no hay nada tapado de antemano: se ve todo.
func sight(eye: Vector3) -> void:
	relieves.sigue(eye)
	if eye.distance_squared_to(_seen_at) < 9.0:
		return
	_seen_at = eye
	var p := eye - ward.origin
	var row := -1
	if not _see.is_empty() and eye.y - ShibuyaPlan.height(eye.x, eye.z) < 9.0:
		var i := floori((p.x - float(_see.x)) / float(_see.t))
		var j := floori((p.z - float(_see.z)) / float(_see.t))
		if i >= 0 and j >= 0 and i < int(_see.nx) and j < int(_see.nz):
			row = (j * int(_see.nx) + i) * int(_see.row)
	if row != _row:
		var bits: PackedByteArray = _see.get("bits", PackedByteArray())
		for e: Array in _cells:
			var m: MeshInstance3D = e[0]
			m.visible = (e[3] == "" or e[3] != _off) and (row < 0 or e[2] < 0 or bits[row + (e[2] >> 3)] & (128 >> (e[2] & 7)) != 0)
		_row = row
	# Al moverse dentro de la misma baldosa sólo cambia el detalle de las fachadas.
	var near: float = [45.0, 100.0, 140.0, 200.0][GraphicsSettings.level]
	var entrar := near * near
	var salir := (near + 12.0) * (near + 12.0)
	for e: Array in _fachadas:
		var n: MeshInstance3D = e[0]
		if n in _cut:
			continue
		var b: AABB = e[1]
		var d2 := p.distance_squared_to(p.clamp(b.position, b.end))
		var far := n.material_override == facade_far
		if far != (d2 > (entrar if far else salir)):
			n.material_override = facade if far else facade_far


func wet(w: float) -> void:
	var on := w > 0.05
	if on != _wet:
		_wet = on
		apply_quality()


func apply_quality() -> void:
	_seen_at = Vector3.INF
	facade.set_shader_parameter("relieve", Relieves.hasta() if FileAccess.file_exists(Relieves.archivo(ward.id)) else 0.0)
	GraphicsSettings.shade(facade, "res://shaders/shib_facade.gdshader" if GraphicsSettings.look > 1 else "res://shaders/shib_facade_lite.gdshader")
	var ssr: bool = GraphicsSettings.profile.ssr > 0 and _wet
	GraphicsSettings.shade(ground, "res://shaders/shib_ground%s.gdshader" % ("_ssr" if ssr else "_lite" if GraphicsSettings.look < 2 else ""))
	if ssr:
		ground.set_shader_parameter("steps", GraphicsSettings.profile.ssr)


## Colisiones: un cuerpo quieto por celda, todos puestos desde la carga. Preparar la malla de una celda tarda varios milisegundos y
## hacerlo al cruzar de cuadra se notaba como un tiron; ya puestos, los cuerpos quietos y lejanos no cuestan nada.
func _solid(k: String) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1 if solid else 0
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	s.shape = pack.parts[k]
	b.add_child(s)
	add_child(b)
	_solids[k] = b


## Mientras se esta en un departamento la torre deja pasar.
var solid := true
func set_solid(on: bool) -> void:
	solid = on
	for b: StaticBody3D in _solids.values():
		b.collision_layer = 1 if on else 0
