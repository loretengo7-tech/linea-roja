class_name HomeStyles
extends RefCounted
## Estilos de vivienda: que material y color lleva cada ambiente, carpinteria, molduras, luz y fachada.
## Terminacion: [piso, pared, color de pared, [material de acento, color] o null]

const S := {
	"nordic": {"name": "Nórdico", "trim": "f0eeea", "frame": "ece9e3", "ceil": "f4f2ee", "crown": false, "light": "ffe2bd", "led": "",
		"living": ["oak", "paint", "ece7dd", ["paint", "8fa08c"]], "bed": ["oak", "paint", "e6e2da", ["paint", "7d8f9a"]], "bath": ["stoneware", "metro", "ffffff", null], "kitchen": ["oak", "paint", "ece7dd", ["metro", "ffffff"]], "other": ["oak", "paint", "ebe7df", null],
		"out": ["siding", "e4e1d9", "shingle", "3b3d42"]},
	"japandi": {"name": "Japandi", "trim": "b89468", "frame": "6d4c30", "ceil": "efe9de", "crown": false, "light": "ffd9a8", "led": "ffc88a",
		"living": ["oak", "paint", "ddd2c0", ["slats", "ffffff"]], "bed": ["tatami", "paint", "d9cdb9", ["slats", "ffffff"]], "bath": ["stoneware", "mosaic", "b9c2b8", null], "kitchen": ["oak", "paint", "ddd2c0", ["mosaic", "8fa39a"]], "other": ["oak", "paint", "ddd2c0", null],
		"out": ["siding", "5a4433", "shingle", "26282c"]},
	"industrial": {"name": "Industrial", "trim": "26272a", "frame": "17181a", "ceil": "8b8a87", "crown": false, "light": "ffd7a0", "led": "ff7a3a",
		"living": ["concrete", "paint", "b8b4ad", ["brick", "ffffff"]], "bed": ["walnut", "paint", "8b8f92", ["brick", "ffffff"]], "bath": ["concrete", "metro", "e8e8e6", ["marquina", "ffffff"]], "kitchen": ["concrete", "paint", "b8b4ad", ["metro", "f2f2ef"]], "other": ["concrete", "paint", "aaa7a1", null],
		"out": ["brick", "ffffff", "concrete", "55565a"]},
	"luxe": {"name": "Lujo contemporáneo", "trim": "2c2621", "frame": "1d1a17", "ceil": "f2efe9", "crown": false, "light": "ffdcb0", "led": "ffc27a",
		"living": ["calacatta", "paint", "e3dccf", ["slats", "ffffff"]], "bed": ["herringbone", "paint", "d8cfc2", ["damask", "b9a98e"]], "bath": ["marquina", "calacatta", "ffffff", ["marquina", "ffffff"]], "kitchen": ["calacatta", "paint", "e3dccf", ["marquina", "ffffff"]], "other": ["calacatta", "paint", "e0d8ca", null],
		"out": ["stucco", "d8d2c6", "concrete", "2c2b2a"]},
	"classic": {"name": "Clásico", "trim": "f4f1ea", "frame": "f1eee6", "ceil": "f6f3ec", "crown": true, "light": "ffdfb4", "led": "",
		"living": ["herringbone", "paint", "b9c0b4", ["damask", "8c9c8a"]], "bed": ["herringbone", "damask", "c9b7a6", null], "bath": ["patterned", "metro", "ffffff", null], "kitchen": ["patterned", "paint", "e6dfcd", ["metro", "f4f1e6"]], "other": ["herringbone", "paint", "d9d0be", null],
		"out": ["brick", "ffffff", "shingle", "5b2f27"]},
	"neon": {"name": "Neón gamer", "trim": "15161b", "frame": "101116", "ceil": "3c3d47", "crown": false, "light": "e6dcff", "led": "7a4dff",
		"living": ["concrete", "paint", "4a4c5c", ["slats", "8b8b97"]], "bed": ["carpet", "paint", "43465a", ["paint", "2a1f4d"]], "bath": ["marquina", "mosaic", "6f7f9d", null], "kitchen": ["concrete", "paint", "4a4c5c", ["marquina", "ffffff"]], "other": ["concrete", "paint", "50525f", null], "carpet": "3b3f52",
		"out": ["stucco", "4a4b55", "concrete", "1a1b20"]},
	"coastal": {"name": "Costero", "trim": "f6f4ee", "frame": "f2f0ea", "ceil": "f8f6f1", "crown": false, "light": "ffe6c4", "led": "",
		"living": ["oak", "siding", "eef0ec", ["paint", "7fa3ad"]], "bed": ["oak", "paint", "dfe8e6", ["siding", "a9c3c8"]], "bath": ["patterned", "metro", "ffffff", null], "kitchen": ["terrazzo", "siding", "eef0ec", ["mosaic", "7fb0b8"]], "other": ["oak", "paint", "e9ece7", null],
		"out": ["siding", "cfdcdc", "shingle", "5d6b70"]},
	"cabin": {"name": "Cabaña", "trim": "3c2617", "frame": "2f1e13", "ceil": "a98a66", "ceil_mat": "siding", "crown": false, "light": "ffc887", "led": "",
		"living": ["walnut", "siding", "b98d5f", ["ledger", "ffffff"]], "bed": ["walnut", "siding", "b98d5f", ["paint", "5b6b56"]], "bath": ["ledger", "siding", "c09a70", ["ledger", "ffffff"]], "kitchen": ["walnut", "siding", "b98d5f", ["ledger", "ffffff"]], "other": ["walnut", "siding", "b98d5f", null],
		"out": ["siding", "6b4527", "shingle", "2e2a26"]},
	"boho": {"name": "Bohemio", "trim": "e9ddc8", "frame": "7b5233", "ceil": "f3ecdf", "crown": false, "light": "ffd49c", "led": "",
		"living": ["terrazzo", "stucco", "e8d9c1", ["paint", "bb6a48"]], "bed": ["oak", "paint", "dcb79a", ["damask", "a9654a"]], "bath": ["patterned", "stucco", "e6d5bd", ["mosaic", "5f8f88"]], "kitchen": ["patterned", "stucco", "e8d9c1", ["mosaic", "c98a5e"]], "other": ["terrazzo", "stucco", "e8d9c1", null],
		"out": ["stucco", "d9a77c", "shingle", "8a4a30"]},
	"washitsu": {"name": "Japonés tradicional", "trim": "5b3f28", "frame": "3f2a1b", "ceil": "c9ae84", "ceil_mat": "siding", "crown": false, "light": "ffd29a", "led": "",
		"living": ["walnut", "stucco", "d9c8a4", ["stucco", "a8b08a"]], "bed": ["tatami", "stucco", "ddcfae", null], "bath": ["ledger", "siding", "c49a68", ["ledger", "ffffff"]], "kitchen": ["walnut", "stucco", "e2d6bb", ["mosaic", "7f9a8c"]], "other": ["walnut", "stucco", "e2d6bb", null],
		"out": ["siding", "3a281b", "shingle", "2b2e33"], "plaster": ["stucco", "e4d8be"]},
	"showa": {"name": "Shōwa retro", "trim": "7a5232", "frame": "6a452a", "ceil": "e6d9bd", "crown": false, "light": "ffd8a0", "led": "",
		"living": ["walnut", "paint", "d8bf8c", ["damask", "b9824e"]], "bed": ["tatami", "paint", "cfd0a8", ["damask", "9aa57a"]], "bath": ["mosaic", "metro", "bfe0d8", null], "kitchen": ["patterned", "paint", "e5d3a0", ["metro", "e8b26a"]], "other": ["walnut", "paint", "dccba2", null],
		"out": ["siding", "8a6a48", "shingle", "4d3a34"], "plaster": ["stucco", "d3c3a0"]},
	"otaku": {"name": "Otaku", "trim": "f0f1f6", "frame": "2a2c3a", "ceil": "d9dcea", "crown": false, "light": "f1e9ff", "led": "ff4fa8",
		"living": ["oak", "paint", "b9c4e6", ["paint", "4c4f8f"]], "bed": ["oak", "paint", "c6cdea", ["paint", "e88ab4"]], "bath": ["stoneware", "metro", "ffffff", null], "kitchen": ["oak", "paint", "d6dcf0", ["metro", "ffffff"]], "other": ["oak", "paint", "d6dcf0", null],
		"out": ["stucco", "c9cfe2", "concrete", "3a3d52"]},
	"kawaii": {"name": "Kawaii", "trim": "ffffff", "frame": "fbeef2", "ceil": "fff6f6", "crown": false, "light": "ffe6da", "led": "ff9ccf",
		"living": ["oak", "paint", "f6d3dd", ["paint", "a8d8d2"]], "bed": ["carpet", "paint", "f3d6ea", ["paint", "c5b5ee"]], "bath": ["terrazzo", "mosaic", "f4b8cc", null], "kitchen": ["terrazzo", "paint", "fbe7cf", ["mosaic", "a8dccb"]], "other": ["oak", "paint", "f8e4e0", null], "carpet": "f2c8d6",
		"out": ["stucco", "f3c9d2", "shingle", "7fb5b0"]},
}
const FLOORS := {"oak": "Roble claro", "walnut": "Nogal", "herringbone": "Espiga", "calacatta": "Mármol blanco", "marquina": "Mármol negro", "stoneware": "Porcelanato gris", "terrazzo": "Terrazo", "concrete": "Cemento alisado", "carpet": "Alfombra", "tatami": "Tatami", "patterned": "Calcáreo", "ledger": "Piedra", "mosaic": "Venecita"}
const WALLS := {"paint": "Pintura", "damask": "Empapelado", "brick": "Ladrillo", "slats": "Listones de madera", "siding": "Machimbre", "metro": "Azulejo metro", "mosaic": "Venecita", "calacatta": "Mármol blanco", "marquina": "Mármol negro", "ledger": "Piedra laja", "concrete": "Cemento", "stucco": "Revoque"}
const TINTS := {"Blanco cálido": "ece7dd", "Arena": "d3c2a4", "Gris perla": "c9cac9", "Grafito": "3c3f45", "Verde salvia": "93a28c", "Verde bosque": "3f5a49", "Azul niebla": "93a8b5", "Azul noche": "2f3f5c", "Terracota": "b8694a", "Rosa viejo": "c79a96", "Mostaza": "c99b45", "Violeta": "6b5490", "Negro": "1d1d20"}
const PRICE := {"calacatta": 95, "marquina": 110, "herringbone": 60, "walnut": 48, "oak": 40, "tatami": 45, "terrazzo": 42, "patterned": 50, "ledger": 70, "slats": 65, "brick": 38, "damask": 30, "mosaic": 48}


static func get_style(id: String) -> Dictionary: return S.get(id, S.nordic)


## Terminacion de un ambiente: lo elegido por el jugador gana sobre el diseño, y el diseño sobre el estilo.
static func finish(style: String, r: Dictionary, own: Dictionary = {}) -> Dictionary:
	var s := get_style(style)
	var kind: String = {"kid": "bed", "closet": "bed", "study": "living", "lounge": "living", "dining": "living", "game": "living", "music": "living", "otaku": "living", "dojo": "other", "laundry": "bath"}.get(r.k, r.k)
	var f: Array = s.get(kind, s.other)
	var o := {"floor": f[0], "wall": f[1], "tint": f[2], "acc": f[3], "carpet": s.get("carpet", "b7ad9f")}
	match String(r.k):
		"tatami": o.merge({"floor": "tatami", "wall": "stucco", "tint": "d8c9ab", "acc": null}, true)
		"otaku": o.merge({"acc": ["paint", "e88ab4" if style == "kawaii" else "3f427c"]}, true)
		"dojo": o.merge({"floor": "tatami" if r.get("soft", false) else "oak", "wall": "stucco", "tint": "e6dcc4", "acc": ["siding", "8a5f3a"]}, true)
		"garage": o.merge({"floor": "concrete", "wall": "paint", "tint": "b9babb", "acc": null}, true)
		"laundry": o.acc = null
		"gym": o.merge({"floor": "concrete", "acc": ["slats", "ffffff"]}, true)
		"hall", "study", "closet", "dining", "game", "music": o.acc = o.acc if r.k in ["study", "dining", "game", "music"] else null
	for k: String in ["floor", "wall", "tint", "carpet"]:
		if r.has(k):
			o[k] = r[k]
	if r.has("acc"):
		o.acc = [r.acc[1], r.acc[2]] if r.acc is Array else null
		o["side"] = r.acc[0] if r.acc is Array else -1
	if own.get("floor", "") != "":
		o.floor = {"wood": "oak", "marble": "calacatta", "tile": "stoneware"}.get(own.floor, own.floor)
	if own.get("wall", "") != "":      # color elegido para toda la casa: no toca baños ni cocinas revestidos
		if not r.k in ["bath", "laundry"]:
			o.tint = own.wall
			if not o.wall in ["paint", "damask", "siding", "stucco"]:
				o.wall = "paint"
	var mine: Dictionary = own.get("r", {}).get("%d%s" % [r.l, r.key], {})
	for k: String in mine:
		o[k] = mine[k]
	return o
