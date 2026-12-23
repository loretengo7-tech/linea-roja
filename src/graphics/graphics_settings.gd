extends Node
## Perfiles graficos y resolucion dinamica. Las escenas consultan `profile` y se suscriben a `profile_changed`.

signal profile_changed

const NAMES := ["Bajo", "Medio", "Alto", "Ultra"]
## scale: resolucion 3D relativa a la nativa. ssr: pasos del trazado sobre asfalto mojado (0 = apagado).
const PROFILES := [
	{"scale": 0.50, "min_scale": 0.42, "msaa": 0, "fxaa": true, "shadow_size": 1024, "shadow_dist": 45.0, "splits": 1, "ssr": 0, "glow": false, "probes": false, "live_probe": false, "grass": false, "particles": 0.35, "lights": 0, "motion_blur": false, "lod": 2.0, "dof": false, "crowd": false, "post": false},
	{"scale": 0.62, "min_scale": 0.48, "msaa": 1, "fxaa": false, "shadow_size": 1536, "shadow_dist": 70.0, "splits": 1, "ssr": 0, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 0.6, "lights": 2, "motion_blur": false, "lod": 1.5, "dof": true, "crowd": true, "post": true},
	{"scale": 0.75, "min_scale": 0.52, "msaa": 1, "fxaa": false, "shadow_size": 2048, "shadow_dist": 95.0, "splits": 2, "ssr": 14, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 1.0, "lights": 4, "motion_blur": true, "lod": 1.0, "dof": true, "crowd": true, "post": true},
	{"scale": 1.00, "min_scale": 0.60, "msaa": 2, "fxaa": false, "shadow_size": 3072, "shadow_dist": 140.0, "splits": 2, "ssr": 22, "glow": true, "probes": true, "live_probe": true, "grass": true, "particles": 1.4, "lights": 6, "motion_blur": true, "lod": 0.7, "dof": true, "crowd": true, "post": true},
]

## Pixeles 3D por cuadro (en millones) que se le piden como mucho a un Android en cada nivel: hay telefonos de gama media con
## pantallas enormes y lo que cuesta es el pixel, no el porcentaje.
const BUDGET := [0.55, 0.95, 1.5, 2.8]
## Alcance del mobiliario, sombras suaves y filtrado anisotropico de cada nivel.
const VIEW := [0.72, 0.86, 1.0, 1.15]
const SOFT := [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]
const ANISO := [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_8X]

var profile: Dictionary = PROFILES[2]
var level := 2
var scale := 0.75
## Las pruebas y las escenas de carga la detienen para no reaccionar a tirones ajenos al juego.
var adaptive := true

var _avg := 0.016
var _good := 0.0
var _bad := 0.0
var _cooldown := 3.0
var _depth_users := {}
var _slow := 0.0
var _drop := 0            ## escalones que bajo solo en esta sesion por falta de rendimiento
var _lock30 := false      ## ultimo recurso: 30 parejos en vez de 60 a los saltos


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveSystem.setting_changed.connect(_on_setting)
	# Lo aprendido la vez pasada: no arranca trabado otra vez. Con una version nueva del juego se vuelve a probar
	var ver := String(ProjectSettings.get_setting("application/config/version", ""))
	if SaveSystem.setting("learned_ver") != ver:
		SaveSystem.set_setting("learned_ver", ver)
		SaveSystem.set_setting("learned_drop", 0)
	_drop = clampi(int(SaveSystem.setting("learned_drop")), 0, 2)
	apply()


func _on_setting(key: String, _v: Variant) -> void:
	if key in ["quality", "fps", "dynamic_resolution", "bloom", "motion_blur"]:
		if key in ["quality", "fps"]:
			_drop = 0
			_lock30 = false
			SaveSystem.set_setting("learned_drop", 0)
		apply()


func motion_blur_enabled() -> bool:
	return profile.motion_blur and SaveSystem.setting("motion_blur")


func bloom_enabled() -> bool:
	return profile.glow and SaveSystem.setting("bloom")


## Nitidez del acabado: MetalFX ya devuelve una imagen definida; el escalado comun de Android necesita mas.
func sharpness() -> float:
	return (0.22 if get_tree().root.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_SPATIAL else 0.75) * clampf(1.35 - scale * 0.6, 0.0, 1.0)


func target_fps() -> int:
	return 30 if _lock30 else int(SaveSystem.setting("fps"))


## Nivel que le corresponde a este telefono, por modelo en iPhone y por GPU y memoria en Android.
func auto_level() -> int:
	return level_for(OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(), float(OS.get_memory_info().get("physical", 0)) / 1073741824.0)


static func level_for(system: String, model: String, gpu: String, ram_gb: float) -> int:
	if system == "iOS":
		var n := int(model.trim_prefix("iPhone").get_slice(",", 0)) if model.begins_with("iPhone") else 13
		return 1 if n < 13 else (2 if n < 16 else 3)      # iPhone13,x es la familia del iPhone 12
	if system != "Android":
		return 2
	var g := gpu.to_lower()
	var num := 0
	var re := RegEx.create_from_string("[0-9]{2,4}")
	var hit := re.search(g)
	if hit:
		num = int(hit.get_string())
	var l := 1
	if "adreno" in g:
		l = 0 if num < 616 else (1 if num < 650 else 2)          # 7xx y 8xx tambien quedan en Alto
		if num < 100:                                            # Adreno X1 y similares
			l = 2
		elif num in [702, 710]:
			l = 1
	elif "immortalis" in g or "xclipse" in g:
		l = 2
	elif "mali-t" in g or "mali-4" in g:      # generaciones viejas
		l = 0
	elif "mali" in g:
		l = {31: 0, 51: 0, 52: 0, 57: 0, 68: 1, 71: 0, 72: 0, 76: 1, 77: 1, 78: 2, 310: 1, 510: 1, 610: 1, 615: 2, 710: 2, 715: 2, 720: 2, 725: 2}.get(num, 0 if num < 100 else 1)
	elif "powervr" in g:
		l = 0
	if ram_gb > 0.5 and ram_gb < 3.6:
		l = 0
	elif ram_gb > 0.5 and ram_gb < 5.2:
		l = mini(l, 1)
	return l


func apply() -> void:
	var q := int(SaveSystem.setting("quality"))
	level = clampi(q if q >= 0 else auto_level() - _drop, 0, 3)
	profile = (PROFILES[level] as Dictionary).duplicate()
	if OS.has_feature("prueba"):      # solo el APK del emulador, que dibuja con el procesador
		level = 0
		profile = (PROFILES[0] as Dictionary).duplicate()
		profile.merge({"scale": 0.2, "min_scale": 0.2, "fxaa": false, "shadow_size": 256}, true)
	profile["view"] = VIEW[level]
	if OS.get_name() == "Android":
		_fit(DisplayServer.window_get_size())
		profile.ssr = mini(profile.ssr, 10 if level < 3 else 16)
	Engine.max_fps = target_fps()
	var vp := get_tree().root
	_apply_aa()
	vp.mesh_lod_threshold = profile.lod
	vp.anisotropic_filtering_level = ANISO[level]
	RenderingServer.directional_soft_shadow_filter_set_quality(SOFT[level])
	vp.use_occlusion_culling = true
	# MetalFX reconstruye mejor que el bilineal, pero solo existe con el driver Metal.
	if RenderingServer.get_current_rendering_driver_name() == "metal":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	RenderingServer.directional_shadow_atlas_set_size(profile.shadow_size, true)
	_set_scale(profile.scale)
	_cooldown = 3.0
	profile_changed.emit()


func _fit(px: Vector2i) -> void:
	var s := fit_scale(level, px, profile.scale)
	profile.min_scale = minf(profile.min_scale, s) * (0.86 if level == 0 else 0.92)
	profile.scale = s


static func fit_scale(l: int, px: Vector2i, wanted: float) -> float:
	var mp := px.x * px.y / 1000000.0
	return wanted if mp < 0.1 else clampf(minf(wanted, sqrt(BUDGET[l] / mp)), 0.33, 1.0)


## Resumen para el medidor de rendimiento de Ajustes.
func report() -> String:
	return "%d FPS · %s · 3D %d %% · %s" % [Engine.get_frames_per_second(), NAMES[level], int(scale * 100), RenderingServer.get_video_adapter_name()]


## Reflejos en pista mojada y desenfoque de fondo leen la profundidad, y el renderer movil la entrega vacia con MSAA.
func use_depth(who: String, on: bool) -> void:
	if on:
		_depth_users[who] = true
	else:
		_depth_users.erase(who)
	_apply_aa()


func depth_used_by(who: String) -> bool:
	return _depth_users.has(who)


func _apply_aa() -> void:
	var vp := get_tree().root
	var depth := not _depth_users.is_empty()
	vp.msaa_3d = Viewport.MSAA_DISABLED if depth else profile.msaa as Viewport.MSAA
	if RenderingServer.get_rendering_device() == null:      # OpenGL, el modo de reserva de Android: no tiene suavizado por imagen
		return
	if profile.fxaa:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if depth else Viewport.SCREEN_SPACE_AA_DISABLED


func _set_scale(s: float) -> void:
	scale = clampf(s, profile.min_scale, profile.scale)
	get_tree().root.scaling_3d_scale = scale


## Resolucion dinamica por tiempo de cuadro: baja rapido y sube despacio (histeresis) para que no oscile.
## Cubre tambien el recorte por temperatura: iOS baja el reloj de la GPU, el cuadro se alarga y la escala cede.
func _process(delta: float) -> void:
	if not adaptive or not SaveSystem.setting("dynamic_resolution") or delta > 0.25:
		return
	_avg = lerpf(_avg, delta, 0.06)
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	var goal := 1.0 / target_fps()
	# Con la resolucion ya en el minimo y todavia lento varios segundos: baja un escalon de calidad, y si no queda, fija 30
	_slow = _slow + delta if _avg > goal * 1.22 and scale <= profile.min_scale + 0.005 else maxf(_slow - delta * 2.0, 0.0)
	if _slow > 6.0 and int(SaveSystem.setting("quality")) < 0 and not _lock30:
		_slow = 0.0
		if level > 0:
			_drop += 1
			SaveSystem.set_setting("learned_drop", mini(_drop, 2))
		else:
			_lock30 = true
		apply()
		_cooldown = 5.0
		return
	if _avg > goal * 1.10:
		_bad += delta
		_good = 0.0
		if _bad > 0.6 and scale > profile.min_scale:
			_set_scale(scale - 0.07)
			_cooldown = 1.0
			_bad = 0.0
	elif _avg < goal * 1.03:
		_good += delta
		_bad = 0.0
		if _good > 10.0 and scale < profile.scale:
			_set_scale(scale + 0.05)
			_cooldown = 2.0
			_good = 0.0


## Al volver de una carga los promedios viejos no valen.
func settle() -> void:
	_avg = 1.0 / target_fps()
	_good = 0.0
	_bad = 0.0
	_cooldown = 3.0
