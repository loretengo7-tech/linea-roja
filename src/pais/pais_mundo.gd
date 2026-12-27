class_name PaisMundo
extends Node3D
## El campo, las sierras, las costas y las rutas entre ciudades y pueblos, alrededor de la camara. Se dibuja por casilleros: chicos
## y con detalle cerca, enormes lejos, y cada uno se arma en un hilo de trabajo. Los lugares (ciudades y pueblos) son huecos en este
## terreno: mientras no estan cargados los tapa su maqueta.

const LADO := [128.0, 256.0, 512.0, 1024.0, 2048.0, 4096.0]      ## tamaños de casillero
const N := 32                    ## cuadros por lado de cada casillero
const LEJOS := 6200.0

var mat: ShaderMaterial
var mat_ruta: ShaderMaterial
var agua: Material
var agua_dulce: ShaderMaterial    ## arroyos, rios y pantanos
var detalle: PaisDetalle
var sitios: PaisSitios           ## los lugares famosos
var _nodos: Dictionary = {}      ## Vector3i(x, z, tamaño) -> {node, solid, listo}
var _pide: Dictionary = {}       ## los que hacen falta
var _hilo: Dictionary = {}       ## en preparacion: clave -> tarea
var _viejos: Dictionary = {}
var _hechos: Array = []
var _lock := Mutex.new()
var _at := Vector3.INF
var _tapas: Dictionary = {}      ## lugar -> maqueta
var _tapa_hilo: Dictionary = {}
var _cargados: Array = []        ## lugares que estan armados de verdad
static var suelta := false       ## al cerrar: los hilos terminan enseguida


func build() -> void:
	if mat:
		return
	name = "Pais"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	suelta = false
	Pais.ensure()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/pais.gdshader")
	mat.set_shader_parameter("fuji_tex", load("res://assets/pais/fuji.png"))
	mat.set_shader_parameter("fuji", Vector3(Pais.datos.fuji[0], Pais.datos.fuji[1], 1300.0))
	mat_ruta = ShaderMaterial.new()
	mat_ruta.shader = load("res://shaders/pais_ruta.gdshader")
	for k: Array in [["grass_tex", "meadow_albedo"], ["forest_tex", "forest_albedo"], ["rock_tex", "rock_albedo"], ["sand_tex", "sand_albedo"], ["noise_tex", "noise"]]:
		mat.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	for k: Array in [["asphalt_tex", "asphalt_albedo"], ["noise_tex", "noise"]]:
		mat_ruta.set_shader_parameter(k[0], load("res://assets/textures/%s.png" % k[1]))
	agua = load("res://assets/materials/water.tres")
	agua_dulce = ShaderMaterial.new()
	agua_dulce.shader = load("res://shaders/arroyo.gdshader")
	agua_dulce.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	detalle = PaisDetalle.new()
	detalle.preparar()
	sitios = PaisSitios.new()
	add_child(sitios)
	_mar_abierto()


func _exit_tree() -> void:
	suelta = true
	for t: int in _hilo.values():
		Warm.esperar(t)
	for t: int in _tapa_hilo.values():
		Warm.esperar(t)
	_hilo.clear()
	_tapa_hilo.clear()


## Mas alla de la grilla no hay mas que oceano.
func _mar_abierto() -> void:
	var b := MeshBuffer.new()
	var a := Vector2(Pais.x0, Pais.z0)
	var z := a + Vector2(30720, 36864)      # hasta donde llegan los casilleros mas grandes
	for r: Rect2 in [Rect2(a.x - 9000, a.y - 9000, 48720, 9000), Rect2(a.x - 9000, z.y, 48720, 9000), Rect2(a.x - 9000, a.y, 9000, z.y - a.y), Rect2(z.x, a.y, 9000, z.y - a.y)]:
		b.quad_pts(Vector3(r.position.x, Pais.MAR, r.end.y), Vector3(r.end.x, Pais.MAR, r.end.y), Vector3(r.end.x, Pais.MAR, r.position.y), Vector3(r.position.x, Pais.MAR, r.position.y), Vector2.ONE, Color(0, 0, 0))
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh_from({agua: b})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# ---------------------------------------------------------------- que casilleros hacen falta

static func _caja(c: Vector3i) -> Rect2:
	var s: float = LADO[c.z]
	return Rect2(Pais.x0 + c.x * s, Pais.z0 + c.y * s, s, s)


static func _dist(r: Rect2, p: Vector2) -> float: return Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()


func _elegir(c: Vector3i, p: Vector2, out: Dictionary) -> void:
	var r := _caja(c)
	if Pais.NEON.encloses(r):
		return
	var d := _dist(r, p)
	if d > LEJOS:
		return
	if c.z > 0 and d < r.size.x * CERCA[GraphicsSettings.level]:
		for j in 2:
			for i in 2:
				_elegir(Vector3i(c.x * 2 + i, c.y * 2 + j, c.z - 1), p, out)
		return
	out[c] = d


const CERCA := [0.75, 0.9, 1.0, 1.15]      ## cuanto se acerca uno, en lados, antes de partir un casillero


func _pedidos(p: Vector3) -> Dictionary:
	var o := {}
	# Acotar las raices del quadtree sin recortar el horizonte ni depender del rumbo.
	var centro := Vector2(p.x, p.z)
	var local := centro - Vector2(Pais.x0, Pais.z0)
	var radio := Vector2.ONE * (LEJOS + 1.0)
	var desde: Vector2 = ((local - radio) / LADO[5]).floor()
	var hasta: Vector2 = ((local + radio) / LADO[5]).floor()
	for j in range(maxi(0, int(desde.y)), mini(9, int(hasta.y) + 1)):
		for i in range(maxi(0, int(desde.x)), mini(8, int(hasta.x) + 1)):
			_elegir(Vector3i(i, j, 5), centro, o)
	return o


func update(p: Vector3, v := Vector3.ZERO) -> void:
	_recoger()
	var q := p + v * 1.2
	if q.distance_to(_at) < 14.0:
		return
	_at = q
	var want := _pedidos(q)
	for c: Vector3i in _nodos:
		if not want.has(c):
			_viejos[c] = true
	_pide = want
	var faltan := []
	for c: Vector3i in want:
		_viejos.erase(c)
		if not _nodos.has(c) and not _hilo.has(c):
			faltan.append(c)
	faltan.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return want[a] < want[b])
	for c: Vector3i in faltan:
		_hilo[c] = WorkerThreadPool.add_task(_armar.bind(c), want[c] < 200.0)
	_relevo()
	_maquetas(p, q)


## Arma ya mismo lo que rodea a un punto.
func build_now(p: Vector3) -> void:
	build()
	sitios.build_now(p)
	var want := _pedidos(p)
	var l: Array = want.keys().filter(func(c: Vector3i) -> bool: return not _nodos.has(c) and not _hilo.has(c))
	if not l.is_empty():
		Warm.esperar_grupo(WorkerThreadPool.add_group_task(func(i: int) -> void: _armar(l[i]), l.size(), -1, true))
	for c: Vector3i in _hilo.keys():
		if want.has(c):
			Warm.esperar(_hilo[c])
			_hilo.erase(c)
	_at = Vector3.INF
	_pide = want
	_recoger(10000)
	update(p)


## Hay piso firme bajo el punto.
func ready_at(p: Vector3) -> bool:
	var c := Vector3i(floori((p.x - Pais.x0) / 128.0), floori((p.z - Pais.z0) / 128.0), 0)
	return _nodos.has(c)


func quieto() -> bool: return _hilo.is_empty() and _hechos.is_empty()


func _recoger(tope := 2) -> void:
	if _hechos.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var n := 0
	while n < tope:
		_lock.lock()
		var e: Dictionary = _hechos.pop_front() if not _hechos.is_empty() else {}
		_lock.unlock()
		if e.is_empty():
			break
		if e.has("tapa"):
			_poner_tapa(e)
			n += 1
			continue
		var c: Vector3i = e.c
		if _hilo.has(c):
			Warm.esperar(_hilo[c])
			_hilo.erase(c)
		if _nodos.has(c) or not _pide.has(c):      # llego tarde
			continue
		_poner(e)
		n += 1
		if tope < 100 and Time.get_ticks_usec() - t0 > 2500:
			break
	_relevo()


## Lo viejo se saca recien cuando esta todo lo nuevo que lo reemplaza: nunca queda un agujero ni dos mallas encimadas.
func _relevo() -> void:
	for c: Vector3i in _viejos.keys():
		if not _nodos.has(c):
			_viejos.erase(c)
		elif _cubierto(c):
			_nodos[c].node.queue_free()
			_nodos.erase(c)
			_viejos.erase(c)
	for c: Vector3i in _nodos:
		var n: Dictionary = _nodos[c]
		if not n.node.visible and not _viejos.has(c) and not _encima(c):
			n.node.visible = true


func _cubierto(c: Vector3i) -> bool:
	var a := c
	while a.z < 5:
		a = Vector3i(a.x >> 1, a.y >> 1, a.z + 1)
		if _pide.has(a):
			return _nodos.has(a)
	return _hijos(c)


func _hijos(c: Vector3i) -> bool:
	if _pide.has(c):
		return _nodos.has(c)
	if c.z == 0:
		return true
	for j in 2:
		for i in 2:
			if not _hijos(Vector3i(c.x * 2 + i, c.y * 2 + j, c.z - 1)):
				return false
	return true


func _encima(c: Vector3i) -> bool:
	if _viejos.is_empty():
		return false
	var r := _caja(c).grow(-1.0)
	for o: Vector3i in _viejos:
		if _caja(o).intersects(r):
			return true
	return false


# ---------------------------------------------------------------- un casillero

## Rebajes en cm de la grilla de 4 m, relativos a Pais.x0/z0.
## Se hornean con tests/dev/nieve.gd para que dos sectores vecinos
## compartan la misma altura y no haya rayos adicionales durante el juego.
const REBAJES := {
	Vector2i(2993, 5686): 6,
	Vector2i(2993, 5687): 6,
	Vector2i(2994, 5686): 8,
	Vector2i(2994, 5687): 8,
	Vector2i(2994, 5689): 15,
	Vector2i(2994, 5690): 15,
	Vector2i(2995, 5686): 11,
	Vector2i(2995, 5687): 11,
	Vector2i(2995, 5689): 15,
	Vector2i(2995, 5690): 15,
	Vector2i(2996, 5686): 11,
	Vector2i(2996, 5687): 11,
	Vector2i(3018, 5686): 30,
	Vector2i(3018, 5687): 31,
	Vector2i(3018, 5688): 31,
	Vector2i(3019, 5686): 30,
	Vector2i(3019, 5687): 31,
	Vector2i(3019, 5688): 31,
	Vector2i(3020, 5686): 17,
	Vector2i(3020, 5687): 17,
	Vector2i(3020, 5688): 15,
	Vector2i(3021, 5676): 128,
	Vector2i(3021, 5677): 128,
	Vector2i(3021, 5678): 114,
	Vector2i(3021, 5679): 59,
	Vector2i(3021, 5680): 17,
	Vector2i(3021, 5685): 6,
	Vector2i(3021, 5686): 17,
	Vector2i(3021, 5687): 17,
	Vector2i(3021, 5688): 15,
	Vector2i(3021, 5694): 28,
	Vector2i(3021, 5695): 28,
	Vector2i(3021, 5696): 11,
	Vector2i(3022, 5676): 128,
	Vector2i(3022, 5677): 128,
	Vector2i(3022, 5678): 114,
	Vector2i(3022, 5679): 59,
	Vector2i(3022, 5680): 17,
	Vector2i(3022, 5685): 6,
	Vector2i(3022, 5686): 6,
	Vector2i(3022, 5694): 28,
	Vector2i(3022, 5695): 28,
	Vector2i(3022, 5696): 11,
	Vector2i(3023, 5677): 30,
	Vector2i(3023, 5678): 30,
	Vector2i(3026, 5693): 6,
	Vector2i(3026, 5694): 6,
	Vector2i(3027, 5693): 6,
	Vector2i(3027, 5694): 6,
	Vector2i(3032, 5667): 133,
	Vector2i(3032, 5668): 133,
	Vector2i(3033, 5667): 133,
	Vector2i(3033, 5668): 133,
	Vector2i(3033, 5687): 10,
	Vector2i(3033, 5688): 10,
	Vector2i(3034, 5687): 10,
	Vector2i(3034, 5688): 10,
	Vector2i(3115, 5539): 14,
	Vector2i(3115, 5540): 14,
	Vector2i(3115, 5541): 13,
	Vector2i(3115, 5552): 13,
	Vector2i(3115, 5553): 23,
	Vector2i(3115, 5554): 23,
	Vector2i(3115, 5555): 20,
	Vector2i(3115, 5556): 13,
	Vector2i(3116, 5539): 14,
	Vector2i(3116, 5540): 14,
	Vector2i(3116, 5541): 13,
	Vector2i(3116, 5552): 29,
	Vector2i(3116, 5553): 29,
	Vector2i(3116, 5554): 32,
	Vector2i(3116, 5555): 32,
	Vector2i(3116, 5556): 13,
	Vector2i(3117, 5552): 29,
	Vector2i(3117, 5553): 29,
	Vector2i(3117, 5554): 32,
	Vector2i(3117, 5555): 32,
	Vector2i(3117, 5556): 9,
	Vector2i(3286, 5579): 3,
	Vector2i(3286, 5580): 3,
	Vector2i(3287, 5578): 14,
	Vector2i(3287, 5579): 14,
	Vector2i(3287, 5580): 4,
	Vector2i(3287, 5581): 4,
	Vector2i(3288, 5578): 14,
	Vector2i(3288, 5579): 14,
	Vector2i(3288, 5580): 4,
	Vector2i(3288, 5581): 4,
	Vector2i(3289, 5578): 15,
	Vector2i(3289, 5579): 15,
	Vector2i(3289, 5580): 18,
	Vector2i(3289, 5581): 19,
	Vector2i(3289, 5582): 19,
	Vector2i(3290, 5578): 19,
	Vector2i(3290, 5579): 19,
	Vector2i(3290, 5580): 18,
	Vector2i(3290, 5581): 40,
	Vector2i(3290, 5582): 40,
	Vector2i(3291, 5578): 19,
	Vector2i(3291, 5579): 19,
	Vector2i(3291, 5580): 17,
	Vector2i(3291, 5581): 40,
	Vector2i(3291, 5582): 40,
	Vector2i(3292, 5581): 20,
	Vector2i(3292, 5582): 20,
	Vector2i(3304, 5581): 30,
	Vector2i(3304, 5582): 30,
	Vector2i(3304, 5586): 20,
	Vector2i(3304, 5587): 20,
	Vector2i(3305, 5581): 30,
	Vector2i(3305, 5582): 30,
	Vector2i(3305, 5583): 47,
	Vector2i(3305, 5584): 47,
	Vector2i(3305, 5585): 24,
	Vector2i(3305, 5586): 22,
	Vector2i(3305, 5587): 22,
	Vector2i(3306, 5582): 75,
	Vector2i(3306, 5583): 75,
	Vector2i(3306, 5584): 71,
	Vector2i(3306, 5585): 56,
	Vector2i(3306, 5586): 56,
	Vector2i(3306, 5587): 22,
	Vector2i(3307, 5582): 75,
	Vector2i(3307, 5583): 75,
	Vector2i(3307, 5584): 71,
	Vector2i(3307, 5585): 56,
	Vector2i(3307, 5586): 56,
	Vector2i(3308, 5585): 16,
	Vector2i(3308, 5586): 16,
	Vector2i(3339, 5774): 15,
	Vector2i(3339, 5775): 17,
	Vector2i(3339, 5776): 17,
	Vector2i(3340, 5774): 15,
	Vector2i(3340, 5775): 17,
	Vector2i(3340, 5776): 17,
	Vector2i(4069, 5326): 48,
	Vector2i(4069, 5327): 55,
	Vector2i(4069, 5328): 55,
	Vector2i(4070, 5326): 48,
	Vector2i(4070, 5327): 55,
	Vector2i(4070, 5328): 55,
	Vector2i(4071, 5327): 51,
	Vector2i(4071, 5328): 51,
	Vector2i(4913, 4701): 27,
	Vector2i(4913, 4702): 27,
	Vector2i(4913, 4703): 26,
	Vector2i(4913, 4704): 26,
	Vector2i(4913, 4705): 28,
	Vector2i(4913, 4706): 28,
	Vector2i(4914, 4701): 27,
	Vector2i(4914, 4702): 27,
	Vector2i(4914, 4703): 26,
	Vector2i(4914, 4704): 26,
	Vector2i(4914, 4705): 28,
	Vector2i(4914, 4706): 28,
	Vector2i(4915, 4700): 3,
	Vector2i(4915, 4701): 10,
	Vector2i(4915, 4702): 19,
	Vector2i(4915, 4703): 19,
	Vector2i(4915, 4704): 12,
	Vector2i(4915, 4705): 13,
	Vector2i(4915, 4706): 13,
	Vector2i(4916, 4700): 3,
	Vector2i(4916, 4701): 7,
	Vector2i(4916, 4702): 7,
	Vector2i(5008, 4446): 13,
	Vector2i(5008, 4447): 13,
	Vector2i(5008, 4448): 5,
	Vector2i(5009, 4446): 13,
	Vector2i(5009, 4447): 13,
	Vector2i(5009, 4448): 5,
	Vector2i(5009, 4449): 3,
	Vector2i(5009, 4450): 3,
	Vector2i(5010, 4446): 12,
	Vector2i(5010, 4447): 12,
	Vector2i(5010, 4448): 4,
	Vector2i(5010, 4449): 8,
	Vector2i(5010, 4450): 8,
	Vector2i(5011, 4449): 8,
	Vector2i(5011, 4450): 8,
	Vector2i(5068, 4441): 12,
	Vector2i(5068, 4442): 12,
	Vector2i(5068, 4443): 6,
	Vector2i(5069, 4441): 12,
	Vector2i(5069, 4442): 12,
	Vector2i(5069, 4443): 6,
	Vector2i(5081, 1785): 3,
	Vector2i(5081, 1786): 6,
	Vector2i(5081, 1787): 6,
	Vector2i(5082, 1785): 3,
	Vector2i(5082, 1786): 6,
	Vector2i(5082, 1787): 6,
	Vector2i(5090, 1840): 36,
	Vector2i(5090, 1841): 36,
	Vector2i(5090, 1842): 21,
	Vector2i(5090, 1843): 12,
	Vector2i(5090, 1844): 12,
	Vector2i(5091, 1839): 26,
	Vector2i(5091, 1840): 39,
	Vector2i(5091, 1841): 40,
	Vector2i(5091, 1842): 40,
	Vector2i(5091, 1843): 18,
	Vector2i(5091, 1844): 12,
	Vector2i(5092, 1839): 29,
	Vector2i(5092, 1840): 39,
	Vector2i(5092, 1841): 40,
	Vector2i(5092, 1842): 40,
	Vector2i(5092, 1843): 20,
	Vector2i(5092, 1844): 12,
	Vector2i(5093, 1839): 29,
	Vector2i(5093, 1840): 34,
	Vector2i(5093, 1841): 34,
	Vector2i(5093, 1842): 24,
	Vector2i(5093, 1843): 20,
	Vector2i(5094, 1841): 5,
	Vector2i(5094, 1842): 5,
	Vector2i(5094, 1843): 4,
}


func _armar(c: Vector3i) -> void:
	var e := {"c": c}
	if not suelta:
		var r := _caja(c)
		var st := r.size.x / N
		var w := N + 1
		var hs := PackedFloat32Array()
		hs.resize((N + 3) * (N + 3))
		var alguna := false      # hay tierra
		for j in N + 3:
			for i in N + 3:
				var x := r.position.x + (i - 1) * st
				var z := r.position.y + (j - 1) * st
				hs[j * (N + 3) + i] = Pais.height(x, z, st)
				if c.z == 0:
					var vertice := Vector2i(c.x * N + i - 1, c.y * N + j - 1)
					hs[j * (N + 3) + i] -= float(REBAJES.get(vertice, 0)) * 0.01
				if c.z < 3:      # el cauce: de cerca lleva su propia malla, mas fina, y esta se hunde para dejarle lugar
					var a := Pais.arroyo(x, z)
					if a.x < a.z * 0.5 + (4.0 if c.z == 0 else st * 0.6) and Pais.ruta(x, z).x > (12.0 if c.z == 0 else 8.0) and Pais.raw(x, z) > Pais.MAR + 0.9:
						hs[j * (N + 3) + i] = minf(hs[j * (N + 3) + i], a.y - (1.5 if c.z == 0 else 0.6))
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var k := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()      # flores: solo cerca de un campo
		var pinta := Pais.pinta_cerca(r)
		if pinta:
			uv2.resize(w * w)
		var ix := PackedInt32Array()
		v.resize(w * w)
		n.resize(w * w)
		k.resize(w * w)
		uv.resize(w * w)
		var fuera := PackedByteArray()      # 1 = adentro de un lugar o de la isla de Neon
		fuera.resize(w * w)
		var moja := PackedByteArray()
		moja.resize(w * w)
		var hay_moja := false
		var cerca_lugar: bool = Pais.lejos(Pais.placas[Pais.cercano(Vector3(r.get_center().x, 0, r.get_center().y))[0]], r.get_center().x, r.get_center().y) < r.size.x
		var minimo := INF
		var maximo := -INF
		for j in w:
			for i in w:
				var a := j * w + i
				var h := (j + 1) * (N + 3) + i + 1
				var x := r.position.x + i * st
				var z := r.position.y + j * st
				var y := hs[h]
				var nr := Vector3(hs[h - 1] - hs[h + 1], 2.0 * st, hs[h - N - 3] - hs[h + N + 3]).normalized()
				if cerca_lugar:
					var p: Variant = Pais.placa(x, z, -0.05)
					if p != null:
						fuera[a] = 1
						y -= 0.6 + st * 0.3
				var ag := Pais.hay_agua(x, z)
				var arena := 0.0
				if ag:
					moja[a] = 1
					hay_moja = true
				var nv := Pais.nivel(x, z)
				if y < nv + 2.6:
					arena = smoothstep(2.2, 0.9, y - nv) * (1.0 if ag or Pais.hay_agua(x + 28.0, z) or Pais.hay_agua(x - 28.0, z) or Pais.hay_agua(x, z + 28.0) or Pais.hay_agua(x, z - 28.0) else 0.0)
				v[a] = Vector3(i * st, y, j * st)
				n[a] = nr
				k[a] = Pais.bioma(x, z)
				uv[a] = Vector2(arena, smoothstep(9.0, 5.4, Pais.ruta(x, z).x) if st < 9.0 else 0.0)
				if pinta:
					var fl := Pais.pinta(x, z)
					uv2[a] = Vector2(fl.x, fl.y)
					if fl.z > 0.0:
						uv[a].x = maxf(arena, fl.z * 2.0)
				minimo = minf(minimo, y)
				maximo = maxf(maximo, y)
				if not ag:
					alguna = true
		var libre := _tubos(r, st, w, v) if st < 17.0 else {}
		var labio := PackedInt32Array()
		for j in N:
			for i in N:
				var a := j * w + i
				if fuera[a] + fuera[a + 1] + fuera[a + w] + fuera[a + w + 1] == 4:
					continue
				if st < 5.0 and cerca_lugar and Pais.placa(r.position.x + (i + 0.5) * st, r.position.y + (j + 0.5) * st) != null:
					labio.append_array([a, i, j])      # adentro de un lugar no se mete ni la punta: solo un zocalo en el borde
					continue
				if Pais.NEON.has_point(Vector2(r.position.x + (i + 0.5) * st, r.position.y + (j + 0.5) * st)):
					continue
				if libre.get(a, false):
					continue
				if st < 5.0 and Pais.en_tunel(r.position.x + (i + 0.5) * st, (v[a].y + v[a + w + 1].y) * 0.5, r.position.y + (j + 0.5) * st):
					continue
				if moja[a] + moja[a + 1] + moja[a + w] + moja[a + w + 1] == 4 and v[a].y < Pais.MAR - 5.0 and st > 15.0:      # fondo hondo: no se ve
					continue
				if (i + j) % 2 == 0:
					ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
				else:
					ix.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
		var macizo := ix.size()
		for q in range(0, labio.size(), 3):
			var a := labio[q]
			for l: Array in [[a, a + 1], [a + w, a + w + 1], [a, a + w], [a + 1, a + w + 1]]:
				if fuera[l[0]] + fuera[l[1]] == 0:
					var b := v.size()
					for x: int in l:
						v.append(v[x] - Vector3(0, 2.2, 0))
						n.append(n[x])
						k.append(k[x])
						uv.append(uv[x])
						if pinta:
							uv2.append(uv2[x])
					ix.append_array([l[0], l[1], b, l[1], b + 1, b, l[0], b, l[1], l[1], b, b + 1])
		if macizo > 0:
			for s in 4:      # faldon contra las grietas entre tamaños distintos
				for i in N:
					var p0: int = [i, N * w + i, i * w, i * w + N][s]
					var p1: int = [i + 1, N * w + i + 1, (i + 1) * w, (i + 1) * w + N][s]
					if fuera[p0] + fuera[p1] > 0 or libre.has([i, (N - 1) * w + i, i * w, i * w + N - 1][s]):
						continue
					var b := v.size()
					for q: int in [p0, p1]:
						v.append(v[q] - Vector3(0, st * 0.5 + 1.0, 0))
						n.append(n[q])
						k.append(k[q])
						uv.append(uv[q])
						if pinta:
							uv2.append(uv2[q])
					ix.append_array([p0, p1, b, p1, b + 1, b, p0, b, p1, p1, b, b + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_COLOR] = k
			arr[Mesh.ARRAY_TEX_UV] = uv
			if pinta:
				arr[Mesh.ARRAY_TEX_UV2] = uv2
			arr[Mesh.ARRAY_INDEX] = ix
			e["suelo"] = arr
		if c.z == 0 and macizo > 0:
			var f := PackedVector3Array()
			f.resize(macizo)
			for i in macizo:
				f[i] = v[ix[i]]
			e["solido"] = f
		if c.z < 3:
			_dulce(r, c.z, e)
		if hay_moja:
			e["agua"] = _agua(r, st, w, moja, hs, fuera)
		if c.z <= 3:
			_ruta(r, c.z, e)
			if alguna:
				detalle.sembrar(r, c.z, e)
	_lock.lock()
	_hechos.append(e)
	_lock.unlock()


## Cuadros del suelo que un tubo de la autopista atraviesa: el lecho del mar y la cara del acantilado por donde entra.
func _tubos(r: Rect2, st: float, w: int, v: PackedVector3Array) -> Dictionary:
	var o := {}
	var ancho := ViaPlan.TUBE + 0.8
	var g := r.grow(ancho)
	for p in ViaPlan.tubo:
		if p.x < g.position.x or p.z < g.position.y or p.x > g.end.x or p.z > g.end.y:
			continue
		for j in range(maxi(floori((p.z - ancho - r.position.y) / st), 0), mini(floori((p.z + ancho - r.position.y) / st), N - 1) + 1):
			for i in range(maxi(floori((p.x - ancho - r.position.x) / st), 0), mini(floori((p.x + ancho - r.position.x) / st), N - 1) + 1):
				var a := j * w + i
				var lo := minf(minf(v[a].y, v[a + 1].y), minf(v[a + w].y, v[a + w + 1].y))
				var hi := maxf(maxf(v[a].y, v[a + 1].y), maxf(v[a + w].y, v[a + w + 1].y))
				if hi > p.y - 0.9 and lo - st * 0.5 - 1.0 < p.y + ViaPlan.TECHO + 0.3:      # false = solo lo toca el faldon del borde
					o[a] = o.get(a, false) or lo < p.y + ViaPlan.TECHO + 0.3
	return o


func _agua(r: Rect2, st: float, w: int, moja: PackedByteArray, hs: PackedFloat32Array, fuera: PackedByteArray) -> Array:
	var id := PackedInt32Array()
	id.resize(w * w)
	id.fill(-1)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var k := PackedColorArray()
	var ix := PackedInt32Array()
	for j in N:
		for i in N:
			var a := j * w + i
			if moja[a] + moja[a + 1] + moja[a + w] + moja[a + w + 1] == 0 or fuera[a] + fuera[a + 1] + fuera[a + w] + fuera[a + w + 1] == 4:
				continue
			if Pais.NEON.has_point(Vector2(r.position.x + (i + 0.5) * st, r.position.y + (j + 0.5) * st)):
				continue
			for q: int in [a, a + 1, a + w, a + w + 1]:
				if id[q] < 0:
					id[q] = v.size()
					var x := q % w
					var z := q / w
					var y := Pais.nivel(r.position.x + x * st, r.position.y + z * st)
					var hondo := y - hs[(z + 1) * (N + 3) + x + 1]
					v.append(Vector3(x * st, y, z * st))
					n.append(Vector3.UP)
					k.append(Color(clampf(1.0 - hondo / 4.0, 0.0, 1.0), clampf(hondo * 0.3, 0.0, 0.7) if st < 5.0 else 0.0, 0))
			ix.append_array([id[a], id[a + 1], id[a + w], id[a + 1], id[a + w + 1], id[a + w]])
	if ix.is_empty():
		return []
	ix = ViaPlan.recortar(r.position, v, n, k, ix)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = k
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


## Arroyos y pantanos del casillero: el cauce con sus orillas (solo de cerca) y el agua. COLOR.r = espuma, COLOR.b = agua quieta.
const PERFIL := [0.0, 0.45, 0.9, 1.0, 1.0, 1.0, 1.0]              ## puntos del cauce, en medios anchos
const FUERA := [0.0, 0.0, 0.0, 0.9, 2.2, 5.0, 10.6]               ## y metros mas alla
func _dulce(r: Rect2, z: int, e: Dictionary) -> void:
	var b := MeshBuffer.new()
	var s := MeshBuffer.new()
	var hechas := {}
	for j in range(floori(r.position.y / 32.0) - 1, floori(r.end.y / 32.0) + 1):
		for i in range(floori(r.position.x / 32.0) - 1, floori(r.end.x / 32.0) + 1):
			for k: int in Pais._ac.get(Vector2i(i, j), PackedInt32Array()):
				if hechas.has(k) or not r.has_point(Vector2(Pais.ar[k * 4], Pais.ar[k * 4 + 1])):
					continue
				hechas[k] = true
				_cauce(r, z, k, b, s)
			var q: int = Pais._pa.get(Vector2i(i, j), -1)
			if q >= 0 and not hechas.has(-1 - q) and r.has_point(Vector2(Pais.pantanos[q][0], Pais.pantanos[q][1])):
				hechas[-1 - q] = true
				var p: Array = Pais.pantanos[q]
				var c := b.vert(Vector3(p[0] - r.position.x, p[3], p[1] - r.position.y), Vector3.UP, Vector2.ZERO, Color(0, 0, 1))
				for a in 41:
					var d := Vector2.from_angle(a / 40.0 * TAU)
					var l := float(p[2])
					l = l - Pais.pantano(p[0] + d.x * l, p[1] + d.y * l).x + 2.4
					b.vert(Vector3(p[0] + d.x * l - r.position.x, p[3], p[1] + d.y * l - r.position.y), Vector3.UP, d * l, Color(0, 0, 1))
					if a > 0:
						b.idx.append_array([c, c + a, c + a + 1])
	if not b.empty():
		e["dulce"] = b.arrays()
	if not s.empty():
		s.n.fill(Vector3.ZERO)
		for i in range(0, s.idx.size(), 3):
			var n := (s.v[s.idx[i + 2]] - s.v[s.idx[i]]).cross(s.v[s.idx[i + 1]] - s.v[s.idx[i]])
			for q in 3:
				s.n[s.idx[i + q]] += n
		for i in s.n.size():
			s.n[i] = s.n[i].normalized()
		e["cauce"] = s.arrays()
		e["cauce_solido"] = s.faces()


static func _lado_ar(k: int) -> Vector2:
	var a := maxi(k - 1, 0) if k > 0 and Pais.ar_sig[k - 1] == 1 else k
	var b := k + 1 if Pais.ar_sig[k] == 1 else k
	var d := Vector2(Pais.ar[b * 4] - Pais.ar[a * 4], Pais.ar[b * 4 + 1] - Pais.ar[a * 4 + 1]).normalized()
	return Vector2(-d.y, d.x)


func _cauce(r: Rect2, z: int, k: int, b: MeshBuffer, s: MeshBuffer) -> void:
	var la := _lado_ar(k)
	var lb := _lado_ar(k + 1)
	var a := k * 4
	var pasos := 2 if z == 0 else 1
	var caida := (Pais.ar[a + 2] - Pais.ar[a + 6]) / 7.0
	var previo := -1
	var suelo0 := -1
	for q in pasos + 1:
		var t := q / float(pasos)
		var c := Vector2(lerpf(Pais.ar[a], Pais.ar[a + 4], t), lerpf(Pais.ar[a + 1], Pais.ar[a + 5], t))
		var y := lerpf(Pais.ar[a + 2], Pais.ar[a + 6], t)
		var m := lerpf(Pais.ar[a + 3], Pais.ar[a + 7], t) * 0.5
		var l := la.lerp(lb, t).normalized()
		if Pais.raw(c.x, c.y) < Pais.MAR + 0.5 or Pais.pantano(c.x, c.y).x < -4.0:      # ya es la playa, o la laguna
			previo = -1
			suelo0 = -1
			continue
		if Pais.ruta(c.x, c.y).x < 8.0 and Pais.pte[int(Pais.ruta(c.x, c.y).z)] == 0:      # pasa por abajo de la ruta
			previo = -1
			suelo0 = -1
			continue
		var fin := m + (2.3 if z == 0 else 0.6)
		var alto := y + (0.0 if z == 0 else 0.12)
		var u := (k + t) * 7.0
		var espuma := clampf(caida * 7.0, 0.0, 1.0)
		var i0 := b.vert(Vector3(c.x - l.x * fin - r.position.x, alto, c.y - l.y * fin - r.position.y), Vector3.UP, Vector2(-fin, u), Color(espuma, 1.0, 0))
		b.vert(Vector3(c.x - r.position.x, alto, c.y - r.position.y), Vector3.UP, Vector2(0, u), Color(espuma, 0.0, 0))
		b.vert(Vector3(c.x + l.x * fin - r.position.x, alto, c.y + l.y * fin - r.position.y), Vector3.UP, Vector2(fin, u), Color(espuma, 1.0, 0))
		if previo >= 0:
			b.idx.append_array([previo, previo + 1, i0, previo + 1, i0 + 1, i0, previo + 1, previo + 2, i0 + 1, previo + 2, i0 + 2, i0 + 1])
		previo = i0
		if z > 0:
			continue
		var j0 := s.v.size()
		for n in range(-6, 7):
			var o: float = (float(PERFIL[absi(n)]) * m + float(FUERA[absi(n)])) * signf(n)
			var x := c.x + l.x * o
			var w := c.y + l.y * o
			var h := Pais.height(x, w)
			s.vert(Vector3(x - r.position.x, h - (0.35 if absi(n) == 6 else 0.0), w - r.position.y), Vector3.UP, Vector2(-smoothstep(1.3, 0.35, h - y) * [1.0, 1.0, 1.0, 1.0, 0.85, 0.22, 0.0][absi(n)], 0.0), Pais.bioma(x, w))
		if suelo0 >= 0:
			for n in 12:
				s.idx.append_array([suelo0 + n, j0 + n, suelo0 + n + 1, suelo0 + n + 1, j0 + n, j0 + n + 1])
		suelo0 = j0


## La calzada que pasa por el casillero, con sus puentes. COLOR.r: 0 asfalto, 1 hormigon.
func _ruta(r: Rect2, z: int, e: Dictionary) -> void:
	var b := MeshBuffer.new()
	var s := MeshBuffer.new()
	var g := r.grow(8.0)
	var o := Vector3(r.position.x, 0, r.position.y)
	var hechas := {}
	for j in range(floori(g.position.y / 32.0), floori(g.end.y / 32.0) + 1):
		for i in range(floori(g.position.x / 32.0), floori(g.end.x / 32.0) + 1):
			for k: int in Pais._rc.get(Vector2i(i, j), PackedInt32Array()):
				if hechas.has(k) or not r.has_point(Vector2(Pais.pts[k].x, Pais.pts[k].z)):
					continue
				hechas[k] = true
				var a := Pais.pts[k] - o + Vector3.UP * (0.02 if z == 0 else 0.10)
				var c := Pais.pts[k + 1] - o + Vector3.UP * (0.02 if z == 0 else 0.10)
				var ra := Pais.rumbo(k).cross(Vector3.UP).normalized()
				var rc := Pais.rumbo(k + 1).cross(Vector3.UP).normalized()
				var h := Pais.med[k]
				var h1 := Pais.med[k + 1]
				var u0 := Pais.largo[k]
				var u1 := Pais.largo[k + 1]
				var al := a - ra * h      # las cuatro puntas, con la caida de la calle si empalma con un lugar
				var ar := a + ra * h
				var cl := c - rc * h1
				var cr := c + rc * h1
				var cae := Pais.lejos(Pais.placas[Pais.cercano(Pais.pts[k])[0]], Pais.pts[k].x, Pais.pts[k].z) < 32.0
				if cae:
					al.y += Pais.peralte(k, 0.0, al.x + o.x, al.z + o.z)
					ar.y += Pais.peralte(k, 0.0, ar.x + o.x, ar.z + o.z)
					cl.y += Pais.peralte(k, 1.0, cl.x + o.x, cl.z + o.z)
					cr.y += Pais.peralte(k, 1.0, cr.x + o.x, cr.z + o.z)
				var via := maxf(Pais.via[k], Pais.via[k + 1])
				var t0 := Color(0, Pais.pin[k], 0, Pais.ciu[k])
				var t1 := Color(0, Pais.pin[k + 1], 0, Pais.ciu[k + 1])
				for q: MeshBuffer in ([b, s] if z == 0 else [b]):
					var m := q.vert(al, Vector3.UP, Vector2(-h, u0), t0, Vector2(h, via))
					q.vert(ar, Vector3.UP, Vector2(h, u0), t0, Vector2(h, via))
					q.vert(cl, Vector3.UP, Vector2(-h1, u1), t1, Vector2(h1, via))
					q.vert(cr, Vector3.UP, Vector2(h1, u1), t1, Vector2(h1, via))
					q.idx.append_array([m, m + 2, m + 1, m + 1, m + 2, m + 3])
				if Pais.ver[k] > 0.02 or Pais.ver[k + 1] > 0.02:      # la vereda de la ciudad sigue y se va afinando
					for l: float in [-1.0, 1.0]:
						var i0 := al if l < 0.0 else ar
						var i1 := cl if l < 0.0 else cr
						var up0 := Vector3.UP * minf(0.14, Pais.ver[k] * 0.4)
						var up1 := Vector3.UP * minf(0.14, Pais.ver[k + 1] * 0.4)
						var f0 := i0 + ra * Pais.ver[k] * l
						var f1 := i1 + rc * Pais.ver[k + 1] * l
						if cae:      # el borde de afuera tambien sigue la caida del lugar
							f0.y += Pais.peralte(k, 0.0, f0.x + o.x, f0.z + o.z) - Pais.peralte(k, 0.0, i0.x + o.x, i0.z + o.z)
							f1.y += Pais.peralte(k, 1.0, f1.x + o.x, f1.z + o.z) - Pais.peralte(k, 1.0, i1.x + o.x, i1.z + o.z)
						for f: Array in [[i0, i1, i1 + up1, i0 + up0], [i0 + up0, i1 + up1, f1 + up1, f0 + up0], [f0 + up0, f1 + up1, f1 + Vector3.DOWN * 0.7, f0 + Vector3.DOWN * 0.7]]:
							if l < 0.0:
								f = [f[1], f[0], f[3], f[2]]
							b.quad_pts(f[0], f[1], f[2], f[3], Vector2(u1 - u0, 1.0), Color(0, 0, 1, 1))
							if z == 0:
								s.quad_pts(f[0], f[1], f[2], f[3])
				if Pais.pte[k] == 1 or Pais.pte[k + 1] == 1:
					for l: float in [-1.0, 1.0]:
						var p0 := a + ra * h * l
						var p1 := c + rc * h * l
						var q0 := a + ra * (h + 0.45) * l
						var q1 := c + rc * (h + 0.45) * l
						var up := Vector3.UP * 0.95
						var dn := Vector3.DOWN * 1.1
						for f: Array in [[p0, p1, p1 + up, p0 + up], [q1 + dn, q0 + dn, q0 + up, q1 + up], [p0 + up, p1 + up, q1 + up, q0 + up]]:
							if l > 0.0:
								f = [f[1], f[0], f[3], f[2]]
							b.quad_pts(f[0], f[1], f[2], f[3], Vector2(u1 - u0, 1.0), Color(1, 0, 0))
							if z == 0:
								s.quad_pts(f[0], f[1], f[2], f[3])
					b.quad_pts(a + ra * (h + 0.4) + Vector3.DOWN * 1.1, a - ra * (h + 0.4) + Vector3.DOWN * 1.1, c - rc * (h + 0.4) + Vector3.DOWN * 1.1, c + rc * (h + 0.4) + Vector3.DOWN * 1.1, Vector2(9, 6), Color(1, 0, 0))
					if k % 5 == 0:
						var y := Pais.raw(Pais.pts[k].x, Pais.pts[k].z) - 1.5
						var t := a.y - 1.0 - y
						if t > 1.8:
							for l: float in [-1.0, 1.0]:
								b.box(Transform3D(Basis.looking_at(Pais.rumbo(k) * Vector3(1, 0, 1)), Vector3(a.x, y + t * 0.5, a.z) + ra * 2.7 * l), Vector3(1.1, t, 1.1), Color(1, 0, 0))
	for n: int in Pais.cruces:
		var q := Vector3(Pais.nodos[n][0], Pais.nodos[n][1], Pais.nodos[n][2])
		if r.has_point(Vector2(q.x, q.z)):
			_cruce(q, Pais.cruces[n], o - Vector3.UP * (0.015 if z == 0 else 0.095), b, s if z == 0 else null)
	if not b.empty():
		e["ruta"] = b.arrays()
	if not s.empty():
		e["ruta_solida"] = s.faces()


## Esquinas de un cruce: entre brazo y brazo, asfalto recortado en curva en lugar de un pico de pasto.
func _cruce(c: Vector3, brazos: Array, o: Vector3, b: MeshBuffer, s: MeshBuffer) -> void:
	var l := []
	for q: Array in brazos:
		var i: int = q[0]
		var t: Dictionary = q[2]
		var a := i
		while a + q[1] >= t.i0 and a + q[1] <= t.i1 and Pais.pts[a].distance_to(c) < 13.0:
			a += q[1]
		var d := Pais.pts[a] - Pais.pts[i]
		if Vector2(d.x, d.z).length() > 4.0:
			l.append({"d": Vector2(d.x, d.z).normalized(), "p": Pais.pts[a], "h": Pais.med[a], "g": Vector2(d.x, d.z).angle()})
	l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.g < y.g)
	var c2 := Vector2(c.x, c.z)
	for i in l.size():
		var u: Dictionary = l[i]
		var v: Dictionary = l[(i + 1) % l.size()]
		var ang := fposmod(v.g - u.g, TAU)
		if l.size() < 2 or ang > 2.9 or ang < 0.05:
			continue
		var nu: Vector2 = Vector2(-u.d.y, u.d.x) * u.h      # borde de cada brazo que mira al otro
		var nv: Vector2 = Vector2(v.d.y, -v.d.x) * v.h
		var x: Variant = Geometry2D.line_intersects_line(c2 + nu, u.d, c2 + nv, v.d)
		if x == null or c2.distance_to(x) > 40.0:
			continue
		var r := clampf(9.0 * tan((PI - ang) * 0.5), 3.0, 14.0)
		var ini: Vector2 = x + u.d * r
		var fin: Vector2 = x + v.d * r
		var yu := func(p: Vector2, w: Dictionary) -> float: return lerpf(c.y, w.p.y, clampf((p - c2).dot(w.d) / maxf(Vector2(w.p.x - c.x, w.p.z - c.z).length(), 1.0), 0.0, 1.6))
		var ya: float = yu.call(ini, u)
		var yb: float = yu.call(fin, v)
		var pico := c2.lerp(x, 0.8)      # se mete un poco debajo de las calzadas
		var y0 := lerpf(c.y, (ya + yb) * 0.5, 0.4)
		for q: MeshBuffer in ([b, s] if s else [b]):
			var m := q.vert(Vector3(pico.x, y0, pico.y) - o, Vector3.UP, Vector2(0, 0), Color(0, 0, 0, 0), Vector2(Pais.ANCHO, 0))
			for k in 7:
				var f := k / 6.0
				var p: Vector2 = ini.lerp(x, f).lerp((x as Vector2).lerp(fin, f), f)
				q.vert(Vector3(p.x, lerpf(ya, yb, f), p.y) - o, Vector3.UP, Vector2(0, 0), Color(0, 0, 0, 0), Vector2(Pais.ANCHO, 0))
				if k > 0:
					q.idx.append_array([m, m + k, m + k + 1])


func _malla(arr: Array, m: Material, sombra := false) -> MeshInstance3D:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, m)
	var n := MeshInstance3D.new()
	n.mesh = am
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _poner(e: Dictionary) -> void:
	var c: Vector3i = e.c
	var r := _caja(c)
	var nd := Node3D.new()
	nd.position = Vector3(r.position.x, 0, r.position.y)
	nd.visible = false
	if e.has("suelo"):
		nd.add_child(_malla(e.suelo, mat))      # sin sombra propia: a ras del piso dejaba un punteado
	if not e.get("agua", []).is_empty():
		nd.add_child(_malla(e.agua, agua))
	if e.has("dulce"):
		nd.add_child(_malla(e.dulce, agua_dulce))
	if e.has("cauce"):
		nd.add_child(_malla(e.cauce, mat))
	if e.has("ruta"):
		nd.add_child(_malla(e.ruta, mat_ruta))
	if e.has("solido") or e.has("ruta_solida"):
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		for k: String in ["solido", "ruta_solida", "cauce_solido"]:
			if e.has(k):
				var s := ConcavePolygonShape3D.new()
				s.backface_collision = true
				s.set_faces(e[k])
				var q := CollisionShape3D.new()
				q.shape = s
				b.add_child(q)
		detalle.solidos(e, b)
		nd.add_child(b)
	detalle.poner(e, nd)
	add_child(nd)
	_nodos[c] = {"node": nd}


# ---------------------------------------------------------------- maquetas de los lugares sin cargar

## Lugares que estan armados de verdad: su maqueta se esconde.
func cargados(l: Array) -> void:
	_cargados = l
	for k: String in _tapas:
		(_tapas[k] as Node3D).visible = k not in l


func _maquetas(p: Vector3, proxima: Vector3) -> void:
	for k: String in Pais.placas:
		var d := Pais.lejos(Pais.placas[k], p.x, p.z)
		# Conservar el radio a ambos lados y anticipar ciudades en la trayectoria.
		if not _tapas.has(k) and not _tapa_hilo.has(k) and (d < 3400.0 or Pais.lejos(Pais.placas[k], proxima.x, proxima.z) < 3400.0):
			_tapa_hilo[k] = WorkerThreadPool.add_task(_armar_tapa.bind(k))
		elif d > 4200.0 and _tapas.has(k):
			_tapas[k].queue_free()
			_tapas.erase(k)


func _armar_tapa(k: String) -> void:
	var e := {"tapa": k}
	if not suelta:
		var p: Dictionary = Pais.placas[k]
		var r: Rect2 = p.r
		var nx := roundi(r.size.x / 16.0)
		var nz := roundi(r.size.y / 16.0)
		var b := MeshBuffer.new()
		var st := Vector2(r.size.x / nx, r.size.y / nz)
		for j in nz + 1:
			for i in nx + 1:
				var x := r.position.x + i * st.x
				var z := r.position.y + j * st.y
				var y := Pais.borde(p, x, z) if i == 0 or j == 0 or i == nx or j == nz else Pais.grilla(x, z)
				var nr := Vector3(Pais.grilla(x - 12.0, z) - Pais.grilla(x + 12.0, z), 24.0, Pais.grilla(x, z - 12.0) - Pais.grilla(x, z + 12.0)).normalized()
				b.vert(Vector3(i * st.x, y, j * st.y), nr, Vector2.ZERO, Pais.bioma(x, z))
		for j in nz:
			for i in nx:
				var a := j * (nx + 1) + i
				b.idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
		e["suelo"] = b.arrays()
		detalle.maqueta(k, r, e)
	_lock.lock()
	_hechos.append(e)
	_lock.unlock()


func _poner_tapa(e: Dictionary) -> void:
	var k: String = e.tapa
	if _tapa_hilo.has(k):
		Warm.esperar(_tapa_hilo[k])
		_tapa_hilo.erase(k)
	if not e.has("suelo"):
		return
	var r: Rect2 = Pais.placas[k].r
	var nd := Node3D.new()
	nd.position = Vector3(r.position.x, 0, r.position.y)
	nd.add_child(_malla(e.suelo, mat))
	detalle.poner(e, nd)
	nd.visible = k not in _cargados
	add_child(nd)
	_tapas[k] = nd
