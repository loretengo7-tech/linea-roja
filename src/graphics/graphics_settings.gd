extends Node
## Perfiles graficos y resolucion dinamica. Las escenas consultan `profile` y se suscriben a `profile_changed`.

signal profile_changed

const NAMES := ["Bajo", "Medio", "Alto", "Ultra"]
## scale: resolucion 3D relativa a la nativa. msaa: 1 = 2x, 2 = 4x (en los chips de telefono, que dibujan por baldosas, casi no cuesta).
## ssr: pasos del trazado sobre asfalto mojado (0 = apagado). Lee la profundidad y eso obliga a apagar el MSAA: con lluvia todos los
## bordes quedaban escalonados. Queda solo en Ultra; en el resto el piso mojado refleja con las sondas y el mapa de luces.
const PROFILES := [
	{"scale": 0.58, "min_scale": 0.50, "msaa": 1, "fxaa": true, "shadow_size": 1024, "shadow_dist": 45.0, "splits": 1, "ssr": 0, "glow": false, "probes": false, "live_probe": false, "grass": false, "particles": 0.35, "lights": 0, "motion_blur": false, "lod": 2.0, "dof": false, "crowd": false, "post": false},
	{"scale": 0.70, "min_scale": 0.56, "msaa": 2, "fxaa": false, "shadow_size": 1536, "shadow_dist": 70.0, "splits": 1, "ssr": 0, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 0.6, "lights": 2, "motion_blur": false, "lod": 1.5, "dof": true, "crowd": true, "post": true},
	{"scale": 0.82, "min_scale": 0.66, "msaa": 2, "fxaa": false, "shadow_size": 2048, "shadow_dist": 95.0, "splits": 2, "ssr": 0, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 1.0, "lights": 4, "motion_blur": true, "lod": 1.0, "dof": true, "crowd": true, "post": true},
	{"scale": 1.00, "min_scale": 0.75, "msaa": 2, "fxaa": false, "shadow_size": 3072, "shadow_dist": 140.0, "splits": 2, "ssr": 22, "glow": true, "probes": true, "live_probe": true, "grass": true, "particles": 1.4, "lights": 6, "motion_blur": true, "lod": 0.7, "dof": true, "crowd": true, "post": true},
]

## Pixeles 3D por cuadro (en millones) que se le piden como mucho a un Android en cada nivel: hay telefonos de gama media con
## pantallas enormes y lo que cuesta es el pixel, no el porcentaje.
const BUDGET := [0.62, 1.05, 1.6, 2.8]
## Alcance del mobiliario, sombras suaves y filtrado anisotropico de cada nivel.
const VIEW := [0.72, 0.86, 1.0, 1.15]
const SOFT := [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]
const ANISO := [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_8X]

var profile: Dictionary = PROFILES[2]
var level := 2
## Nivel con el que arranco la sesion. Define todo lo que obliga a la placa a preparar otra vez sus programas (MSAA, filtro de bordes,
## resplandor, acabado, version de cada shader). Si el ajuste automatico baja `level` a mitad de partida, eso no se toca: rearmarlos
## congelaba el telefono varios segundos, y otra vez al volver a subir.
var look := 2
var _soft := -1
var _atlas := 0
const FIXED := ["msaa", "fxaa", "glow", "post", "dof", "probes", "live_probe", "ssr", "motion_blur", "splits", "shadow_size"]
var scale := 0.75
## Las pruebas y las escenas de carga la detienen para no reaccionar a tirones ajenos al juego.
var adaptive := true

var _avg := 0.016         ## cuadro tipico (mediana): un tiron suelto no es falta de potencia y no tiene que bajar la calidad
var _ring := PackedFloat32Array()
var _ri := 0
var _med_t := 0.0
var _well := 0.0          ## segundos parejos en un nivel mas bajo que el que corresponde
var _tries := 0           ## veces que volvio a subir en esta sesion
var _good := 0.0
var _bad := 0.0
var _cooldown := 3.0
var _depth_users := {}
var _slow := 0.0
var _drop := 0            ## escalones que bajo solo en esta sesion por falta de rendimiento
var _lock30 := false      ## ultimo recurso: 30 parejos en vez de 60 a los saltos
var _started := false
var _asked := false       ## lo cambio la persona en Ajustes
var _before := 0.0        ## duracion del cuadro y escala antes de la ultima bajada, para saber si sirvio
var _before_scale := 1.0
var _futile := 0
var _keep_sharp := false
var _hold := 0.0          ## mientras dura, bajar resolucion no ayuda (el limite es el procesador) y no se toca


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveSystem.setting_changed.connect(_on_setting)
	# Lo aprendido la vez pasada: no arranca trabado otra vez. Con una version nueva del juego se vuelve a probar
	var ver := String(ProjectSettings.get_setting("application/config/version", ""))
	if SaveSystem.setting("learned_ver") != ver:
		SaveSystem.set_setting("learned_ver", ver)
		SaveSystem.set_setting("learned_drop", 0)
	_drop = clampi(int(SaveSystem.setting("learned_drop")), 0, 1)
	apply()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_OS_MEMORY_WARNING: aprieta.call_deferred()
		NOTIFICATION_APPLICATION_PAUSED: Centinela.estado("fondo")
		NOTIFICATION_APPLICATION_RESUMED: Centinela.estado("jugando")
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE: Centinela.estado("fin")


## El telefono avisa que se queda sin memoria y, si no se suelta algo, cierra el juego. Se guarda la partida, se suelta lo que quedo leido
## por las dudas y se achican las imagenes de la placa. No cambia el nivel: rearmar los programas pediria mas memoria justo ahora.
signal poca_memoria
var apretado := false
var _aprieta_t := -60000
func aprieta() -> void:
	if Time.get_ticks_msec() - _aprieta_t < 20000:      # el aviso suele venir repetido
		return
	_aprieta_t = Time.get_ticks_msec()
	apretado = true
	Centinela.avisos += 1
	poca_memoria.emit()
	profile.scale = minf(profile.scale, profile.min_scale)
	_set_scale(profile.scale)
	if _atlas > 1024:
		profile.shadow_size = 1024
		_atlas = 1024
		RenderingServer.directional_shadow_atlas_set_size(1024, true)


## Lo que se anota mientras se juega, por si el telefono cierra el juego de golpe.
func _datos() -> Dictionary:
	return {"equipo": OS.get_model_name(), "placa": RenderingServer.get_video_adapter_name(), "ram": int(float(OS.get_memory_info().get("physical", 0)) / 1048576.0),
		"juego": OS.get_static_memory_usage() >> 20, "video": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20,
		"avisos": Centinela.avisos,
		"nivel": NAMES[level], "estilo": "animé" if Estilo.mundo else "mundo real" if Estilo.anime else "realista"}


func _donde() -> String:
	var e := get_tree().current_scene
	return "carga" if e == null else String(e.get("zone")) if e is OpenWorld else e.scene_file_path.get_file().get_basename()


func _on_setting(key: String, _v: Variant) -> void:
	if key == "show_fps":
		_measure()
	if key in ["quality", "fps", "dynamic_resolution", "bloom", "motion_blur", "render_scale", "ao"]:
		if key == "quality":
			Centinela.perdonar()
		if key in ["quality", "fps", "render_scale"]:
			_drop = 0
			_lock30 = false
			SaveSystem.set_setting("learned_drop", 0)
			_asked = true
		apply()


func mirrors() -> bool: return SaveSystem.setting("mirrors") and (level > 0 or RenderingServer.get_rendering_device() != null)


func motion_blur_enabled() -> bool:
	return profile.motion_blur and SaveSystem.setting("motion_blur")


func bloom_enabled() -> bool:
	return profile.glow and SaveSystem.setting("bloom")


## Nitidez del acabado: MetalFX ya devuelve una imagen definida; el escalado comun de Android necesita mas.
func sharpness() -> float:
	return (0.22 if get_tree().root.scaling_3d_mode == Viewport.SCALING_3D_MODE_METALFX_SPATIAL else 0.5) * clampf(1.35 - scale * 0.6, 0.0, 1.0)


func target_fps() -> int:
	return 30 if _lock30 else int(SaveSystem.setting("fps"))


## Nivel que le corresponde a este telefono, por modelo en iPhone y por GPU y memoria en Android.
func auto_level() -> int:
	return level_for(OS.get_name(), OS.get_model_name(), RenderingServer.get_video_adapter_name(), float(OS.get_memory_info().get("physical", 0)) / 1073741824.0)


static func level_for(system: String, model: String, gpu: String, ram_gb: float) -> int:
	if system == "iOS":
		var n := int(model.trim_prefix("iPhone").get_slice(",", 0)) if model.begins_with("iPhone") else 13
		return 1 if n < 14 else (2 if n < 16 else 3)      # iPhone13,x es la familia del iPhone 12: en Alto no sostenia y bajaba solo
	var g := gpu.to_lower()
	if system != "Android":
		var weak := "llvmpipe" in g or "microsoft basic" in g
		var inside := "intel" in g and not "arc" in g or "radeon(tm) graphics" in g or "vega" in g and "graphics" in g
		return 0 if weak else 1 if inside else 3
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
	if Centinela.caidas > 0:      # la ultima vez el telefono cerro el juego
		level = 0 if Centinela.caidas > 1 else maxi(level - 1, 0)
	if not _started or q >= 0 or _asked:
		look = level
	_started = true
	_asked = false
	profile = (PROFILES[level] as Dictionary).duplicate()
	for k: String in FIXED:
		profile[k] = PROFILES[look][k]
	if OS.has_feature("prueba"):      # solo el APK del emulador, que dibuja con el procesador
		level = 0
		look = 0
		profile = (PROFILES[0] as Dictionary).duplicate()
		profile.merge({"scale": 0.2, "min_scale": 0.2, "fxaa": false, "shadow_size": 256}, true)
	profile["view"] = VIEW[level]
	Models.lite = level <= 1
	Models.arbol_liviano = Centinela.caidas > 0 or OS.get_name() == "Android" and level < 3
	if OS.get_name() == "iOS" and level < 2:      # el chip de un iPhone sobra para estos niveles: que la imagen no pierda definicion
		profile.scale = maxf(profile.scale, 0.78)
		profile.min_scale = maxf(profile.min_scale, 0.66)
	if OS.get_name() == "iOS" and look < 2:      # sombras con mas definicion: al iPhone lo frena el procesador, no la placa
		profile.shadow_size = maxi(profile.shadow_size, 2048)
	if OS.get_name() == "Android":
		_fit(DisplayServer.window_get_size())
		profile.ssr = mini(profile.ssr, 10 if level < 3 else 16)
	# Lo que se elige a mano en "Nitidez" manda sobre el nivel. Si bajo de nivel por el procesador, la imagen no pierde definicion
	var asked := float(SaveSystem.setting("render_scale"))
	if asked > 0.0:
		profile.scale = asked
		profile.min_scale = asked * 0.92
	elif _keep_sharp and level < 2:
		profile.scale = maxf(profile.scale, PROFILES[2].scale)
	_before = 0.0
	_futile = 0
	Engine.max_fps = target_fps()
	_measure()
	var vp := get_tree().root
	_apply_aa()
	vp.mesh_lod_threshold = profile.lod
	vp.anisotropic_filtering_level = ANISO[look]
	if _soft != look:      # el motor prepara otra vez todos sus programas con cada llamada, aunque el valor sea el mismo: congelaba el telefono
		_soft = look
		RenderingServer.directional_soft_shadow_filter_set_quality(SOFT[look])
	# MetalFX reconstruye mejor que el bilineal, pero solo existe con el driver Metal.
	if RenderingServer.get_current_rendering_driver_name() == "metal":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	if apretado:
		profile.scale = minf(profile.scale, profile.min_scale)
		profile.shadow_size = mini(profile.shadow_size, 1024)
	if _atlas != int(profile.shadow_size):
		_atlas = profile.shadow_size
		RenderingServer.directional_shadow_atlas_set_size(_atlas, true)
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


## Resumen para el medidor de rendimiento de Ajustes. Los milisegundos dicen quien frena: el procesador o la grafica.
func report() -> String:
	var rid := get_tree().root.get_viewport_rid()
	var cpu := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0 + RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return "%d FPS · %s · 3D %d %% · CPU %.0f ms%s · %s" % [Engine.get_frames_per_second(), NAMES[level], int(scale * 100), cpu, " · GPU %.0f ms" % gpu if gpu > 0.01 else "", RenderingServer.get_video_adapter_name()]


func _measure() -> void:
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), bool(SaveSystem.setting("show_fps")))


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
	# El MSAA alisa los contornos de los modelos; los bordes que dibujan los shaders (ventanas, carteles) y los de luces muy
	# fuertes contra lo oscuro los alisa el SMAA, que trabaja sobre la imagen terminada
	if profile.fxaa and not depth:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if depth or look >= 2 or OS.get_name() == "iOS" else Viewport.SCREEN_SPACE_AA_DISABLED


func _set_scale(s: float) -> void:
	scale = clampf(s, profile.min_scale, profile.scale)
	get_tree().root.scaling_3d_scale = scale


## Resolucion dinamica por tiempo de cuadro: baja rapido y sube despacio (histeresis) para que no oscile.
## Cubre tambien el recorte por temperatura: iOS baja el reloj de la GPU, el cuadro se alarga y la escala cede.
func _process(delta: float) -> void:
	Centinela.latido(delta, _donde(), String(ProjectSettings.get_setting("application/config/version", "")), _datos)
	if Centinela.poca:
		Centinela.poca = false
		aprieta()
	if not adaptive or not SaveSystem.setting("dynamic_resolution") or delta > 0.25:
		return
	if _ring.size() < 72:
		_ring.append(delta)
	else:
		_ring[_ri] = delta
		_ri = (_ri + 1) % 72
	_med_t -= delta
	if _med_t <= 0.0:
		_med_t = 0.2
		var l := _ring.duplicate()
		l.sort()
		_avg = l[l.size() / 2]
	_cooldown -= delta
	if _cooldown > 0.0:
		return
	var goal := 1.0 / target_fps()
	# Con la resolucion ya en el minimo y todavia lento varios segundos: baja un escalon de calidad, y si no queda, fija 30
	_hold = maxf(_hold - delta, 0.0)
	_climb(delta, goal)
	_slow = _slow + delta if _avg > goal * 1.22 and (_hold > 0.0 or scale <= profile.min_scale + 0.005) else maxf(_slow - delta * 2.0, 0.0)
	if _slow > 6.0 and int(SaveSystem.setting("quality")) < 0 and not _lock30:
		_slow = 0.0
		_keep_sharp = _hold > 0.0
		_hold = 0.0
		if level > 0:
			_drop += 1
			SaveSystem.set_setting("learned_drop", mini(_drop, 1))
			_well = 0.0
		else:
			_lock30 = true
		apply()
		_cooldown = 5.0
		return
	if _avg > goal * 1.10:
		_bad += delta
		_good = 0.0
		if _bad > 0.6 and (scale > profile.min_scale + 0.005 or _before > 0.0) and _hold <= 0.0:      # en el minimo tambien se juzga la ultima bajada
			_bad = 0.0
			# Dos bajadas seguidas que no aliviaron nada: frena el procesador. Se devuelve la nitidez y se prueba de nuevo mas tarde
			if _before > 0.0:
				var hoped := 1.0 - pow(scale / _before_scale, 2.0)
				_futile = _futile + 1 if (_before - _avg) / _before < hoped * 0.2 else 0
			if _futile >= 2:
				_futile = 0
				_before = 0.0
				_hold = 30.0
				_set_scale(profile.scale)
				_cooldown = 1.0
				return
			if scale <= profile.min_scale + 0.005:
				_before = 0.0
				return
			_before = _avg
			_before_scale = scale
			_set_scale(scale - 0.08)      # pocos pasos y grandes: cada uno rehace las imagenes de la placa
			_cooldown = 2.0
	elif _avg < goal * 1.03:
		_good += delta
		_bad = 0.0
		_before = 0.0
		_futile = 0
		if _good > 14.0 and scale < profile.scale:
			_set_scale(scale + 0.08)
			_cooldown = 3.0
			_good = 0.0


## Si bajo de nivel y despues anda parejo un buen rato, prueba de nuevo el de arriba: lo que freno pudo ser algo pasajero (calor, una
## carga). Cada intento que no aguanta duplica la espera del siguiente.
func _climb(delta: float, goal: float) -> void:
	if _drop <= 0 and not _lock30 or int(SaveSystem.setting("quality")) >= 0:
		return
	_well = _well + delta if _avg < goal * 1.04 and scale >= profile.scale - 0.06 else maxf(_well - delta, 0.0)
	if _well < 25.0 * pow(2.0, _tries):
		return
	_well = 0.0
	_tries += 1
	if _lock30:
		_lock30 = false
	else:
		_drop -= 1
	SaveSystem.set_setting("learned_drop", clampi(_drop, 0, 1))
	apply()
	settle()


## Al volver de una carga los promedios viejos no valen.
func settle() -> void:
	_ring.clear()
	_ri = 0
	_avg = 1.0 / target_fps()
	_good = 0.0
	_bad = 0.0
	_cooldown = 3.0


## Cambia el shader de un material solo si es otro: volver a poner el mismo obliga a la placa a preparar todo de nuevo (un tiron).
static func shade(m: ShaderMaterial, path: String) -> void:
	var s: Shader = load(path)
	if m.shader != s:
		m.shader = s
