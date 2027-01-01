class_name Relieves
extends Node3D
## Balcones, toldos, rejas, aires y ropa tendida de las casas del barrio, con volumen. Las posiciones vienen calculadas (tools/shibuya/relieves.py);
## aca solo se arman las celdas que rodean a la camara. A partir de `alcance` metros la fachada los dibuja pintados, asi que no aparecen de golpe.

const LADO := 48.0
const ALCANCE := [0.0, 34.0, 48.0, 64.0]      ## por nivel de calidad; 0 = quedan pintados

static var _caja: ArrayMesh
var alcance := 0.0
var _mat: ShaderMaterial
var _datos := PackedByteArray()
var _celdas: Dictionary = {}      ## Vector2i -> [desde, cuantas]
var _hay: Dictionary = {}         ## Vector2i -> nodo
var _ruta := ""
var _tarea := -1                  ## leyendo el archivo
var _quieto := Vector3.INF        ## desde aca ya esta todo armado


static func hasta() -> float:
	return ALCANCE[clampi(GraphicsSettings.level, 0, 3)]


static func archivo(id: String) -> String:
	return "res://assets/%s/relieve.bin" % id


func _init(id: String) -> void:
	name = "Relieves"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/relieve.gdshader")
	_mat.set_shader_parameter("rotulos", load("res://assets/textures/rotulos.webp"))
	_ruta = archivo(id)
	if FileAccess.file_exists(_ruta):
		_tarea = WorkerThreadPool.add_task(_leer)


## En otro hilo: son varios megas comprimidos.
func _leer() -> void:
	var b := FileAccess.get_file_as_bytes(_ruta)
	_datos = b.slice(4).decompress(b.decode_s32(0), FileAccess.COMPRESSION_GZIP)
	var p := 4
	for i in _datos.decode_s32(0):
		var n := _datos.decode_s32(p + 8)
		_celdas[Vector2i(_datos.decode_s32(p), _datos.decode_s32(p + 4))] = [p + 12, n]
		p += 12 + n * 80


## Una caja sin la cara de atras, de la pared (z = 0) a la calle (z = 1).
static func caja() -> ArrayMesh:
	if _caja:
		return _caja
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for c: Array in [[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP]]:
		var q := []
		for s: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			q.append((c[0] + c[1] * s.x + c[2] * s.y) * 0.5 + Vector3(0, 0.5, 0.5))
		for j: int in [0, 1, 2, 0, 2, 3]:
			v.append(q[j])
			n.append(c[0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	_caja = ArrayMesh.new()
	_caja.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _caja


func _espera() -> void:
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE:
		_espera()


## Arma de a una celda por cuadro; `ya` las arma todas.
func sigue(ojo: Vector3, ya := false) -> void:
	if _tarea >= 0 and not ya and not WorkerThreadPool.is_task_completed(_tarea):
		return
	_espera()
	if ojo.distance_squared_to(_quieto) < 4.0 and alcance == hasta():
		return
	alcance = hasta()
	_mat.set_shader_parameter("alcance", alcance)
	var p := to_local(ojo) if is_inside_tree() else ojo
	var fuera := alcance + 14.0
	for c: Vector2i in _hay.keys():
		if _lejos(c, p) > fuera or alcance == 0.0:
			_hay[c].queue_free()
			_hay.erase(c)
	if alcance == 0.0 or _celdas.is_empty():
		_quieto = ojo
		return
	var o := Vector2i(floori(p.x / LADO), floori(p.z / LADO))
	var r := ceili(alcance / LADO)
	var mejor := Vector2i.MAX
	var d := alcance + 4.0
	for i in range(o.x - r, o.x + r + 1):
		for j in range(o.y - r, o.y + r + 1):
			var c := Vector2i(i, j)
			if not _celdas.has(c) or _hay.has(c):
				continue
			var l := _lejos(c, p)
			if ya and l < alcance + 4.0:
				_armar(c)
			elif l < d:
				d = l
				mejor = c
	if mejor != Vector2i.MAX:
		_armar(mejor)
	else:
		_quieto = ojo


static func _lejos(c: Vector2i, p: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Vector2(p.x, p.z).clamp(Vector2(c) * LADO, Vector2(c + Vector2i.ONE) * LADO))


func _armar(c: Vector2i) -> void:
	var e: Array = _celdas[c]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = caja()
	mm.instance_count = e[1]
	mm.buffer = _datos.slice(e[0], e[0] + e[1] * 80).to_float32_array()
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mat
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if GraphicsSettings.level > 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	_hay[c] = n


func cuantas() -> int:
	return _hay.size()
