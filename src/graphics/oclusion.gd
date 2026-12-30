class_name Oclusion
extends MeshInstance3D
## Oclusion ambiental (shaders/gtao.gdshader): oscurece rincones, juntas y el pie de las cosas. El renderizador movil no trae ninguna. Solo en
## Ultra. Lee la profundidad: si el equipo la entrega vacia con el suavizado de bordes prendido, no hace nada.

var _m := ShaderMaterial.new()


static func attach(cam: Camera3D) -> Oclusion:
	var o := Oclusion.new()
	cam.add_child(o)
	return o


static func toca() -> bool:
	return GraphicsSettings.look >= 3 and not Estilo.mundo and bool(SaveSystem.setting("ao")) and RenderingServer.get_rendering_device() != null


func _init() -> void:
	name = "Oclusion"
	mesh = QuadMesh.new()
	_m.render_priority = Material.RENDER_PRIORITY_MIN
	extra_cull_margin = 16000.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = -1.0


func _ready() -> void:
	_sync()
	GraphicsSettings.profile_changed.connect(_sync)


func _sync() -> void:
	visible = toca()
	if visible and _m.shader == null:      # quien no la usa no la prepara
		_m.shader = load("res://shaders/gtao.gdshader")
		material_override = _m
