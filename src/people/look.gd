class_name Look
extends RefCounted
## Catalogo de apariencia. Un aspecto es un Dictionary serializable (se guarda tal cual en la partida).

const FACES_M := ["Male_Adult_01", "Male_Adult_04", "Male_Adult_06", "Male_Adult_08", "Male_Adult_09", "Male_Adult_12", "Male_Adult_17", "Business_Male_01", "Construction_Male_02", "Sports_Male_04", "Medical_Male_03"]
const FACES_F := ["Female_Adult_01", "Female_Adult_07", "Female_Adult_08", "Female_Adult_09", "Female_Adult_13", "Female_Adult_15", "Female_Adult_17", "Business_Female_01", "Female_Party_02", "Sports_Female_02", "Medical_Female_02"]
## Tonos en espacio lineal
const SKINS := [Color(0.72, 0.42, 0.29), Color(0.62, 0.33, 0.21), Color(0.54, 0.27, 0.16), Color(0.43, 0.20, 0.105), Color(0.31, 0.135, 0.065), Color(0.20, 0.083, 0.040), Color(0.12, 0.048, 0.024)]
const HAIRS := [Color(0.008, 0.007, 0.007), Color(0.030, 0.014, 0.008), Color(0.075, 0.032, 0.014), Color(0.17, 0.080, 0.030), Color(0.48, 0.30, 0.13), Color(0.62, 0.55, 0.42), Color(0.23, 0.045, 0.012), Color(0.28, 0.28, 0.29), Color(0.55, 0.02, 0.20), Color(0.02, 0.28, 0.50), Color(0.20, 0.05, 0.45), Color(0.02, 0.38, 0.20)]
const EYES := [Color(0.10, 0.045, 0.018), Color(0.23, 0.12, 0.04), Color(0.12, 0.26, 0.48), Color(0.10, 0.28, 0.12), Color(0.26, 0.30, 0.33), Color(0.55, 0.30, 0.03), Color(0.0, 0.62, 0.60), Color(0.60, 0.02, 0.20)]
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
		"outfit": "Male_Adult_09" if sex == "m" else "Female_Adult_08", "top": "", "bottom": "", "shoes": "", "acc": []}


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
	return l
