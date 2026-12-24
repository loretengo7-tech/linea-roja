class_name NightShow
extends Node3D
## Espectaculo nocturno de la ciudad: reflectores en las torres mas altas y show de drones sobre la bahia (de 20:30 a 0:30).

const AT := Vector3(-40, 135, 860)

var _drones: MultiMeshInstance3D
var _mat: ShaderMaterial
var _power := 0.0


var _fire: Fireworks
## Fuegos artificiales sobre un punto; hay que seguir pidiendolos para que no paren.
func fireworks(at: Vector3) -> void:
	if _fire == null:
		_fire = Fireworks.new()
		add_child(_fire)
	_fire.global_position = at
	_fire.light()


func _ready() -> void:
	_beams()
	_swarm()


func _beams() -> void:
	var l := CityPlan.buildings.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.h > b.h)
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var b := ArrayMesh.new()
	var a := c.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i].y += 0.5
	a[Mesh.ARRAY_VERTEX] = v
	b.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var xf := []
	var col := []
	var cus := []
	for i in 12:
		var bd: Dictionary = l[i % 9]
		var t: Dictionary = bd.tiers[-1]
		xf.append(Transform3D(Basis.IDENTITY, Vector3(t.c.x, bd.h, t.c.z)))
		col.append((CityGlow.PAL[[1, 0, 2, 5][i % 4]] as Color).lerp(Color.WHITE, 0.35))
		cus.append(Color(fposmod(i * 0.381, 1.0), fposmod(i * 0.73, 1.0), 0))
	var n := Models.multi(b, xf, col, cus)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/beam.gdshader")
	n.material_override = m
	n.custom_aabb = AABB(Vector3(-500, 60, -500), Vector3(1000, 520, 1000))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _swarm() -> void:
	var d: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/drones.json"))
	var n: int = d[0].p.size()
	var im := Image.create(n, d.size() * 2, false, Image.FORMAT_RGBF)
	for k in d.size():
		var c := Color.html(d[k].color)
		for i in n:
			im.set_pixel(i, k, Color(d[k].p[i][0] / 1000.0, d[k].p[i][1] / 1000.0, 0))
			im.set_pixel(i, d.size() + k, c.srgb_to_linear())
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/drones.gdshader")
	_mat.set_shader_parameter("shapes", ImageTexture.create_from_image(im))
	_mat.set_shader_parameter("count", d.size())
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var xf := []
	for i in n:
		xf.append(Transform3D.IDENTITY)
	_drones = Models.multi(q, xf)
	_drones.material_override = _mat
	_drones.custom_aabb = AABB(Vector3(-100, -60, -60), Vector3(200, 120, 120))
	_drones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drones.position = AT
	_drones.rotation.y = PI      # de frente a la ciudad
	_drones.visible = false
	add_child(_drones)


## Con lluvia fuerte o viento no se vuela.
func refresh(hour: float, sky: Dictionary, dt: float) -> void:
	var on: bool = (hour > 20.5 or hour < 0.5) and float(sky.get("rain", 0.0)) < 0.2 and float(sky.get("wind", 0.0)) < 0.7
	_power = move_toward(_power, 1.0 if on else 0.0, dt * 0.5)
	_drones.visible = _power > 0.01
	_mat.set_shader_parameter("power", _power)
