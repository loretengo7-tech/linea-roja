extends Node
## Perfiles graficos y resolucion dinamica. Las escenas consultan `profile` y se suscriben a `profile_changed`.

signal profile_changed

const NAMES := ["Bajo", "Medio", "Alto", "Ultra"]
## scale: resolucion 3D relativa a la nativa. ssr: pasos del trazado sobre asfalto mojado (0 = apagado).
const PROFILES := [
	{"scale": 0.50, "min_scale": 0.42, "msaa": 0, "fxaa": true, "shadow_size": 1024, "shadow_dist": 45.0, "splits": 1, "ssr": 0, "glow": false, "probes": false, "live_probe": false, "grass": false, "particles": 0.35, "lights": 0, "motion_blur": false, "lod": 2.0, "dof": false, "crowd": false},
	{"scale": 0.62, "min_scale": 0.48, "msaa": 1, "fxaa": false, "shadow_size": 1536, "shadow_dist": 70.0, "splits": 1, "ssr": 0, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 0.6, "lights": 2, "motion_blur": false, "lod": 1.5, "dof": true, "crowd": true},
	{"scale": 0.75, "min_scale": 0.52, "msaa": 1, "fxaa": false, "shadow_size": 2048, "shadow_dist": 95.0, "splits": 2, "ssr": 14, "glow": true, "probes": true, "live_probe": false, "grass": true, "particles": 1.0, "lights": 4, "motion_blur": true, "lod": 1.0, "dof": true, "crowd": true},
	{"scale": 1.00, "min_scale": 0.60, "msaa": 2, "fxaa": false, "shadow_size": 3072, "shadow_dist": 140.0, "splits": 2, "ssr": 22, "glow": true, "probes": true, "live_probe": true, "grass": true, "particles": 1.4, "lights": 6, "motion_blur": true, "lod": 0.7, "dof": true, "crowd": true},
]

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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveSystem.setting_changed.connect(_on_setting)
	apply()


func _on_setting(key: String, _v: Variant) -> void:
	if key in ["quality", "fps", "dynamic_resolution", "bloom", "motion_blur"]:
		apply()


func motion_blur_enabled() -> bool:
	return profile.motion_blur and SaveSystem.setting("motion_blur")


func bloom_enabled() -> bool:
	return profile.glow and SaveSystem.setting("bloom")


func target_fps() -> int:
	return int(SaveSystem.setting("fps"))


func apply() -> void:
	level = clampi(int(SaveSystem.setting("quality")), 0, 3)
	profile = (PROFILES[level] as Dictionary).duplicate()
	Engine.max_fps = target_fps()
	var vp := get_tree().root
	_apply_aa()
	vp.mesh_lod_threshold = profile.lod
	vp.use_occlusion_culling = true
	# MetalFX reconstruye mejor que el bilineal, pero solo existe con el driver Metal.
	if RenderingServer.get_current_rendering_driver_name() == "metal":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	RenderingServer.directional_shadow_atlas_set_size(profile.shadow_size, true)
	_set_scale(profile.scale)
	_cooldown = 3.0
	profile_changed.emit()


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
