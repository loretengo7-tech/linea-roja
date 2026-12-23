class_name WorldSky
extends Node3D
## Cielo, sol, niebla y lluvia del mundo abierto con transiciones continuas de hora y clima.

const KINDS := {
	"clear": {"name": "Despejado", "cover": 0.22, "cirrus": 0.6, "sun": 1.0, "grey": 0.0, "fog": 0.0005, "wet": 0.0, "rain": 0.0, "wind": 0.15},
	"partly": {"name": "Parcialmente nublado", "cover": 0.5, "cirrus": 0.4, "sun": 0.85, "grey": 0.12, "fog": 0.0006, "wet": 0.0, "rain": 0.0, "wind": 0.25},
	"cloudy": {"name": "Nublado", "cover": 0.85, "cirrus": 0.0, "sun": 0.32, "grey": 0.55, "fog": 0.0009, "wet": 0.0, "rain": 0.0, "wind": 0.3},
	"drizzle": {"name": "Lluvia ligera", "cover": 0.95, "cirrus": 0.0, "sun": 0.2, "grey": 0.7, "fog": 0.0018, "wet": 0.75, "rain": 0.4, "wind": 0.3},
	"rain": {"name": "Lluvia intensa", "cover": 1.0, "cirrus": 0.0, "sun": 0.1, "grey": 0.85, "fog": 0.0028, "wet": 1.0, "rain": 1.0, "wind": 0.5},
	"storm": {"name": "Tormenta eléctrica", "cover": 1.0, "cirrus": 0.0, "sun": 0.05, "grey": 0.95, "fog": 0.0034, "wet": 1.0, "rain": 1.0, "wind": 0.9},
	"fog": {"name": "Niebla", "cover": 0.9, "cirrus": 0.0, "sun": 0.25, "grey": 0.7, "fog": 0.0095, "wet": 0.35, "rain": 0.0, "wind": 0.05},
	"wind": {"name": "Viento fuerte", "cover": 0.45, "cirrus": 0.8, "sun": 0.9, "grey": 0.1, "fog": 0.0006, "wet": 0.0, "rain": 0.0, "wind": 1.0},
}
const KEYS := [[0.0, "night"], [5.2, "night"], [6.6, "sunset"], [8.6, "day"], [17.4, "day"], [19.3, "sunset"], [20.8, "night"], [24.0, "night"]]

## Noche de ciudad encendida: el cielo devuelve el color de los edificios en vez de quedar negro
const NIGHT := {"zenith": Color(0.020, 0.022, 0.075), "horizon": Color(0.27, 0.15, 0.27), "lit": Color(0.40, 0.24, 0.34), "dark": Color(0.075, 0.055, 0.115), "fog": Color(0.20, 0.11, 0.22), "ground": Color(0.05, 0.03, 0.06), "sun": Color(0.60, 0.66, 1.0)}

signal thunder(distance: float)

var env: Environment
var sun: DirectionalLight3D
var hour := 12.0
var kind := "clear"
var state: Dictionary = {}           ## valores suavizados del clima
var wetness := 0.0
var spot := Vector3.ZERO             ## donde esta el jugador: la luz ambiente nocturna toma el color de esa cuadra
var _street := Color(0.3, 0.25, 0.45)
var _grade := -1.0
var night := 0.0
var indoor := false                  ## bajo techo: no llueve sobre la camara
var sun_inside := true          ## la casa donde se esta deja entrar el sol
var indoor_light := 0.0
var _mat: ShaderMaterial
var _rain: GPUParticles3D
var _splash: GPUParticles3D
var _pm: ParticleProcessMaterial
var _t := 0.0
var _flash := 0.0
var _bolt := 8.0
var _shelter := 0.0


var open := 0.0              ## 1 = campo abierto (sin edificios que reboten luz)


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.light_angular_distance = 0.5
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/sky.gdshader")
	_mat.set_shader_parameter("cloud_tex", preload("res://assets/textures/clouds.png"))
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _mat
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 7.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for k in 7:
		env.set_glow_level(k, [0.0, 0.5, 0.8, 0.9, 0.75, 0.6, 0.0][k])      # el septimo nivel suma basura si la imagen es muy chica
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 1.06
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	state = (KINDS[kind] as Dictionary).duplicate()
	wetness = state.wet
	_build_rain()
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)
	refresh()


func snap(h: float, k: String) -> void:
	hour = h
	kind = k
	state = (KINDS[k] as Dictionary).duplicate()
	wetness = state.wet
	refresh()


func apply_quality() -> void:
	var p := GraphicsSettings.profile
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if p.splits > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_max_distance = p.shadow_dist
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	_rain.amount_ratio = clampf(p.particles / 1.4, 0.2, 1.0)
	_splash.amount_ratio = _rain.amount_ratio


func _process(dt: float) -> void:
	var g: Dictionary = KINDS[kind]
	for k in ["cover", "cirrus", "sun", "grey", "fog", "rain", "wind"]:
		state[k] = lerpf(state[k], g[k], 1.0 - exp(-dt * 0.12))
	# El piso se moja en un minuto y tarda varios en secarse
	wetness = move_toward(wetness, g.wet, dt * (0.02 if g.wet > wetness else 0.0035))
	if kind == "storm" and state.rain > 0.6:
		_bolt -= dt
		if _bolt <= 0.0:
			_bolt = randf_range(6.0, 22.0)
			_flash = 1.0
			thunder.emit(randf_range(0.3, 3.0))
	_flash = maxf(_flash - dt * 2.4, 0.0)
	_t -= dt
	if _t <= 0.0 or _flash > 0.0:
		_t = 0.25
		refresh()


static func _mix_time(h: float) -> Array:
	for i in KEYS.size() - 1:
		if h >= KEYS[i][0] and h <= KEYS[i + 1][0]:
			return [KEYS[i][1], KEYS[i + 1][1], smoothstep(KEYS[i][0], KEYS[i + 1][0], h)]
	return ["night", "night", 0.0]


func refresh() -> void:
	var m := _mix_time(hour)
	var a: Dictionary = WeatherSystem.TIME[m[0]]
	var b: Dictionary = WeatherSystem.TIME[m[1]]
	var u: float = m[2]
	var pick := func(d: Dictionary, k: String) -> Color: return NIGHT[k] if d == WeatherSystem.TIME.night and NIGHT.has(k) else d[k]
	var c := func(k: String) -> Color: return (pick.call(a, k) as Color).lerp(pick.call(b, k), u)
	var f := func(k: String) -> float: return lerpf(a[k], b[k], u)
	var n0 := 1.0 if m[0] == "night" else (0.45 if m[0] == "sunset" else 0.0)
	var n1 := 1.0 if m[1] == "night" else (0.45 if m[1] == "sunset" else 0.0)
	night = lerpf(n0, n1, u)
	var grey: float = state.grey
	var lit := maxf(night, 0.35 * grey)     # Con tormenta la ciudad enciende las luces de dia
	# Arco solar de 6 a 20 h; la luna ocupa la noche
	var day := (hour - 5.8) / 14.4
	var moon := day < 0.0 or day > 1.0
	var el := sin(clampf(day, 0.0, 1.0) * PI) * 58.0
	if moon:
		sun.rotation_degrees = Vector3(-48, 205, 0)
	else:
		sun.rotation_degrees = Vector3(-maxf(el, 3.5), lerpf(100.0, -95.0, day), 0)
	var e: float = f.call("energy") * lerpf(1.0, 0.75, float(not moon) * 0.0)
	var edge := 1.0 if moon else smoothstep(0.0, 0.06, minf(day, 1.0 - day))
	sun.light_energy = maxf(e * float(state.sun) * edge, 0.02) if not moon else lerpf(0.25, 0.55, smoothstep(0.6, 1.0, night)) * (1.0 - 0.5 * grey)
	sun.light_color = (c.call("sun") as Color).lerp(Color(0.85, 0.89, 0.95), grey * 0.7)
	# Adentro de una casa el sol entra por las ventanas (con sombras); en departamentos y locales no llega
	var beam: bool = sun_inside and GraphicsSettings.profile.splits > 1
	sun.shadow_enabled = (state.sun > 0.15 or moon) and (beam or not (indoor and indoor_light > 0.9))
	sun.light_cull_mask = 0xFFFFF if beam or not indoor else 0x0007F if sun_inside else 0x0007D
	sun.shadow_opacity = (1.0 - grey * 0.45) * (0.7 if moon else 1.0)
	sun.shadow_blur = 1.0 + grey * 2.0
	var lum := lerpf(1.0, 0.07, night)
	var over := (Color(0.60, 0.65, 0.71) * lum).lerp(Color(0.17, 0.10, 0.17), night * 0.85)      # nubes bajas teñidas por la ciudad
	_mat.set_shader_parameter("zenith", (c.call("zenith") as Color).lerp(over * 0.75, grey))
	_mat.set_shader_parameter("horizon", (c.call("horizon") as Color).lerp(over, grey))
	_mat.set_shader_parameter("ground_c", c.call("ground"))
	_mat.set_shader_parameter("sun_c", (c.call("sun_c") as Color) * (1.0 - grey * 0.92))
	_mat.set_shader_parameter("cloud_lit", (c.call("lit") as Color).lerp(over * 1.05, grey))
	_mat.set_shader_parameter("cloud_dark", (c.call("dark") as Color).lerp(over * 0.62, grey) + Color(0.6, 0.65, 0.8) * _flash)
	_mat.set_shader_parameter("glow_c", (c.call("glow") as Color).lerp(Color(0.30, 0.12, 0.24), night))
	_mat.set_shader_parameter("coverage", state.cover)
	_mat.set_shader_parameter("cirrus", state.cirrus)
	_mat.set_shader_parameter("haze", f.call("haze") * (1.0 - grey))
	_mat.set_shader_parameter("stars", (1.0 - grey) * 0.6 * smoothstep(0.7, 1.0, night))
	_mat.set_shader_parameter("sun_size", 0.99985 if moon else 0.9996)
	_mat.set_shader_parameter("energy", 1.0 + _flash * 2.0)
	env.ambient_light_energy = lerpf(lerpf(f.call("ambient"), lerpf(2.2, 1.05, smoothstep(420.0, 20.0, Vector2(maxf(absf(spot.x) - 700.0, 0.0), maxf(maxf(-500.0 - spot.z, spot.z - 400.0), 0.0)).length())), night), lerpf(0.62, 0.36, night), indoor_light) * (1.0 + _flash)
	# De dia las calles son canones en sombra: el rebote de fachadas y piso calienta y aclara la luz del cielo
	var bounce := (1.0 - night) * (1.0 - indoor_light) * (1.0 - open)
	var here := CityGlow.at(spot)
	var peak := maxf(maxf(here.r, here.g), maxf(here.b, 0.05))
	here = Color(here.r / peak, here.g / peak, here.b / peak).lerp(Color(0.80, 0.78, 0.92), 0.68) * clampf(0.45 + peak * 0.55, 0.45, 1.25)
	_street = _street.lerp(here, 0.35)
	# Sobre la costa y los bordes todavia llega el resplandor; se pierde unos cientos de metros afuera
	var out := Vector2(maxf(absf(spot.x) - 700.0, 0.0), maxf(maxf(-500.0 - spot.z, spot.z - 400.0), 0.0)).length()
	var town := night * smoothstep(420.0, 20.0, out)
	env.ambient_light_color = Color(0.80, 0.77, 0.73).lerp(_street, town * (1.0 - indoor_light))
	env.ambient_light_sky_contribution = lerpf(1.0 - 0.6 * bounce - 0.72 * town, 0.12, indoor_light)      # adentro manda la luz del ambiente, no el cielo azul
	env.ambient_light_energy *= 1.0 + (0.75 + 1.1 * (1.0 - smoothstep(14.0, 46.0, el)) * float(not moon)) * bounce      # con sol bajo la calle queda en sombra y el ojo se adapta
	env.tonemap_exposure = lerpf(lerpf(f.call("exposure"), 1.12, night) * lerpf(1.0, 0.95, grey), lerpf(0.92, 1.0, night), indoor_light)      # bajo techo la vista se acomoda a las lamparas
	env.fog_light_color = (c.call("fog") as Color).lerp(over, grey)
	env.fog_density = float(state.fog) * (1.0 + night * 1.5)
	env.fog_sun_scatter = 0.2 * (1.0 - grey) * (1.0 - night)
	env.fog_sky_affect = clampf(float(state.fog) * 95.0, 0.0, 0.85)
	env.glow_intensity = lerpf(0.40, 0.95, night)
	env.glow_bloom = lerpf(0.02, 0.035, night)
	env.glow_hdr_threshold = lerpf(lerpf(1.25, 0.95, night), 1.35, indoor_light)
	var gn := snappedf(night, 0.04)
	if absf(gn - _grade) > 0.001:
		_grade = gn
		var dusk := 1.0 - absf(gn - 0.45) / 0.45 if gn < 0.9 else 0.0
		dusk = clampf(dusk, 0.0, 1.0)
		env.adjustment_color_correction = ColorGrade.texture((1.0 - dusk) * float(gn < 0.45), dusk, (1.0 - dusk) * float(gn >= 0.45))
	RenderingServer.global_shader_parameter_set("wetness", wetness)
	RenderingServer.global_shader_parameter_set("night", lit)
	RenderingServer.global_shader_parameter_set("rain_amount", state.rain)
	_night_props(lit)


var _last_lit := -1.0
func _night_props(l: float) -> void:
	if absf(l - _last_lit) < 0.02:
		return
	_last_lit = l
	(load("res://assets/materials/lamp_head.tres") as StandardMaterial3D).emission_energy_multiplier = 14.0 * l


func dark() -> bool:
	return night > 0.4 or state.fog > 0.004 or state.rain > 0.35


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 1500
	_rain.lifetime = 0.55
	_rain.fixed_fps = 0
	_rain.visibility_aabb = AABB(Vector3(-20, -14, -26), Vector3(40, 26, 52))
	_pm = ParticleProcessMaterial.new()
	_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_pm.emission_box_extents = Vector3(15, 1.5, 19)
	_pm.direction = Vector3(0.12, -1, 0)
	_pm.spread = 2.0
	_pm.initial_velocity_min = 21.0
	_pm.initial_velocity_max = 26.0
	_pm.gravity = Vector3.ZERO
	_pm.particle_flag_align_y = true
	_rain.process_material = _pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.85)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rain.gdshader")
	m.set_shader_parameter("col", Color(0.7, 0.75, 0.88, 0.2))
	q.material = m
	_rain.draw_pass_1 = q
	_rain.layers = 4
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.emitting = false
	add_child(_rain)
	_splash = GPUParticles3D.new()
	_splash.amount = 420
	_splash.lifetime = 0.22
	_splash.visibility_aabb = AABB(Vector3(-16, -3, -24), Vector3(32, 6, 48))
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(10, 0.02, 14)
	sp.direction = Vector3.UP
	sp.spread = 40.0
	sp.initial_velocity_min = 0.3
	sp.initial_velocity_max = 1.0
	sp.gravity = Vector3(0, -6, 0)
	_splash.process_material = sp
	var sq := QuadMesh.new()
	sq.size = Vector2(0.09, 0.07)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_texture = preload("res://assets/textures/glow.png")
	sm.albedo_color = Color(0.8, 0.85, 0.95, 0.25)
	sq.material = sm
	_splash.draw_pass_1 = sq
	_splash.layers = 4
	_splash.emitting = false
	add_child(_splash)


## Sigue a la camara. `velocity` inclina la lluvia al manejar.
func follow(cam: Transform3D, velocity: Vector3, ground: Vector3) -> void:
	var on: bool = state.rain > 0.08 and not indoor
	_rain.emitting = on
	_splash.emitting = on and ground.y < 60.0
	if not on:
		return
	var f := -cam.basis.z
	f.y = 0
	_rain.global_position = cam.origin + f.normalized() * 9.0 + velocity * 0.30 + Vector3.UP * 7.0
	_pm.direction = (Vector3(1.5 + 7.0 * state.wind, -22, 0) - velocity * 0.35).normalized()
	_splash.global_position = ground + f.normalized() * 8.0 + Vector3.UP * 0.17
