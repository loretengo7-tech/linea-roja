class_name DepthOfField
extends MeshInstance3D
## Desenfoque de fondo para menus y repeticiones. El que trae Godot en el renderer movil borronea tambien lo enfocado.

var _m := ShaderMaterial.new()


static func attach(cam: Camera3D) -> DepthOfField:
	var d := DepthOfField.new()
	cam.add_child(d)
	return d


func _init() -> void:
	mesh = QuadMesh.new()
	_m.shader = preload("res://shaders/dof.gdshader")
	_m.render_priority = 100
	material_override = _m
	extra_cull_margin = 16000.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = -1.0
	_sync()
	GraphicsSettings.profile_changed.connect(_sync)


func _sync() -> void:
	# El asfalto mojado va en la pasada transparente: no esta en la captura y el desenfoque lo borraria
	visible = GraphicsSettings.profile.dof and not GraphicsSettings.depth_used_by("ssr")
	GraphicsSettings.use_depth("dof", visible)


func _exit_tree() -> void:
	GraphicsSettings.use_depth("dof", false)


func skip_ground() -> void:
	_m.set_shader_parameter("skip_ground", true)


func focus(far_start: float, far_range: float, radius := 0.006) -> void:
	_m.set_shader_parameter("far_start", far_start)
	_m.set_shader_parameter("far_range", far_range)
	_m.set_shader_parameter("radius", radius)
