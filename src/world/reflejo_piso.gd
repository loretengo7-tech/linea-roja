class_name ReflejoPiso
extends Node3D
## Reflejos de carteles, pantallas, faroles, semaforos y luces de autos en la calle mojada de los barrios. Sin trazar rayos: la misma malla se dibuja otra
## vez espejada (shaders/reflejo_piso.gdshader). En Ultra con lluvia ya lo hace el trazado y esto se apaga.

const LUCES := 28
const CERCA := 95.0

var _mats: Array[ShaderMaterial] = []
var _de := {}                    ## malla del barrio -> su reflejo
var _mapa: Shibuya
var _luces: MultiMeshInstance3D
var _t := 0.0
var _en := Vector3.INF


func setup(m: Shibuya) -> void:
	_mapa = m


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _armar() -> void:
	var sh: Shader = load("res://shaders/reflejo_piso.gdshader")
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("clase", i)
		m.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
		m.render_priority = -1
		_mats.append(m)
	_mats[0].set_shader_parameter("atlas", _mapa.sign_mat.get_shader_parameter("atlas"))
	if _mapa.replica_mat: _mats[3].set_shader_parameter("atlas", _mapa.replica_mat.get_shader_parameter("atlas"))
	for k: String in ["gifs", "letras"]:
		_mats[1].set_shader_parameter(k, _mapa.anim_mat.get_shader_parameter(k))
	_luces = MultiMeshInstance3D.new()
	_luces.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mm.mesh = q
	mm.instance_count = LUCES
	mm.visible_instance_count = 0
	_luces.multimesh = mm
	_luces.material_override = _mats[2]
	_luces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luces.custom_aabb = AABB(Vector3.ONE * -60000.0, Vector3.ONE * 120000.0)
	add_child(_luces)


## `luces`: funcion que devuelve [[lugar, color, tamaño], ...]; se pide solo cuando hace falta.
func tick(dt: float, ojo: Vector3, moja: float, noche: float, luces: Callable) -> void:
	var k := clampf(maxf(moja, 0.8 * noche) * 1.15, 0.0, 1.0)
	if GraphicsSettings.look < 1 or k < 0.06 or GraphicsSettings.profile.ssr > 0 and moja > 0.05:
		visible = false
		return
	if _mats.is_empty(): _armar()
	visible = true
	var px := (ShibuyaPlan.height(ojo.x + 9.0, ojo.z) - ShibuyaPlan.height(ojo.x - 9.0, ojo.z)) / 18.0
	var pz := (ShibuyaPlan.height(ojo.x, ojo.z + 9.0) - ShibuyaPlan.height(ojo.x, ojo.z - 9.0)) / 18.0
	for m in _mats:
		m.set_shader_parameter("moja", k)
		m.set_shader_parameter("piso", Vector3(ShibuyaPlan.height(ojo.x, ojo.z) + 0.07, px, pz))
	_t -= dt
	if _t > 0.0 and ojo.distance_squared_to(_en) < 4.0:
		return
	_t = 0.12
	_en = ojo
	for e: Array in _mapa._cells:
		var m: MeshInstance3D = e[0]
		var q := ["cartel", "anim", "", "replica"].find(String(m.name).get_slice("_", 0))
		if q < 0:
			continue
		var c: AABB = m.global_transform * (e[1] as AABB)
		var ver := ojo.clamp(c.position, c.end).distance_squared_to(ojo) < CERCA * CERCA
		if ver and not _de.has(m):
			var r := MeshInstance3D.new()
			r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			r.mesh = m.mesh
			r.material_override = _mats[q]
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			r.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			var a: AABB = e[1]
			a.position.y -= a.size.y + 40.0
			a.size.y = a.size.y * 2.0 + 40.0
			r.custom_aabb = a.grow(CERCA * 0.7)      # el reflejo cae entre el cartel y quien mira
			add_child(r)
			r.global_transform = m.global_transform
			_de[m] = r
		if _de.has(m): (_de[m] as Node3D).visible = ver
	var l: Array = luces.call()
	l = l.filter(func(x: Array) -> bool: return (x[0] as Vector3).distance_squared_to(ojo) < 6400.0)
	l.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector3).distance_squared_to(ojo) < (y[0] as Vector3).distance_squared_to(ojo))
	var n := mini(l.size(), LUCES)
	_luces.multimesh.visible_instance_count = n
	for i in n:
		var col: Color = l[i][1]
		_luces.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, l[i][0]))
		_luces.multimesh.set_instance_custom_data(i, Color(col.r, col.g, col.b, l[i][2]))
