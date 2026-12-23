class_name TrackRuntime
extends Node3D
## Carga el circuito horneado y le agrega lo que depende de la calidad: sondas de reflexion, luces cercanas y variante de asfalto.

static var probe_limit := 28      ## las capturas por software lo bajan

var data: TrackData
var scene: Node3D
var _lamp_pos := PackedVector3Array()
var _lights: Array[OmniLight3D] = []
var _probes: Array[ReflectionProbe] = []
var _live: ReflectionProbe
var sky_light := Color.BLACK
var sky_energy := 0.0
var _road_base: Shader = preload("res://shaders/road.gdshader")
var _road_ssr: Shader = preload("res://shaders/road_ssr.gdshader")
var _road_mat: ShaderMaterial
var _night := false
var _t := 0.0
var _city: CitySectors


func setup(id: String, night: bool) -> void:
	_night = night
	data = TrackRegistry.data(id)
	if TrackRegistry.info(id).get("city", false):
		_build_city()
	else:
		scene = (load(TrackRegistry.scene_path(id)) as PackedScene).instantiate()
		add_child(scene)
		_road_mat = load("res://assets/materials/road_%s.tres" % id)
	if night and scene:
		_lamp_pos.append_array(scene.get_meta("lamps", PackedVector3Array()))
	for i in range(0, data.count, 5):   # Los tuneles iluminan los autos a toda hora
		if data.kind[i] == 1:
			_lamp_pos.append(data.pos[i] + data.up[i] * 5.0)
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)


## Carrera callejera: la misma ciudad del mundo abierto, con las bocacalles cerradas.
func _build_city() -> void:
	CityPlan.ensure()
	var b := CityBuilder.new()
	add_child(b)
	b.build()
	b.wet(1.0 if Game.race_config.weather in ["rain", "fog"] else 0.0)
	_city = CitySectors.new()
	add_child(_city)
	_city.build()
	# La calle esta cerrada: sin autos estacionados ni nada que invada el corredor
	var free := PackedFloat32Array()
	for i in data.count:
		free.append(data.half_width[i] + maxf(data.shoulder_l[i], data.shoulder_r[i]) + 0.7)
	_city.clear_path(data.pos, free)
	_city.build_now(data.pos[0])
	var body := StaticBody3D.new()
	add_child(body)
	var xf: Array = []
	for i in range(0, data.count, 2):
		for s in [-1.0, 1.0]:
			var p: Vector3 = data.pos[i] + data.right[i] * float(s) * 8.7
			var n := Vector2(roundf(p.x / 100.0), roundf(p.z / 100.0)) * 100.0
			if absf(p.x - n.x) > 11.0 or absf(p.z - n.y) > 11.0:
				continue
			var f := data.forward(i)
			f.y = 0.0
			xf.append(Transform3D(Basis.looking_at(f.normalized()), Vector3(p.x, 0.0, p.z)))
			Models.box_shape(body, Vector3(0.5, 1.6, TrackData.STEP * 2.0 + 0.2), xf[-1] * Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0)))
	var w := MeshBuffer.new()
	w.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), Vector3(0.36, 0.9, TrackData.STEP * 2.0), Color(0.75, 0.74, 0.72))
	var l := MeshBuffer.new()
	for k in 2:
		l.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.62 + k * 0.16, 0)), Vector3(0.38, 0.07, TrackData.STEP * 2.0), Color(1.0, 0.14, 0.05) if k else Color(0.9, 0.9, 0.95))
	if not xf.is_empty():
		add_child(Models.multi(Models.mesh_from({WorldMaterials.get_role("matte"): w, WorldMaterials.get_role("emit"): l}), xf))


func apply_quality() -> void:
	var p := GraphicsSettings.profile
	if _city:
		_quality_city(p)
		return
	# En seco no hay reflejos que trazar: la version base queda en la pasada opaca y cuesta mucho menos
	var ssr: bool = p.ssr > 0 and Game.race_config.weather in ["rain", "fog"]
	_road_mat.shader = _road_ssr if ssr else _road_base
	GraphicsSettings.use_depth("ssr", ssr)
	if ssr:
		_road_mat.set_shader_parameter("steps", p.ssr)
	for g in get_tree().get_nodes_in_group("grass"):
		g.visible = p.grass
	for g in get_tree().get_nodes_in_group("crowd"):
		g.visible = p.crowd
	while _lights.size() < p.lights and not _lamp_pos.is_empty():
		var l := OmniLight3D.new()
		l.omni_range = 15.0
		l.light_energy = 0.0
		l.light_color = Color(1.0, 0.76, 0.5)
		l.shadow_enabled = false
		l.light_cull_mask = 2      # Solo autos: el piso ya calcula las luminarias en su shader
		l.light_specular = 1.4
		add_child(l)
		_lights.append(l)
	for i in _lights.size():
		_lights[i].visible = i < p.lights
	if p.probes and _probes.is_empty():
		_make_probes()
	for pr in _probes:
		pr.visible = p.probes
	if p.live_probe and _live == null:
		_live = ReflectionProbe.new()
		_live.size = Vector3(26, 14, 26)
		_live.update_mode = ReflectionProbe.UPDATE_ALWAYS
		_live.cull_mask = 1
		_live.max_distance = 140.0
		_live.enable_shadows = false
		_live.mesh_lod_threshold = 6.0
		_live.blend_distance = 3.0
		_sky_on(_live)
		add_child(_live)
	if _live:
		_live.visible = p.live_probe


func _quality_city(p: Dictionary) -> void:
	if p.probes and _probes.is_empty():
		_make_probes()
	for pr in _probes:
		pr.visible = p.probes


## Sondas estaticas a lo largo de la pista. Se renderizan una sola vez, detras del telon de carga.
func _make_probes() -> void:
	var spots: Array[int] = []
	var step := maxi(24 if probe_limit > 8 else 8, int(ceil(data.count / float(probe_limit - 4))))
	var i := 0
	while i < data.count:
		spots.append(i)
		i += step
	for k in spots:
		var pr := ReflectionProbe.new()
		var tunnel := data.kind[k] == 1
		var span := step * TrackData.STEP * (1.35 if not tunnel else 1.05)
		pr.size = Vector3(60.0 if not tunnel else 16.0, 34.0, span)
		pr.update_mode = ReflectionProbe.UPDATE_ONCE
		pr.cull_mask = 1
		pr.max_distance = 420.0
		pr.enable_shadows = false
		pr.interior = tunnel
		pr.blend_distance = 14.0
		if tunnel:
			pr.ambient_mode = ReflectionProbe.AMBIENT_COLOR
			pr.ambient_color = Color(1.0, 0.78, 0.55)
			pr.ambient_color_energy = 0.35
		else:
			_sky_on(pr)
		add_child(pr)
		var xf := data.transform_at(k * TrackData.STEP, 0.0, 2.2)
		var f := data.forward(k)
		f.y = 0
		pr.global_transform = Transform3D(Basis.looking_at(f.normalized()), xf.origin)
		_probes.append(pr)


## Al aire libre la sonda da reflejos y la luz ambiente es la del cielo: con la que captura sola, la sombra quedaba negra.
func _sky_on(pr: ReflectionProbe) -> void:
	if _city or sky_energy <= 0.0:
		return
	pr.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	pr.ambient_color = sky_light
	pr.ambient_color_energy = sky_energy


## Lleva las pocas luces reales a las luminarias mas cercanas al auto seguido.
func follow(p: Vector3, dt: float) -> void:
	if _city:
		_city.update(p)
		SignalKit.material().set_shader_parameter("clock", Time.get_ticks_msec() * 0.001)
	if _live and _live.visible:
		_live.global_position = p + Vector3.UP * 1.6
	_t -= dt
	if _t > 0.0 or _lights.is_empty():
		return
	_t = 0.12
	var near: Array = []
	for l in _lamp_pos:
		var d := l.distance_squared_to(p)
		if d < 4200.0:
			near.append([d, l])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _lights.size():
		var l := _lights[i]
		if i < near.size() and i < int(GraphicsSettings.profile.lights):
			l.global_position = near[i][1]
			l.light_energy = 5.5 * clampf(1.0 - near[i][0] / 4200.0, 0.0, 1.0)
			l.reset_physics_interpolation()
		else:
			l.light_energy = 0.0


func _exit_tree() -> void:
	GraphicsSettings.use_depth("ssr", false)
