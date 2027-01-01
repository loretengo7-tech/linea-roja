class_name VehicleVisual
extends Node3D
## Parte visible del auto: modelo, materiales por rol, luces, ruedas y LOD. No sabe nada de fisica;
## el garaje y las repeticiones lo usan sin Vehicle.

const LOD_NEAR := 10.0
const LOD_FAR := 48.0
const RIM_COLORS := [Color(0.25, 0.25, 0.26), Color(0.55, 0.55, 0.56), Color(0.02, 0.02, 0.022), Color(0.45, 0.28, 0.08), Color(0.42, 0.02, 0.02), Color(0.75, 0.75, 0.74)]

var config: VehicleConfig
var wheels: Array[Node3D] = []    ## pivotes FL FR RL RR
var paint_mat: ShaderMaterial
var _sombra: Node3D
var _primera_cabina := 1000      ## los hijos de Body desde este son asientos y tablero, no carroceria
var _color := Color(0.3, 0.3, 0.3)
var rim_mat: StandardMaterial3D
var tail_mat: StandardMaterial3D
var head_mat: StandardMaterial3D
var pack_mat: ShaderMaterial      ## autos con atlas propio (tools/import_pack.py)
var turn := 0.0:                  ## giro: -1 izquierda, 1 derecha, 2 balizas
	set(v):
		turn = v
		if pack_mat:
			pack_mat.set_shader_parameter("turn", v)
var nitro_glow := 0.0
var headlights_on := false
var steering := 0.0

var _spinners: Array[Node3D] = []
var _head_light: SpotLight3D
var _giro_faro := 0.0
var _shadow: MeshInstance3D
var _brake := false
var _cabin: OmniLight3D
var _glow_sprites: Array[MeshInstance3D] = []
static var _shared: Dictionary = {}


func setup(cfg: VehicleConfig, custom: Dictionary = {}) -> void:
	config = cfg
	var packed: PackedScene = load(cfg.model_path)
	var model := packed.instantiate()
	_make_materials()
	var body := Node3D.new()
	body.name = "Body"
	add_child(body)
	var names := {}
	for n in model.find_children("*", "MeshInstance3D", true, false):
		names[String(n.name)] = n
	if names.has("Body_LOD0"):
		_setup_standard(body, names)
	else:
		_setup_raw(body, model)
	model.queue_free()
	_add_cabin(body)
	if PISO.has(cfg.id): _tapa_abajo(body, PISO[cfg.id])
	_add_contact_shadow()
	apply_custom(custom)


## Modelos que venian abiertos por abajo: [alto, ancho, desde, hasta] de la chapa del piso.
const PISO := {"ryu_mk4": [0.20, 1.36, -1.95, 2.0], "koto_kei": [0.36, 0.86, -1.35, 1.40]}
func _tapa_abajo(body: Node3D, d: Array) -> void:
	var q := BoxMesh.new()
	q.size = Vector3(d[1], 0.03, float(d[3]) - float(d[2]))
	var mi := MeshInstance3D.new()
	mi.name = "Piso"
	mi.mesh = q
	mi.layers = 2
	mi.position = Vector3(0, d[0], (float(d[3]) + float(d[2])) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 40.0
	mi.material_override = _static_material("rubber")
	body.add_child(mi)


## Modelo procesado con tools/import_car.py.
func _setup_standard(body: Node3D, names: Dictionary) -> void:
	for lod in 3:
		var src: MeshInstance3D = names.get("Body_LOD%d" % lod)
		if src == null:
			continue
		var mi := _take(src, body)
		mi.name = "Body_LOD%d" % lod
		mi.visibility_range_begin = [0.0, LOD_NEAR, LOD_FAR][lod]
		mi.visibility_range_end = [LOD_NEAR + 0.4, LOD_FAR + 0.8, 0.0][lod]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lod == 1:   # De cerca la sombra la proyecta esta malla liviana, no la de 100 mil triangulos
			_shadow_proxy(src, body, LOD_NEAR)
	if names.has("Volante"):      # lo separa tools/volante_aparte.gd al importar
		_column = _take(names["Volante"], body)
		_column.name = "Volante"
		_column.position = names["Volante"].position
		_column.visibility_range_end = LOD_NEAR + 0.4
		_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_axis = CabinaPropia.eje(CabinaPropia.DE[config.id].volante[1])
	for k in 4:
		var front := k < 2
		var side := -1.0 if k % 2 == 0 else 1.0
		var pivot := _make_pivot(k)
		var tag := "F" if front else "R"
		var hub_src: MeshInstance3D = names.get("Hub_" + tag)
		if hub_src:
			var hub := _take(hub_src, pivot)
			hub.visibility_range_end = 22.0
			# El lado derecho es el izquierdo espejado (la pinza queda del mismo lado del disco).
			if side > 0.0:
				hub.scale.x = -1.0
		for lod in 2:
			var src: MeshInstance3D = names.get("Wheel_%s%s" % [tag, "_LOD1" if lod else ""])
			if src == null:
				continue
			var w := _take(src, _spinners[k])
			if side > 0.0:
				w.rotation.y = PI
			w.visibility_range_begin = 9.0 if lod else 0.0
			w.visibility_range_end = 90.0 if lod else 9.2
			if lod:
				_shadow_proxy(src, _spinners[k], 9.0)
			else:
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _shadow_proxy(src: MeshInstance3D, parent: Node3D, reach: float) -> void:
	var p := MeshInstance3D.new()
	p.mesh = src.mesh
	p.layers = 2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	p.visibility_range_end = reach
	parent.add_child(p)


## Modelo sin procesar: carroceria entera y ruedas buscadas por nombre (wheel_fl, wheel_fr, wheel_rl, wheel_rr).
func _setup_raw(body: Node3D, model: Node) -> void:
	for k in 4:
		_make_pivot(k)
	var tags := ["fl", "fr", "rl", "rr"]
	for n: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var low := String(n.name).to_lower()
		var idx := -1
		for k in 4:
			if low.contains("wheel") and low.contains(tags[k]):
				idx = k
		if low == "wheel_f" or low == "wheel_r":   # Moto: una rueda por eje, centrada
			idx = 0 if low == "wheel_f" else 2
			wheels[idx].position.x = 0.0
		var xf := _relative(n, model)
		var mi := _take(n, body if idx < 0 else _spinners[idx])
		if idx >= 0:
			var c := (xf * n.get_aabb()).get_center()
			xf.origin -= c
		mi.transform = xf
		if low == "manubrio": _manubrio = mi


func _relative(n: Node3D, root: Node) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p and p != root and p is Node3D:
		xf = p.transform * xf
		p = p.get_parent()
	return xf


func _make_pivot(k: int) -> Node3D:
	var front := k < 2
	var side := -1.0 if k % 2 == 0 else 1.0
	var pivot := Node3D.new()
	pivot.name = ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"][k]
	pivot.position = Vector3(side * (config.half_track_f if front else config.half_track_r), config.radius_f if front else config.radius_r, config.axle_f if front else config.axle_r)
	add_child(pivot)
	var spinner := Node3D.new()
	pivot.add_child(spinner)
	wheels.append(pivot)
	_spinners.append(spinner)
	return pivot


func _take(src: MeshInstance3D, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	mi.layers = 2
	parent.add_child(mi)
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s)
		var r := _material_for(m)
		if r:
			mi.set_surface_override_material(s, r)
	return mi


func _make_materials() -> void:
	paint_mat = ShaderMaterial.new()
	paint_mat.shader = preload("res://shaders/carpaint.gdshader")
	paint_mat.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	rim_mat = StandardMaterial3D.new()
	rim_mat.metallic = 0.92
	rim_mat.roughness = 0.28
	rim_mat.clearcoat_enabled = true
	rim_mat.clearcoat = 0.6
	rim_mat.clearcoat_roughness = 0.1
	rim_mat.vertex_color_use_as_albedo = true
	tail_mat = StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.32, 0.008, 0.008)
	tail_mat.roughness = 0.12
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.035, 0.015)
	tail_mat.emission_energy_multiplier = 0.0
	head_mat = StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.8, 0.82, 0.85)
	head_mat.metallic = 0.3
	head_mat.roughness = 0.15
	head_mat.emission_enabled = true
	head_mat.emission = Color(0.92, 0.96, 1.0)
	head_mat.emission_energy_multiplier = 0.15


static func _static_material(role: String) -> Material:
	if _shared.has(role):
		return _shared[role]
	var m: Material
	match role:
		"carbon":
			var s := ShaderMaterial.new()
			s.shader = preload("res://shaders/carbon.gdshader")
			m = s
		"rubber": m = _part(Color(0.018, 0.018, 0.019), 0.0, 0.86)
		"paint2": m = _part(Color(0.006, 0.006, 0.007), 0.0, 0.12, 1.0)
		"metal": m = _part(Color.WHITE, 0.9, 0.33)
		"glass":
			var g := ShaderMaterial.new()
			g.shader = preload("res://shaders/car_glass.gdshader")
			m = g
		"lightglass":
			var s := StandardMaterial3D.new()
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.albedo_color = Color(0.75, 0.78, 0.8, 0.12)
			s.roughness = 0.02
			s.metallic_specular = 0.8
			m = s
		_: m = _part(Color.WHITE, 0.0, 0.62)
	_shared[role] = m
	return m


static func _part(tint: Color, metallic: float, rough: float, clear := 0.0) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/car_part.gdshader")
	s.set_shader_parameter("tint", tint)
	s.set_shader_parameter("metallic", metallic)
	s.set_shader_parameter("roughness", rough)
	s.set_shader_parameter("clear", clear)
	return s


func _material_for(m: Material) -> Material:
	var n := m.resource_name if m else ""
	if not n.begins_with("LR_"):
		return null
	var role := n.substr(3)
	match role:
		"paint": return paint_mat
		"rim": return rim_mat
		"pack":
			if pack_mat == null:
				pack_mat = ShaderMaterial.new()
				pack_mat.shader = preload("res://shaders/pack_car.gdshader")
				pack_mat.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
				pack_mat.set_shader_parameter("atlas", load(config.model_path.get_base_dir() + "/atlas.png"))
				TrafficKit.full_color(pack_mat, config.model_path.get_base_dir().get_file())
			return pack_mat
		"headlight": return head_mat
		"taillight": return tail_mat
		"taxi": return WorldMaterials.get_role("emit")
		"emit": return WorldMaterials.get_role("emit")
		"tex_livery":
			paint_mat.set_shader_parameter("livery", true)
			paint_mat.set_shader_parameter("livery_tex", (m as BaseMaterial3D).albedo_texture)
			return paint_mat
	if role.begins_with("tex_"):
		var s := m as BaseMaterial3D
		s.vertex_color_use_as_albedo = true   # Oclusion horneada
		if role == "tex_m11" and s.albedo_texture:      # butacas del Veneno: esa imagen es el relieve del carbono forjado, no su color
			s.normal_enabled = true
			s.normal_texture = s.albedo_texture
			s.albedo_texture = null
			s.albedo_color = Color(0.045, 0.047, 0.052)
			s.roughness = 0.42
		if role in ["tex_lights", "tex_lamp"]:
			s.emission_enabled = true
			s.emission_texture = s.albedo_texture
			s.emission_energy_multiplier = 0.35
		return s
	return _static_material(role)


func apply_custom(c: Dictionary) -> void:
	var col := Color(c.get("paint", config.default_paint.to_html(false)))
	paint_mat.set_shader_parameter("paint", col)
	_color = col
	if _puesto: _puesto.mat.set_shader_parameter("pintura", col)
	if pack_mat:
		pack_mat.set_shader_parameter("paint", col)
		pack_mat.set_shader_parameter("metallic", float(c.get("metallic", config.default_metallic)))
		pack_mat.set_shader_parameter("gloss", float(c.get("gloss", config.default_gloss)))
	paint_mat.set_shader_parameter("metallic", float(c.get("metallic", config.default_metallic)))
	paint_mat.set_shader_parameter("gloss", float(c.get("gloss", config.default_gloss)))
	paint_mat.set_shader_parameter("flake", 0.3 + 0.7 * float(c.get("metallic", config.default_metallic)))
	if config.has_livery:
		paint_mat.set_shader_parameter("recolor", c.has("paint"))
		paint_mat.set_shader_parameter("key", config.livery_key_color)
	rim_mat.albedo_color = Color(c.get("rim", config.default_rim.to_html(false)))
	rim_mat.metallic = 0.92 if rim_mat.albedo_color.v > 0.08 else 0.5


func set_wetness(w: float) -> void:
	paint_mat.set_shader_parameter("wet", w)


## Suciedad y daño visibles (0-1).
func set_wear(dirt: float, damage: float) -> void:
	if pack_mat:
		pack_mat.set_shader_parameter("dirt", dirt)
		pack_mat.set_shader_parameter("damage", damage)
	else:
		paint_mat.set_shader_parameter("dirt", dirt)
		paint_mat.set_shader_parameter("damage", damage)


## Golpes en su lugar: la chapa se hunde y se raya ahi, y el vidrio de cerca se astilla. [x, y, z, radio] en el espacio del auto; los guarda la ficha del auto.
var abolladuras: Array = []
var _vidrio: ShaderMaterial      ## el vidrio es de todos los autos: el golpeado estrena el suyo
func set_golpes(l: Array) -> void:
	if l == abolladuras: return
	abolladuras = l.duplicate(true)
	var v := PackedVector4Array()
	for i in 6: v.append(Vector4(l[i][0], l[i][1], l[i][2], l[i][3]) if i < l.size() else Vector4.ZERO)
	if _vidrio == null and not l.is_empty() and pack_mat == null:
		var comun := _static_material("glass")
		_vidrio = comun.duplicate()
		for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			for s in n.get_surface_override_material_count():
				if n.get_surface_override_material(s) == comun: n.set_surface_override_material(s, _vidrio)
	for m: ShaderMaterial in [paint_mat, pack_mat, _vidrio]:
		if m:
			m.set_shader_parameter("golpe", v)
			m.set_shader_parameter("golpes", mini(l.size(), 6))
	_astilla()


func _astilla() -> void:
	if _puesto == null or _puesto.vidrio == null: return
	var peor := 0.0
	var x := 0.0
	for g: Array in abolladuras:
		if g[2] < -config.size.z * 0.3 and g[3] > maxf(peor, 0.42):
			peor = g[3]
			x = g[0]
	_puesto.astilla(clampf(x * 0.6, -0.5, 0.5), smoothstep(0.40, 0.75, peor))


## De donde vino el golpe (`normal`: hacia donde empujo al auto, en el mundo) a un lugar de la carroceria. Uno cerca de otro lo agranda.
func golpear(normal: Vector3, fuerza: float) -> Array:
	var d := -(global_basis.orthonormalized().inverse() * normal)
	d.y = 0.0
	if d.length() < 0.2: return abolladuras
	d = d.normalized()
	var m := Vector2(config.size.x * 0.5, config.size.z * 0.5)
	var t := minf(m.x / maxf(absf(d.x), 0.001), m.y / maxf(absf(d.z), 0.001))
	var p := Vector3(d.x * t, 0.0, d.z * t)
	if absf(d.z) * m.x > absf(d.x) * m.y: p.x = clampf(p.x + randf_range(-0.35, 0.35) * m.x, -m.x, m.x)
	else: p.z = clampf(p.z + randf_range(-0.25, 0.25) * m.y, -m.y, m.y)
	p.y = clampf(config.size.y * randf_range(0.36, 0.52), 0.42, 1.0)
	var r := clampf(0.22 + fuerza * 0.045, 0.28, 0.72)
	var l := abolladuras.duplicate(true)
	for g: Array in l:
		if Vector3(g[0], g[1], g[2]).distance_to(p) < 0.45:
			g[3] = snappedf(minf(maxf(float(g[3]), r) + 0.05, 0.80), 0.01)
			set_golpes(l)
			return abolladuras
	l.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(r, 0.01)])
	while l.size() > 6:      # el mas chico deja su lugar
		var k := 0
		for i in l.size() - 1:
			if l[i][3] < l[k][3]: k = i
		l.remove_at(k)
	set_golpes(l)
	return abolladuras


## Suciedad, daño y golpes tal como estan en la ficha del auto. Con la chapa reparada los golpes se van.
func desgaste(c: Dictionary) -> void:
	set_wear(float(c.dirt), clampf(1.0 - float(c.body) / 100.0, 0.0, 1.0))
	if float(c.body) > 99.0: c.erase("golpes")
	set_golpes(c.get("golpes", []))


## Asientos, tablero y volante de los modelos que venian huecos (tools/car_cabins.py).
var _column: Node3D
var _axis := Vector3.BACK
func _add_cabin(body: Node3D) -> void:
	var id := config.model_path.get_base_dir().get_file()
	var m := TrafficKit.cabin(id)
	if m == null:
		return
	var at: Array = TrafficKit.info(id).volante
	_primera_cabina = body.get_child_count()
	for q: Mesh in [m, TrafficKit.cabin(id + "_volante")]:
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.layers = 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		mi.set_surface_override_material(0, _static_material("trim"))
		body.add_child(mi)
		_column = mi
	_column.position = Vector3(at[0], at[1], at[2])
	_axis = Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(at[3]))


## Sienta a una persona al volante. La saca quien la puso.
var driver: Human
func seat_driver(h: Human) -> void:
	driver = h
	add_child(h)
	h.transform = seat_for(h)
	h.play("ride" if config.two_wheels else "drive")
	_manos = null
	_monta = null
	if config.two_wheels: _monta = AlManubrio.en_moto(h, self, _id())
	else:
		_manos = AlVolante.en(h, self)
		if _manos: _manos.asiento = CabinaPropia.asiento(config)
		_agarra()


func _id() -> String: return config.model_path.get_base_dir().get_file()


## Los ojos de quien maneja, en el espacio del auto o de la moto (ahi se mueve con el cuerpo).
var _ojo := Vector3.INF
func ojo() -> Vector3:
	if config.two_wheels and is_instance_valid(_monta) and _monta.ojo.is_finite():
		_ojo = _monta.ojo if not _ojo.is_finite() else _ojo.lerp(_monta.ojo, 0.25)
		return transform * _ojo
	return CabinaPropia.ojo(config)


## Cuanto mira hacia abajo en la primera persona: en la moto, lo justo para que entren el manubrio y las manos.
func baja_vista() -> float:
	if not config.two_wheels: return 0.055
	var p: Array = TrafficKit.info(_id()).get("puno", [0.3, 1.0, -0.3])
	var o := ojo()
	return clampf(atan2(o.y - float(p[1]), maxf(o.z - float(p[2]), 0.05)) - 0.60, 0.16, 0.40)


## Donde esta el volante que se ve: el de la cabina del modelo o, mirando desde adentro, el del puesto de manejo.
var _manos: AlVolante
var _monta: AlManubrio
var _manubrio: MeshInstance3D      ## horquilla, manubrio, espejos y farol: giran con la rueda de adelante
func _agarra() -> void:
	if not is_instance_valid(_manos): return
	if _puesto and _puesto.visible and _puesto.volante:
		_manos.aro = _puesto.volante.transform.orthonormalized()
		_manos.aro.basis = Basis(Vector3.RIGHT, -0.42)
		_manos.radio = 0.178
		_manos.grosor = Vector2(0.0145, 0.0155)
	elif _column:
		_manos.aro = Transform3D(Basis(Quaternion(Vector3.BACK, _axis)), _column.position)
		_manos.radio = _column.mesh.get_aabb().size.x * 0.5 - 0.012
		if CabinaPropia.DE.has(config.id):
			var a: Array = CabinaPropia.DE[config.id].aro
			_manos.radio = a[0]
			_manos.grosor = a[2]
			_manos.aro.origin += _axis * float(a[1])
	else:
		_manos.queue_free()
		_manos = null


## Lugar del conductor (o del acompañante) respecto del auto, para esa persona.
func seat_for(h: Human, mate := false) -> Transform3D:
	if config.two_wheels:
		var i := TrafficKit.info(_id())
		if i.has("silla") and not mate: return Transform3D(Basis.IDENTITY, Vector3(0, float(i.silla[0]) - 0.45, float(i.silla[1])))
		return Transform3D(Basis.IDENTITY, Vector3(0, config.size.y * 0.30, 0.22 + (0.42 if mate else 0.0)))
	var at: Variant = TrafficKit.seat(config.model_path.get_base_dir().get_file())
	if at == null:      # deportivos: se deduce de los ojos
		var e := config.cockpit_camera
		var k := clampf((e.y - 0.17) / 0.885, 0.78, 1.0)
		at = TrafficKit.at_seat(Vector3(e.x, e.y - 0.885 * k, e.z + 0.10), k)
		if config.id == "veneno": at.origin.y += 0.11      # si no, solo asoma el pelo por la ventanilla
	var t: Transform3D = at
	if mate:
		t.origin.x = -t.origin.x
	elif h._sex == "f":
		t.origin += Vector3(0, -0.03, -0.12) * t.basis.get_scale().y
	var cuello := h.alto_hueso("drive", "Neck") * t.basis.get_scale().y
	if cuello > 0.4: t.origin.y += clampf(config.cockpit_camera.y - 0.20 - t.origin.y - cuello, 0.0, 0.24)      # quien es de cuerpo bajo levanta el asiento: si no, por la ventanilla solo asoma el pelo
	return t


func _add_contact_shadow() -> void:
	_shadow = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(config.size.x * 1.55, config.size.z * 1.32)
	_shadow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://assets/textures/contact_shadow.png")
	m.render_priority = 1
	m.disable_receive_shadows = true
	_shadow.material_override = m
	_shadow.position.y = 0.035
	_shadow.layers = 4
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.visibility_range_end = 90.0
	add_child(_shadow)


## Faros reales (un spot por auto) solo para el jugador; los rivales usan haces emisivos baratos.
func set_headlights(on: bool, real_light: bool) -> void:
	headlights_on = on
	head_mat.emission_energy_multiplier = 6.0 if on else 0.15
	if on and real_light and _head_light == null:
		_head_light = SpotLight3D.new()
		_head_light.position = Vector3(0, config.headlights.y + 0.05, config.headlights.z - 0.25)
		_head_light.rotation_degrees = Vector3(-4.5, 0, 0)
		_head_light.spot_range = 70.0
		_head_light.spot_angle = 19.0      # el haz largo: llega lejos y no quema los primeros metros
		_head_light.spot_angle_attenuation = 0.28
		_head_light.spot_attenuation = 0.12
		_head_light.light_energy = 10.0
		_head_light.light_color = Color(0.93, 0.96, 1.0)
		_head_light.light_cull_mask = 0xFFFFF & ~2
		_head_light.shadow_enabled = false
		add_child(_head_light)
		if GraphicsSettings.level > 0:      # y uno ancho y suave para lo que hay al lado del auto
			var cerca := SpotLight3D.new()
			cerca.rotation_degrees = Vector3(-10.0, 0, 0)
			cerca.spot_range = 26.0
			cerca.spot_angle = 60.0
			cerca.spot_angle_attenuation = 0.35
			cerca.spot_attenuation = 0.6
			cerca.light_energy = 2.6
			cerca.light_color = _head_light.light_color
			cerca.light_cull_mask = _head_light.light_cull_mask
			_head_light.add_child(cerca)
	if on and _glow_sprites.is_empty():
		var moto := config.two_wheels      # un solo faro, pegado al vidrio; en autos uno por lado
		for i in 4:
			if moto and i % 2 == 1: continue
			var head := i < 2
			var sx := -1.0 if i % 2 == 0 else 1.0
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * (0.9 if head else 0.75) * (0.7 if moto else 1.0)
			mi.mesh = q
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/light_glow.gdshader")
			m.set_shader_parameter("tex", preload("res://assets/textures/glow.png"))
			m.set_shader_parameter("color", Color(0.9, 0.95, 1.0, 0.55) if head else Color(1.0, 0.06, 0.03, 0.35))
			m.set_shader_parameter("dir", -1.0 if head else 1.0)
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = 4
			mi.position = Vector3(sx * config.headlights.x, config.headlights.y, config.headlights.z - (0.03 if moto else 0.12)) if head else Vector3(sx * config.headlights.x, config.headlights.y + 0.12, config.size.z * 0.5 + 0.05)
			if moto: mi.position.x = 0.0
			add_child(mi)
			_glow_sprites.append(mi)
	for g in _glow_sprites:
		g.visible = on
	if _head_light:
		_head_light.visible = on
	_update_tail()


func _update_tail() -> void:
	if pack_mat:
		pack_mat.set_shader_parameter("brake", 1.0 if _brake else 0.0)
		pack_mat.set_shader_parameter("lit", 1.0 if headlights_on else 0.0)
	tail_mat.emission_energy_multiplier = 7.0 if _brake else (1.6 if headlights_on else 0.12)
	for i in _glow_sprites.size():
		if i >= (1 if config.two_wheels else 2):
			(_glow_sprites[i].material_override as ShaderMaterial).set_shader_parameter("color", Color(1.0, 0.06, 0.03, 0.7 if _brake else 0.28))


func set_brake(on: bool) -> void:
	if on != _brake:
		_brake = on
		_update_tail()


## Cuanto gira el volante que se ve. Llega hasta donde los brazos acompañan sin soltarlo: mano y aro giran siempre juntos.
const GIRO_MAX := 1.4
var _giro_volante := 0.0
var tiembla := 0.0      ## cuanto sacude el piso, 0 a 1 (CabezaConductor)
func sync(v: Vehicle, dt: float) -> void:
	for k in 4:
		var w := v.wheels[k]
		pose_wheel(k, w.offset, v.steer_angle if w.front else 0.0, w.spin)
		if w.grounded: _aplasta(k, w)
	_giro_volante = lerpf(_giro_volante, GIRO_MAX * tanh(-v.steer_angle * 5.0 / GIRO_MAX), 1.0 - exp(-dt * 16.0))
	if tiembla > 0.01: _giro_volante += (CabezaConductor._ruido(Time.get_ticks_msec() * 0.021) * 0.030) * tiembla      # el piso se siente en el aro, y las manos con el
	if is_instance_valid(_manos): _manos.giro = _giro_volante
	if _column:
		_column.basis = Basis(_axis, _giro_volante)
	if _puesto and _puesto.visible:
		if _puesto.volante: _puesto.volante.basis = Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.BACK, _giro_volante)
		_puesto.marca(v.speed, v.drive_train.rpm, config.redline, v.drive_train.gear, headlights_on)
		_puesto.hamaca(dt, v.linear_velocity)
		_puesto.sopla(dt, v.speed, v.wetness)
	if _head_light and headlights_on:      # el haz acompaña a la curva y se levanta un poco con la velocidad
		_giro_faro = lerpf(_giro_faro, clampf(v.steer_angle * 0.65, -0.24, 0.24) * smoothstep(1.0, 6.0, v.speed), 1.0 - exp(-dt * 5.0))
		_head_light.rotation = Vector3(deg_to_rad(lerpf(-2.6, -1.8, smoothstep(8.0, 30.0, v.speed))), -_giro_faro, 0)
	set_brake(v.brake_light)
	if config.two_wheels:   # La moto se inclina hacia el interior de la curva; sola, queda apoyada en la pata
		var lean := clampf(-v.steer_angle * v.speed * v.speed / config.wheelbase() / 9.81, -0.75, 0.75)
		if not is_instance_valid(driver) and absf(v.speed) < 0.5: lean = 0.13
		rotation.z = lerp_angle(rotation.z, lean, 0.12)
	_shadow.visible = v.wheels[0].grounded or v.wheels[3].grounded


## Lo usan tanto la fisica como las repeticiones.
func pose_wheel(k: int, offset: float, steer: float, spin: float) -> void:
	var front := k < 2
	var side := -1.0 if k % 2 == 0 else 1.0
	var p := wheels[k]
	p.position.y = (config.radius_f if front else config.radius_r) + offset
	var camber := deg_to_rad(config.camber_f if front else config.camber_r) * side
	p.basis = Basis(Vector3.UP, -steer) * Basis(Vector3.BACK, camber)
	_spinners[k].basis = Basis(Vector3.RIGHT, -fmod(spin, TAU))
	if config.two_wheels and front:
		var i := TrafficKit.info(_id())
		if i.has("eje"):
			var g := clampf(-steer, -0.38, 0.38)      # mas que eso solo se dobla parado, y quien es bajo no llega
			var c := AlManubrio.columna(i, g)
			p.position = c * Vector3(0, config.radius_f, config.axle_f) + Vector3(0, offset, 0)
			p.basis = c.basis
			if _manubrio: _manubrio.transform = c
			if is_instance_valid(_monta):
				_monta.gira = g if _manubrio else 0.0
				_monta.ladeado = rotation.z


## La goma cede con la carga y se tuerce hacia afuera de la curva: menos aire y mas peso, mas panza.
func _aplasta(k: int, w: Wheel) -> void:
	var carga := clampf(w.load / maxf(w.rest_load, 1.0), 0.0, 2.6)
	var baja := (0.012 + 0.018 * carga) * (0.6 if w.surface in ["dirt", "grass", "sand"] else 1.0)      # en blando se hunde el piso, no la goma
	var ladea := clampf(w.fy / maxf(w.rest_load, 1.0), -1.2, 1.2) * 0.045
	var p := wheels[k]
	var b := p.basis
	p.basis = Basis(b.x * (1.0 + baja * 0.8), b.y * (1.0 - baja) + b.x * ladea, b.z * (1.0 + baja * 0.35))
	p.position.y -= w.radius * baja


## Vista interior: sin capas que tapen la camara.
## Ruedas de un auto que maneja otro telefono: solo se conoce la velocidad.
var _roll := 0.0
func turn_wheels(v: float, dt: float) -> void:
	if absf(v) < 0.1:
		return
	_roll = fmod(_roll + v * dt / config.radius_f, TAU)
	for k in 4:
		pose_wheel(k, 0.0, 0.0, _roll)


## Los autos cuyo modelo no trae un interior de verdad usan el puesto de manejo armado (src/vehicle/puesto.gd): la carroceria solo deja su sombra.
var _puesto: Puesto
var hojas_vidrio := 0.0      ## hojas que habia contra el parabrisas al subir (Fleet)
func set_interior_view(on: bool) -> void:
	(_static_material("glass") as ShaderMaterial).set_shader_parameter("base", 0.08 if on else 0.48)
	if TrafficKit.cabin(config.model_path.get_base_dir().get_file()) != null:
		if on and _puesto == null:
			var caja: Array[MeshInstance3D] = []
			for n in $Body.get_children():
				if n is MeshInstance3D and n.visible and n.mesh and n != _column and (n as Node).get_index() < _primera_cabina: caja.append(n)
			_puesto = Puesto.crear(config, caja, _color)
			add_child(_puesto)
			_puesto.marca(0.0, 0.0, 1.0, 1, headlights_on)
			_puesto.hojas = hojas_vidrio
			_astilla()
		if _puesto:
			_puesto.visible = on
			$Body.visible = not on
			if _sombra == null:
				_sombra = Node3D.new()
				_sombra.position.y = -_puesto.baja      # apenas mas baja: si no, el capo se raya con su propia sombra
				add_child(_sombra)
				for n in $Body.get_children():
					if n is MeshInstance3D and (n as Node).get_index() < _primera_cabina:
						var m := MeshInstance3D.new()
						m.mesh = n.mesh; m.transform = n.transform; m.layers = 2
						m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
						_sombra.add_child(m)
			_sombra.visible = on
	elif CabinaPropia.DE.has(config.id):      # interior propio: se le suman relojes, mapa y espejos que andan
		if on and _puesto == null:
			_puesto = Puesto.crear_propia(config, CabinaPropia.DE[config.id], _color)
			add_child(_puesto)
			_puesto.marca(0.0, 0.0, 1.0, 1, headlights_on)
		if _puesto: _puesto.visible = on
	for r: String in ["trim", "metal", "paint2", "rubber"]:      # adentro, los brillos duros del dibujo encandilan
		(_static_material(r) as ShaderMaterial).set_shader_parameter("brillo", 0.12 if on else 1.0)
	if config.two_wheels:      # en la moto se ve todo: el cuerpo, las manos y el tablero
		if is_instance_valid(_monta):
			_monta.sin_cabeza = on
			if not on and int(_monta._b.cabeza) >= 0: driver.skeleton.set_bone_pose_scale(_monta._b.cabeza, Vector3.ONE)
			driver.casco_visible(not on)
	elif is_instance_valid(driver):
		driver.visible = not on
		if is_instance_valid(_manos):
			_manos.sin_cabeza = on
			_agarra()
			if _puesto:      # desde adentro se le ven los brazos: el cuerpo va donde estan los ojos
				driver.visible = true
				driver.transform = seat_for(driver)
				_manos.cuello_en = Vector3.INF
				if not on: driver.desde_sus_ojos(Vector3.ZERO, Vector3.ZERO)
				if on:      # el cuello, abajo de los ojos; y del tamaño justo para que la cadera apoye en el almohadon
					var ojo := CabinaPropia.ojo(config)
					var torso := driver.alto_hueso("drive", "Neck") - driver.alto_hueso("drive", "L Thigh")
					var cadera := AlVolante.apoyo(_manos.asiento, ojo.z - 0.06) + AlVolante.APOYA
					var k := driver.transform.basis.get_scale().y
					if torso > 0.2: k = clampf((ojo.y - 0.26 - cadera) / torso, 0.86, 1.12)
					driver.transform.basis = driver.transform.basis.orthonormalized().scaled(Vector3.ONE * k)
					var sube := clampf(ojo.y - 0.33 - cadera, torso * k * 0.72, torso * k)
					var largo := torso * k * 1.05
					var ang := acos(clampf(sube / largo, 0.0, 1.0))
					_manos.recostado = maxf(ang - 0.35, 0.0)
					_manos.cuello_en = Vector3(ojo.x, cadera + sube, ojo.z + maxf(sin(ang) * largo - 0.06, 0.07))
	if on and _cabin == null and not config.two_wheels:   # Luz tenue de cabina: sin ella el tablero queda en negro
		_cabin = OmniLight3D.new()
		_cabin.omni_range = 2.2
		_cabin.light_energy = 0.5
		_cabin.omni_attenuation = 0.35      # pareja: cerca del hombro quemaba
		_cabin.light_specular = 0.0
		_cabin.light_color = Color(0.92, 0.95, 1.0)
		_cabin.light_cull_mask = 2
		_cabin.position = config.cockpit_camera + Vector3(0.2, 0.12, 0.25)
		add_child(_cabin)
	if _cabin:
		_cabin.visible = on
