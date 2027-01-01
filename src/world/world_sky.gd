class_name WorldSky
extends Node3D
## Cielo, sol, niebla y lluvia del mundo abierto con transiciones continuas de hora y clima.

const KINDS := {
	"clear": {"name": "Despejado", "cover": 0.44, "cirrus": 0.35, "sun": 1.0, "grey": 0.0, "fog": 0.0005, "wet": 0.0, "rain": 0.0, "wind": 0.15},
	"partly": {"name": "Parcialmente nublado", "cover": 0.62, "cirrus": 0.4, "sun": 0.85, "grey": 0.12, "fog": 0.0006, "wet": 0.0, "rain": 0.0, "wind": 0.25},
	"cloudy": {"name": "Nublado", "cover": 0.85, "cirrus": 0.0, "sun": 0.32, "grey": 0.55, "fog": 0.0009, "wet": 0.0, "rain": 0.0, "wind": 0.3},
	"drizzle": {"name": "Lluvia ligera", "cover": 0.95, "cirrus": 0.0, "sun": 0.2, "grey": 0.7, "fog": 0.0018, "wet": 0.75, "rain": 0.4, "wind": 0.3},
	"rain": {"name": "Lluvia intensa", "cover": 1.0, "cirrus": 0.0, "sun": 0.1, "grey": 0.85, "fog": 0.0028, "wet": 1.0, "rain": 1.0, "wind": 0.5},
	"storm": {"name": "Tormenta eléctrica", "cover": 1.0, "cirrus": 0.0, "sun": 0.05, "grey": 0.95, "fog": 0.0034, "wet": 1.0, "rain": 1.0, "wind": 0.9},
	"fog": {"name": "Niebla", "cover": 0.9, "cirrus": 0.0, "sun": 0.25, "grey": 0.7, "fog": 0.0095, "wet": 0.35, "rain": 0.0, "wind": 0.05},
	"wind": {"name": "Viento fuerte", "cover": 0.45, "cirrus": 0.8, "sun": 0.9, "grey": 0.1, "fog": 0.0006, "wet": 0.0, "rain": 0.0, "wind": 1.0},
	"snow": {"name": "Nieve", "cover": 0.9, "cirrus": 0.0, "sun": 0.3, "grey": 0.45, "fog": 0.0016, "wet": 0.0, "rain": 0.0, "wind": 0.1},
}
## Cuanto nieva con cada clima en un lugar nevado: ahi la lluvia cae como nieve
const COPOS := {"cloudy": 0.35, "drizzle": 0.6, "rain": 1.0, "storm": 1.0}
const KEYS := [[0.0, "night"], [5.2, "night"], [6.6, "sunset"], [8.6, "day"], [17.4, "day"], [19.3, "sunset"], [20.8, "night"], [24.0, "night"]]

## Noche de ciudad encendida: el cielo devuelve el color de los edificios en vez de quedar negro
const NIGHT := {"zenith": Color(0.015, 0.024, 0.066), "horizon": Color(0.205, 0.165, 0.225), "lit": Color(0.35, 0.265, 0.30), "dark": Color(0.105, 0.085, 0.125), "fog": Color(0.150, 0.112, 0.155), "ground": Color(0.045, 0.034, 0.05), "sun": Color(0.60, 0.66, 1.0)}

## Noche lejos de la ciudad: azul profundo, sin el resplandor de los carteles
const FIELD := {"zenith": Color(0.050, 0.078, 0.190), "horizon": Color(0.130, 0.185, 0.310), "lit": Color(0.19, 0.23, 0.34), "dark": Color(0.060, 0.075, 0.130), "fog": Color(0.045, 0.055, 0.09)}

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
var days := 0.0                      ## dias de juego (con fraccion): fase de la luna y que se ve cada noche
var pollution := 1.0                 ## luz que tapa las estrellas: 1 centro encendido, 0 campo
var moon_dir := Vector3.DOWN
var _px := 0.0
var _met := 12.0                     ## segundos hasta la proxima estrella fugaz
var _met_t := -1.0
var _met_a := Vector3.ZERO
var _met_b := Vector3.ZERO
var indoor := false                  ## bajo techo: no llueve sobre la camara
var sun_inside := true          ## la casa donde se esta deja entrar el sol
var indoor_light := 0.0
var _mat: ShaderMaterial
var tifon := 0.0                     ## 0 a 1, lo pone quien maneja el mundo (Life.tifon)
var frio := 0.0                      ## 0 a 1: nieve del lugar donde esta el jugador
var nevando := 0.0
var _copos: GPUParticles3D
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
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.8      # menos deja puntos y rayas con el sol bajo
	sun.directional_shadow_fade_start = 0.68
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
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if Estilo.mundo else Environment.TONE_MAPPER_AGX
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
	for k in ["dia", "tarde", "noche", "tormenta"]:
		_mat.set_shader_parameter("pano_" + k, load("res://assets/estilo/cielo_%s.webp" % k))
	Estilo.cambio.connect(_al_cambiar_estilo)
	_build_rain()
	apply_quality()
	GraphicsSettings.profile_changed.connect(apply_quality)
	refresh()


const MOON_DAYS := 14.0              ## ciclo completo: dos dias por fase
const MOON_NAMES := ["Luna nueva", "Creciente", "Cuarto creciente", "Gibosa creciente", "Luna llena", "Gibosa menguante", "Cuarto menguante", "Menguante"]

## 0 nueva, 0,5 llena. La primera noche es creciente.
static func moon_phase(d: float) -> float: return fposmod((d + 3.0) / MOON_DAYS, 1.0)
static func moon_name(d: float) -> String: return MOON_NAMES[int(roundf(moon_phase(d) * 8.0)) % 8]


## Que tiene de especial la noche que empieza el dia `d`: {milky, galaxy, meteors}
static func night_of(d: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([d, "cielo"])
	return {"milky": 1.0 if d == 0 else [0.45, 0.8, 1.15][r.randi() % 3], "galaxy": d % 4 == 2 or r.randf() < 0.12, "meteors": d % 5 == 3, "at": r.randf()}


## De donde le llega el sol a la luna, orientado hacia donde esta el sol en el cielo.
static func moon_light(m: Vector3, to_sun: Vector3, phase: float) -> Vector3:
	var side := to_sun - m * to_sun.dot(m)
	side = side.normalized() if side.length() > 0.02 else m.cross(Vector3.UP).normalized()
	return (side * absf(sin(phase * TAU)) + m * cos(phase * TAU)).normalized()


## Recorrido por el cielo: u de 0 (sale) a 1 (se pone).
static func _arc(u: float, top: float) -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(-sin(u * PI) * top), deg_to_rad(lerpf(100.0, -95.0, u)), 0)).z


func snap(h: float, k: String) -> void:
	hour = h
	kind = k
	state = (KINDS[k] as Dictionary).duplicate()
	if frio > 0.3 and COPOS.has(k):
		state.rain = 0.0
		state.wet = 0.0
	wetness = state.wet
	nevando = _cae()
	refresh()


func _cae() -> float:
	return 1.0 if kind == "snow" else float(COPOS.get(kind, 0.0)) if frio > 0.3 else 0.0


func apply_quality() -> void:
	var p := GraphicsSettings.profile
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if p.splits > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_blend_splits = p.splits > 1
	sun.directional_shadow_max_distance = p.shadow_dist * (1.0 if Estilo.mundo or Models.arbol_liviano else 1.2)      # arboles y casas dan sombra mas lejos
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	_rain.amount_ratio = clampf(p.particles / 1.4, 0.2, 1.0)
	_splash.amount_ratio = _rain.amount_ratio
	_copos.amount_ratio = _rain.amount_ratio


## El reloj corre siempre, pero la sombra no puede girar un poquito cuatro veces por segundo: cada giro vuelve a dibujar todos sus bordes y titilan.
## Se queda quieta y pasa de a pasos de un tercio de grado; el cielo, el color y la fuerza de la luz siguen de corrido.
const PASO_SOL := 0.35
var _sol_fijo := Basis()
func _quieta() -> void:
	if sun.basis.z.angle_to(_sol_fijo.z) < deg_to_rad(PASO_SOL): sun.basis = _sol_fijo
	else: _sol_fijo = sun.basis


func _process(dt: float) -> void:
	var g: Dictionary = KINDS[kind]
	nevando = move_toward(nevando, _cae(), dt * 0.2)
	if frio > 0.3 and COPOS.has(kind):
		g = g.duplicate()
		g.rain = 0.0
		g.wet = 0.0
	if tifon > 0.01:
		g = g.duplicate()
		g.wind = lerpf(g.wind, 1.45, tifon)
		g.fog = lerpf(g.fog, 0.0060, tifon)
	for k in ["cover", "cirrus", "sun", "grey", "fog", "rain", "wind"]:
		state[k] = lerpf(state[k], g[k], 1.0 - exp(-dt * 0.12))
	# El piso se moja en un minuto y tarda varios en secarse
	wetness = move_toward(wetness, g.wet, dt * (0.02 if g.wet > wetness else 0.0035))
	if kind == "storm" and state.rain > 0.6:
		_bolt -= dt
		if _bolt <= 0.0:
			relampago()
	_flash = maxf(_flash - dt * 2.4, 0.0)
	_sky_t = fmod(_sky_t + dt * (1.0 + 2.5 * float(state.wind)), 36000.0)
	RenderingServer.global_shader_parameter_set("sky_t", _sky_t)
	Viento.tick(dt, days, float(state.wind))
	Oleaje.tick(dt, float(state.rain))
	Vuelo.clima = 0.12 if indoor else 0.8 + 1.9 * Viento.fuerza + 0.5 * float(state.rain)
	_meteor(dt)
	_arcoiris(dt)
	if omen != omen_to:
		omen = move_toward(omen, omen_to, dt * 0.08)
		_grade = -1.0
	_t -= dt
	if _t <= 0.0 or _flash > 0.0:
		_t = 0.25
		refresh()
		_destello()
		_expo = env.tonemap_exposure
	# El ojo tarda en acostumbrarse: al salir a la luz encandila y al entrar se ve oscuro un momento
	_ojo = lerpf(_ojo, indoor_light, 1.0 - exp(-dt * 1.1))
	env.tonemap_exposure = _expo * (1.0 + clampf(_ojo - indoor_light, -0.45, 0.60) * (1.0 - night))


## El relampago alumbra de verdad: por un instante hay un sol frio y bajo del lado del rayo, y los edificios recortan su sombra.
func relampago() -> void:
	_bolt = randf_range(6.0, 22.0)
	_flash = 1.0
	var az := randf() * TAU
	_rayo = Vector3(cos(az), sin(az), randf() * 40.0)
	_km = clampf(_km + randf_range(-1.6, 1.6), 0.15, 7.0)      # la tormenta se acerca y se aleja; el trueno tarda lo que tarda el sonido
	thunder.emit(_km)


## Distancia del ultimo rayo, en kilometros.
var _km := randf_range(1.0, 5.0)
## Cuanto tarda en oirse, con que volumen (dB) y con que tono: de cerca es un chasquido; de lejos, un retumbar grave que llega despues.
static func trueno(km: float) -> Vector3:
	return Vector3(km / 0.34, lerpf(5.0, -11.0, sqrt(clampf(km / 7.0, 0.0, 1.0))), lerpf(1.12, 0.66, clampf(km / 6.0, 0.0, 1.0)))


var _rayo := Vector3.ZERO
var _ojo := 0.0
var _expo := 1.0
var _encauza_n := 0
func _destello() -> void:
	var k := _flash * _flash * (0.65 + 0.35 * sin(_flash * 46.0)) if _flash > 0.0 else 0.0
	var suave: bool = SaveSystem.setting("menos_destellos")
	if suave: k = _flash * (1.0 - _flash) * 0.45      # sube y baja despacio, sin parpadeo
	k *= lerpf(1.0, 0.40, clampf(_km / 7.0, 0.0, 1.0))
	_mat.set_shader_parameter("rayo", Vector4(_rayo.x, _rayo.y, _rayo.z, k))
	if k > 0.02 and not indoor and not suave:
		sun.light_color = sun.light_color.lerp(Color(0.72, 0.82, 1.0), minf(k * 2.0, 1.0))
		sun.light_energy += k * 2.6
		sun.global_basis = Basis.looking_at(-Vector3(_rayo.x, 0.55, _rayo.y).normalized())
		sun.shadow_enabled = GraphicsSettings.level > 0
		sun.visible = true


## Arcoiris: cuando afloja la lluvia con el piso todavia mojado y el sol bajo pero afuera.
var _arco := 0.0
func _arcoiris(dt: float) -> void:
	var alto := rad_to_deg(asin(clampf(sun.basis.z.y, -1.0, 1.0)))
	var va := wetness > 0.25 and float(state.rain) < 0.45 and float(state.grey) < 0.62 and night < 0.3 and alto > 4.0 and alto < 41.0 and nevando < 0.05
	_arco = move_toward(_arco, smoothstep(0.25, 0.6, wetness) if va else 0.0, dt * 0.05)
	_mat.set_shader_parameter("arco", _arco)


var omen := 0.0                   ## la noche roja: 0 a 1
var omen_to := 0.0
var _sky_t := randf() * 3000.0


## Estrellas fugaces: una cada tanto donde esta oscuro, seguidas las noches de lluvia de estrellas.
func _meteor(dt: float) -> void:
	if _met_t >= 0.0:
		_met_t += dt * 1.7
		var k := clampf(_met_t, 0.0, 1.0)
		_mat.set_shader_parameter("meteor_a", Vector4(_met_a.x, _met_a.y, _met_a.z, 0.0) if _met_t >= 1.0 else _v4(_met_a.slerp(_met_b, clampf(k * 1.3 - 0.35, 0.0, 1.0)), sin(k * PI)))
		_mat.set_shader_parameter("meteor_b", _met_a.slerp(_met_b, k))
		if _met_t >= 1.0:
			_met_t = -1.0
		return
	if night < 0.95 or float(state.grey) > 0.3 or pollution > 0.8 or indoor:
		return
	_met -= dt
	if _met <= 0.0:
		_met = randf_range(1.5, 6.0) if night_of(int(days - 0.4)).meteors else randf_range(25.0, 80.0)
		var c := get_viewport().get_camera_3d()
		var az := (c.global_rotation.y if c else 0.0) + randf_range(-0.7, 0.7)
		_met_a = Basis.from_euler(Vector3(randf_range(0.45, 0.95), az, 0)) * Vector3.FORWARD
		_met_b = Basis.from_euler(Vector3(randf_range(0.12, 0.4), az + randf_range(0.15, 0.45) * (1.0 if randf() < 0.5 else -1.0), 0)) * Vector3.FORWARD
		_met_t = 0.0


var galaxy_dir := Vector3.UP

## Del mundo a las estrellas. A medianoche el centro de la Via Lactea queda sobre el horizonte y la banda cruza el cielo.
static func star_turn(d: int, h: float) -> Basis:
	const P := Vector3(0.4364, 0.2182, 0.8729)
	const A := Vector3(0.8944, 0.0, -0.4472)
	const B := Vector3(-0.0976, 0.9759, -0.1952)
	var l := 0.19 * TAU
	var c := A * cos(l) + B * sin(l)
	var cw := Basis.from_euler(Vector3(0.52, float(night_of(d).at) * TAU, 0)) * Vector3.FORWARD
	var bw := (Vector3.UP - cw * cw.y).normalized().rotated(cw, 0.45)
	var stars_ := Basis(c, (B * cos(l) - A * sin(l)), P)
	return stars_ * Basis(cw, bw, cw.cross(bw)).transposed() * Basis(Vector3(0.0, 0.62, 0.78).normalized(), (wrapf(h, -12.0, 12.0) - 0.5) / 24.0 * TAU * 0.8)


static func _v4(v: Vector3, w: float) -> Vector4: return Vector4(v.x, v.y, v.z, w)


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
	# Resplandor de la ciudad: fuerte en las avenidas, menos en plazas y barrios, nada lejos
	# (los barrios de Tokio son tan ciudad como el centro)
	var out := 0.0 if ShibuyaPlan.here(spot) else Vector2(maxf(absf(spot.x) - 700.0, 0.0), maxf(maxf(-500.0 - spot.z, spot.z - 400.0), 0.0)).length()
	var here := CityGlow.at(spot)
	var peak := maxf(maxf(here.r, here.g), maxf(here.b, 0.05))
	var pol := smoothstep(520.0, 0.0, out) * lerpf(0.62, 1.0, smoothstep(0.05, 0.55, peak))
	if ShibuyaPlan.here(spot):      # en una ciudad, como en el centro; en un pueblo y en el campo, cielo limpio
		var c := ShibuyaPlan.cerca(spot)
		pol = smoothstep(700.0, 0.0, c[1]) * (0.4 if ShibuyaPlan.infos[c[0]].get("clase", "ciudad") == "pueblo" else 1.0)
	pollution = pol if _px == 0.0 else lerpf(pollution, pol, 0.12)
	var veil := smoothstep(0.0, 0.62, pollution)
	var pick := func(d: Dictionary, k: String) -> Color: return (FIELD.get(k, d[k]) as Color).lerp(NIGHT[k], veil) if d == WeatherSystem.TIME.night and NIGHT.has(k) else d[k]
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
	# La luna sale y se pone segun su fase: llena toda la noche, creciente apenas despues del atardecer
	var ph := moon_phase(days)
	var lit_part := 0.5 - 0.5 * cos(ph * TAU)
	var mu := fposmod(hour - 5.8 - ph * 24.0, 24.0) / 12.6
	moon_dir = _arc(mu, 52.0) if mu <= 1.0 else Vector3(0, -1, 0)
	var mh := rad_to_deg(asin(clampf(moon_dir.y, -1.0, 1.0)))
	var by_moon := mh > 4.0 and lit_part > 0.12
	if moon:
		if by_moon:
			sun.basis = Basis.looking_at(-moon_dir, Vector3.UP)
		else:
			sun.rotation_degrees = Vector3(-48, 205, 0)
	else:
		sun.rotation_degrees = Vector3(-maxf(el, 3.5), lerpf(100.0, -95.0, day), 0)
	_quieta()
	var e: float = f.call("energy") * lerpf(1.0, 0.75, float(not moon) * 0.0)
	var edge := 1.0 if moon else smoothstep(0.0, 0.06, minf(day, 1.0 - day))
	sun.light_energy = maxf(e * float(state.sun) * edge, 0.02) if not moon else lerpf(0.25, 0.55, smoothstep(0.6, 1.0, night)) * (1.0 - 0.5 * grey)
	if moon:      # sin luna alta queda la claridad del cielo; en el cambio la luz pasa por cero y no saltan las sombras
		sun.light_energy *= lerpf(0.55, 1.0, lit_part) * smoothstep(4.0, 14.0, mh) if by_moon else 0.5 * smoothstep(4.0, -2.0, mh if lit_part > 0.12 else -90.0)
	if moon:      # en pleno centro la luna no compite con los carteles
		sun.light_energy *= lerpf(1.0, 0.45, smoothstep(420.0, 20.0, out))
	sun.light_color = (c.call("sun") as Color).lerp(Color(0.85, 0.89, 0.95), grey * 0.7)
	# Adentro de una casa el sol entra por las ventanas (con sombras); en departamentos y locales no llega
	var beam: bool = sun_inside and GraphicsSettings.profile.splits > 1
	sun.shadow_enabled = (state.sun > 0.15 or moon) and (beam or not (indoor and indoor_light > 0.9))
	InstanceField.sun = sun.basis.z if sun.shadow_enabled else Vector3.ZERO
	sun.light_cull_mask = 0xFFFFF if beam or not indoor else 0x0007F if sun_inside else 0x0007D
	sun.shadow_opacity = (1.0 - grey * 0.45) * (0.7 if moon else 1.0)
	# El borde blando segun la distancia (PCSS del motor) partia en rayitas la sombra de los postes, y titilaban al moverse. Por la misma cantidad de
	# lecturas, un filtro parejo mas ancho la deja continua (tests/dev/sombras.tscn). Con nubes se abre mas.
	sun.light_angular_distance = 0.0 if not Estilo.mundo else 0.5
	sun.shadow_blur = 0.0 if Estilo.mundo else (1.8 if GraphicsSettings.look >= 2 else 1.4) + grey * 1.6      # animé: borde limpio, sin el granulado del filtro
	var lum := lerpf(1.0, 0.07, night)
	var over := (Color(0.60, 0.65, 0.71) * lum).lerp(Color(0.145, 0.105, 0.145) * lerpf(0.22, 1.0, veil), night * 0.85)      # nubes bajas teñidas por la ciudad
	var azul := hora_azul(hour) * (1.0 - grey) * lerpf(1.0, 0.55, veil)
	_mat.set_shader_parameter("zenith", (c.call("zenith") as Color).lerp(Color(0.030, 0.075, 0.270), azul * 0.75).lerp(over * 0.75, grey))
	_mat.set_shader_parameter("horizon", (c.call("horizon") as Color).lerp(Color(0.24, 0.30, 0.52), azul * 0.55).lerp(over, grey))
	_mat.set_shader_parameter("ground_c", c.call("ground"))
	_mat.set_shader_parameter("sun_c", (c.call("sun_c") as Color) * (1.0 - grey * 0.92))
	_mat.set_shader_parameter("cloud_lit", (c.call("lit") as Color).lerp(over * 1.05, grey))
	_mat.set_shader_parameter("cloud_dark", (c.call("dark") as Color).lerp(over * 0.62, grey) + Color(0.10, 0.12, 0.16) * _flash)
	_mat.set_shader_parameter("glow_c", (c.call("glow") as Color).lerp(Color(0.02, 0.018, 0.03).lerp(Color(0.19, 0.12, 0.17), veil), night))
	_mat.set_shader_parameter("coverage", state.cover)
	_mat.set_shader_parameter("cirrus", state.cirrus)
	_mat.set_shader_parameter("haze", f.call("haze") * (1.0 - grey))
	# De noche: cuantas estrellas, Via Lactea y galaxia dejan ver las luces, las nubes y la luna
	var u_night := smoothstep(0.62, 1.0, night)
	var open_sky := 1.0 - smoothstep(0.1, 0.6, grey)
	var glare := lit_part * smoothstep(-4.0, 20.0, mh)
	var dark_k := clampf((1.0 - pollution) * (1.0 - 0.42 * glare), 0.0, 1.0)
	var tonight := night_of(int(days - 0.4))
	_mat.set_shader_parameter("stars", u_night * open_sky * lerpf(0.75, 1.25, dark_k))
	_mat.set_shader_parameter("dark", dark_k)
	_mat.set_shader_parameter("coverage", maxf(float(state.cover) - 0.15 * dark_k * u_night * open_sky, 0.0))      # lejos de la ciudad las noches son mas limpias
	_mat.set_shader_parameter("milky", smoothstep(0.42, 0.95, dark_k) * float(tonight.milky))
	var az := float(tonight.at) * TAU
	var spin := star_turn(int(days - 0.4), 0.5)
	galaxy_dir = Basis.from_euler(Vector3(0.75, az + PI + float(tonight.at) - 0.5, 0)) * Vector3.FORWARD
	_mat.set_shader_parameter("galaxy", _v4(spin * galaxy_dir, smoothstep(0.35, 0.8, dark_k) if tonight.galaxy else 0.0))
	_mat.set_shader_parameter("turn", star_turn(int(days - 0.4), hour))
	_mat.set_shader_parameter("sun_dir", _arc(fposmod(hour - 5.8, 24.0) / 14.4, 58.0) if not moon else Vector3(0.0, -1.0, 0.0))
	_mat.set_shader_parameter("moon_dir", moon_dir)
	_mat.set_shader_parameter("moon_sun", moon_light(moon_dir, _arc(day, 58.0) if not moon else Vector3(1.0 if ph > 0.5 else -1.0, -0.6, 0.0), ph))
	var pegada := smoothstep(0.90, 0.985, moon_dir.normalized().dot(_arc(fposmod(hour - 5.8, 24.0) / 14.4, 58.0))) * (1.0 - u_night)      # luna nueva al lado del sol: no se ve (antes lo tapaba con un disco gris)
	_mat.set_shader_parameter("moon_k", (0.30 + 0.70 * u_night) * open_sky * smoothstep(-1.5, 2.0, mh) * (1.0 - pegada))
	_mat.set_shader_parameter("moon_lit", lit_part * u_night)
	_mat.set_shader_parameter("sun_size", 2.0 if moon else 0.99988)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_px = 2.0 * tan(deg_to_rad((cam.fov if cam else 60.0) * 0.5)) / maxf(get_viewport().get_visible_rect().size.y if not is_inside_tree() else float(get_window().size.y) * get_viewport().scaling_3d_scale, 200.0)
	_mat.set_shader_parameter("px", _px)
	_mat.set_shader_parameter("energy", 1.0 + _flash * 0.35)
	env.ambient_light_energy = lerpf(lerpf(f.call("ambient"), lerpf(2.2, 0.62, smoothstep(420.0, 20.0, out)), night), lerpf(0.62, 0.36, night), indoor_light) * (1.0 + _flash)
	# De dia las calles son canones en sombra: el rebote de fachadas y piso calienta y aclara la luz del cielo
	var bounce := (1.0 - night) * (1.0 - indoor_light) * (1.0 - open)
	here = Color(here.r / peak, here.g / peak, here.b / peak).lerp(Color(0.80, 0.78, 0.92), 0.68) * clampf(0.45 + peak * 0.55, 0.45, 1.25)
	_street = _street.lerp(here, 0.35)
	# Sobre la costa y los bordes todavia llega el resplandor; se pierde unos cientos de metros afuera
	var town := night * smoothstep(420.0, 20.0, out)
	env.ambient_light_color = Color(0.80, 0.77, 0.73).lerp(_street, town * (1.0 - indoor_light))
	env.ambient_light_sky_contribution = lerpf(1.0 - 0.6 * bounce - 0.72 * town, 0.12, indoor_light)      # adentro manda la luz del ambiente, no el cielo azul
	env.ambient_light_energy *= 1.0 + (0.75 + 1.1 * (1.0 - smoothstep(14.0, 46.0, el)) * float(not moon)) * bounce      # con sol bajo la calle queda en sombra y el ojo se adapta
	env.tonemap_exposure = lerpf(lerpf(f.call("exposure"), 1.12, night) * lerpf(1.0, 0.95, grey), lerpf(0.92, 1.0, night), indoor_light) * (1.0 - 0.17 * frio * (1.0 - night))      # la nieve encandila: se cierra un poco; bajo techo la vista se acomoda a las lamparas
	env.fog_light_color = (c.call("fog") as Color).lerp(over, grey)
	env.fog_density = float(state.fog) * (1.0 + night * 1.5)
	env.fog_sun_scatter = 0.2 * (1.0 - grey) * (1.0 - night)
	_valles()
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
	if Estilo.mundo:
		_a_lo_anime(grey, out, day, not moon, over)
	else:      # realista: la luz de una foto, con las sombras hondas y los blancos sin quemar
		var de_dia := (1.0 - night) * (1.0 - indoor_light)
		env.ambient_light_energy *= lerpf(1.0, 0.98, de_dia)
		sun.light_energy *= lerpf(1.0, 0.98, de_dia)
		sun.light_color = sun.light_color.lerp(sun.light_color * Color(1.0, 0.955, 0.87), de_dia)
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.80, 0.86, 0.95) * env.ambient_light_color.v, 0.55 * de_dia)      # la sombra es fria, pero no azul
		env.ambient_light_sky_contribution = lerpf(env.ambient_light_sky_contribution, minf(env.ambient_light_sky_contribution, 0.5), de_dia)
		env.adjustment_contrast = lerpf(1.02, 1.05, de_dia)
		env.adjustment_saturation = lerpf(1.06, 1.05, de_dia)
	if omen > 0.001:
		_redden(omen * lerpf(0.55, 1.0, night), c.call("zenith"), c.call("horizon"))
	RenderingServer.global_shader_parameter_set("wetness", wetness)
	RenderingServer.global_shader_parameter_set("luna", Vector4(moon_dir.x, moon_dir.y, moon_dir.z, lit_part * night * (1.0 - grey) * smoothstep(1.0, 7.0, mh)))
	de_noche = lit
	RenderingServer.global_shader_parameter_set("night", lit)
	RenderingServer.global_shader_parameter_set("rain_amount", state.rain)
	_mat.set_shader_parameter("tormenta", smoothstep(0.66, 0.94, float(state.grey)) * float(GraphicsSettings.look > 0) * (1.0 - nevando))
	RenderingServer.global_shader_parameter_set("helada", helada())
	RenderingServer.global_shader_parameter_set("sombra_nubes", (1.0 - night) * (1.0 - smoothstep(0.15, 0.6, grey)) * smoothstep(0.30, 0.60, float(state.cover)) * float(GraphicsSettings.look > 0))
	RenderingServer.global_shader_parameter_set("vela", vela(hour))
	RenderingServer.global_shader_parameter_set("indoors", indoor_light)
	_night_props(lit)


## Parte de las ventanas que sigue con luz: las casas se van a dormir entre las 22 y la 1:30, las oficinas se vacian desde las 19.
static func vela(h: float) -> Vector2:
	var n := h if h > 12.0 else h + 24.0      # corrido, de mediodia a mediodia
	return Vector2(clampf(1.0 - 0.90 * smoothstep(21.8, 25.6, n) + 0.62 * smoothstep(28.8, 31.0, n) + 0.28 * smoothstep(31.0, 35.5, n), 0.0, 1.0), clampf(1.0 - 0.62 * smoothstep(19.0, 23.0, n) - 0.24 * smoothstep(23.0, 26.0, n) + 0.86 * smoothstep(30.0, 32.5, n), 0.0, 1.0))


## Escarcha: las madrugadas despejadas de invierno (y las de cualquier dia frio donde hay nieve). Se derrite a media mañana.
func helada() -> float:
	if not Life.s.has("minutes"): return 0.0      # sin partida no hay fecha
	var invierno := maxf(1.0 if Life.season() == 0 else 0.35 if Life.date().month == 10 else 0.6 if Life.date().month == 2 else 0.0, frio)
	var h := smoothstep(1.5, 4.5, hour) * smoothstep(9.3, 7.4, hour)
	return invierno * h * smoothstep(0.75, 0.40, float(state.get("grey", 0.0))) * smoothstep(0.3, 0.05, wetness)


## Hora azul: la media hora despues de que se pone el sol y la de antes de que salga. 0 a 1.
static func hora_azul(h: float) -> float:
	return maxf(smoothstep(19.35, 20.0, h) * smoothstep(20.9, 20.3, h), smoothstep(4.7, 5.3, h) * smoothstep(6.0, 5.6, h))


## Los mismos momentos con la luz del estilo anime: sol tibio de borde marcado, sombras lavanda y el cielo pintado.
func _a_lo_anime(grey: float, out: float, day: float, sunny: bool, over: Color) -> void:
	var tarde := clampf(1.0 - absf(night - 0.45) / 0.45, 0.0, 1.0)
	var noche := clampf((night - 0.45) / 0.55, 0.0, 1.0)
	var dia := clampf(1.0 - tarde - noche, 0.0, 1.0)
	var mezcla := func(a: Color, b: Color, c: Color) -> Color: return a * dia + b * tarde + c * noche
	_mat.set_shader_parameter("momento", Vector3(dia, tarde, noche))
	_mat.set_shader_parameter("tinte", Vector4(over.r, over.g, over.b, smoothstep(0.10, 1.0, grey) * 0.90) if omen < 0.001 else Vector4(lerpf(1.0, 0.40, noche), lerpf(0.16, 0.035, noche), lerpf(0.10, 0.040, noche), 0.95 * omen))
	_mat.set_shader_parameter("nube", smoothstep(0.25, 0.70, grey) * (1.0 - clampf(omen * 20.0, 0.0, 1.0)))
	_mat.set_shader_parameter("giro", 0.147 + atan2(sun.basis.z.x, sun.basis.z.z) / TAU if sunny else _giro)
	if sunny:
		_giro = 0.147 + atan2(sun.basis.z.x, sun.basis.z.z) / TAU
	_mat.set_shader_parameter("horizon", (mezcla.call(Color(0.56, 0.80, 0.90), Color(0.98, 0.72, 0.52), Color(0.20, 0.30, 0.55)) as Color).lerp(over, grey))
	sun.light_color = (mezcla.call(Color(1.0, 0.945, 0.84), Color(1.0, 0.72, 0.48), Color(0.62, 0.70, 1.0)) as Color).lerp(Color(0.85, 0.89, 0.95), grey * 0.7)
	if sunny:
		sun.light_energy = (1.42 * dia + 1.50 * tarde + 0.5 * noche) * float(state.sun) * smoothstep(0.0, 0.06, minf(day, 1.0 - day))
	else:
		sun.light_energy *= 0.8
	var town := smoothstep(420.0, 20.0, out)
	var calle := Color(0.62, 0.50, 0.92).lerp(_street, 0.30 * town)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ambient_light_color = (mezcla.call(Color(0.70, 0.73, 0.98), Color(0.82, 0.64, 0.86), calle) as Color).lerp(Color(1.0, 0.93, 0.86), indoor_light)
	env.ambient_light_sky_contribution = 0.18 * (1.0 - indoor_light)
	env.ambient_light_energy = lerpf((0.80 * dia + 0.70 * tarde + lerpf(0.50, 0.40, town) * noche) * (1.0 + 0.12 * grey), lerpf(0.52, 0.40, night), indoor_light) * (1.0 + _flash)
	env.tonemap_exposure = lerpf(1.0 + 0.16 * dia + 0.08 * tarde, 0.80, indoor_light)
	env.fog_light_color = (mezcla.call(Color(0.62, 0.80, 0.95), Color(0.98, 0.70, 0.60), Color(0.20, 0.17, 0.42)) as Color).lerp(over, grey)
	env.fog_sky_affect = clampf((float(state.fog) - 0.0008) * 95.0, 0.0, 0.85)
	env.glow_intensity = lerpf(0.35, 0.75, night)
	env.glow_hdr_threshold = lerpf(lerpf(1.10, 0.95, night), 1.2, indoor_light)
	env.adjustment_color_correction = null
	env.adjustment_contrast = 1.03 + 0.09 * grey * (1.0 - indoor_light)      # la lluvia no lava el dibujo
	env.adjustment_saturation = 1.16
	env.fog_density *= 1.0 - 0.45 * grey


## Niebla de valle: al amanecer (y un rato despues de llover) el aire frio se junta abajo y queda como un lago blanco visto desde las lomas.
## La altura va siempre unos metros por debajo del ojo: al bajar se abre, nunca tapa la calle por la que se camina.
func _valles() -> void:
	var k := smoothstep(4.2, 5.6, hour) * smoothstep(9.2, 7.0, hour)
	k = maxf(k, 0.55 * smoothstep(0.35, 0.8, wetness) * smoothstep(0.35, 0.1, float(state.rain)) * (1.0 - night))
	k *= (1.0 - smoothstep(0.25, 0.6, pollution)) * (1.0 - 0.8 * float(state.wind)) * (1.0 - indoor_light)
	if k < 0.02 or not is_inside_tree() or not ShibuyaPlan.here(spot):
		env.fog_height_density = 0.0
		return
	var cam := get_viewport().get_camera_3d()
	var y := cam.global_position.y if cam else spot.y
	var alto := y - Pais.height(spot.x, spot.z)      # desde un avion no: se veria todo el suelo tapado
	env.fog_height = y - 9.0
	env.fog_height_density = 0.020 * k * (1.0 - smoothstep(80.0, 220.0, alto))


var _giro := 0.0


func _al_cambiar_estilo() -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if Estilo.mundo else Environment.TONE_MAPPER_AGX
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 1.06
	_grade = -1.0
	refresh()


## La noche roja: el cielo, las nubes, la niebla y la luna se tiñen; las luces de la calle quedan como estan.
func _redden(k: float, zen: Color, hor: Color) -> void:
	_mat.set_shader_parameter("zenith", zen.lerp(Color(0.040, 0.0030, 0.0085), k))
	_mat.set_shader_parameter("horizon", hor.lerp(Color(0.46, 0.050, 0.026), k))
	_mat.set_shader_parameter("cloud_lit", Color(0.52, 0.075, 0.045).lerp(Color(0.62, 0.15, 0.07), 0.5 + 0.5 * sin(_sky_t * 0.05)) * lerpf(0.4, 1.0, k))
	_mat.set_shader_parameter("cloud_dark", Color(0.055, 0.004, 0.009))
	_mat.set_shader_parameter("glow_c", Color(0.34, 0.036, 0.018) * k)
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.30, 0.20), k * 0.85)
	sun.light_energy = maxf(sun.light_energy, 0.42 * k * (1.0 - indoor_light))
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.95, 0.46, 0.42), k * 0.42 * (1.0 - indoor_light))
	env.fog_light_color = env.fog_light_color.lerp(Color(0.22, 0.022, 0.016), k * 0.9)
	env.fog_density = maxf(env.fog_density, 0.0011 * k)


var _last_lit := -1.0
func _night_props(l: float) -> void:
	l *= Corriente.en(spot)      # sin luz en la cuadra, los focos quedan apagados
	if absf(l - _last_lit) < 0.02:
		return
	_last_lit = l
	(load("res://assets/materials/lamp_head.tres") as StandardMaterial3D).emission_energy_multiplier = 14.0 * l


func dark() -> bool:
	return night > 0.4 or state.fog > 0.004 or state.rain > 0.35 or nevando > 0.5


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
	_rain.name = "Lluvia"
	add_child(_rain)
	_splash = GPUParticles3D.new()
	_splash.name = "Salpica"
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
	if techos():
		_techar(sp)
	_copos = GPUParticles3D.new()
	_copos.amount = 900
	_copos.lifetime = 7.0
	_copos.preprocess = 6.0
	_copos.visibility_aabb = AABB(Vector3(-24, -16, -24), Vector3(48, 26, 48))
	var cp := ParticleProcessMaterial.new()
	cp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(15, 4, 15)
	cp.direction = Vector3(0.25, -1, 0.1)
	cp.spread = 14.0
	cp.initial_velocity_min = 1.0
	cp.initial_velocity_max = 1.9
	cp.gravity = Vector3.ZERO
	cp.scale_min = 0.5
	cp.scale_max = 1.3
	cp.turbulence_enabled = true
	cp.turbulence_noise_strength = 0.35
	cp.turbulence_noise_scale = 3.0
	cp.turbulence_influence_min = 0.03
	cp.turbulence_influence_max = 0.08
	_copos.process_material = cp
	var cq := QuadMesh.new()
	cq.size = Vector2(0.075, 0.075)
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/copo.gdshader")
	cm.set_shader_parameter("tex", preload("res://assets/textures/glow.png"))
	cq.material = cm
	_copos.draw_pass_1 = cq
	_copos.layers = 4
	_copos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_copos.emitting = false
	_copos.visible = false
	if _techo:
		cp.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	add_child(_copos)
	_mojan = [m, cm]
	if _mcae: _mojan.append(_mcae)


## Lugares techados grandes y abiertos a la vista (la terminal de un aeropuerto): {nombre: [del mundo a la caja, media caja]}.
static var tapas := {}
static var de_noche := 0.0      ## lo mismo que `night` de los sombreadores
var _mojan: Array = []
static func tapado(p: Vector3) -> bool:
	for t: Array in tapas.values():
		var q: Vector3 = ((t[0] as Transform3D) * p).abs()
		var m: Vector3 = t[1]
		if q.x < m.x and q.y < m.y and q.z < m.z: return true
	return false


## La caja mas cercana a la camara va a los sombreadores de lluvia y nieve.
func _tapar(at: Vector3) -> void:
	var mejor: Array = [Transform3D.IDENTITY, Vector3.ZERO]
	var d := 400.0
	for t: Array in tapas.values():
		var l := ((t[0] as Transform3D) * at).length()
		if l < d:
			d = l
			mejor = t
	for m: ShaderMaterial in _mojan:
		m.set_shader_parameter("tapa_inv", mejor[0])
		m.set_shader_parameter("tapa_med", mejor[1])


## En OpenGL no hay choque de particulas por alturas: ahi la lluvia es la de siempre.
static func techos() -> bool: return RenderingServer.get_current_rendering_method() != "gl_compatibility"


const TECHO := Vector3(44, 90, 44)         ## metros que cubre el mapa de alturas alrededor de la camara
const PASO_TECHO := 6.0
var _techo: GPUParticlesCollisionHeightField3D
var _mcae: ShaderMaterial


## Mapa de alturas de lo que hay encima (techos, toldos, puentes, copas): la lluvia y la nieve mueren ahi y no entran donde esta cubierto.
func _techar(sp: ParticleProcessMaterial) -> void:
	_techo = GPUParticlesCollisionHeightField3D.new()
	_techo.size = TECHO
	_techo.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512 if GraphicsSettings.look > 1 else GPUParticlesCollisionHeightField3D.RESOLUTION_256
	_techo.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_techo.heightfield_mask = 1
	_techo.visible = false
	add_child(_techo)
	_mcae = ShaderMaterial.new()
	_mcae.shader = load("res://shaders/lluvia_cae.gdshader")
	_rain.process_material = _mcae
	_rain.collision_base_size = 0.02
	_rain.lifetime = 0.75
	_rain.sub_emitter = NodePath("../" + String(_splash.name))
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT


## El mapa se corre de a pasos: solo se vuelve a dibujar cada tantos metros, o cada cinco segundos por lo que se haya cargado.
func _seguir_techo(at: Vector3) -> void:
	var q := (at / PASO_TECHO).round() * PASO_TECHO
	var ahora := Time.get_ticks_msec()
	if q != _techo_en or ahora - _techo_t > 5000:
		_techo_en = q
		_techo_t = ahora
		_techo_n += 1      # un milimetro de diferencia alcanza para que se rehaga
		# Godot 4.7.2, renderizador Mobile: el mapa no se limpia antes de volver a dibujarlo y quedan las alturas del lugar anterior, asi que moria toda
		# la lluvia. Al cambiar la resolucion suelta la textura y empieza con una limpia.
		var res := _techo.resolution
		_techo.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
		_techo.resolution = res
		_techo.global_position = q + Vector3(0, TECHO.y * 0.5 - 24.0 + 0.001 * (_techo_n % 2), 0)


var _techo_en := Vector3.INF
var _techo_t := 0
var _techo_n := 0


## Sigue a la camara. `velocity` inclina la lluvia al manejar.
func follow(cam: Transform3D, velocity: Vector3, ground: Vector3) -> void:
	var on: bool = state.rain > 0.08 and not indoor
	if on or nevando > 0.05: _tapar(cam.origin)
	_rain.emitting = on
	if _techo == null:
		_splash.emitting = on and ground.y < 60.0
	else:
		_techo.visible = on or nevando > 0.05 and not indoor
		if _techo.visible:
			_seguir_techo(cam.origin)
	if not indoor and _encauza_n != Engine.get_process_frames() / 6:      # la calle encauza el viento
		_encauza_n = Engine.get_process_frames() / 6
		Viento.encauzar(get_world_3d().direct_space_state, ground)
	var lleva := Viento.dir() * Viento.fuerza * (0.55 + 0.8 * Viento.rafaga(cam.origin))      # lo que cae, cae hacia donde sopla
	var cae := nevando > 0.05 and not indoor
	if cae != _copos.visible:
		_copos.visible = cae
		_copos.emitting = cae
		if cae: _copos.restart()
	if cae:
		_copos.global_position = cam.origin + velocity * 1.2 + Vector3.UP * 5.0 - lleva * 5.0
		var pc := _copos.process_material as ParticleProcessMaterial      # con ventisca la nieve cruza de costado
		pc.direction = (Vector3(0.0, -1.35, 0.0) + lleva * 4.5).normalized()
		pc.initial_velocity_min = 1.0 + lleva.length() * 3.4
		pc.initial_velocity_max = 1.9 + lleva.length() * 5.2
		(_mojan[1] as ShaderMaterial).set_shader_parameter("cuanto", clampf(nevando * 1.3, 0.0, 1.0))
	if not on:
		return
	var f := -cam.basis.z
	f.y = 0
	_rain.global_position = cam.origin + f.normalized() * 9.0 + velocity * 0.30 + Vector3.UP * 7.0
	_pm.direction = (Viento.dir() * 1.2 + lleva * 8.0 + Vector3(0, -22, 0) - velocity * 0.35).normalized()
	if _techo:
		_mcae.set_shader_parameter("vel", (_pm.direction as Vector3) * 23.5)
		_mcae.set_shader_parameter("tam", lerpf(0.55, 1.25, state.rain))
		_mcae.set_shader_parameter("salpica", ground.y < 60.0)
		return
	_splash.global_position = ground + f.normalized() * 8.0 + Vector3.UP * 0.17
