class_name Urgencia
extends Node3D
## De a ratos pasa una ambulancia o una camioneta de bomberos con sirena por el transito del lugar: no espera el semaforo (lo cruza despacio),
## va por el medio, y los autos de su mano y los de enfrente se corren a la izquierda y aflojan. Es un auto mas de `Traffic`, con la marca `urg`.

const CADA := Vector2(260.0, 520.0)      ## segundos entre una y otra
const TIPOS := {"ambulancia": ["nido_van", Color(0.88, 0.88, 0.86)], "bomberos": ["pampa_pickup", Color(0.55, 0.02, 0.02)]}
const ANTES := 46.0              ## desde donde la oyen los de adelante

var transito: Traffic
var auto: Dictionary = {}
var _falta := 0.0
var _t := 0.0
var _sirena: AudioStreamPlayer3D
var _luces: Array[MeshInstance3D] = []
var _letras: Array[Label3D] = []
var _aviso := false


static func de(t: Traffic) -> Urgencia:
	var u := Urgencia.new()
	u.name = "Urgencia"
	u.transito = t
	u._falta = randf_range(90.0, CADA.x)
	t.add_child(u)
	return u


func _ready() -> void:
	visible = false
	_sirena = AudioStreamPlayer3D.new()
	_sirena.stream = AudioManager.sound("sirena", true)
	_sirena.unit_size = 8.0
	_sirena.max_distance = 170.0
	_sirena.volume_db = -11.0
	_sirena.pitch_scale = 0.84
	_sirena.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	_sirena.bus = "FX"
	add_child(_sirena)
	var barra := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(1.15, 0.11, 0.26)
	barra.mesh = q
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(0.55, 0.02, 0.02)
	rojo.roughness = 0.25
	barra.material_override = rojo
	barra.layers = 2
	add_child(barra)
	for k in 2:
		var l := Label3D.new()
		l.pixel_size = 0.0018
		l.font_size = 64
		l.outline_size = 0
		l.shaded = false
		l.layers = 2
		l.visibility_range_end = 45.0
		l.position = Vector3(0, 0, -0.15 if k == 0 else 0.15)
		l.rotation.y = PI if k == 0 else 0.0
		add_child(l)
		_letras.append(l)
	for k in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = preload("res://assets/textures/glow.png")
		m.albedo_color = Color(1.0, 0.10, 0.08)
		var mi := MeshInstance3D.new()
		var g := QuadMesh.new()
		g.size = Vector2.ONE * 1.4
		mi.mesh = g
		mi.material_override = m
		mi.layers = 4
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(-0.42 if k == 0 else 0.42, 0.04, 0.0)
		add_child(mi)
		_luces.append(mi)


## Convierte en urgencia a un auto del transito que este lejos y fuera de la vista. Falso si no hay ninguno.
func sale(cual := "", ya := false) -> bool:
	var p: Vector3 = transito.world.focus()
	var cam := get_viewport().get_camera_3d()
	for c: Dictionary in transito.list:
		if c.has("free") or c.has("gone") or c.has("urg") or c.len > 6.0 or TrafficKit.es_moto(c.m): continue
		var v: Vector3 = c.xf.origin - p
		if not ya and (v.length() < 85.0 or cam and v.normalized().dot(-cam.global_basis.z) > 0.35): continue
		var que: String = cual if cual != "" else "ambulancia" if randf() < 0.7 else "bomberos"
		var i := TrafficKit.info(TIPOS[que][0])
		c.merge({"m": TIPOS[que][0], "col": TIPOS[que][1], "len": float(i.L), "w": float(i.W), "h": float(i.H), "r": float(i.r), "dirt": 0.05, "limit": Traffic.LIMIT * 1.35, "urg": que}, true)
		c.erase("cede")
		auto = c
		_t = 0.0
		_aviso = false
		for l in _letras: l.text = "救急" if que == "ambulancia" else "消防"
		visible = true
		_sirena.play()
		return true
	return false


func termina() -> void:
	if not auto.is_empty(): auto.erase("urg")
	for c: Dictionary in transito.list: c.erase("cede")
	auto = {}
	visible = false
	_sirena.stop()
	_falta = randf_range(CADA.x, CADA.y)


func tick(dt: float) -> void:
	if auto.is_empty():
		_falta -= dt
		if _falta <= 0.0 and not sale(): _falta = 8.0
		return
	_t += dt
	if auto.has("gone") or auto.has("free") or not transito.list.has(auto) or _t > 100.0 and auto.xf.origin.distance_to(transito.world.focus()) > 120.0:
		termina()
		return
	var xf: Transform3D = auto.xf
	global_transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, float(auto.h) + 0.05, -0.25))
	var f := fmod(_t, 0.64) / 0.64
	for k in 2: _luces[k].scale = Vector3.ONE * (0.25 + 1.0 * pow(maxf(0.0, sin((f + 0.5 * k) * TAU)), 2.0))
	var ade := -xf.basis.z
	var enfrente := false
	var pasando := false
	for c: Dictionary in transito.list:
		if c.has("urg") or c.has("free"): continue
		var v: Vector3 = c.xf.origin - xf.origin
		var al := v.dot(ade)
		var lx := v.dot(xf.basis.x)
		if al > -9.0 and al < ANTES and absf(lx) < 10.0 and absf(v.y) < 4.0:
			var mano: float = (-c.xf.basis.z as Vector3).dot(ade)
			if not c.has("cede") or mano > 0.99 and al > 6.0:      # el del carril de la derecha se queda en el suyo: si se corria a la izquierda se le iba encima
				c["lado"] = 0.0 if mano > 0.3 and lx + float(auto.get("lat", 0.0)) - float(c.get("lat", 0.0)) > 2.2 else -1.0
			c["cede"] = 1.2
			# en una curva el de enfrente queda cruzado: ahi la ambulancia vuelve a su carril hasta que pasa
			if mano < -0.3 and mano > -0.985 and al > -5.0 and absf(lx + float(auto.get("lat", 0.0))) < 5.5: enfrente = true
			if mano > 0.3 and absf(al) < 11.0 and absf(lx) < 3.0: pasando = true
	auto["enfrente"] = enfrente and not pasando
	# Si la trae atras quien juega manejando, se le avisa una sola vez
	var mio: Vehicle = transito.world.fleet.driving if transito.world.get("fleet") else null
	if mio and not _aviso:
		var v := mio.global_position - xf.origin
		if v.dot(ade) > 6.0 and v.dot(ade) < ANTES and absf(v.dot(xf.basis.x)) < 6.0 and (-mio.global_basis.z).dot(ade) > 0.5:
			_aviso = true
			Life.notify("Viene una " + ("ambulancia" if auto.urg == "ambulancia" else "camioneta de bomberos"), "Correte a la izquierda y dejala pasar.", "info")
