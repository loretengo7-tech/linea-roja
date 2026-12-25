class_name Beacon
extends Node3D
## Columna de luz sobre el destino, para verlo de lejos por encima de las casas (el icono y los metros los dibuja Waypoint).

const ALTO := 90.0
var world: OpenWorld
var _m: ShaderMaterial
var _col: MeshInstance3D


func setup(w: OpenWorld) -> void:
	world = w
	_col = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.9
	c.bottom_radius = 0.9
	c.height = ALTO
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 14
	c.rings = 0
	_m = ShaderMaterial.new()
	_m.shader = load("res://shaders/beacon.gdshader")
	_col.mesh = c
	_col.material_override = _m
	_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_col.extra_cull_margin = 60.0
	_col.layers = 4      # los espejos y las fotos no la ven
	_col.position.y = ALTO * 0.5 - 1.5
	add_child(_col)
	visible = false


func _process(_dt: float) -> void:
	var t := world.target
	visible = not t.is_empty() and world.insides.at == "" and not world.tunnel and not world.story.holds()
	if not visible:
		return
	var p: Vector3 = t.pos
	var f := world.focus()
	var d := Vector2(p.x - f.x, p.z - f.z).length()
	global_position = Vector3(p.x, world.piso_de(p), p.z)
	_m.set_shader_parameter("tint", Waypoint.color(t.kind))
	_m.set_shader_parameter("fuerza", smoothstep(9.0, 40.0, d) * (0.55 if world.sky.dark() else 0.9))
