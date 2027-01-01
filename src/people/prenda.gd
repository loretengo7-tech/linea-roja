class_name Prenda
extends Node
## Ropa con modelo propio (tools/estilo/ropa.py) y conjuntos de fabrica (tools/estilo/viva.py). La tela suelta sigue la simulacion de nedo de la marcha que se esta viendo; en las demas poses
## (sentado, manejando, peleando) vuelve de a poco a ir pegada al cuerpo. Encima va la inercia en vivo de lo que cuelga.

const DIR := "res://assets/anime/ropa/"
## Marchas que trae cada .bin, en orden. Las que no estan usan una parecida.
const MARCHAS := {"idle": 0, "idle2": 0, "u_idle": 0, "idle_L": 0, "idle_R": 0, "talk": 0, "talk2": 0, "listen": 0, "think": 0, "phone": 0, "u_phone": 0, "wave": 0, "call": 0,
	"stroll": 1, "walk_L": 1, "walk_R": 1, "u_walk": 2, "u_walk_f": 2, "walk": 2, "u_jog": 3, "u_sprint": 4, "n_walk": 2, "n_jog": 3, "n_sprint": 4,
	"crouch": 5, "drive": 6, "e_agotada": 7, "e_agotada_piso": 8, "e_arrodilla": 9, "e_ayuda": 10, "e_baranda": 11, "e_camina_cuidado": 12, "e_camina_f": 13, "e_camina_feliz": 14, "e_camina_herida": 15, "e_camina_mensaje": 16, "e_camina_suelta": 17, "e_corre_anime": 18, "e_corre_f": 19, "e_herida": 20, "e_llora_piso": 21, "e_medita": 22, "e_piso": 23, "e_reza": 24, "e_tambalea": 25, "e_tiembla": 26, "floor": 27, "kneel": 28, "llora_rodillas": 29, "ride": 30, "sit": 31, "sit_down": 32, "sit_escribe": 33, "sit_habla": 34, "sit_relax": 35, "sit_table": 36, "squat": 37, "stand_up": 38, "swing": 39, "u_crouch": 40, "u_crouch_walk": 41, "warm": 42}      # las apoyadas, solo en las prendas que las traen
static var _telas := {}      ## cuerpo -> {corre, normales, cuadros, desde}

var human: Human
var mallas: Array[GeometryInstance3D] = []
var _t: Dictionary
var _de := -1                ## marcha que se ve y la que se va
var _va := -1
var _mezcla := 1.0
var _fuerza := 0.0
var _q := Vector2.ZERO
var _q_va := Vector2.ZERO


static func tela(cuerpo: String) -> Dictionary:
	if not _telas.has(cuerpo):
		var f := FileAccess.open(DIR + cuerpo + ".bin", FileAccess.READ)
		var o := {}
		if f:
			var n := f.get_32()
			var filas := f.get_32()
			var cuadros := []
			var desde := []
			var s := 0
			for i in f.get_32():
				cuadros.append(f.get_32())
				desde.append(s)
				s += cuadros[-1]
			o = {"corre": ImageTexture.create_from_image(Image.create_from_data(n, filas, false, Image.FORMAT_RGBAH, f.get_buffer(n * filas * 8))),
				"normales": ImageTexture.create_from_image(Image.create_from_data(n, filas, false, Image.FORMAT_RGBA8, f.get_buffer(n * filas * 4))), "cuadros": cuadros, "desde": desde}
		_telas[cuerpo] = o
	return _telas[cuerpo]


static func material(cuerpo: String, tinte := "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/person_ropa.gdshader")
	m.set_shader_parameter("tex", load(DIR + cuerpo + ".png"))
	m.set_shader_parameter("relieve", load(DIR + cuerpo + "_n.png"))
	m.set_shader_parameter("tinte", Color(Color(tinte), 1.0) if tinte != "" and not Look.ROPA.get(cuerpo, {}).has("color") else Color(0, 0, 0, 0))
	m.set_shader_parameter("media", Look.ROPA.get(cuerpo, {}).get("media", 0.4))
	var t := tela(cuerpo)
	if not t.is_empty():
		m.set_shader_parameter("tela", true)
		m.set_shader_parameter("corre", t.corre)
		m.set_shader_parameter("normales", t.normales)
	return m


## Lo mismo para los conjuntos de fabrica y los del prota (tools/estilo/viva.py), que van en la malla del cuerpo. false si ese no trae tela suelta.
static func enciende(m: ShaderMaterial, cuerpo: String) -> bool:
	var t := tela(cuerpo)
	if t.is_empty():
		return false
	m.set_shader_parameter("tela", true)
	m.set_shader_parameter("corre", t.corre)
	m.set_shader_parameter("tela_n", t.normales)
	return true


## Mueve la tela de esta persona. No hace falta si la prenda no tiene nada suelto.
static func en(h: Human, cuerpo: String, m: Array[GeometryInstance3D]) -> void:
	if tela(cuerpo).is_empty():
		return
	var p := Prenda.new()
	p.name = "Prenda"
	p.human = h
	p.mallas = m
	p._t = tela(cuerpo)
	p.process_priority = 5      # despues de la animacion
	var malla: Mesh = (m[0] as MeshInstance3D).mesh if m[0] is MeshInstance3D else null
	if malla and malla.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR and p._huesos():
		(m[0].material_override as ShaderMaterial).set_shader_parameter("cuelga", true)
		p._cuelga = true
	h.add_child(p)
	h.prenda = p


## En el auto la cadera se recuesta con la butaca: el corrimiento de la pollera, guardado con la cadera derecha, gira igual.
var _recostada := false
func recuesta(ang: float, cadera: Vector3) -> void:
	_recostada = ang != 0.0
	for m in mallas: m.set_instance_shader_parameter("recuesta", Vector4(ang, cadera.y, cadera.z, 0.0))


## Inercia: [hueso, cuanto rebota (rad/s), amortiguacion, tope en metros]
const COLGADOS := [["Bip01 Pelvis", 9.0, 0.30, 0.075], ["Bip01 L Forearm", 11.0, 0.32, 0.055], ["Bip01 R Forearm", 11.0, 0.32, 0.055]]
const EN_AUTO := ["drive", "ride", "sleep"]
var _cuelga := false
var _h := []                 ## [hueso, lugar, velocidad, corrimiento, velocidad del corrimiento]
var _g := [0.0, 0.0, 0.0, 0.0]      ## angulo, velocidad de giro, atraso, velocidad del atraso


func _huesos() -> bool:
	for c: Array in COLGADOS:
		_h.append([human.skeleton.find_bone(c[0]), Vector3.INF, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	return _h.all(func(x: Array) -> bool: return x[0] >= 0)


## Lo que cuelga se queda atras cuando el cuerpo arranca, frena, gira o mueve los brazos, y vuelve hamacandose.
func _inercia(dt: float) -> void:
	var sk := human.skeleton
	var gt := sk.global_transform
	var quieta := human.current in EN_AUTO
	dt = clampf(dt, 0.001, 0.05)
	var aca := gt.basis.orthonormalized().inverse()
	var va := []
	for k in _h.size():
		var h: Array = _h[k]
		var c: Array = COLGADOS[k]
		var p := gt * sk.get_bone_global_pose(h[0]).origin
		if quieta or h[1] == Vector3.INF or p.distance_to(h[1]) > 1.2:      # recien aparece o la llevaron de golpe a otro lado
			h[1] = p
			h[2] = Vector3.ZERO
			h[3] = Vector3.ZERO
			h[4] = Vector3.ZERO
		var v: Vector3 = (h[2] as Vector3).lerp((p - h[1]) / dt, 1.0 - exp(-22.0 * dt))
		var a: Vector3 = ((v - h[2]) / dt).limit_length(40.0)
		h[1] = p
		h[2] = v
		# en las marchas simuladas nedo ya trae el vaiven de cada paso: ahi solo se suma una parte
		a *= Vector3(1.0, 0.45, 1.0) * (1.0 - 0.45 * _fuerza * float(_de > 0))
		var n := ceili(dt * 200.0)
		for q in n:
			h[4] += (-a * 0.55 - h[3] * c[1] * c[1] - h[4] * 2.0 * c[2] * c[1]) * dt / n
			h[3] += h[4] * dt / n
		h[3] = (h[3] as Vector3).limit_length(c[3] * 1.6)
		var x: Vector3 = aca * h[3]
		va.append(x * (c[3] / (c[3] + x.length() * 0.6)))
	var ang := gt.basis.get_euler().y
	var w := 0.0 if quieta else clampf(angle_difference(_g[0], ang) / dt, -9.0, 9.0)
	w = lerpf(_g[1], w, 1.0 - exp(-18.0 * dt))
	var aw: float = (w - _g[1]) / dt
	_g[0] = ang
	_g[1] = w
	for q in 4:
		_g[3] += (-aw * 0.5 - _g[2] * 64.0 - _g[3] * 5.0) * dt / 4.0
		_g[2] += _g[3] * dt / 4.0
	_g[2] = clampf(_g[2], -0.45, 0.45)
	for m in mallas:
		m.set_instance_shader_parameter("inercia", Vector4(va[0].x, va[0].y, va[0].z, _g[2]))
		m.set_instance_shader_parameter("manga_i", Vector4(va[1].x, va[1].y, va[1].z, 0.0))
		m.set_instance_shader_parameter("manga_d", Vector4(va[2].x, va[2].y, va[2].z, 0.0))


func _renglon(i: int, fase: float) -> Vector3:
	var n: int = _t.cuadros[i]
	var x := minf(fase, 0.999) * (n - 1) if human.anim.current_animation != "" and human.anim.get_animation(human.anim.current_animation).loop_mode == Animation.LOOP_NONE else fposmod(fase, 1.0) * n      # sentarse y pararse no dan la vuelta
	return Vector3(int(_t.desde[i]) + int(x) % n, int(_t.desde[i]) + (int(x) + 1) % n, fposmod(x, 1.0))


func _process(dt: float) -> void:
	if human == null or human.anim == null or not is_instance_valid(mallas[0]) or not mallas[0].is_visible_in_tree():      # al cambiarse de ropa la malla se va antes que este nodo
		return
	if _recostada and human.current not in EN_AUTO: recuesta(0.0, Vector3.ZERO)      # se bajo
	if _cuelga:
		_inercia(dt)
	var i: int = MARCHAS.get(human.current, -1)
	if i >= _t.cuadros.size():
		i = -1
	if i >= 0 and i != _de:
		_va = _de
		_q_va = _q
		_de = i
		_mezcla = 0.0
	_mezcla = minf(_mezcla + dt / Human.FADE, 1.0)
	_fuerza = move_toward(_fuerza, 1.0 if i >= 0 else 0.0, dt * 4.0)
	if _de < 0:
		return
	var fase := human.anim.current_animation_position / maxf(human.anim.current_animation_length, 0.01) if i > 0 and human.anim.is_playing() else 0.0
	_q = Vector2(fase, 0)
	var a := _renglon(_de, fase)
	var b := _renglon(maxi(_va, 0), fase if _de > 0 and _va > 0 else _q_va.x)
	for m in mallas:
		m.set_instance_shader_parameter("paso", Vector4(a.x, a.y, a.z, _fuerza * (_mezcla if _va >= 0 else 1.0)))
		m.set_instance_shader_parameter("paso_b", Vector4(b.x, b.y, b.z, _fuerza * (1.0 - _mezcla) if _va >= 0 else 0.0))
