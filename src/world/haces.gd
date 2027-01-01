class_name Haces
extends Node3D
## Conos de luz de los faros cuando hay algo en el aire que los muestre: lluvia, niebla o nieve, de noche o con poca luz. Una sola llamada de dibujo.

const TOPE := [0, 12, 24, 36]
const LARGO := 11.0

var _mm: MultiMesh
var _nodo: MultiMeshInstance3D
var fuerza := 0.0


func _init() -> void:
	name = "Haces"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _cono()
	_mm.instance_count = TOPE[3]
	_mm.visible_instance_count = 0
	_nodo = MultiMeshInstance3D.new()
	_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nodo.multimesh = _mm
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/haz.gdshader")
	_nodo.material_override = m
	_nodo.visible = false
	add_child(_nodo)


## Cono de un metro de boca que se abre hacia -Z. UV.y va de 0 en el faro a 1 en la punta.
static func _cono() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	const M := 4
	for j in M + 1:
		var t := float(j) / M
		var r := lerpf(0.09, 1.35, t)
		for i in N + 1:
			var u := TAU * i / N
			st.set_normal(Vector3(cos(u), sin(u), 0.11).normalized())
			st.set_uv(Vector2(float(i) / N, t))
			st.add_vertex(Vector3(cos(u) * r, sin(u) * r * 0.62 - t * 0.35, -LARGO * t))
	for j in M:
		for i in N:
			var k := j * (N + 1) + i
			for q: int in [k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1]:
				st.add_index(q)
	return st.commit()


## Cuanto se ve la luz en el aire, de 0 a 1.
static func densidad(noche: float, lluvia: float, nieve: float, niebla: float) -> float:
	var aire := maxf(maxf(lluvia * 0.75, nieve * 0.7), smoothstep(0.003, 0.009, niebla))
	return aire * smoothstep(0.12, 0.6, maxf(noche, smoothstep(0.005, 0.010, niebla) * 0.4))


func tick(ojo: Vector3, sky: WorldSky, listas: Array, mio: Vehicle) -> void:
	var tope: int = TOPE[GraphicsSettings.level]
	fuerza = 0.0 if tope == 0 or sky.indoor else densidad(sky.night, float(sky.state.get("rain", 0.0)), sky.nevando, float(sky.state.fog))
	if fuerza < 0.03:
		_nodo.visible = false
		return
	var o := []
	if mio and mio.visual.headlights_on:
		o.append([-1.0, mio.visual.global_transform, -mio.config.headlights.z if mio.config.two_wheels else mio.config.size.z * 0.48, mio.config.size.x * 0.36, mio.config.headlights.y])
	for l: Array in listas:
		for c: Dictionary in l:
			if c.has("gone") or c.has("left"): continue      # vacio o abandonado: sin luces
			var x: Transform3D = c.xf
			var d := x.origin.distance_squared_to(ojo)
			if d < 7200.0: o.append([d, x, float(c.len) * 0.48, float(c.w) * 0.36, 0.68])
	o.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var n := 0
	for e: Array in o:
		if n + 2 > tope: break
		var x: Transform3D = e[1]
		var b := x.basis.orthonormalized()
		for s: float in [-1.0, 1.0]:
			_mm.set_instance_transform(n, Transform3D(b, x.origin + b * Vector3(s * float(e[3]), e[4], -float(e[2]))))
			_mm.set_instance_custom_data(n, Color(fuerza * 0.30, 0, 0, 0))
			n += 1
	_mm.visible_instance_count = n
	_mm.custom_aabb = AABB(ojo - Vector3(100, 40, 100), Vector3(200, 80, 200))
	_nodo.visible = n > 0
