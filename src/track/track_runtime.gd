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
var _road_base: Shader = preload("res://shaders/road.gdshader")
var _road_ssr: Shader = preload("res://shaders/road_ssr.gdshader")
var _road_mat: ShaderMaterial
var _night := false
var _t := 0.0


func setup(id: String, night: bool) -> void:
	_night = night
	data = TrackRegistry.data(id)
	scene = (load(TrackRegistry.scene_path(id)) as PackedScene).instantiate()
	add_child(scene)
	_road_mat = load("res://assets/materials/road_%s.tres" % id)
	if night:
		_lamp_pos.append_array(scene.get_meta("lamps", PackedVector3Array()))
	for i in range(0, data.count, 5):   # Los tuneles iluminan los autos a toda hora
		if data.kind[i] == 1:
			_lamp_pos.append(data.pos[i] + data.up[i] * 5.0)
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)


func apply_quality() -> void:
	var p := GraphicsSettings.profile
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
		add_child(_live)
	if _live:
		_live.visible = p.live_probe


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
		add_child(pr)
		var xf := data.transform_at(k * TrackData.STEP, 0.0, 2.2)
		var f := data.forward(k)
		f.y = 0
		pr.global_transform = Transform3D(Basis.looking_at(f.normalized()), xf.origin)
		_probes.append(pr)


## Lleva las pocas luces reales a las luminarias mas cercanas al auto seguido.
func follow(p: Vector3, dt: float) -> void:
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
