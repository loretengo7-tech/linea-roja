class_name FridgeView
extends SubViewportContainer
## Heladera abierta, vista de frente, con lo que hay guardado apoyado en los estantes, la puerta y los cajones.
## Se toca un producto para elegirlo; `elegido` avisa cual (posicion de la pila en el contenedor, o -1).

signal elegido(i: int)

const W := 0.92
const H := 1.12
const D := 0.46
const PISOS := [0.285, 0.555, 0.825]      ## alto de cada estante de vidrio
const VERDES := ["tomato", "lettuce", "potato", "fruit", "sandia"]      ## van en el cajon de abajo
const PUERTA := Vector3(0.80, 0.0, 0.60)      ## hacia donde se abre la puerta, desde la bisagra
const BISAGRA := Vector3(W * 0.5 + 0.05, 0.0, D * 0.5 + 0.03)

var caja := ""                 ## contenedor del inventario
var elige := -1
var _vp: SubViewport
var _cam: Camera3D
var _root: Node3D
var _cosas: Dictionary = {}    ## clave de la pila -> [nodo, caja en el visor, indice]
var _aro: MeshInstance3D


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2b3340")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("dfeaf6")
	e.ambient_light_energy = 0.5
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.environment = e
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-28, 24, 0)
	sol.light_energy = 0.55
	_root.add_child(sol)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, H - 0.05, 0.16)
	luz.omni_range = 1.6
	luz.light_energy = 0.22
	luz.light_color = Color("f4fbff")
	_root.add_child(luz)
	_mueble()
	resized.connect(_encuadra)
	_encuadra()


func _encuadra() -> void:
	var a := maxf(size.x, 1.0) / maxf(size.y, 1.0)
	var alto := maxf(H + 0.16, (W + 0.66) / a)
	var c := Vector3(0.215, H * 0.5 - 0.005, 0.0)
	var p := c + Vector3(0.0, 0.16, alto * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + 0.18)
	_cam.transform = Transform3D(Basis.looking_at(c - p), p)


# ------------------------------------------------------------- el mueble

func _pieza(s: Vector3, at: Vector3, c: Color, rug := 0.5, brillo := false, giro := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	m.mesh = b
	m.position = at
	m.rotation.y = giro
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = rug
	if c.a < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if brillo:
		mt.emission_enabled = true
		mt.emission = Color(c, 1.0)
		mt.emission_energy_multiplier = 0.9
	m.material_override = mt
	_root.add_child(m)
	return m


func _mueble() -> void:
	var blanco := Color("b4c6d4")
	var acero := Color("7d8894")
	var g := 0.05
	_pieza(Vector3(W, H, 0.02), Vector3(0, H * 0.5, -D * 0.5), blanco)
	for x in [-1.0, 1.0]:
		_pieza(Vector3(0.02, H, D), Vector3(x * W * 0.5, H * 0.5, 0), Color("a9bccb"))
		_pieza(Vector3(g, H + g * 2.0, D + 0.04), Vector3(x * (W * 0.5 + g * 0.5 + 0.005), H * 0.5, -0.01), acero, 0.35)
	_pieza(Vector3(W, 0.02, D), Vector3(0, 0, 0), Color("a9bccb"))
	_pieza(Vector3(W, 0.02, D), Vector3(0, H, 0), Color("b9cad6"))
	_pieza(Vector3(0.34, 0.012, 0.10), Vector3(0, H - 0.014, 0.02), Color("f6fcff"), 0.4, true)      # la luz
	for y in [-g * 0.5, H + g * 0.5]:
		_pieza(Vector3(W + g * 2.0 + 0.02, g, D + 0.04), Vector3(0, y, -0.01), acero, 0.35)
	for y: float in PISOS:
		_pieza(Vector3(W - 0.03, 0.008, D - 0.05), Vector3(0, y - 0.004, -0.01), Color(0.78, 0.9, 0.96, 0.32), 0.1)
		_pieza(Vector3(W - 0.03, 0.016, 0.010), Vector3(0, y - 0.006, D * 0.5 - 0.035), Color("d8e8f2"), 0.3)
	for x in [-1.0, 1.0]:      # cajones de verdura
		_pieza(Vector3(W * 0.5 - 0.03, 0.17, 0.008), Vector3(x * W * 0.25, 0.10, D * 0.5 - 0.02), Color(0.75, 0.9, 0.86, 0.22), 0.1)
		_pieza(Vector3(0.16, 0.012, 0.018), Vector3(x * W * 0.25, 0.165, D * 0.5 - 0.012), Color("f4f8fa"), 0.3)
	_pieza(Vector3(0.008, 0.20, D - 0.06), Vector3(0, 0.11, 0), Color(0.8, 0.92, 0.9, 0.35), 0.1)
	var d := PUERTA.normalized()
	var giro := atan2(-d.z, d.x)
	var n := Vector3(-d.z, 0, d.x)      # hacia adentro
	var largo := 0.50
	var medio := BISAGRA + d * largo * 0.5
	_pieza(Vector3(largo, H + g * 2.0, 0.045), medio + Vector3(0, H * 0.5, 0) - n * 0.03, acero, 0.35, false, giro)
	_pieza(Vector3(largo - 0.03, H, 0.02), medio + Vector3(0, H * 0.5, 0), blanco, 0.5, false, giro)
	for y in [0.10, 0.45, 0.80]:
		_pieza(Vector3(largo - 0.06, 0.012, 0.11), medio + Vector3(0, y, 0) + n * 0.062, Color("c3d2dd"), 0.4, false, giro)
		_pieza(Vector3(largo - 0.06, 0.07, 0.006), medio + Vector3(0, y + 0.035, 0) + n * 0.116, Color(0.8, 0.92, 0.98, 0.34), 0.1, false, giro)


# --------------------------------------------------------------- las cosas

static func _clave(e: Dictionary) -> String: return "%s|%d" % [e.id, int(e.exp)]


func _malla(it: Dictionary) -> Mesh:
	return Models.item(it.mesh)


## Acomoda todo de nuevo: lo que ya estaba se corre a su lugar, lo nuevo aparece y lo que se saco sale hacia adelante.
func sync(de_golpe := false) -> void:
	var l := Life.bag.box(caja)
	var filas := {"p0": [], "p1": [], "p2": [], "v": []}      # estantes, puerta aparte
	var puerta := []
	var est := []
	for i in l.size():
		var it := Life.bag.item(l[i].id)
		if it.is_empty():
			continue
		var b := _malla(it).get_aabb()
		if it.cat == "bebida" and b.size.x < 0.13 and puerta.size() < 15:
			puerta.append([i, b])
		elif l[i].id in VERDES and filas.v.size() < 4:
			filas.v.append([i, b])
		else:
			est.append([i, b])
	var sitio := {}      # indice -> [posicion, escala, copias, separacion]
	var k := 1.0
	while true:      # si no entra todo a tamaño real, se achica un poco
		var x := [0.0, 0.0, 0.0]
		var ok := true
		sitio.clear()
		for q: Array in est:
			var b: AABB = q[1]
			var e := _escala(b) * k
			var an := maxf(b.size.x * e, 0.05) + 0.028
			var f := 2
			while f >= 0 and x[f] + an > W - 0.05:
				f -= 1
			if f < 0:
				ok = false
				f = 0
			sitio[q[0]] = [Vector3(-W * 0.5 + 0.03 + x[f] + an * 0.5, PISOS[f], 0.0), e]
			x[f] += an
		if ok or k < 0.3:
			break
		k *= 0.86
	for j in filas.v.size():
		var q: Array = filas.v[j]
		sitio[q[0]] = [Vector3((-0.75 + j * 0.5) * W * 0.5, 0.014, 0.02), _escala(q[1])]
	var d := PUERTA.normalized()
	var n := Vector3(-d.z, 0, d.x)
	for j in puerta.size():
		var q: Array = puerta[j]
		var b: AABB = q[1]
		var alto := b.size.y * _escala(b)
		var a := 0.07 + (j % 5) * 0.088
		sitio[q[0]] = [BISAGRA + d * a + n * 0.062 + Vector3(0, [0.106, 0.456, 0.806][j / 5], 0), _escala(b) * minf(1.0, 0.30 / maxf(alto, 0.01)) * minf(1.0, 0.08 / maxf(b.size.x * _escala(b), 0.01))]
	var queda := {}
	for i: int in sitio:
		var c := _clave(l[i])
		while queda.has(c):
			c += "'"
		queda[c] = i
	for c: String in _cosas.keys():
		if not queda.has(c):
			_fuera(_cosas[c][0])
			_cosas.erase(c)
	for c: String in queda:
		var i: int = queda[c]
		var it := Life.bag.item(l[i].id)
		var p: Vector3 = sitio[i][0]
		var e: float = sitio[i][1]
		var nodo: Node3D
		if _cosas.has(c):
			nodo = _cosas[c][0]
			_cosas[c][2] = i
			_cosas[c][3] = p
			if de_golpe:
				nodo.position = p
			else:
				nodo.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(nodo, "position", p, 0.25)
		else:
			nodo = Node3D.new()
			nodo.position = p
			_root.add_child(nodo)
			_cosas[c] = [nodo, AABB(), i, p]
			if not de_golpe:
				nodo.scale = Vector3.ONE * 0.05
				nodo.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(nodo, "scale", Vector3.ONE, 0.32)
		_cosas[c][1] = _copias(nodo, _malla(it), int(l[i].n), e, p, it.cat == "bebida")
	if elige >= l.size():
		elige = -1
	_marca()


## Lo chico se ve un poco mas grande de lo que es, para poder tocarlo.
static func _escala(b: AABB) -> float:
	var m := maxf(b.size.x, maxf(b.size.y, b.size.z))
	return clampf(0.115 / maxf(m, 0.01), 1.0, 1.7) if m < 0.115 else minf(1.0, 0.24 / maxf(b.size.y, 0.01)) * minf(1.0, 0.30 / maxf(b.size.x, 0.01))


## Las unidades de una pila: hacia atras y, si son chatas, una arriba de otra. Devuelve lo que ocupa.
func _copias(nodo: Node3D, m: Mesh, n: int, e: float, p: Vector3, puerta: bool) -> AABB:
	for h in nodo.get_children():
		nodo.remove_child(h)
		h.queue_free()
	var b := m.get_aabb()
	var en_puerta := puerta and p.x > W * 0.5
	var alto := clampi(int(0.20 / maxf(b.size.y * e, 0.01)), 1, 3) if b.size.y * e < 0.085 else 1
	var fondo := 1 if en_puerta or p.y < 0.1 else clampi(int((D - 0.10) / (b.size.z * e + 0.012)), 1, 5)
	var z0 := 0.0 if en_puerta or p.y < 0.1 else D * 0.5 - 0.055 - b.size.z * e * 0.5
	var cant := mini(n, alto * fondo)
	var o := AABB()
	for i in cant:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.scale = Vector3.ONE * e
		mi.position = Vector3(-b.get_center().x * e, -b.position.y * e + (i % alto) * b.size.y * e, z0 - (i / alto) * (b.size.z * e + 0.012) - b.get_center().z * e)
		if Models.pack("items").values().has(m):
			for s in m.get_surface_count():
				mi.set_surface_override_material(s, WorldMaterials.for_slot(m.surface_get_material(s)))
		nodo.add_child(mi)
		var c := AABB(mi.position + b.position * e, b.size * e)
		o = c if i == 0 else o.merge(c)
	return o


## Lo que se saca viene hacia quien mira y desaparece.
func _fuera(n: Node3D) -> void:
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "position", n.position + Vector3(0, 0.10, 0.75), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(n, "scale", Vector3.ONE * 0.1, 0.34).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(n.queue_free)


# ------------------------------------------------------------------ elegir

func _marca() -> void:
	if _aro == null:
		_aro = _pieza(Vector3.ONE, Vector3.ZERO, Color(1.0, 0.30, 0.16, 0.34), 0.4, true)
	_aro.visible = false
	for c: String in _cosas:
		if _cosas[c][2] == elige:
			var b: AABB = _cosas[c][1].grow(0.008)
			_aro.visible = true
			(_aro.mesh as BoxMesh).size = b.size
			_aro.position = _cosas[c][3] + b.get_center()


func toca(q: Vector2) -> void:
	var mejor := -1
	var cerca := INF
	for c: String in _cosas:
		var n: Node3D = _cosas[c][0]
		var r := Rect2()
		for k in 8:
			var s := _cam.unproject_position(n.global_position + _cosas[c][1].get_endpoint(k))
			r = Rect2(s, Vector2.ZERO) if k == 0 else r.expand(s)
		var d := q.distance_to(r.get_center())
		if r.grow(10.0).has_point(q) and d < cerca:
			cerca = d
			mejor = _cosas[c][2]
	elige = mejor
	_marca()
	elegido.emit(mejor)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		toca(ev.position)
		accept_event()
