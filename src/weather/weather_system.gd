class_name WeatherSystem
extends Node3D
## Sol, cielo, niebla, lluvia y agua en la pista a partir de (momento, clima). Es el dueño del WorldEnvironment.

const TIME := {
	"day": {"sun_dir": Vector2(-42, 38), "sun": Color(1.0, 0.945, 0.86), "energy": 3.1, "ambient": 1.45,
		"zenith": Color(0.13, 0.31, 0.66), "horizon": Color(0.62, 0.76, 0.90), "ground": Color(0.32, 0.30, 0.27), "sun_c": Color(1.0, 0.93, 0.8),
		"lit": Color(1.0, 0.99, 0.97), "dark": Color(0.60, 0.65, 0.73), "glow": Color(0, 0, 0), "fog": Color(0.66, 0.76, 0.87), "exposure": 1.05, "haze": 0.35},
	"sunset": {"sun_dir": Vector2(-8.5, 262), "sun": Color(1.0, 0.70, 0.44), "energy": 3.6, "ambient": 1.9,
		"zenith": Color(0.16, 0.29, 0.56), "horizon": Color(0.98, 0.70, 0.50), "ground": Color(0.26, 0.19, 0.17), "sun_c": Color(1.0, 0.52, 0.22),
		"lit": Color(1.0, 0.70, 0.52), "dark": Color(0.36, 0.30, 0.40), "glow": Color(0.16, 0.05, 0.01), "fog": Color(0.86, 0.66, 0.55), "exposure": 1.25, "haze": 0.85},
	"night": {"sun_dir": Vector2(-48, 205), "sun": Color(0.52, 0.65, 1.0), "energy": 0.20, "ambient": 3.4,
		"zenith": Color(0.012, 0.018, 0.045), "horizon": Color(0.05, 0.055, 0.09), "ground": Color(0.02, 0.02, 0.025), "sun_c": Color(0.5, 0.6, 0.8),
		"lit": Color(0.10, 0.11, 0.17), "dark": Color(0.022, 0.024, 0.04), "glow": Color(0.02, 0.018, 0.03), "fog": Color(0.045, 0.05, 0.075), "exposure": 1.45, "haze": 0.1},
}
const WEATHER := {
	"clear": {"cover": 0.30, "cirrus": 0.5, "sun": 1.0, "grey": 0.0, "fog": 0.00035, "wet": 0.0, "rain": 0.0},
	"cloudy": {"cover": 0.82, "cirrus": 0.0, "sun": 0.30, "grey": 0.55, "fog": 0.0008, "wet": 0.0, "rain": 0.0},
	"rain": {"cover": 1.0, "cirrus": 0.0, "sun": 0.10, "grey": 0.85, "fog": 0.0026, "wet": 1.0, "rain": 1.0},
	"fog": {"cover": 0.9, "cirrus": 0.0, "sun": 0.22, "grey": 0.75, "fog": 0.0085, "wet": 0.35, "rain": 0.0},
}

var env: Environment
var sun: DirectionalLight3D
var world: WorldEnvironment
var wetness := 0.0
var is_night := false
var needs_headlights := false
var rain_amount := 0.0
var target: Node3D
var _rain: GPUParticles3D
var _splash: GPUParticles3D
var _theme := ""
var _sheltered := 0.0
var _ambient := 1.0
var sky_light := Color.BLACK      ## lo que da el cielo a una superficie que mira hacia arriba


func setup(time: String, weather: String, theme: String) -> void:
	_theme = theme
	var t: Dictionary = TIME[time]
	var w: Dictionary = WEATHER[weather]
	is_night = time == "night"
	if theme == "city" and is_night:      # la ciudad encendida, igual que en el mundo abierto
		t = t.merged(WorldSky.NIGHT, true).merged({"ambient": 1.5, "exposure": 1.2}, true)
	needs_headlights = is_night or weather in ["rain", "fog"] or time == "sunset"
	wetness = w.wet
	rain_amount = w.rain
	var grey: float = w.grey
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(t.sun_dir.x, t.sun_dir.y, 0)
	sun.light_color = (t.sun as Color).lerp(Color(0.85, 0.89, 0.95), grey * 0.7)
	sun.light_energy = t.energy * w.sun
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = not is_night
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.0 + grey * 2.0
	sun.shadow_opacity = 1.0 - grey * 0.45
	sun.directional_shadow_fade_start = 0.75
	add_child(sun)
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("cloud_tex", preload("res://assets/textures/clouds.png"))
	var lum := 1.0 if time == "day" else (0.62 if time == "sunset" else 0.06)
	var overcast := Color(0.62, 0.66, 0.71) * lum
	if time == "sunset":
		overcast = Color(0.50, 0.43, 0.43)
	sky_mat.set_shader_parameter("zenith", (t.zenith as Color).lerp(overcast * 0.75, grey))
	sky_mat.set_shader_parameter("horizon", (t.horizon as Color).lerp(overcast, grey))
	sky_mat.set_shader_parameter("ground_c", t.ground)
	sky_mat.set_shader_parameter("sun_c", (t.sun_c as Color) * (1.0 - grey * 0.92))
	sky_mat.set_shader_parameter("cloud_lit", (t.lit as Color).lerp(overcast * 1.05, grey))
	sky_mat.set_shader_parameter("cloud_dark", (t.dark as Color).lerp(overcast * 0.62, grey))
	var glow: Color = t.glow
	if theme == "city" and is_night:
		glow = Color(0.30, 0.12, 0.24)   # Contaminacion luminica
	sky_mat.set_shader_parameter("glow_c", glow)
	sky_mat.set_shader_parameter("coverage", w.cover)
	sky_mat.set_shader_parameter("cirrus", w.cirrus)
	sky_mat.set_shader_parameter("haze", t.haze * (1.0 - grey))
	sky_mat.set_shader_parameter("stars", (1.0 - grey) * 1.0 if is_night else 0.0)
	sky_mat.set_shader_parameter("sun_size", 2.0 if is_night else 0.9996)
	sky_mat.set_shader_parameter("dark", 0.12 if theme == "city" else 1.0)
	if is_night:      # luna casi llena donde sale la luz
		var md := sun.basis.z
		sky_mat.set_shader_parameter("moon_dir", md)
		sky_mat.set_shader_parameter("moon_sun", WorldSky.moon_light(md, md.cross(Vector3.UP), 0.42))
		sky_mat.set_shader_parameter("moon_k", 1.0 - grey)
		sky_mat.set_shader_parameter("moon_lit", 0.94)
		sky_mat.set_shader_parameter("milky", 0.0 if theme == "city" else 1.0)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY   # Una sola vez: el cielo no cambia durante la carrera
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = t.ambient
	_ambient = t.ambient
	sky_light = (t.zenith as Color).lerp(overcast * 0.75, grey).lerp((t.horizon as Color).lerp(overcast, grey), 0.45)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = t.exposure
	env.tonemap_white = 8.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = (t.fog as Color).lerp(overcast, grey)
	env.fog_light_energy = 1.0
	env.fog_density = w.fog * (1.0 if theme != "mountain" or weather == "fog" else 1.6)
	if theme == "desert" and weather == "clear":
		env.fog_density = 0.0006
	env.fog_sun_scatter = 0.25 * (1.0 - grey) if not is_night else 0.0
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = clampf(w.fog * 95.0, 0.0, 0.85)
	if weather == "fog" and theme == "mountain":
		env.fog_height = 60.0
		env.fog_height_density = 0.0035
	env.glow_intensity = 0.55 if is_night else 0.35
	env.glow_strength = 0.95
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.7)
	env.set_glow_level(4, 0.35)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.02
	env.adjustment_color_correction = ColorGrade.texture(float(time == "day"), float(time == "sunset"), float(is_night))
	env.adjustment_saturation = 1.08 if theme != "mountain" else 1.05
	if Estilo.mundo:
		_a_lo_anime(time, grey, overcast, float(w.sun), sky_mat)
	world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	RenderingServer.global_shader_parameter_set("wetness", wetness)
	RenderingServer.global_shader_parameter_set("night", 1.0 if is_night else (0.45 if time == "sunset" else (0.15 if rain_amount > 0.0 else 0.0)))
	RenderingServer.global_shader_parameter_set("rain_amount", rain_amount)
	_lights_on(is_night, time == "sunset")
	if rain_amount > 0.0:
		_build_rain()
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)


## La misma luz pintada del mundo abierto (WorldSky._a_lo_anime), fija para toda la carrera.
func _a_lo_anime(time: String, grey: float, over: Color, sol: float, m: ShaderMaterial) -> void:
	var k := {"day": 0, "sunset": 1, "night": 2}[time] as int
	m.set_shader_parameter("pano_" + ["dia", "tarde", "noche"][k], load("res://assets/estilo/cielo_%s.webp" % ["dia", "tarde", "noche"][k]))
	m.set_shader_parameter("momento", [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)][k])
	m.set_shader_parameter("tinte", Vector4(over.r, over.g, over.b, smoothstep(0.10, 1.0, grey) * 0.90))
	m.set_shader_parameter("pano_tormenta", load("res://assets/estilo/cielo_tormenta.webp"))
	m.set_shader_parameter("nube", smoothstep(0.25, 0.70, grey))
	m.set_shader_parameter("giro", 0.147 + atan2(sun.basis.z.x, sun.basis.z.z) / TAU)
	m.set_shader_parameter("horizon", ([Color(0.56, 0.80, 0.90), Color(0.98, 0.72, 0.52), Color(0.20, 0.30, 0.55)][k] as Color).lerp(over, grey))
	sun.light_color = ([Color(1.0, 0.945, 0.84), Color(1.0, 0.72, 0.48), Color(0.62, 0.70, 1.0)][k] as Color).lerp(Color(0.85, 0.89, 0.95), grey * 0.7)
	sun.light_energy = [1.42, 1.50, 0.45][k] * maxf(sol, 0.15)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = [1.16, 1.08, 1.0][k]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = [Color(0.70, 0.73, 0.98), Color(0.82, 0.64, 0.86), Color(0.62, 0.50, 0.92)][k]
	env.ambient_light_sky_contribution = 0.18
	env.ambient_light_energy = [0.80, 0.70, 0.50][k] * (1.0 + 0.12 * grey)
	_ambient = env.ambient_light_energy
	env.fog_light_color = ([Color(0.62, 0.80, 0.95), Color(0.98, 0.70, 0.60), Color(0.20, 0.17, 0.42)][k] as Color).lerp(over, grey)
	env.glow_hdr_threshold = [1.10, 1.02, 0.95][k]
	env.glow_intensity = [0.35, 0.5, 0.75][k]
	env.adjustment_color_correction = null
	env.adjustment_contrast = 1.03
	env.adjustment_saturation = 1.16


func _lights_on(night: bool, dusk: bool) -> void:
	var on := 1.0 if night else (0.6 if dusk else 0.0)
	(load("res://assets/materials/lamp_head.tres") as StandardMaterial3D).emission_energy_multiplier = 14.0 * on
	(load("res://assets/materials/boards.tres") as StandardMaterial3D).emission_energy_multiplier = 0.55 * on
	(load("res://assets/materials/signs.tres") as StandardMaterial3D).emission_energy_multiplier = 1.15 if night else (1.2 if dusk else 0.7)


func apply_quality() -> void:
	var p := GraphicsSettings.profile
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if p.splits > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_max_distance = p.shadow_dist
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	if _rain:
		_rain.amount_ratio = clampf(p.particles / 1.4, 0.2, 1.0)
		_splash.amount_ratio = clampf(p.particles / 1.4, 0.2, 1.0)


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 1500
	_rain.lifetime = 0.55
	_rain.fixed_fps = 0
	_rain.visibility_aabb = AABB(Vector3(-20, -14, -26), Vector3(40, 26, 52))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 1.5, 19)
	pm.direction = Vector3(0.12, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 21.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	_rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.85)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rain.gdshader")
	m.set_shader_parameter("col", Color(0.75, 0.8, 0.9, 0.22) if not is_night else Color(0.65, 0.68, 0.78, 0.16))
	q.material = m
	_rain.draw_pass_1 = q
	_rain.layers = 4
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain)
	# Salpicaduras a ras del piso
	_splash = GPUParticles3D.new()
	_splash.amount = 420
	_splash.lifetime = 0.22
	_splash.visibility_aabb = AABB(Vector3(-16, -3, -24), Vector3(32, 6, 48))
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(9, 0.02, 16)
	sp.direction = Vector3.UP
	sp.spread = 40.0
	sp.initial_velocity_min = 0.3
	sp.initial_velocity_max = 1.0
	sp.gravity = Vector3(0, -6, 0)
	sp.scale_min = 0.5
	sp.scale_max = 1.3
	_splash.process_material = sp
	var sq := QuadMesh.new()
	sq.size = Vector2(0.09, 0.07)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_texture = preload("res://assets/textures/glow.png")
	sm.albedo_color = Color(0.8, 0.85, 0.95, 0.35 if not is_night else 0.2)
	sq.material = sm
	_splash.draw_pass_1 = sq
	_splash.layers = 4
	add_child(_splash)


## Mueve la lluvia con la camara (adelantada segun la velocidad) y la corta bajo techo.
func follow(cam: Transform3D, velocity: Vector3, ground: Transform3D, in_tunnel: bool, dt: float) -> void:
	_sheltered = move_toward(_sheltered, 1.0 if in_tunnel else 0.0, dt * 3.0)
	if _rain:
		var f := -cam.basis.z
		f.y = 0
		_rain.global_position = cam.origin + f.normalized() * 9.0 + velocity * 0.30 + Vector3.UP * 7.0
		var pm := _rain.process_material as ParticleProcessMaterial
		# Inclinacion aparente por la velocidad
		pm.direction = (Vector3(1.5, -22, 0) - velocity * 0.35).normalized()
		_rain.emitting = _sheltered < 0.5
		_splash.emitting = _sheltered < 0.5
		_splash.global_transform = Transform3D(ground.basis, ground.origin + velocity * 0.15 - ground.basis.z * 10.0)
	# Dentro del tunel el cielo no ilumina
	env.ambient_light_energy = lerpf(_ambient, 0.35, _sheltered)
