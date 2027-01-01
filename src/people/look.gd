class_name Look
extends RefCounted
## Catalogo de apariencia. Un aspecto es un Dictionary serializable (se guarda tal cual en la partida).

const FACES_M := ["Male_Adult_01", "Male_Adult_04", "Male_Adult_06", "Male_Adult_08", "Male_Adult_09", "Male_Adult_12", "Male_Adult_17", "Business_Male_01", "Construction_Male_02", "Sports_Male_04", "Medical_Male_03"]
const FACES_F := ["Female_Adult_01", "Female_Adult_07", "Female_Adult_08", "Female_Adult_09", "Female_Adult_13", "Female_Adult_15", "Female_Adult_17", "Business_Female_01", "Female_Party_02", "Sports_Female_02", "Medical_Female_02"]
## Tonos en espacio lineal
const SKINS := [Color(0.72, 0.42, 0.29), Color(0.62, 0.33, 0.21), Color(0.54, 0.27, 0.16), Color(0.43, 0.20, 0.105), Color(0.31, 0.135, 0.065), Color(0.20, 0.083, 0.040), Color(0.12, 0.048, 0.024)]
const HAIRS := [Color(0.008, 0.007, 0.007), Color(0.030, 0.014, 0.008), Color(0.075, 0.032, 0.014), Color(0.17, 0.080, 0.030), Color(0.48, 0.30, 0.13), Color(0.62, 0.55, 0.42), Color(0.23, 0.045, 0.012), Color(0.28, 0.28, 0.29), Color(0.55, 0.02, 0.20), Color(0.02, 0.28, 0.50), Color(0.20, 0.05, 0.45), Color(0.02, 0.38, 0.20),
	Color(0.80, 0.34, 0.45), Color(0.28, 0.58, 0.85), Color(0.86, 0.87, 0.93), Color(0.48, 0.36, 0.80), Color(0.18, 0.62, 0.50), Color(0.55, 0.025, 0.025), Color(0.92, 0.47, 0.27)]
const EYES := [Color(0.10, 0.045, 0.018), Color(0.23, 0.12, 0.04), Color(0.12, 0.26, 0.48), Color(0.10, 0.28, 0.12), Color(0.26, 0.30, 0.33), Color(0.55, 0.30, 0.03), Color(0.0, 0.62, 0.60), Color(0.60, 0.02, 0.20), Color(0.30, 0.12, 0.62), Color(0.55, 0.035, 0.03), Color(0.72, 0.20, 0.36), Color(0.20, 0.55, 0.62), Color(0.72, 0.42, 0.05), Color(0.27, 0.05, 0.05)]
const HAIR_STYLES := ["Natural", "Corto", "Rapado", "Calvo", "Con volumen", "Cresta", "Rodete", "Coleta"]
const FACE_NAMES := ["Rasgos 1", "Rasgos 2", "Rasgos 3", "Rasgos 4", "Rasgos 5", "Rasgos 6", "Rasgos 7", "Rasgos 8", "Rasgos 9", "Rasgos 10", "Rasgos 11"]


## Personajes completos (modelos externos sobre el mismo esqueleto): ver assets/heroes y docs/IMPORTAR_MODELOS.md
const HEROES := {
	"scarlet": {"name": "Scarlet", "sex": "f", "zones": {"top": "Campera y top", "bottom": "Medias y short", "shoes": "Zapatillas", "hair": "Pelo"}, "extra": "", "adult": true},
	"casual": {"name": "Mía", "sex": "f", "zones": {"top": "Remera", "bottom": "Short", "shoes": "Zapatillas", "hair": "Pelo"}, "extra": "", "adult": true},
	"gura": {"name": "Gura", "sex": "f", "zones": {"top": "Vestido", "hair": "Pelo"}, "extra": "Bolso", "adult": false},
	"toji": {"name": "Toji", "sex": "m", "zones": {"top": "Remera", "bottom": "Pantalón", "shoes": "Calzado", "hair": "Pelo"}, "extra": "Espada", "adult": true},
	"frieren": {"name": "Frieren", "sex": "f", "zones": {"top": "Vestido y capa", "bottom": "Calzas", "shoes": "Botas", "hair": "Pelo"}, "extra": "Bastón", "cape": "Capa", "home": "Pijama", "adult": true},
}


## Estilo anime: el mismo aspecto guardado se viste con los cuerpos y pelos de assets/anime (tools/build_vroid.py).
const ANIME_F := ["f_uni", "f_verde", "f_rosa", "f_blanco", "f_buzo", "f_colegio", "f_blusa", "f_yukata", "f_capa", "f_urbana", "f_marina", "f_noche", "f_miko"]
const ANIME_M := ["m_buzo", "m_uni", "m_colegio", "m_cardigan", "m_yukata", "m_abrigo", "m_urbano"]
const ANIME_BODY_NAMES := {"f_uni": "Uniforme", "f_verde": "Conjunto verde", "f_rosa": "Conjunto rosa", "f_blanco": "Vestido claro", "f_buzo": "Buzo y pantalón", "m_buzo": "Buzo y pantalón", "m_uni": "Uniforme",
	"f_colegio": "Uniforme con chaleco", "f_blusa": "Blusa y saquito", "f_yukata": "Yukata de flores", "m_colegio": "Uniforme con chaleco", "m_cardigan": "Cárdigan", "m_yukata": "Yukata a rayas", "f_capa": "Colegio de verano", "f_urbana": "Cárdigan con cintas", "f_marina": "Campera universitaria", "f_noche": "Vestido de noche", "f_miko": "Santuario", "m_abrigo": "Colegio de verano", "m_urbano": "Campera técnica", "f_hoshi": "Musculosa YORU y jean ancho", "m_ren": "Remera negra y jean cargo"}
## Cuerpos que vienen con su propia ropa y cabeza: son de una sola persona, no se eligen al crear a alguien ni se venden.
const PROPIOS := {"f_hoshi": "f", "m_ren": "m"}
## Peinados hechos para la cabeza de una sola persona.
const PELO_PROPIO := ["akai", "hoshi", "ren"]
## Ropa con modelo propio, hecha por gente de MakeHuman (tools/estilo/ropa.py, creditos en LICENCIAS.md). Se compra en las tiendas.
const ROPA := {
	"f_abrigo": {"sex": "f", "base": "f_toalla_blanco", "name": "Tapado de invierno"}, "f_verano": {"sex": "f", "base": "f_toalla_blanco", "name": "Vestido de verano"},
	"f_sueter": {"sex": "f", "base": "f_toalla_blanco", "name": "Suéter y pollera larga"}, "f_cuadros": {"sex": "f", "base": "f_toalla_blanco", "name": "Vestido a cuadros"},
	"f_elfa": {"sex": "f", "base": "f_toalla_blanco", "name": "Vestido blanco del corazón", "color": true},
	"f_akari": {"sex": "f", "base": "f_toalla_blanco", "name": "Campera de Akari", "color": true},      # prototipo: el modelo del dueño con la cabeza del juego
	"f_silueta": {"sex": "f", "base": "f_marina", "name": "Conjunto de Akari", "color": true, "separa": 10.0},      # tools/estilo/cuerpo_akari.py
	"f_tejido": {"sex": "f", "base": "f_akai", "name": "Suéter grande y pollera a cuadros", "color": true, "separa": 11.0, "cierra": 8.0},      # tools/estilo/tejido_akari.py
	"m_campera": {"sex": "m", "base": "m_toalla_buzo", "name": "Campera, camisa y jean"}, "m_traje": {"sex": "m", "base": "m_toalla_buzo", "name": "Traje oscuro"},
	"m_chomba": {"sex": "m", "base": "m_toalla_buzo", "name": "Chomba y jean"}, "m_sueter": {"sex": "m", "base": "m_toalla_buzo", "name": "Suéter tejido y pantalón"},
}
const ANIME_HAIR_NAMES := {"corto": "Corto", "bob": "Carré", "rodetes": "Rodetes", "melena": "Melena", "coleta": "Coleta", "colitas": "Dos colitas", "lacio": "Largo y lacio", "hongo": "Redondo", "alta": "Cola alta", "mechon": "Mechón al costado", "revuelto": "Revuelto", "lado": "Peinado de lado", "capas": "En capas", "ondas": "Con ondas", "shino": "Largo con hebilla", "largo_a": "Carré brillante", "largo_b": "Coletas muy largas", "corto_c": "Corto prolijo", "oscuro": "Mechón en el ojo", "maya": "Coletas cortas", "gala": "Flequillo recto", "akari": "Larguísimo con flequillo abierto", "akai": "Dos coletas largas", "hoshi": "Largo degradé con estrellitas", "ren": "Revuelto con rapado"}
const ANIME_HAIR := ["corto", "bob", "rodetes", "melena", "coleta", "colitas", "lacio", "hongo", "alta", "mechon", "revuelto", "lado", "capas", "ondas", "shino", "largo_a", "largo_b", "corto_c", "oscuro", "maya", "gala", "akari", "akai", "hoshi", "ren"]
const ANIME_SKINS := [Color(0.95, 0.68, 0.54), Color(0.88, 0.57, 0.42), Color(0.76, 0.45, 0.31), Color(0.60, 0.33, 0.21), Color(0.43, 0.22, 0.13), Color(0.29, 0.14, 0.08), Color(0.19, 0.09, 0.05)]
const ANIME_HAIRS := [Color(0.018, 0.016, 0.026), Color(0.060, 0.026, 0.016), Color(0.13, 0.055, 0.025), Color(0.30, 0.14, 0.055), Color(0.72, 0.46, 0.17), Color(0.85, 0.76, 0.56), Color(0.46, 0.085, 0.030), Color(0.55, 0.57, 0.64)]
const ANIME_FALDA := ["f_uni", "f_verde", "f_rosa", "f_blanco", "f_colegio", "f_blusa", "f_capa", "f_marina", "f_noche", "f_miko"]


## Edad de quien no la eligio (partidas viejas incluidas).
const AGE := 24

## Colores de yukata y que parte de la gente la lleva (la pone la multitud segun el lugar).
const YUKATA := ["2b3f86", "7a2f5e", "c84a5e", "2f6f78", "5a3f8a", "20284a", "d8788a", "3a7a4e", "8a2a34", "4a86b8"]
static var yukatas := 0.06

## Los menores son un poco mas bajos y de cabeza mas grande; el resto del cuerpo es el mismo, siempre vestido.
static func tall(l: Dictionary) -> float: return 1.0 if hero(l) != "" or l.has("kid") or years(l) >= 18 else lerpf(0.84, 0.97, (years(l) - 12) / 5.0)
static func minor() -> bool: return Life.active and years(Life.s.look) < 18


## Años del personaje. Los guardados viejos no lo tienen: son adultos. Un personaje con cuerpo propio que es menor lo es siempre.
static func years(l: Dictionary) -> int:
	var h: String = l.get("hero", "")
	if HEROES.has(h):
		return maxi(18, int(l.get("age", AGE))) if HEROES[h].adult else 15
	return clampi(int(l.get("age", AGE)), 12, 90)




## El mismo aspecto con un envoltorio liso del color de la piel, que queda siempre detras del mosaico: no hay cuerpo modelado debajo. Para la ducha y la bañera. Solo adultos: los menores y los personajes con cuerpo propio se quedan vestidos.
static func towel(l: Dictionary) -> Dictionary:
	if l.has("kid") or l.get("hero", "") != "" or not LifeDuo.adult(l) or not Estilo.anime:
		return l
	var o := l.duplicate()
	var b: String = anime(l).body
	if ROPA.has(b):
		b = "f_blanco" if b.begins_with("f") else "m_buzo"
	o["a_toalla"] = {"f_buzo": "f_toalla_blanco"}.get(b, b.left(2) + "toalla_" + b.substr(2))
	o["top"] = (ANIME_SKINS[clampi(int(l.get("skin", 1)), 0, ANIME_SKINS.size() - 1)] as Color).to_html(false)
	o["acc"] = []
	return o


static func anime(l: Dictionary) -> Dictionary:
	var f: bool = l.get("sex", "m") == "f"
	var out: String = l.get("outfit", "")
	var i := maxi(faces(l.get("sex", "m")).find(out), 0)
	var c: String = ["f_buzo", "f_blanco", "f_uni", "f_buzo", "f_verde", "f_rosa", "f_blanco", "f_uni", "f_rosa", "f_buzo", "f_uni"][i] if f else ["m_buzo", "m_buzo", "m_uni", "m_buzo", "m_uni", "m_buzo", "m_buzo", "m_uni", "m_buzo", "m_buzo", "m_uni"][i]
	if l.has("kid"):
		f = l.get("kid_sex", "m") == "f"
		var hs: String = ["bob", "colitas", "rodetes", "coleta", "melena", "bob"][int(l.get("hair_style", 0)) % 6] if f else "corto"
		return {"body": "f_buzo" if f else "m_buzo", "hair": hs}
	if l.get("a_de", "") == out and (l.get("a_body", "") in (ANIME_F if f else ANIME_M) or PROPIOS.get(l.get("a_body", ""), "") == ("f" if f else "m") or ROPA.get(l.get("a_body", ""), {}).get("sex", "") == ("f" if f else "m")):      # el conjunto elegido vale hasta que se ponga otro
		c = l.a_body
	var n := int(l.get("face", 0))
	var h: String = "corto"
	if f:
		h = ["bob", "melena", "coleta", "colitas", "rodetes", "bob", "melena", "coleta", "bob", "colitas", "melena"][n % 11]
		h = {1: "bob", 2: "corto", 3: "corto", 4: "melena", 5: "corto", 6: "rodetes", 7: "coleta"}.get(int(l.get("hair_style", 0)), h)
	else:
		h = {4: "melena"}.get(int(l.get("hair_style", 0)), "corto")
	var b: String = l.get("a_toalla", c)
	var cara: String = l.get("a_cara", "")      # personaje con cabeza propia: va con cualquier conjunto
	return {"body": b, "cara": cara if cara != "" and cara != (ROPA[b].base if ROPA.has(b) else b) else "", "tex": l.get("a_tex", ""), "hair": l.a_hair if l.get("a_hair", "") in ANIME_HAIR else h}


static func anime_top(l: Dictionary) -> String:
	var i := maxi(faces(l.get("sex", "m")).find(l.get("outfit", "")), 0)
	if anime(l).body in ["f_yukata", "m_yukata"]:
		return YUKATA[(i + int(l.get("face", 0))) % YUKATA.size()]
	if anime(l).body in ["f_buzo", "m_buzo", "f_blanco"]:
		return ["d9dde8", "3f6fb5", "c8505a", "e8b84a", "4a9a86", "8a6cc0", "e58a5a", "2f3a58", "e79ab5", "5b8f4e", "7fc4d8"][i]
	return ""


static func hero_look(id: String) -> Dictionary:
	var l := default_look(HEROES[id].sex)
	l.merge({"hero": id, "h_top": "", "h_bottom": "", "h_shoes": "", "h_hair": "", "h_extra": true, "h_cape": true, "h_home": false}, true)
	return l


## Piezas opcionales de un personaje: [clave del aspecto, nombre]. Con el pijama puesto no van ni la capa ni lo que lleva encima.
static func pieces(id: String, l := {}) -> Array:
	var o := []
	for k: Array in [["home", "h_home"], ["cape", "h_cape"], ["extra", "h_extra"]]:
		if HEROES[id].get(k[0], "") != "" and (k[0] == "home" or not l.get("h_home", false)):
			o.append([k[1], HEROES[id][k[0]]])
	return o


static func toggle_piece(l: Dictionary, key: String) -> void:
	l[key] = not wears(l, key)


static func wears(l: Dictionary, key: String) -> bool:
	return l.get(key, key != "h_home")


static func hero(l: Dictionary) -> String:
	var h: String = l.get("hero", "")
	return h if HEROES.has(h) and ResourceLoader.exists("res://assets/heroes/%s.glb" % h) else ""


static func faces(sex: String) -> Array:
	return FACES_M if sex == "m" else FACES_F


static func default_look(sex := "m") -> Dictionary:
	return {"sex": sex, "face": 4 if sex == "m" else 2, "skin": 1, "hair": 1, "hair_style": 0, "eyes": 0, "beard": 0.0, "brow": 1.0, "height": 1.0, "build": 0.5,
		"outfit": "Male_Adult_09" if sex == "m" else "Female_Adult_08", "top": "", "bottom": "", "shoes": "", "acc": [], "a_body": "", "a_de": "", "a_hair": "", "mechon": "", "mecha": 1, "age": AGE}


## Alguien que anda en moto: pantalon, nada en la cabeza (va el casco) y el pelo que entre adentro.
static func de_moto(rng: RandomNumberGenerator) -> Dictionary:
	var l := random_look(rng)
	for i in 12:
		if not String(l.get("a_body", "")) in ["m_yukata", "f_yukata", "f_colegio", "f_verde", "f_rosa", "f_blanco", "f_blusa"] and not l.outfit in ["Female_Party_02", "Business_Female_01"]: break
		l = random_look(rng)
	l.acc = (l.acc as Array).filter(func(a: String) -> bool: return a == "backpack")
	if l.has("a_hair"): l.a_hair = "corto"
	return l


static func random_look(rng: RandomNumberGenerator, outfit := "") -> Dictionary:
	var sex := "m" if rng.randf() < 0.5 else "f"
	if outfit != "":
		sex = "f" if outfit.contains("Female") else "m"
	var l := default_look(sex)
	l.face = rng.randi() % 11
	l.skin = rng.randi() % SKINS.size()
	l.hair = rng.randi() % 8 if rng.randf() < 0.78 else 8 + rng.randi() % 4
	l.hair_style = [0, 0, 0, 1, 2, 4, 5, 3][rng.randi() % 8] if sex == "m" else [0, 0, 0, 0, 4, 6, 7, 1][rng.randi() % 8]
	l.beard = rng.randf() if sex == "m" and rng.randf() < 0.4 else 0.0
	l.height = rng.randf_range(0.95, 1.05)
	l.build = rng.randf()
	l.eyes = rng.randi() % 6
	var casual: Array = (["Male_Adult_01", "Male_Adult_04", "Male_Adult_06", "Male_Adult_08", "Male_Adult_09", "Male_Adult_12", "Male_Adult_17", "Business_Male_01"] if sex == "m"
		else ["Female_Adult_01", "Female_Adult_07", "Female_Adult_08", "Female_Adult_09", "Female_Adult_13", "Female_Adult_15", "Female_Adult_17", "Business_Female_01", "Female_Party_02"])
	l.outfit = outfit if outfit != "" else casual[rng.randi() % casual.size()]
	if outfit == "":
		var pal := ["1b2a49", "7a1f2b", "2d4a34", "d8d3c5", "26262b", "b5532a", "0f6e78", "5b2a7a", "c9a227", "8a8f98"]
		if rng.randf() < 0.65: l.top = pal[rng.randi() % pal.size()]
		if rng.randf() < 0.35: l.bottom = ["1b1d24", "2b3a55", "4a4238", "6a6f78"][rng.randi() % 4]
		if rng.randf() < 0.18: l.acc.append("glasses")
		if rng.randf() < 0.14: l.acc.append("cap")
		if rng.randf() < 0.16: l.acc.append("backpack")
		if rng.randf() < 0.14: l.acc.append("headphones")
		if rng.randf() < 0.15: l.acc.append("visor")
	if outfit == "":      # ropa y peinados de anime: en los pueblos termales y en las fiestas se pasea de yukata
		var b := ""
		var q := rng.randf()
		if q < yukatas:
			b = "m_yukata" if sex == "m" else "f_yukata"
			l.top = YUKATA[rng.randi() % YUKATA.size()]
		elif rng.randf() < 0.55:
			b = ["m_colegio", "m_cardigan", "m_buzo", "m_uni"][rng.randi() % 4] if sex == "m" else ["f_colegio", "f_blusa", "f_verde", "f_rosa", "f_blanco"][rng.randi() % 5]
		if b != "":
			l.a_body = b
			l.a_de = l.outfit
		if l.hair_style != 3:
			l.a_hair = ["corto", "revuelto", "lado", "revuelto", "corto", "lado"][rng.randi() % 6] if sex == "m" else ANIME_HAIR[1 + rng.randi() % 9] if rng.randf() < 0.8 else "capas"
	return l
