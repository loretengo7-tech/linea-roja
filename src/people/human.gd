class_name Human
extends Node3D
## Persona modular: cuerpo (ropa), cabeza (rasgos), pelo y accesorios intercambiables sobre un esqueleto comun.
## Para usar otro modelo basta con agregar sus piezas a assets/people (ver docs/IMPORTAR_MODELOS.md).

const DIR := "res://assets/people/"
const FADE := 0.22
const LOD1 := 9.0
const FAR := 85.0

var look: Dictionary = {}
var prenda: Prenda
var skeleton: Skeleton3D
var anim: AnimationPlayer
var gait: Dictionary = {}          ## velocidad natural de cada ciclo, para que los pies no patinen
var current := ""
var npc := false
var hold: Node3D
var _sex := "m"
var prop_id := ""
var _prop: HandProp
var kid_head: KidHead
var carry := false                 ## lleva un bebe en brazos
var hand := ""                     ## "L" o "R": esa mano va tomada

var _rest_of: Dictionary = {}
var _eye := Vector2(1.68, -0.1)
static var _scenes: Dictionary = {}
static var _infos: Dictionary = {}
static var _libs: Dictionary = {}
static var _gaits: Dictionary = {}
static var _acc: Dictionary = {}


static func create(l: Dictionary, is_npc := false) -> Human:
	var h := Human.new()
	h.npc = is_npc
	h.add_to_group("gente")
	h.apply(l)
	return h


## Carga anticipada (puede llamarse desde un hilo de trabajo).
static func preload_parts(names: Array) -> void:
	for n: String in names:
		_scene(n)
		_info(n)


static func _scene(n: String) -> PackedScene:
	if not _scenes.has(n):
		_scenes[n] = _neutral(load(DIR + n + ".glb"))
	return _scenes[n]


## El exportador agrega un hueso neutro que el esqueleto no tiene.
static func _neutral(p: PackedScene) -> PackedScene:
	var m: Node = p.instantiate()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for b in (mi.skin.get_bind_count() if mi.skin else 0):
			if mi.skin.get_bind_name(b) == &"neutral_bone":
				mi.skin.set_bind_name(b, &"Bip01 Pelvis")
	m.free()
	return p


static func _info(n: String) -> Dictionary:
	if not _infos.has(n):
		_infos[n] = JSON.parse_string(FileAccess.get_file_as_string(DIR + n + ".json"))
	return _infos[n]


static func _library(sex: String) -> AnimationLibrary:
	if _libs.has(sex):
		return _libs[sex]
	var root: Node = (load(DIR + "anims_%s.glb" % sex) as PackedScene).instantiate()
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a: Animation = ap.get_animation(n).duplicate()
		for t in range(a.get_track_count() - 1, -1, -1):
			if a.track_get_type(t) == Animation.TYPE_SCALE_3D:
				a.remove_track(t)
				continue
			a.track_set_path(t, NodePath("Skeleton3D:" + a.track_get_path(t).get_concatenated_subnames()))
		a.loop_mode = Animation.LOOP_NONE if n in ["yawn", "sit_down", "stand_up", "wave", "photo", "cheer", "cheer2", "laugh", "shrug", "think", "warmup", "knock"] else Animation.LOOP_LINEAR
		lib.add_animation(n, a)
	root.free()
	var libre: AnimationLibrary = load(DIR + "libre_%s.res" % sex)      # Universal Animation Library (Quaternius, CC0): tools/anim/universal.gd
	for n in libre.get_animation_list():
		lib.add_animation(n, libre.get_animation(n))
	var ex: AnimationLibrary = load(DIR + "expresiones_%s.res" % sex)      # Mesh2Motion (CC0): llorar en el piso, arrodillarse, temblar, caminar feliz o herida...
	for n in ex.get_animation_list():
		lib.add_animation(n, ex.get_animation(n))
	if sex == "f" and ResourceLoader.exists(DIR + "marcha_f.res"):      # caminar y correr a la medida del juego, sin patinar: tools/anim/marcha.gd
		var ma: AnimationLibrary = load(DIR + "marcha_f.res")
		for n in ma.get_animation_list():
			lib.add_animation(n, ma.get_animation(n))
	_make_extra(lib, sex)
	_libs[sex] = lib
	_gaits[sex] = JSON.parse_string(FileAccess.get_file_as_string(DIR + "anims_%s.json" % sex))
	_gaits[sex].merge(JSON.parse_string(FileAccess.get_file_as_string(DIR + "libre.json"))[sex])
	_gaits[sex].merge(JSON.parse_string(FileAccess.get_file_as_string(DIR + "expresiones.json"))[sex])
	_gaits[sex].merge(JSON.parse_string(FileAccess.get_file_as_string(DIR + "marcha.json"))[sex])
	return lib


## Poses derivadas de la captura (comer, manejar, nadar, dormir, cargar...): ver PoseBaker.
static func _make_extra(lib: AnimationLibrary, sex: String) -> void:
	var m := _scene("Male_Adult_09" if sex == "m" else "Female_Adult_08").instantiate()
	PoseBaker.extras(lib, m.find_children("*", "Skeleton3D", true, false)[0])
	m.free()


## Si la accion existe; las de PoseMore se hornean la primera vez.
func knows(n: String) -> bool:
	if anim.has_animation(n):
		return true
	if not PoseMore.has(n) and not PoseMove.has(n) and not PoseTrepa.has(n) and not PoseDrama.has(n):
		return false
	_bake(_sex, n)
	return anim.has_animation(n)


static func _bake(sex: String, n: String) -> void:
	var m := _scene("Male_Adult_09" if sex == "m" else "Female_Adult_08").instantiate()
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	if PoseMove.has(n):
		PoseMove.bake(_library(sex), sk, n, sex == "f")
	elif PoseTrepa.has(n):
		PoseTrepa.bake(_library(sex), sk, n)
	elif PoseDrama.has(n):
		PoseDrama.bake(_library(sex), sk, n)
	else:
		PoseMore.bake(_library(sex), sk, n)
	m.free()


## Hornea todo el movimiento de una vez, durante la carga: asi el primer salto no traba.
static func warm(sex: String) -> void:
	for n: String in PoseMove.P.keys() + PoseTrepa.P.keys():
		if not _library(sex).has_animation(n):
			_bake(sex, n)


func apply(l: Dictionary) -> void:
	look = l.duplicate(true)
	l = look
	look["height"] = float(look.get("height", 1.0)) * Look.tall(look)
	prop_id = ""
	for c in get_children():
		remove_child(c)
		c.queue_free()
	hold = null
	rostro = null
	if Look.hero(l) != "":
		_apply_hero(l)
		return
	if Estilo.anime:
		_apply_anime(l)
		return
	var sex: String = l.get("sex", "m")
	var face: String = Look.faces(sex)[clampi(int(l.get("face", 0)), 0, 10)]
	var outfit: String = l.get("outfit", "")
	if outfit == "": outfit = face      # los policias traen solo la ropa anime
	var bi := _info(outfit)
	var hi := _info(face)
	var model := _scene(outfit).instantiate()
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.rotation.y = PI        # los modelos miran a +Z; el juego usa -Z como frente
	add_child(pivot)
	skeleton.owner = null
	skeleton.get_parent().remove_child(skeleton)
	skeleton.name = "Skeleton3D"
	pivot.add_child(skeleton)
	model.free()
	var skin: Color = Look.SKINS[clampi(int(l.get("skin", 1)), 0, Look.SKINS.size() - 1)]
	var hair: Color = Look.HAIRS[clampi(int(l.get("hair", 1)), 0, Look.HAIRS.size() - 1)]
	var body_mat := _material(outfit, "body")
	body_mat.set_shader_parameter("skin_ref", _v(bi.bskin))
	body_mat.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	for part: String in ["top", "bottom", "shoes"]:
		body_mat.set_shader_parameter(part + "_ref", _v(bi[part]))
		var c: String = l.get(part, "")
		body_mat.set_shader_parameter(part, Color(Color(c), 1.0) if c != "" else Color(0, 0, 0, 0))
	var head_mat := _material(face, "head")
	head_mat.set_shader_parameter("head", true)
	head_mat.set_shader_parameter("skin_ref", _v(hi.skin))
	head_mat.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	head_mat.set_shader_parameter("hair_ref", _v(hi.hair))
	head_mat.set_shader_parameter("hair", Vector3(hair.r, hair.g, hair.b))
	var iris: Color = Look.EYES[clampi(int(l.get("eyes", 0)), 0, Look.EYES.size() - 1)]
	head_mat.set_shader_parameter("iris", Vector3(iris.r, iris.g, iris.b))
	head_mat.set_shader_parameter("iris_mix", 0.85)
	head_mat.set_shader_parameter("beard", float(l.get("beard", 0.0)))
	head_mat.set_shader_parameter("brow", float(l.get("brow", 1.0)))
	var hs := int(l.get("hair_style", 0))
	head_mat.set_shader_parameter("bald", {2: 0.62, 3: 1.0}.get(hs, 0.0))
	head_mat.set_shader_parameter("volume", 0.0 if ("cap" in l.get("acc", []) or "beanie" in l.get("acc", [])) else {1: 0.004, 4: 0.026}.get(hs, 0.0))
	head_mat.set_shader_parameter("crest", 0.055 if hs == 5 else 0.0)
	# Cabeza y pelo: otra persona sobre el mismo esqueleto
	for n in skeleton.get_children():
		if n is MeshInstance3D:
			if String(n.name).begins_with("Body"):
				_dress(n, body_mat)
			elif face != outfit:
				skeleton.remove_child(n)
				n.free()
	if face != outfit:
		var hm := _scene(face).instantiate()
		for n in hm.find_children("*", "MeshInstance3D", true, false):
			if not String(n.name).begins_with("Body"):
				n.owner = null
				n.get_parent().remove_child(n)
				skeleton.add_child(n)
				n.skeleton = NodePath("..")
		hm.free()
	for n in skeleton.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("Head"):
			_dress(n, head_mat)
		elif n is MeshInstance3D and String(n.name).begins_with("Hair"):
			if hs in [2, 3, 5, 6] or "beanie" in l.get("acc", []) or "cap" in l.get("acc", []):
				n.visible = false
			else:
				var hm := ShaderMaterial.new()
				hm.shader = preload("res://shaders/person_hair.gdshader")
				hm.set_shader_parameter("albedo_tex", load(DIR + face + "_hair_c.png"))
				hm.set_shader_parameter("hair_ref", _v(hi.hair))
				hm.set_shader_parameter("hair", Vector3(hair.r, hair.g, hair.b))
				n.material_override = hm
				n.visibility_range_end = 26.0
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.layers = 2
	_eye = Vector2(hi.eye_z, hi.eye_y)
	if l.has("kid"):
		_childlike(l)
		sex = "m"
	# El alto de la cadera del cuerpo decide la escala de la captura
	var pi_ := skeleton.find_bone("Bip01 Pelvis")
	var donor: float = 0.0
	_sex = sex
	var lib := _library(sex)
	gait = _gaits[sex]
	donor = {"m": _pelvis("Male_Adult_09"), "f": _pelvis("Female_Adult_08")}[sex]
	skeleton.motion_scale = skeleton.get_bone_global_rest(pi_).origin.y / donor
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	pivot.add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", lib)
	anim.playback_default_blend_time = FADE
	if npc:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for a: String in l.get("acc", []):
		_accessory(a)
	if hs in [6, 7]:
		_accessory("bun" if hs == 6 else "ponytail", Color(hair.linear_to_srgb()))
	# Contextura y altura
	var b := lerpf(0.93, 1.09, float(l.get("build", 0.5)))
	var h := float(l.get("height", 1.0))
	pivot.scale = Vector3(b * h, h, b * h)
	var keep := current
	current = ""
	play(keep if keep != "" else "idle", 1.0, 0.0)


## Chicos: cuerpo vestido del catalogo achicado, con cabeza propia (KidHead). `kid`: 0 = 3 anos, 1 = 12 anos.
func _childlike(l: Dictionary) -> void:
	for n in skeleton.get_children():
		if n is MeshInstance3D and not String(n.name).begins_with("Body"):
			skeleton.remove_child(n)
			n.free()
	var k := clampf(float(l.kid), 0.0, 1.0)
	var b := skeleton.find_bone("Bip01 Head")
	var rest := skeleton.get_bone_global_rest(b)
	kid_head = KidHead.make(l, lerpf(1.42, 1.02, k))
	attach("Bip01 Head").add_child(kid_head)
	kid_head.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY.scaled(kid_head.scale), Vector3(0, rest.origin.y + lerpf(0.175, 0.135, k), rest.origin.z + 0.022))


## Personaje completo: cuerpo unico con zonas de color y una pieza opcional (bolso, espada).
func _apply_hero(l: Dictionary) -> void:
	var id := Look.hero(l)
	var sex: String = Look.HEROES[id].sex
	if not _infos.has("hero_" + id):
		_infos["hero_" + id] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/heroes/%s.json" % id))
		_scenes["hero_" + id] = load("res://assets/heroes/%s.glb" % id)
	var info: Dictionary = _infos["hero_" + id]
	var model: Node = _scenes["hero_" + id].instantiate()
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.rotation.y = PI
	add_child(pivot)
	skeleton.owner = null
	skeleton.get_parent().remove_child(skeleton)
	skeleton.name = "Skeleton3D"
	pivot.add_child(skeleton)
	model.free()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hero.gdshader")
	m.set_shader_parameter("tex", load("res://assets/heroes/%s_c.png" % id))
	for z: Array in [["top", "1"], ["bottom", "2"], ["shoes", "3"], ["hair", "4"]]:
		var c: String = l.get("h_" + z[0], "")
		m.set_shader_parameter(z[0], Color(Color(c), 1.0) if c != "" else Color(0, 0, 0, 0))
		if info.ref.has(z[1]):
			m.set_shader_parameter(z[0] + "_ref", _v(info.ref[z[1]]))
	for n in skeleton.get_children():
		if n is MeshInstance3D:
			_dress(n, m)
	_pieces()
	_eye = Vector2(info.eye_z, info.eye_y)
	_sex = sex
	var lib := _library(sex)
	gait = _gaits[sex]
	skeleton.motion_scale = skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Pelvis")).origin.y / _pelvis("Male_Adult_09" if sex == "m" else "Female_Adult_08")
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	pivot.add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", lib)
	anim.playback_default_blend_time = FADE
	for a: String in l.get("acc", []):
		_accessory(a)
	var h := float(l.get("height", 1.0))
	pivot.scale = Vector3.ONE * h
	var keep := current
	current = ""
	play(keep if keep != "" else "idle", 1.0, 0.0)


## Estilo anime: cuerpo vestido + pelo aparte pegado a la cabeza, sobre el mismo esqueleto y con las mismas animaciones.
const ANIME_DIR := "res://assets/anime/"
static var _hairs: Dictionary = {}


static func _anime_part(n: String) -> Dictionary:
	if not _infos.has("anime_" + n):
		_infos["anime_" + n] = JSON.parse_string(FileAccess.get_file_as_string(ANIME_DIR + (Look.ROPA[n].base if Look.ROPA.has(n) else n) + ".json"))
		_scenes["anime_" + n] = _neutral(load(ANIME_DIR + ("ropa/" if Look.ROPA.has(n) else "") + n + ".glb"))
	return _infos["anime_" + n]


static func _anime_hair(n: String) -> Dictionary:
	if not _hairs.has(n):
		_anime_part("pelo_" + n)
		var root: Node = _scenes["anime_pelo_" + n].instantiate()
		var d := {}
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			d[String(m.name).right(1).to_int()] = m.mesh
		root.free()
		_hairs[n] = d
	return _hairs[n]


## Cambia la cabeza del conjunto por la de `cara`. Devuelve el material de la cabeza; el cuerpo toma el tono de esa piel.
func _otra_cabeza(cuerpo: String, cara: String, m: ShaderMaterial, suya: Dictionary) -> ShaderMaterial:
	var h: ShaderMaterial = m.duplicate()
	h.set_shader_parameter("tex", load(ANIME_DIR + cara + ".png"))
	if suya.has("propio"):
		for z: String in ["skin", "iris", "hair", "shoes", "top", "bottom"]:
			h.set_shader_parameter(z, Color(0, 0, 0, 0))
		m.set_shader_parameter("skin", Color(Color(suya.ref["5"][0], suya.ref["5"][1], suya.ref["5"][2]).linear_to_srgb(), 1.0))
		m.set_shader_parameter("empareja", 1.0)
	if (m.get_shader_parameter("skin_ref") as Vector3).x < 0.8:      # conjunto con medias pintadas: su tono medio no es el de la piel y el cuello saldria naranja
		m.set_shader_parameter("skin_ref", Vector3(0.89, 0.59, 0.46))
	for n in skeleton.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("Body"):
			n.mesh = Cabeza.malla(cuerpo + n.name, n.mesh, skeleton, n.skin, false)
	var otro: Node = _scenes["anime_" + cara].instantiate()
	var sk: Skeleton3D = otro.find_children("*", "Skeleton3D", true, false)[0]
	for n in sk.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("Body"):
			var c := MeshInstance3D.new()
			c.name = String(n.name).replace("Body", "Cabeza")
			c.mesh = Cabeza.malla(cara + n.name, n.mesh, sk, n.skin, true)
			c.skin = Cabeza.por_nombre(sk, n.skin, skeleton)
			skeleton.add_child(c)
			c.skeleton = NodePath("..")
			c.set_meta("cabeza", h)
	_eye.x += skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Head")).origin.y - sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).origin.y
	otro.free()
	return h


const PELO_DE := {"akai": "f_akai", "hoshi": "f_hoshi", "ren": "m_ren"}      # en su propia cabeza calza justo
const HOLGURA := {"akai": 1.075, "hoshi": 1.075, "rodetes": 1.045, "corto_c": 1.09, "lacio": 1.065, "largo_a": 1.09, "largo_b": 1.125, "f_miko": 1.10, "f_rosa": 1.02, "f_blusa": 1.01}      # peinados que dejaban ver la coronilla y cuerpos de cabeza mas grande (medido cuero cabelludo contra pelo en las 420 combinaciones)
func _apply_anime(l: Dictionary) -> void:
	var a := Look.anime(l)
	var info := _anime_part(a.body)
	var suya := _anime_part(a.cara) if a.get("cara", "") != "" else info      # datos de la cabeza que se ve
	var sex: String = l.get("sex", "m")
	var model: Node = _scenes["anime_" + a.body].instantiate()
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.rotation.y = PI
	add_child(pivot)
	skeleton.owner = null
	skeleton.get_parent().remove_child(skeleton)
	skeleton.name = "Skeleton3D"
	pivot.add_child(skeleton)
	model.free()
	var hi := clampi(int(l.get("hair", 1)), 0, Look.HAIRS.size() - 1)
	var hc: Color = Look.ANIME_HAIRS[hi] if hi < Look.ANIME_HAIRS.size() else Look.HAIRS[hi]
	var iris: Color = Look.EYES[clampi(int(l.get("eyes", 0)), 0, Look.EYES.size() - 1)]
	var col := {"skin": Look.ANIME_SKINS[clampi(int(l.get("skin", 1)), 0, Look.ANIME_SKINS.size() - 1)], "hair": hc, "iris": iris * 1.4}
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/person_anime.gdshader")
	m.set_shader_parameter("tex", load(ANIME_DIR + (a.tex if a.get("tex", "") != "" else Look.ROPA[a.body].base if Look.ROPA.has(a.body) else a.body) + ".png"))
	for z: Array in [["top", "1"], ["bottom", "2"], ["shoes", "3"], ["skin", "5"], ["iris", "7"]]:
		if info.ref.has(z[1]):
			m.set_shader_parameter(z[0] + "_ref", _v(info.ref[z[1]]))
		var c: String = l.get(z[0], "") if not col.has(z[0]) else ""
		if c == "" and z[0] == "top":      # sin color elegido: el de fabrica de cada atuendo guardado
			c = Look.anime_top(l)
		m.set_shader_parameter(z[0], Color((col[z[0]] as Color).linear_to_srgb(), 1.0) if col.has(z[0]) else Color(Color(c), 1.0) if c != "" else Color(0, 0, 0, 0))
	m.set_shader_parameter("hair", Color(hc.linear_to_srgb(), 1.0))
	if info.has("propio"):      # modelo con sus propios colores: no se tiñe nada
		for z: String in ["skin", "iris", "hair", "shoes"]:
			m.set_shader_parameter(z, Color(0, 0, 0, 0))
	m.set_shader_parameter("semilla", randf())
	_face = m
	_eye = Vector2(suya.eye_z, suya.eye_y)
	if a.get("cara", "") != "":
		_face = _otra_cabeza(a.body, a.cara, m, suya)
	var ink := _outline()
	var prendas: Array[GeometryInstance3D] = []
	var viva: bool = not npc and not Look.ROPA.has(a.body) and Prenda.enciende(m, a.body)      # la tela de fabrica, suelta
	if viva and ink:
		ink = ink.duplicate()
		Prenda.enciende(ink, a.body)
	var pm: ShaderMaterial = Prenda.material(a.body, String(l.get("top", ""))) if Look.ROPA.has(a.body) else null
	for n in skeleton.get_children():
		if n is MeshInstance3D:
			var p := String(n.name).begins_with("Ropa")
			_dress(n, pm if p else n.get_meta("cabeza", m))
			if p or viva and String(n.name).begins_with("Body"):
				prendas.append(n)
			if ink and not p and String(n.name).ends_with("LOD0"):
				n.material_overlay = ink
	if not prendas.is_empty() and not npc:
		Prenda.en.call_deferred(self, a.body, prendas)
	var abre: float = Look.ROPA.get(a.body, {}).get("separa", 14.0 if not npc and a.body in Look.ANIME_FALDA else 0.0)
	if abre > 0.0 or not npc and Look.PROPIOS.has(a.body):
		var br := Separa.new()
		br.human = self
		br.grados = abre
		br.muslo = {"m_ren": 0.125, "f_hoshi": 0.150}.get(a.body, 0.0)
		br.cierra = Look.ROPA.get(a.body, {}).get("cierra", 0.0)
		skeleton.add_child(br)
	if not npc:
		Dedos.en(self)
	_sex = sex
	var bald: bool = int(l.get("hair_style", 0)) == 3 and not l.has("kid")
	if not bald:
		var hm := ShaderMaterial.new()
		hm.shader = m.shader
		hm.set_shader_parameter("pelo", true)
		hm.set_shader_parameter("tex", load(ANIME_DIR + "pelo_" + a.hair + ".png"))
		hm.set_shader_parameter("hair", Color(hc.linear_to_srgb(), 1.0))
		if String(l.get("mechon", "")) != "":
			hm.set_shader_parameter("mechon", Color(Color(String(l.mechon)), 1.0))
			hm.set_shader_parameter("mecha", int(l.get("mecha", 1)))
		var parts := _anime_hair(a.hair)
		hm.set_shader_parameter("hair_ref", _v(_infos["anime_pelo_" + a.hair].ref))
		if _infos["anime_pelo_" + a.hair].has("propio"):
			hm.set_shader_parameter("hair", Color(0, 0, 0, 0))
		if _infos["anime_pelo_" + a.hair].has("laca"):
			hm.set_shader_parameter("laca", Color(_v(_infos["anime_pelo_" + a.hair].laca).x, _v(_infos["anime_pelo_" + a.hair].laca).y, _v(_infos["anime_pelo_" + a.hair].laca).z, 1.0))
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Head"))
		var att := attach("Bip01 Head")
		for k: int in parts:
			var n := MeshInstance3D.new()
			n.name = "Hair_LOD%d" % k
			n.mesh = parts[k]
			n.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(suya.k) * (1.0 if PELO_DE.get(a.hair, "-") == (a.cara if a.get("cara", "") != "" else Look.ROPA[a.body].base if Look.ROPA.has(a.body) else a.body) else HOLGURA.get(a.hair, 1.0)) * (HOLGURA.get(a.body, 1.0) if suya == info else 1.0)), rest.origin)
			att.add_child(n)
			_dress(n, hm)
			if ink and k == 0:
				n.material_overlay = ink
			if k == 0:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _infos["anime_pelo_" + a.hair].has("cadenas") and not npc:
			Melena.en(self, att, _infos["anime_pelo_" + a.hair].cadenas, _infos["anime_pelo_" + a.hair].get("cortas", 0.0))
	var lib := _library(sex)
	gait = _gaits[sex]
	skeleton.motion_scale = skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Pelvis")).origin.y / _pelvis("Male_Adult_09" if sex == "m" else "Female_Adult_08")
	anim = AnimationPlayer.new()
	anim.name = "Anim"
	pivot.add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", lib)
	anim.playback_default_blend_time = FADE
	if npc:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for q: String in l.get("acc", []):
		_accessory(q)
	if l.has("kid"):      # cabeza mas grande para el cuerpo: proporcion de chico
		var k := clampf(float(l.kid), 0.0, 1.0)
		skeleton.set_bone_pose_scale(skeleton.find_bone("Bip01 Head"), Vector3.ONE * lerpf(1.42, 1.08, k))
	elif Look.years(l) < 18:
		skeleton.set_bone_pose_scale(skeleton.find_bone("Bip01 Head"), Vector3.ONE * lerpf(1.16, 1.03, (Look.years(l) - 12) / 5.0))
	elif Look.years(l) > 55:      # canas de a poco
		var gray := clampf((Look.years(l) - 55) / 20.0, 0.0, 0.85)
		hc = hc.lerp(Color(0.62, 0.63, 0.66), gray)
		m.set_shader_parameter("hair", Color(hc.linear_to_srgb(), 1.0))
		for n in skeleton.find_children("Hair_LOD*", "MeshInstance3D", true, false):
			n.material_override.set_shader_parameter("hair", Color(hc.linear_to_srgb(), 1.0))
	var b := lerpf(0.96, 1.05, float(l.get("build", 0.5)))
	var h := float(l.get("height", 1.0))
	pivot.scale = Vector3(b * h, h, b * h)
	var keep := current
	current = ""
	_pollera = 1 if Vuelo.es_pollera(a.body) else 0
	Vuelo.brisa(self)
	play(keep if keep != "" else "idle", 1.0, 0.0)


var _pollera := 0               ## 1 suelta, -1 apoyada (sentada), 0 no lleva
var _face: ShaderMaterial
var rostro: Rostro              ## cara con gestos; solo la tiene quien se ve de cerca (Rostro.en)
var actua: Actua                  ## coreografias de gestos (Actua), si alguna vez actuo
## Parpadea solo; dormido los deja cerrados.
func shut_eyes(on: bool) -> void:
	if kid_head:
		kid_head.eyes_closed = on
	elif _face:
		_face.set_shader_parameter("dormido", on)
		if is_instance_valid(rostro):
			rostro.dormido = on


## Los ojos se encienden con el color del poder (`c.a` cuanto).
func eyes_lit(c: Color) -> void:
	if _face:
		_face.set_shader_parameter("brillo", c)
		if is_instance_valid(rostro):
			rostro._mat.set_shader_parameter("brillo", c)


## Linea de contorno, compartida: solo en calidad Alta o Ultra (duplica el dibujo de los que estan cerca).
static var _ink: ShaderMaterial
## La camara esta en sus ojos: la piel que va debajo de la ropa no se dibuja (del medio del muslo para atras). Solo quien lleva la ropa aparte.
## `muslo`: de la cadera a la rodilla, en las medidas del esqueleto; cero la vuelve a mostrar.
func desde_sus_ojos(cadera: Vector3, muslo: Vector3) -> void:
	if prenda == null: return
	var largo := muslo.length()
	for n in skeleton.get_children():
		if n is MeshInstance3D and String(n.name).begins_with("Body"):
			var m := n.material_override as ShaderMaterial
			if m == null: continue
			m.set_shader_parameter("tapado_en", cadera)
			m.set_shader_parameter("tapado", Vector4(muslo.x / largo, muslo.y / largo, muslo.z / largo, largo * 0.73) if largo > 0.01 else Vector4.ZERO)
			if largo > 0.01 and n.material_overlay:
				n.set_meta("borde", n.material_overlay)
				n.material_overlay = null
			elif largo <= 0.01 and n.has_meta("borde"): n.material_overlay = n.get_meta("borde")


static func _outline() -> ShaderMaterial:
	if GraphicsSettings.level < 2:
		return null
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = preload("res://shaders/contorno.gdshader")
	return _ink


## Muestra las piezas que lleva puestas. El baston se guarda al sentarse, acostarse, manejar o nadar: atravesaria el asiento.
func _pieces() -> void:
	var home := Look.wears(look, "h_home")
	var stow: bool = Look.HEROES.get(look.get("hero", ""), {}).has("cape") and (current.begins_with("sit") or current in ["drive", "ride", "sleep", "swim", "tread", "down", "eat", "sip", "press_up"])
	for n in skeleton.get_children():
		if n is MeshInstance3D:
			match String(n.name).get_slice("_", 0):
				"Extra": n.visible = Look.wears(look, "h_extra") and not home and not stow
				"Cape": n.visible = Look.wears(look, "h_cape") and not home
				"Dress": n.visible = not home
				"Home": n.visible = home


static var _pelvis_cache: Dictionary = {}
static func _pelvis(n: String) -> float:
	if not _pelvis_cache.has(n):
		var m := _scene(n).instantiate()
		var s: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		_pelvis_cache[n] = s.get_bone_global_rest(s.find_bone("Bip01 Pelvis")).origin.y
		m.free()
	return _pelvis_cache[n]


static func _v(a: Array) -> Vector3:
	return Vector3(maxf(a[0], 0.004), maxf(a[1], 0.004), maxf(a[2], 0.004))


func _material(who: String, part: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/person.gdshader")
	var p := DIR + who + "_" + part
	m.set_shader_parameter("albedo_tex", load(p + "_c.jpg"))
	m.set_shader_parameter("mask_tex", load(p + "_m.png"))
	if ResourceLoader.exists(p + "_n.png"):
		m.set_shader_parameter("normal_tex", load(p + "_n.png"))
	m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	return m


func _dress(n: MeshInstance3D, m: Material) -> void:
	n.material_override = m
	n.layers = 2
	var far := String(n.name).ends_with("LOD1")
	n.visibility_range_begin = LOD1 if far else 0.0
	n.visibility_range_end = (FAR if npc else 400.0) if far else LOD1 + 0.35      # se pisan un poco: si no, justo en el limite no se ve ninguno
	n.extra_cull_margin = 0.5


## Accesorio modelado en el espacio de la cabeza/torso (metros); queda pegado al hueso.
const ANIME_ACC := {"cap": [Vector3(1.42, 0.98, 1.42), Vector3(0, 0.029, -0.018)], "beanie": [Vector3(1.40, 1.0, 1.41), Vector3(0, 0.026, -0.002)], "headphones": [Vector3(1.30, 1.12, 1.2), Vector3(0, 0.0, 0.0)], "visor": [Vector3(1.12, 1.05, 1.08), Vector3(0, 0, -0.006)],
	"backpack": [Vector3(0.74, 0.88, 0.82), Vector3(0, 0, 0.0)]}
static var _hilo: StandardMaterial3D
const PUNO_LARGO := ["f_blanco", "f_urbana", "f_buzo", "m_urbano", "m_buzo", "f_tejido"]      ## la manga tapa la muneca
## El pelo por encima del borde de la gorra no se dibuja.
func _bajo_gorro(g: MeshInstance3D) -> void:
	var b := g.mesh.get_aabb()
	var borde := (g.transform * Vector3(0, b.position.y + b.size.y * BORDE[0 if b.size.z > b.size.x * 1.15 else 1], 0))
	for n: Node in skeleton.find_children("Hair_LOD*", "MeshInstance3D", true, false):
		var p: MeshInstance3D = n
		if p.material_override is ShaderMaterial:
			p.material_override.set_shader_parameter("gorro", (p.transform.affine_inverse() * borde).y)
			if b.size.z > b.size.x * 1.15:      # adelante corta mas abajo: la visera baja
				p.material_override.set_shader_parameter("visera", (p.transform.affine_inverse() * (g.transform * Vector3(0, 0, 0.0))).z)
			p.material_overlay = null


const BORDE := [0.22, 0.12]      ## gorra, gorro: a que parte de su alto queda el borde
func _accessory(id: String, tint := Color(0, 0, 0, 0)) -> void:
	if _acc.is_empty():
		var root := (load("res://assets/models/accessories.glb") as PackedScene).instantiate() if ResourceLoader.exists("res://assets/models/accessories.glb") else null
		_acc["_"] = null
		if root:
			for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				_acc[String(n.name)] = n.mesh
			root.free()
	if id == "hilo" and not _acc.has(id):      # el hilo rojo de la muneca, con su monito
		var st := SurfaceTool.new()
		var to := TorusMesh.new()
		to.inner_radius = 0.0225
		to.outer_radius = 0.0262
		to.rings = 20
		to.ring_segments = 5
		st.append_from(to, 0, Transform3D.IDENTITY)
		for q: Array in [[Vector3(0, 0, 0.026), 0.5], [Vector3(0, 0, 0.026), -0.5]]:
			var bo := TorusMesh.new()
			bo.inner_radius = 0.0030
			bo.outer_radius = 0.0056
			bo.rings = 10
			bo.ring_segments = 4
			st.append_from(bo, 0, Transform3D(Basis(Vector3.BACK, q[1]).scaled(Vector3(1.6, 1, 1)) * Basis(Vector3.RIGHT, PI / 2), q[0] + Vector3(signf(q[1]) * 0.007, 0, 0.002)))
		_acc[id] = st.commit()
	if id == "corbata" and not _acc.has(id):      # nudo y pala siguiendo el pecho del cuerpo de cardigan, apenas torcida
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var q := [[1.418, 0.075, 0.013], [1.402, 0.090, 0.017], [1.378, 0.103, 0.011], [1.32, 0.124, 0.018], [1.26, 0.127, 0.023], [1.20, 0.126, 0.027], [1.14, 0.125, 0.030], [1.11, 0.126, 0.0]]
		for i in q.size() - 1:
			var a: Array = q[i]
			var b: Array = q[i + 1]
			var l := [Vector3(-a[2], a[0], a[1] - 0.004), Vector3(0, a[0], a[1] + 0.003), Vector3(a[2], a[0], a[1] - 0.004), Vector3(-b[2], b[0], b[1] - 0.004), Vector3(0, b[0], b[1] + 0.003), Vector3(b[2], b[0], b[1] - 0.004)]
			for t: int in [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4]:
				st.set_normal((Vector3(l[t].x * 14.0, 0.05, 1)).normalized())
				st.add_vertex(l[t])
		_acc[id] = st.commit()
	if id == "hebilla" and not _acc.has(id):      # la X roja del pelo de Akari
		var st := SurfaceTool.new()
		var bo := BoxMesh.new()
		bo.size = Vector3(0.0082, 0.041, 0.005)
		for g: float in [0.75, -0.75]:
			st.append_from(bo, 0, Transform3D(Basis(Vector3.UP, 0.85) * Basis(Vector3.BACK, g), Vector3.ZERO))
		_acc[id] = st.commit()
	if id == "gargantilla" and not _acc.has(id):      # cinta negra con hebilla y estrella
		var st := SurfaceTool.new()
		var to := TorusMesh.new()
		to.inner_radius = 0.0325
		to.outer_radius = 0.0365
		to.rings = 24
		to.ring_segments = 6
		st.append_from(to, 0, Transform3D(Basis.from_scale(Vector3(1.0, 2.6, 1.12)), Vector3.ZERO))
		_acc[id] = st.commit()
	if not _acc.has(id):
		return
	var bone := "Bip01 Head"
	var at := Vector3(0, _eye.x, -_eye.y)
	match id:
		"backpack":
			bone = "Bip01 Spine2"
			var b := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin
			at = Vector3(0, b.y, b.z)
		"corbata":
			bone = "Bip01 Spine2"
			at = Vector3.ZERO
		"gargantilla":
			bone = "Bip01 Neck"
			at = Vector3(0, 1.329, -0.0295)
		"watch", "hilo":
			bone = "Bip01 L Forearm"
			at = skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 L Hand")).origin
	var att := attach(bone)
	var mi := Mochila.new() if id == "backpack" else MeshInstance3D.new()
	mi.mesh = _acc[id]
	mi.layers = 2
	mi.visibility_range_end = 40.0
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var basis_at := Basis.IDENTITY
	if id in ["watch", "hilo"]:
		var d := (at - skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 L Forearm")).origin).normalized()
		basis_at = Basis(Quaternion(Vector3.UP, d))
		at -= d * 0.035
		if id == "hilo" and look.get("a_body", "") in PUNO_LARGO:      # con puños largos va atado por encima de la manga: si no, no se ve nunca
			at += d * 0.010
			basis_at = basis_at * Basis.from_scale(Vector3(1.45, 2.4, 1.45))
	if Estilo.anime and Look.hero(look) == "":      # cabezas mas grandes, con mas pelo, y hombros angostos
		var k: Array = ANIME_ACC.get(id, [Vector3.ONE, Vector3.ZERO])
		basis_at = basis_at.scaled(k[0])
		if id in ["cap", "beanie"]:      # hay cabezas mas altas
			var i: Dictionary = _infos.get("anime_" + String(look.get("a_cara", look.get("a_body", ""))), {})
			if i.has("top"):
				basis_at = basis_at.scaled(Vector3(1, clampf((float(i.top) - float(i.eye_z)) / 0.139, 1.0, 1.2), 1))
		at += k[1]
	if id == "hebilla":      # apoyada sobre el pelo largo, que crece con la cabeza de cada cuerpo
		var k: float = float(_infos.get("anime_" + String(look.get("a_cara", look.get("a_body", ""))), {}).get("k", 0.96))
		at = rest.origin + Vector3(0.080, 1.490 - rest.origin.y, 0.066 - rest.origin.z) * (k / 0.96)
		if look.get("a_hair", "") == "akai":      # peinado mas pegado a la cabeza
			at += Vector3(-0.004, 0.0, -0.016)
	mi.transform = rest.affine_inverse() * Transform3D(basis_at, at)
	if id in ["cap", "beanie"] and Estilo.anime: _bajo_gorro(mi)
	if mi is Mochila: mi.colgar(mi.transform)
	att.add_child(mi)
	if id in ["hebilla", "gargantilla"]:
		var c := StandardMaterial3D.new()
		c.albedo_color = Color("b01c2c") if id == "hebilla" else Color("18171b")
		c.roughness = 0.6
		mi.material_override = c
		return
	if id == "corbata":
		var c := StandardMaterial3D.new()
		c.albedo_color = Color("24406e")
		c.roughness = 1.0
		c.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = c
		return
	if id == "hilo":
		mi.name = "Hilo"
		if _hilo == null:
			_hilo = StandardMaterial3D.new()
			_hilo.albedo_color = Color("c8141e")
			_hilo.emission_enabled = true
			_hilo.emission = Color(0.30, 0.0, 0.01)
			_hilo.roughness = 1.0
		mi.material_override = _hilo
		return
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, WorldMaterials.for_slot(mi.mesh.surface_get_material(s), tint))


## Casco de moto pegado a la cabeza: calota, mentonera y visor.
static var _helm: Dictionary = {}
func wear_helmet(col: Color) -> void:
	var key := col.to_html(false)
	if not _helm.has(key):
		var g := MeshBuffer.new()
		var d := MeshBuffer.new()
		const N := 18
		const M := 11
		for part in 2:      # 0 calota, 1 visor
			var b: MeshBuffer = d if part else g
			var base := b.v.size()
			for j in M + 1:
				for i in N + 1:
					var a := TAU * i / N
					var e := lerpf(-0.95, PI * 0.5, float(j) / M) if part == 0 else lerpf(-0.22, 0.42, float(j) / M)
					if part:
						a = lerpf(-1.15, 1.15, float(i) / N) + PI * 0.5
					var r := Vector3(0.143, 0.158, 0.168) * (1.012 if part else 1.0)
					var n := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
					var chin := maxf(0.0, n.z) * maxf(0.0, -n.y) * 0.05      # la mentonera sale hacia adelante
					b.vert(n * r + Vector3(0, 0, chin), n, Vector2(float(i) / N, float(j) / M), Color(0.012, 0.014, 0.018) if part else (col if absf(n.x) > 0.16 or n.y < 0.2 else col.lerp(Color(0.85, 0.85, 0.85), 0.8)))
			for j in M:
				for i in N:
					var p := base + j * (N + 1) + i
					b.quad(p + 1, p, p + N + 1, p + N + 2)
		_helm[key] = Models.mesh_from({WorldMaterials.get_role("gloss"): g, WorldMaterials.get_role("glassdark"): d})
	var mi := MeshInstance3D.new()
	mi.mesh = _helm[key]
	mi.layers = 2
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("Bip01 Head"))
	mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, _eye.x + 0.035, -_eye.y - 0.085))
	attach("Bip01 Head").add_child(mi)
	_casco = mi


var _casco: MeshInstance3D
## Desde los propios ojos el casco no se ve por adentro.
func casco_visible(si: bool) -> void:
	if is_instance_valid(_casco): _casco.visible = si


func attach(bone: String) -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # sigue la pose del hueso tal cual; interpolado quedaba flotando atras
	skeleton.add_child(att)
	att.bone_name = bone
	return att


## Objeto en la mano derecha (comida, herramientas, paquetes).
func hold_mesh(mesh: Mesh, offset := Transform3D.IDENTITY) -> void:
	drop_mesh()
	if mesh == null:
		return
	var a := attach("Bip01 R Hand")
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.layers = 2
	mi.transform = offset
	a.add_child(mi)
	for s in mesh.get_surface_count():
		mi.set_surface_override_material(s, WorldMaterials.for_slot(mesh.surface_get_material(s)))
	hold = a


## Objeto de accion (ver HandProp). Vacio lo suelta.
func prop(n: String) -> void:
	if n == prop_id:
		return
	if is_instance_valid(_prop):
		_prop.queue_free()
	_prop = null
	prop_id = n if HandProp.has(n) else ""
	if prop_id != "":
		_prop = HandProp.on(self, prop_id)


func drop_mesh() -> void:
	if hold:
		hold.queue_free()
		hold = null


func play(n: String, speed := 1.0, fade := FADE) -> void:
	anim.speed_scale = speed
	if n == current and (anim.is_playing() or anim.get_animation(n).loop_mode == Animation.LOOP_NONE):
		return
	if not knows(n):
		n = "idle"
	current = n
	anim.play(n, fade)
	if _face:
		_face.set_shader_parameter("dormido", n == "sleep")
		if is_instance_valid(rostro):
			rostro.dormido = n == "sleep"
		if _pollera != 0 and (Vuelo.sentado(self) != (_pollera < 0)):
			_pollera = -_pollera
			Vuelo.brisa(self)
	if Look.HEROES.get(look.get("hero", ""), {}).has("cape"):
		_pieces()


## Que pierna va adelante ahora: true = la izquierda.
func lead() -> bool:
	var f := func(b: String) -> float: return -to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Bip01 " + b)).origin).z
	return f.call("L Foot") > f.call("R Foot")


## Lleva el ciclo de la marcha al momento en que apoya esa pierna.
func pisa(izquierda: bool) -> void:
	if current in PISAN:
		anim.seek(anim.get_animation(current).length * (0.94 if izquierda else 0.44), true)


## Cuanto se abre hacia el costado la mano que va tomada: con la del otro da la distancia justa para que se toquen.
func hand_out() -> float:
	var x := absf(to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Bip01 %s Hand" % ("R" if hand == "R" else "L"))).origin).x)
	return clampf(x, 0.10, 0.34)


## Elige el ciclo por velocidad y lo sincroniza con el avance real.
func locomote(v: float, crouched := false, loaded := false) -> void:
	var h := float(look.get("height", 1.0))
	if loaded:
		play("lift" if v < 0.12 else "lift_walk", 1.0 if v < 0.12 else v / gait.walk / h)
		return
	if carry and v < 1.75:
		play("cradle" if v < 0.12 else "cradle_walk", 1.0 if v < 0.12 else v / gait.walk / h)
		return
	if hand != "" and v < 4.0 and not crouched:      # hasta 4: el que se atrasa apura el paso sin soltar la mano
		play("idle_" + hand if v < 0.12 else "walk_" + hand, 1.0 if v < 0.12 else minf(v / gait.walk / h, 2.0))
	elif v < 0.12:
		play("u_crouch" if crouched else "idle")
	elif crouched:
		play("u_crouch_walk", v / gait.u_crouch_walk / h)
	elif v < 0.85:
		play("stroll", v / gait.stroll / h)
	elif _propia():      # hechas a la medida: el ritmo natural ya es el del juego
		var k := "n_walk" if v < 2.3 else ("n_jog" if v < 5.6 else "n_sprint")
		play(k, v / gait[k] / h)
	elif v < 2.3:
		var k := "u_walk_f" if _sex == "f" else "u_walk"
		play(k, v / gait[k] / h)
	elif v < 5.6:
		play("u_jog", v / gait.u_jog / h * JOG)
	else:
		play("u_sprint", v / gait.u_sprint / h * JOG)


## Caminata y corrida nuevas (tools/anim/marcha.gd): por ahora las usa Akari, que tiene la tela calculada sobre ellas.
func _propia() -> bool: return look.get("a_body", "") == "f_tejido"


const PISAN := ["u_walk", "u_walk_f", "u_jog", "u_sprint", "n_walk", "n_jog", "n_sprint"]
const JOG := 1.14      # cadencia un poco mas viva que la medida: se lee mejor y casi no patina
## En la carrera y la caminata nuevas el pie toca el piso al empezar y a la mitad del ciclo.
func step_phase() -> float:
	return fposmod(anim.current_animation_position / anim.current_animation_length * 2.0 + 0.12, 2.0) if anim.is_playing() and (current in PISAN or current == "u_crouch_walk") else -1.0


func set_shadow(on: bool) -> void:
	for n in skeleton.get_children():
		if n is MeshInstance3D and not String(n.name).begins_with("Hair"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A que alto queda un hueso al empezar una animacion, en metros desde el origen de la persona. Los cuerpos no son todos iguales: con esto se los sienta a la altura que va.
func alto_hueso(cual: String, hueso: String) -> float:
	if skeleton == null or not knows(cual): return 0.0
	var a := anim.get_animation(cual)
	var i := skeleton.find_bone("Bip01 " + hueso)
	var t := Transform3D.IDENTITY
	while i >= 0:
		var b := skeleton.get_bone_rest(i)
		for k in a.get_track_count():
			if a.track_get_path(k).get_concatenated_subnames() != skeleton.get_bone_name(i): continue
			if a.track_get_type(k) == Animation.TYPE_POSITION_3D: b.origin = a.position_track_interpolate(k, 0.0) * skeleton.motion_scale
			elif a.track_get_type(k) == Animation.TYPE_ROTATION_3D: b.basis = Basis(a.rotation_track_interpolate(k, 0.0)).scaled_local(b.basis.get_scale())
		t = b * t
		i = skeleton.get_bone_parent(i)
	var n: Node = skeleton
	while n != self and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t.origin.y


## Quien maneja acusa el choque: el cuerpo sigue por inercia, primero el pecho y despues la cabeza (idea del PR 12).
class ReaccionChoque extends SkeletonModifier3D:
	var impulso := Vector2.ZERO
	var tiempo := 0.0

	func _process_modification_with_delta(dt: float) -> void:
		tiempo += dt
		if tiempo > 0.68:
			active = false
			return
		var sk := get_skeleton()
		if sk == null: return
		for parte: String in ["Spine", "Spine1", "Neck"]:
			var i := sk.find_bone("Bip01 " + parte)
			if i < 0: continue
			var cuello := parte == "Neck"
			var t := maxf(0.0, tiempo - (0.038 if cuello else 0.0))
			var pulso := sin(14.0 * t) * exp(-6.8 * t) * (0.36 if cuello else 0.23)
			var pose := sk.get_bone_global_pose(i)
			pose.basis = Basis.from_euler(Vector3(impulso.x, 0, impulso.y) * pulso) * pose.basis
			sk.set_bone_global_pose(i, pose)


func impacto(normal: Vector3, velocidad: float) -> void:
	if skeleton == null or velocidad < 3.0 or current not in ["drive", "ride"]: return
	var local := global_basis.orthonormalized().inverse() * normal
	var golpe := Vector2(local.z, -local.x).limit_length() * smoothstep(2.0, 12.0, velocidad)
	var r := skeleton.get_node_or_null("ReaccionChoque") as ReaccionChoque
	if r == null:
		r = ReaccionChoque.new()
		r.name = "ReaccionChoque"
		skeleton.add_child(r)
		skeleton.move_child(r, 0)      # antes que las manos: siguen agarradas al volante
	elif r.active and r.tiempo < 0.12 and r.impulso.length_squared() >= golpe.length_squared():
		return
	r.impulso = golpe
	r.tiempo = 0.0
	r.active = true


## Al tropezar el torso se va para adelante, la cabeza se levanta para mirar y los brazos salen a buscar el equilibrio. `u`: 0 a 1.
class Tropezon extends SkeletonModifier3D:
	var u := 0.0
	var lado := 1.0

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or u <= 0.0 or u >= 1.0: return
		var k := sin(PI * pow(u, 0.5))
		for q: Array in [["Spine", Vector3(0.20, 0, 0)], ["Spine1", Vector3(0.18, 0.12 * lado, 0.10 * lado)], ["Head", Vector3(-0.34, 0, 0)], ["L UpperArm", Vector3(-0.55, 0, 0.95 + 0.35 * lado)], ["R UpperArm", Vector3(-0.55, 0, -0.95 + 0.35 * lado)]]:
			var i := sk.find_bone("Bip01 " + q[0])
			if i < 0: continue
			var t := sk.get_bone_global_pose(i)
			t.basis = Basis.from_euler((q[1] as Vector3) * k) * t.basis
			sk.set_bone_global_pose(i, t)


func tropezon(u: float, lado: float) -> void:
	if skeleton == null: return
	var r := skeleton.get_node_or_null("Tropezon") as Tropezon
	if r == null:
		if u >= 1.0: return
		r = Tropezon.new()
		r.name = "Tropezon"
		skeleton.add_child(r)
		skeleton.move_child(r, 0)
	r.u = u
	r.lado = lado
	r.active = u < 1.0
