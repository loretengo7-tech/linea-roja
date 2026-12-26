class_name HomePlans
extends RefCounted
## Distribuciones de viviendas (ver HomeGrid para el formato). Cada una se combina con un estilo de HomeStyles.
## En las casas la entrada de autos de la parcela llega a x = 6.5: el garaje ocupa de x = 4 a x = 9.

const R := {"L": {"k": "living"}, "K": {"k": "kitchen"}, "N": {"k": "dining"}, "D": {"k": "bed"}, "E": {"k": "bed"}, "B": {"k": "bath"}, "H": {"k": "hall"}, "J": {"k": "hall"}, "S": {"k": "study"}, "W": {"k": "laundry"}, "G": {"k": "garage"}, "C": {"k": "closet"}, "F": {"k": "lounge"}, "M": {"k": "game"}, "Q": {"k": "bath"}, "A": {"k": "tatami"}, "Y": {"k": "gym"}, "I": {"k": "kid"}, "T": {"k": "bath"}, "U": {"k": "studio"}, "P": {"k": "music"}}

const P := {
	# ------------------------------------------------ departamentos (z = 0 es la fachada; se entra por el fondo)
	"room": {"name": "Habitación", "flat": true, "style": "nordic", "h": 2.7, "levels": [["UUUUU", "UUUUU", "UUUUU", "UUUUU", "UUBBB", "UUBBB"]], "rooms": {"U": {"k": "studio", "tint": "d8d2c4", "acc": null}},
		"open": [[0, 0, 1, 0, 3, "win"], [0, 0, 0, 6, 1, "front"], [0, 1, 2, 4, 1, "door"]]},
	"studio": {"name": "Monoambiente", "flat": true, "style": "nordic", "levels": [["UUUUUUU", "UUUUUUU", "UUUUUUU", "UUUUUUU", "UUUUUUU", "KKKHBBB", "KKKHBBB", "KKKHBBB"]],
		"open": [[0, 0, 0, 0, 7, "glass"], [0, 0, 0, 5, 3, "none"], [0, 0, 3, 5, 1, "none"], [0, 1, 3, 6, 1, "gap"], [0, 1, 4, 6, 1, "door"], [0, 0, 3, 8, 1, "front"]]},
	"capsule": {"name": "Cápsula", "flat": true, "style": "neon", "h": 2.7, "levels": [["UUUUUU", "UUUUUU", "UUUUUU", "UUUUUU", "KKKBBB", "KKKBBB", "KKKBBB"]],
		"open": [[0, 0, 0, 0, 6, "glass"], [0, 0, 0, 4, 3, "none"], [0, 1, 3, 5, 1, "door"], [0, 0, 2, 7, 1, "front"]]},
	"flat": {"name": "Departamento", "flat": true, "style": "nordic", "levels": [["LLLLLDDDD", "LLLLLDDDD", "LLLLLDDDD", "LLLLLDDDD", "LLLLLHHHH", "KKKKHHBBB", "KKKKHHBBB", "KKKKHHBBB", "KKKKHHWWW"]],
		"open": [[0, 0, 0, 0, 5, "glass"], [0, 0, 6, 0, 2, "win"], [0, 0, 0, 5, 4, "none"], [0, 0, 4, 5, 1, "none"], [0, 1, 5, 4, 1, "none"], [0, 1, 4, 6, 1, "gap"], [0, 0, 6, 4, 1, "door"], [0, 1, 6, 6, 1, "door"], [0, 1, 6, 8, 1, "door"], [0, 0, 4, 9, 1, "front"]]},
	"family": {"name": "Departamento familiar", "flat": true, "style": "classic", "levels": [["DDDDLLLLLIII", "DDDDLLLLLIII", "DDDDLLLLLIII", "DDDDLLLLLIII", "BBBHLLLLLQQQ", "BBBHLLLLLQQQ", "SSSHKKKKKWWW", "SSSHKKKKKWWW", "SSSHKKKKKWWW"]],
		"open": [[0, 0, 1, 0, 2, "win"], [0, 0, 4, 0, 5, "glass"], [0, 0, 10, 0, 1, "win"], [0, 0, 3, 4, 1, "door"], [0, 1, 3, 5, 1, "door"], [0, 1, 3, 7, 1, "door"], [0, 1, 4, 4, 1, "gap"], [0, 0, 4, 6, 5, "none"], [0, 1, 4, 7, 1, "gap"], [0, 1, 9, 2, 1, "door"], [0, 1, 9, 5, 1, "door"], [0, 1, 9, 7, 1, "door"], [0, 0, 3, 9, 1, "front"]]},
	"loft": {"name": "Loft", "flat": true, "style": "industrial", "h": 2.65, "levels": [
			["LLLLLLLLLL", "LLLLLLLLLL", "LLLLLLLLLL", "LLLLLLLLLL", "LLLLLLLLLL", "LLLLLLLLLL", "KKKKKHHHBB", "KKKKKHHHBB", "KKKKKHHHBB"],
			["##########", "##########", "##########", "##########", "##########", "##########", "CCCDDDDDDD", "CCCDDDDDDD", "CCCDDDDDDD"]], "stairs": [[0, 9, 1, "s", 5, 1]],
		"open": [[0, 0, 0, 0, 10, "glass"], [1, 0, 0, 0, 10, "glass"], [0, 0, 0, 6, 5, "none"], [0, 0, 5, 6, 3, "none"], [0, 1, 5, 6, 3, "none"], [0, 1, 8, 6, 1, "door"], [0, 0, 6, 9, 1, "front"], [1, 1, 3, 7, 1, "gap"]]},
	"modern": {"name": "Departamento moderno", "flat": true, "style": "luxe", "h": 2.9, "levels": [["DDDDLLLLLLEEE", "DDDDLLLLLLEEE", "DDDDLLLLLLEEE", "DDDDLLLLLLEEE", "BBBHLLLLLLQQQ", "BBBHLLLLLLQQQ", "SSSHKKKKKHWWW", "SSSHKKKKKHWWW", "SSSHKKKKKHWWW"]],
		"open": [[0, 0, 0, 0, 4, "glass"], [0, 0, 4, 0, 6, "glass"], [0, 0, 10, 0, 3, "glass"], [0, 0, 1, 4, 1, "door"], [0, 0, 3, 4, 1, "door"], [0, 1, 4, 4, 1, "gap"], [0, 1, 3, 7, 1, "door"], [0, 0, 4, 6, 5, "none"], [0, 0, 9, 6, 1, "none"], [0, 1, 9, 6, 3, "none"], [0, 1, 10, 2, 1, "door"], [0, 1, 10, 5, 1, "door"], [0, 1, 10, 7, 1, "door"], [0, 0, 9, 9, 1, "front"]]},
	"penthouse": {"name": "Penthouse", "flat": true, "style": "luxe", "h": 3.1, "z0": -4, "levels": [["_________________", "_________________", "_________________", "_________________", "DDDDDLLLLLLLLMMMM", "DDDDDLLLLLLLLMMMM", "DDDDDLLLLLLLLMMMM", "DDDDDLLLLLLLLMMMM", "DDDDDLLLLLLLLHEEE", "CCCBBLLLLLLLLHEEE", "CCCBBKKKKKHHHHEEE", "CCCBBKKKKKHHHHEEE", "SSSSSKKKKKHHHHQQQ", "SSSSSKKKKKHHHHQQQ"]],
		"open": [[0, 0, 0, 4, 5, "glass"], [0, 0, 5, 4, 3, "glass"], [0, 0, 8, 4, 2, "patio"], [0, 0, 10, 4, 3, "glass"], [0, 0, 13, 4, 4, "glass"], [0, 1, 0, 5, 3, "glass"], [0, 1, 17, 5, 2, "glass"], [0, 1, 17, 9, 2, "win"], [0, 1, 5, 6, 1, "door"], [0, 0, 1, 9, 1, "gap"], [0, 0, 4, 9, 1, "door"], [0, 1, 5, 12, 1, "door"], [0, 1, 13, 5, 2, "gap"], [0, 0, 10, 10, 3, "none"], [0, 1, 13, 8, 2, "none"], [0, 0, 5, 10, 5, "none"], [0, 1, 10, 10, 4, "none"], [0, 1, 14, 9, 1, "door"], [0, 1, 14, 12, 1, "door"], [0, 0, 11, 14, 2, "front"]]},
	"duplex": {"name": "Dúplex", "flat": true, "style": "japandi", "h": 2.8, "z0": -3, "levels": [
			["______________", "______________", "______________", "LLLLLLLLNNNNNN", "LLLLLLLLNNNNNN", "LLLLLLLLNNNNNN", "LLLLLLLLNNNNNN", "LLLLLLLLKKKKKK", "LLLLLLLLKKKKKK", "HHHHHHHHKKKKKK", "BBBHHHHHAAAAAA", "BBBHHHHHAAAAAA", "BBBHHHHHAAAAAA"],
			["..............", "..............", "..............", "########DDDDDD", "########DDDDDD", "########DDDDDD", "########DDDDDD", "########JCCQQQ", "########JCCQQQ", "JJJJJJJJJJJJJJ", "EEEETTTFFFFFFF", "EEEETTTFFFFFFF", "EEEETTTFFFFFFF"]], "stairs": [[0, 0, 4, "s", 5, 1]],
		"open": [[0, 0, 0, 3, 3, "glass"], [0, 0, 3, 3, 2, "patio"], [0, 0, 5, 3, 3, "glass"], [0, 0, 8, 3, 6, "glass"], [1, 0, 0, 3, 8, "glass"], [1, 0, 8, 3, 6, "glass"], [0, 1, 8, 3, 4, "none"], [0, 1, 8, 7, 2, "none"], [0, 0, 8, 7, 6, "none"], [0, 0, 1, 9, 7, "none"], [0, 1, 8, 9, 1, "none"], [0, 1, 3, 11, 1, "door"], [0, 1, 8, 10, 2, "shoji"], [0, 0, 4, 13, 2, "front"],
			[1, 0, 8, 7, 1, "door"], [1, 0, 9, 7, 1, "gap"], [1, 0, 12, 7, 1, "door"], [1, 0, 1, 10, 1, "door"], [1, 0, 5, 10, 1, "door"], [1, 0, 10, 10, 2, "double"], [1, 1, 14, 9, 1, "win"], [1, 1, 0, 11, 1, "win"], [1, 1, 14, 11, 1, "win"], [0, 1, 14, 4, 2, "win"]]},
	# ------------------------------------------------ Shibuya: departamentos
	"tatami": {"name": "Departamento tatami", "flat": true, "style": "washitsu", "h": 2.8, "levels": [["JJJJJJJJJ", "LLLLLDDDD", "LLLLLDDDD", "LLLLLDDDD", "LLLLLDDDD", "KKKKHHBBB", "KKKKHHBBB", "KKKKHHBBB", "KKKKHHWWW"]],
		"rooms": {"L": {"k": "tatami"}, "D": {"k": "bed", "floor": "tatami"}, "J": {"k": "hall", "floor": "oak"}, "H": {"k": "hall", "floor": "stoneware"}, "B": {"k": "bath", "onsen": true}},
		"open": [[0, 0, 0, 0, 9, "glass"], [0, 0, 0, 1, 5, "none"], [0, 0, 6, 1, 2, "shoji"], [0, 0, 1, 5, 2, "shoji"], [0, 0, 4, 5, 1, "door"], [0, 0, 5, 5, 1, "door"], [0, 1, 4, 7, 1, "gap"], [0, 1, 6, 6, 1, "door"], [0, 1, 6, 8, 1, "door"], [0, 0, 4, 9, 1, "front"]]},
	"otaku": {"name": "Cuarto otaku", "flat": true, "style": "otaku", "h": 2.8, "levels": [["UUUUUUUU", "UUUUUUUU", "UUUUUUUU", "UUUUUUUU", "UUUUUUUU", "KKKHHBBB", "KKKHHBBB", "KKKHHBBB"]], "rooms": {"U": {"k": "otaku"}},
		"open": [[0, 0, 1, 0, 6, "glass"], [0, 0, 1, 5, 1, "gap"], [0, 0, 3, 5, 1, "gap"], [0, 1, 3, 6, 1, "gap"], [0, 1, 5, 6, 1, "door"], [0, 0, 3, 8, 1, "front"]]},
	"galeria": {"name": "Galería sobre el cruce", "flat": true, "style": "washitsu", "h": 2.8, "levels": [["LLLLLLLLDDDD", "LLLLLLLLDDDD", "LLLLLLLLDDDD", "LLLLLLLLDDDD", "LLLLLLLLQQQC", "NNNNHHHHQQQC", "NNNNHHHHHHHH", "KKKKHBBBSSSS", "KKKKHBBBSSSS"]], "rooms": {"S": {"k": "tatami"}, "Q": {"k": "bath", "onsen": true}},
		"open": [[0, 0, 0, 0, 8, "glass"], [0, 0, 8, 0, 4, "glass"], [0, 0, 0, 5, 4, "none"], [0, 0, 5, 5, 2, "arch"], [0, 0, 0, 7, 4, "none"], [0, 1, 4, 5, 1, "gap"], [0, 1, 8, 2, 1, "door"], [0, 0, 9, 4, 1, "door"], [0, 0, 11, 4, 1, "gap"], [0, 1, 5, 7, 1, "door"], [0, 0, 9, 7, 2, "shoji"], [0, 0, 4, 9, 1, "front"]]},
	"cielo": {"name": "Residencia Cielo", "flat": true, "style": "luxe", "h": 2.9, "levels": [
			["LLLLLLLLLLMMMMM", "LLLLLLLLLLMMMMM", "LLLLLLLLLLMMMMM", "LLLLLLLLLLMMMMM", "LLLLLLLLLLMMMMM", "LLLLLLLLLLMMMMM", "NNNNNHHHHHHHHHH", "NNNNNHHHHHSSSSS", "KKKKKHBBWWSSSSS", "KKKKKHBBWWSSSSS", "KKKKKHBBWWSSSSS"],
			["##########DDDDD", "##########DDDDD", "##########DDDDD", "##########DDDDD", "##########DDDDD", "##########DDDDD", "JJJJJJJJJJJCCCC", "EEEEEEIIIIICCCC", "EEEEEEIIIIIQQQQ", "EEEEEEIIIIIQQQQ", "EEEEEEIIIIIQQQQ"]], "stairs": [[0, 0, 1, "s", 5, 1]],
		"rooms": {"M": {"k": "tatami"}, "I": {"k": "otaku"}, "Q": {"k": "bath", "onsen": true}},
		"open": [[0, 0, 0, 0, 10, "glass"], [0, 0, 10, 0, 5, "glass"], [1, 0, 0, 0, 10, "glass"], [1, 0, 10, 0, 5, "glass"], [0, 1, 10, 2, 3, "shoji"], [0, 0, 1, 6, 4, "none"], [0, 0, 5, 6, 5, "none"], [0, 0, 0, 8, 5, "none"], [0, 1, 5, 6, 2, "none"], [0, 1, 5, 9, 1, "gap"], [0, 0, 6, 8, 1, "door"], [0, 0, 8, 8, 1, "door"], [0, 1, 10, 7, 1, "door"], [0, 0, 12, 6, 1, "shoji"], [0, 0, 5, 11, 1, "front"],
			[1, 0, 10, 6, 1, "door"], [1, 0, 12, 6, 1, "gap"], [1, 0, 12, 8, 1, "door"], [1, 0, 2, 7, 1, "door"], [1, 0, 8, 7, 1, "door"]]},
	# ------------------------------------------------ casas
	"tiny": {"name": "Casa container", "style": "industrial", "x0": -3, "roof": "flat", "no_porch": true, "levels": [["LLLLL", "LLLLL", "LLLLL", "LLLLL", "KKKBB", "KKKBB", "KKKBB", "DDDDD", "DDDDD", "DDDDD", "_____", "_____"]],
		"open": [[0, 0, 2, 0, 1, "front"], [0, 0, 3, 0, 2, "win"], [0, 1, 0, 1, 3, "glass"], [0, 0, 0, 4, 3, "none"], [0, 1, 3, 6, 1, "door"], [0, 0, 1, 7, 1, "door"], [0, 1, 0, 5, 1, "win"], [0, 1, 5, 5, 1, "high"], [0, 0, 1, 10, 3, "patio"], [0, 1, 5, 2, 1, "win"]]},
	"house": {"name": "Casa", "style": "classic", "x0": -7, "roof": "gable", "pitch": 0.46, "chimney": true, "levels": [["DDDDHLLLLLLGGGGG", "DDDDHLLLLLLGGGGG", "DDDDHLLLLLLGGGGG", "DDDDHLLLLLLGGGGG", "BBBBHLLLLLLGGGGG", "BBBBHLLLLLLGGGGG", "IIIIHKKKKKKWWWWW", "IIIIHKKKKKKWWWWW", "IIIIHKKKKKKWWWWW", "IIIIHKKKKKK.....", "....._______....", "....._______...."]],
		"open": [[0, 0, 7, 0, 1, "front"], [0, 0, 5, 0, 2, "win"], [0, 0, 8, 0, 3, "win"], [0, 0, 1, 0, 2, "win"], [0, 1, 0, 1, 2, "win"], [0, 0, 11, 0, 5, "garage"], [0, 1, 5, 4, 1, "gap"], [0, 1, 4, 2, 1, "door"], [0, 1, 4, 5, 1, "door"], [0, 1, 4, 7, 1, "door"], [0, 0, 5, 6, 6, "none"], [0, 1, 11, 5, 1, "door"], [0, 1, 11, 7, 1, "door"], [0, 1, 0, 4, 1, "high"], [0, 1, 0, 7, 2, "win"], [0, 0, 1, 10, 2, "win"], [0, 0, 6, 10, 3, "patio"], [0, 0, 9, 10, 2, "win"], [0, 1, 16, 7, 1, "win"], [0, 0, 4, 10, 1, "win"]]},
	"townhouse": {"name": "Casa de dos plantas", "style": "nordic", "x0": -5, "roof": "gable", "pitch": 0.55, "levels": [
			["LLLLLLHHHGGGGG", "LLLLLLHHHGGGGG", "LLLLLLHHHGGGGG", "LLLLLLHHHGGGGG", "LLLLLLHHHGGGGG", "LLLLLLHHHGGGGG", "KKKKKKNNNNBBWW", "KKKKKKNNNNBBWW", "KKKKKKNNNNBBWW", "_____________.", "_____________."],
			["DDDDDDJJJIIIII", "DDDDDDJJ#IIIII", "DDDDDDJJ#IIIII", "DDDDDDJJ#IIIII", "DDDDDDJJ#QQQQQ", "CCCTTTJJJQQQQQ", "CCCTTTJJJSSSSS", "CCCTTTJJJSSSSS", "CCCTTTJJJSSSSS", "..............", ".............."]], "stairs": [[0, 8, 1, "s", 4, 1]],
		"open": [[0, 0, 6, 0, 1, "front"], [0, 0, 1, 0, 4, "win"], [0, 1, 0, 2, 2, "win"], [0, 0, 9, 0, 5, "garage"], [0, 1, 6, 2, 2, "arch"], [0, 0, 6, 6, 2, "gap"], [0, 0, 0, 6, 6, "none"], [0, 1, 6, 6, 3, "none"], [0, 1, 9, 5, 1, "door"], [0, 1, 10, 7, 1, "door"], [0, 0, 12, 6, 1, "door"], [0, 0, 1, 9, 3, "win"], [0, 0, 6, 9, 3, "patio"], [0, 1, 0, 7, 1, "win"], [0, 0, 10, 9, 1, "high"], [0, 1, 14, 7, 1, "win"],
			[1, 0, 1, 0, 3, "win"], [1, 1, 0, 2, 2, "win"], [1, 0, 6, 0, 2, "win"], [1, 0, 10, 0, 3, "win"], [1, 1, 14, 1, 2, "win"], [1, 1, 6, 2, 1, "door"], [1, 0, 1, 5, 1, "gap"], [1, 0, 4, 5, 1, "door"], [1, 1, 9, 0, 1, "door"], [1, 1, 9, 5, 1, "door"], [1, 1, 9, 7, 1, "door"], [1, 0, 6, 9, 3, "win"], [1, 0, 10, 9, 3, "win"], [1, 0, 4, 9, 1, "high"], [1, 1, 14, 5, 1, "high"], [1, 1, 0, 7, 1, "win"]]},
	"patio_house": {"name": "Casa con patio", "style": "boho", "x0": -4, "roof": "flat", "levels": [["LLLLLHHHGGGGG", "LLLLLHHHGGGGG", "LLLLLHHHGGGGG", "LLLLLHHHGGGGG", "LLLLLHHHGGGGG", "KKKKKHBBGGGGG", "KKKKKHBBWWWWW", "KKKKKHBBWWWWW", "_____HHHHHHHH", "_____DDDDEEEE", "_____DDDDEEEE", "_____DDDDEEEE", "_____DDDDEEEE"]],
		"open": [[0, 0, 5, 0, 1, "front"], [0, 0, 1, 0, 3, "glass"], [0, 1, 0, 1, 3, "win"], [0, 0, 8, 0, 5, "garage"], [0, 1, 5, 1, 2, "arch"], [0, 1, 5, 6, 1, "gap"], [0, 0, 0, 5, 5, "none"], [0, 1, 6, 5, 1, "door"], [0, 0, 9, 8, 1, "door"], [0, 0, 6, 9, 1, "door"], [0, 0, 10, 9, 1, "door"], [0, 0, 1, 8, 3, "patio"], [0, 1, 5, 10, 2, "patio"], [0, 0, 10, 13, 2, "win"], [0, 1, 13, 10, 2, "win"], [0, 1, 8, 3, 1, "door"], [0, 1, 0, 6, 1, "win"], [0, 1, 13, 7, 1, "high"], [0, 1, 13, 8, 1, "win"], [0, 0, 6, 0, 2, "win"]]},
	"modern_house": {"name": "Casa moderna", "style": "luxe", "x0": -8, "h": 2.95, "roof": "flat", "deck": "stoneware", "pool": [-0.6, 15.4, 8.6, 4.2, 0.9], "levels": [["DDDDDHHLLLLLGGGGG", "DDDDDHHLLLLLGGGGG", "DDDDDHHLLLLLGGGGG", "DDDDDHHLLLLLGGGGG", "CCBBBHHLLLLLGGGGG", "CCBBBHHLLLLLGGGGG", "SSSSHHHNNNNNKKKKK", "SSSSH__NNNNNKKKKK", "SSSSH__NNNNNKKKKK", "EEEEH__NNNNNKKKKK", "EEEEH____________", "EEEEH____________", "QQQQH____________", "QQQQH____________"]],
		"open": [[0, 0, 5, 0, 2, "front"], [0, 0, 1, 0, 3, "glass"], [0, 0, 7, 0, 5, "glass"], [0, 1, 0, 1, 2, "win"], [0, 0, 12, 0, 5, "garage"], [0, 1, 5, 3, 1, "door"], [0, 0, 0, 4, 1, "gap"], [0, 0, 3, 4, 1, "door"], [0, 1, 7, 1, 4, "none"], [0, 1, 7, 6, 1, "gap"], [0, 0, 7, 6, 5, "none"], [0, 1, 12, 6, 4, "none"], [0, 1, 4, 7, 1, "door"], [0, 1, 4, 10, 1, "door"], [0, 1, 4, 12, 1, "door"], [0, 1, 5, 7, 3, "glass"], [0, 1, 5, 10, 2, "patio"], [0, 1, 5, 12, 2, "glass"], [0, 1, 7, 7, 3, "glass"], [0, 0, 7, 10, 5, "patio"], [0, 0, 13, 10, 3, "win"], [0, 0, 14, 6, 1, "door"], [0, 1, 0, 7, 1, "win"], [0, 1, 0, 10, 1, "win"], [0, 1, 0, 12, 1, "high"], [0, 1, 17, 7, 2, "win"], [0, 1, 0, 5, 1, "high"], [0, 0, 5, 7, 2, "glass"]]},
	"villa": {"name": "Villa contemporánea", "style": "neon", "x0": -6, "h": 2.9, "roof": "flat", "deck": "stoneware", "pool": [-5.0, 13.4, 10.0, 4.4, 1.0], "levels": [
			["MMMMHHHBBBGGGGG", "MMMMHHHBBBGGGGG", "MMMMHHHBBBGGGGG", "MMMMHHHWWWGGGGG", "MMMMHHHWWWGGGGG", "LLLLLLLLNNNNNNN", "LLLLLLLLNNNNNNN", "LLLLLLLLKKKKKKK", "LLLLLLLLKKKKKKK", "LLLLLLLLKKKKKKK", "_______________", "_______________"],
			["EEEE#JJDDDDD___", "EEEE#JJDDDDD___", "EEEE#JJDDDDD___", "EEEE#JJDDDDD___", "EEEEJJJDDDDD___", "QQQJJJJCCTTT___", "QQQJJJJCCTTT___", "YYYY___________", "YYYY___________", "YYYY___________", "...............", "..............."]], "stairs": [[0, 4, 0, "s", 4, 1]],
		"open": [[0, 0, 5, 0, 2, "front"], [0, 0, 0, 0, 4, "glass"], [0, 0, 10, 0, 5, "garage"], [0, 1, 4, 4, 1, "door"], [0, 1, 7, 1, 1, "door"], [0, 1, 7, 4, 1, "door"], [0, 0, 4, 5, 3, "none"], [0, 1, 8, 5, 5, "none"], [0, 0, 8, 7, 7, "none"], [0, 0, 12, 5, 1, "door"], [0, 0, 1, 10, 5, "patio"], [0, 0, 9, 10, 4, "win"], [0, 1, 0, 6, 3, "glass"], [0, 1, 15, 5, 2, "glass"], [0, 0, 8, 0, 1, "high"], [0, 1, 15, 8, 1, "win"],
			[1, 0, 0, 0, 4, "glass"], [1, 0, 5, 0, 2, "glass"], [1, 0, 7, 0, 5, "glass"], [1, 1, 4, 4, 1, "door"], [1, 1, 3, 5, 1, "door"], [1, 0, 3, 7, 1, "door"], [1, 1, 7, 2, 1, "door"], [1, 0, 7, 5, 1, "gap"], [1, 0, 10, 5, 1, "door"], [1, 1, 12, 1, 3, "patio"], [1, 0, 4, 7, 3, "patio"], [1, 0, 0, 10, 4, "glass"], [1, 1, 0, 1, 2, "win"], [1, 1, 0, 5, 1, "high"], [1, 1, 12, 5, 1, "high"], [1, 1, 4, 8, 1, "glass"]]},
	"machiya": {"name": "Casa japonesa", "style": "japandi", "x0": -5, "h": 2.6, "roof": "gable", "pitch": 0.5, "levels": [["HHHLLLLLLGGGGG", "HHHLLLLLLGGGGG", "HHHLLLLLLGGGGG", "HHHLLLLLLGGGGG", "JJJLLLLLLGGGGG", "JKKKKNNNNGGGGG", "JKKKKNNNNBBBWW", "JKKKKNNNNBBBWW", "JJJJJJJJJJJJJJ", "AAAADDDDDIIIII", "AAAADDDDDIIIII", "AAAADDDDDIIIII", "AAAADDDDDIIIII", "______________", "______________"]], "rooms": {"D": {"k": "bed", "floor": "tatami"}, "B": {"k": "bath", "onsen": true}, "H": {"k": "hall", "floor": "stoneware"}},
		"open": [[0, 0, 1, 0, 1, "front"], [0, 0, 4, 0, 4, "glass"], [0, 0, 9, 0, 5, "garage"], [0, 0, 1, 4, 1, "gap"], [0, 1, 3, 1, 2, "shoji"], [0, 0, 3, 5, 6, "none"], [0, 1, 5, 5, 3, "none"], [0, 1, 1, 6, 1, "gap"], [0, 0, 6, 8, 2, "shoji"], [0, 0, 10, 8, 1, "door"], [0, 0, 12, 8, 1, "door"], [0, 1, 9, 5, 1, "door"], [0, 0, 1, 9, 2, "shoji"], [0, 0, 5, 9, 2, "shoji"], [0, 0, 11, 9, 1, "door"], [0, 0, 0, 13, 4, "patio"], [0, 0, 4, 13, 5, "patio"], [0, 0, 10, 13, 3, "patio"], [0, 1, 0, 5, 3, "win"], [0, 1, 14, 8, 1, "win"], [0, 1, 0, 1, 1, "win"], [0, 1, 14, 6, 1, "high"], [0, 1, 0, 10, 2, "win"], [0, 1, 14, 10, 2, "win"]]},
	"cabin": {"name": "Cabaña", "style": "cabin", "x0": -4, "z0": -2, "h": 2.6, "roof": "gable_z", "pitch": 0.8, "chimney": true, "no_porch": true, "levels": [["________", "________", "LLLLLKKK", "LLLLLKKK", "LLLLLKKK", "LLLLLKKK", "LLLLLBBB", "DDDDHBBB", "DDDDHIII", "DDDDHIII", "DDDDHIII"]],
		"open": [[0, 0, 2, 2, 1, "front"], [0, 0, 0, 2, 2, "win"], [0, 0, 3, 2, 2, "win"], [0, 0, 6, 2, 2, "win"], [0, 1, 5, 2, 4, "none"], [0, 0, 4, 7, 1, "none"], [0, 1, 4, 8, 1, "door"], [0, 1, 5, 7, 1, "door"], [0, 1, 5, 9, 1, "door"], [0, 1, 0, 3, 2, "win"], [0, 1, 0, 8, 2, "win"], [0, 1, 8, 6, 1, "high"], [0, 1, 8, 9, 1, "win"], [0, 1, 8, 3, 2, "win"], [0, 0, 1, 11, 2, "win"], [0, 0, 4, 11, 1, "win"]]},
	"beach_house": {"name": "Casa de playa", "style": "coastal", "x0": -6, "z0": -3, "roof": "gable", "pitch": 0.42, "no_porch": true, "levels": [["____________", "____________", "____________", "DDDLLLLLLEEE", "DDDLLLLLLEEE", "DDDLLLLLLEEE", "DDDLLLLLLEEE", "BBBLLLLLLQQQ", "BBBKKKKKKQQQ", "SSSKKKKKKWWW", "SSSKKKKKKWWW"]],
		"open": [[0, 0, 0, 3, 3, "glass"], [0, 0, 3, 3, 1, "win"], [0, 0, 4, 3, 3, "patio"], [0, 0, 8, 3, 1, "front"], [0, 0, 9, 3, 3, "glass"], [0, 1, 3, 5, 1, "door"], [0, 1, 9, 5, 1, "door"], [0, 1, 3, 7, 1, "door"], [0, 1, 9, 7, 1, "door"], [0, 1, 3, 9, 1, "door"], [0, 1, 9, 9, 1, "door"], [0, 0, 3, 8, 6, "none"], [0, 1, 0, 4, 2, "win"], [0, 1, 12, 4, 2, "win"], [0, 1, 0, 7, 1, "high"], [0, 1, 12, 7, 1, "high"], [0, 1, 0, 9, 1, "win"], [0, 0, 4, 11, 3, "win"], [0, 0, 1, 11, 1, "win"], [0, 1, 12, 9, 1, "win"]]},
	"mansion": {"name": "Mansión", "style": "luxe", "x0": -9, "h": 3.0, "roof": "flat", "deck": "stoneware", "pool": [-8.0, 15.2, 13.0, 4.8, 1.05], "levels": [
			["LLLLLLHHHHHTTGGGGG", "LLLLLLHHHHHTTGGGGG", "LLLLLLHHHHHTTGGGGG", "LLLLLLHHHHHWWGGGGG", "LLLLLLHHHHHWWGGGGG", "LLLLLLHHHHHWWGGGGG", "LLLLLLHHHHHKKKKKKK", "NNNNNNHHHHHKKKKKKK", "NNNNNNFFFFFKKKKKKK", "NNNNNNFFFFFKKKKKKK", "NNNNNNFFFFFKKKKKKK", "NNNNNNFFFFFKKKKKKK", "__________________", "__________________"],
			["DDDDDDJJJJJEEEEEEE", "DDDDDDJJJ##EEEEEEE", "DDDDDDJJJ##EEEEEEE", "DDDDDDJJJ##EEEEEEE", "CCCBBBJJJ##QQQSSSS", "CCCBBBJJJ##QQQSSSS", "CCCBBBJJJJJQQQSSSS", "MMMMMMJJJJJIIIIIII", "MMMMMM_____IIIIIII", "MMMMMM_____IIIIIII", "MMMMMM_____IIIIIII", "MMMMMM_____IIIIIII", "..................", ".................."]], "stairs": [[0, 9, 1, "s", 5, 2]],
		"open": [[0, 0, 7, 0, 2, "front"], [0, 0, 1, 0, 4, "glass"], [0, 1, 0, 1, 2, "win"], [0, 1, 0, 4, 2, "win"], [0, 0, 13, 0, 5, "garage"], [0, 1, 6, 2, 3, "arch"], [0, 1, 6, 7, 1, "gap"], [0, 0, 6, 8, 4, "arch"], [0, 1, 11, 9, 3, "none"], [0, 0, 12, 6, 1, "door"], [0, 1, 11, 0, 1, "door"], [0, 1, 13, 4, 1, "door"], [0, 0, 2, 7, 2, "double"], [0, 0, 7, 12, 3, "patio"], [0, 0, 1, 12, 4, "glass"], [0, 0, 12, 12, 4, "win"], [0, 1, 18, 8, 2, "win"], [0, 1, 0, 8, 3, "win"], [0, 0, 11, 0, 1, "high"],
			[1, 0, 1, 0, 4, "glass"], [1, 0, 6, 0, 4, "glass"], [1, 0, 12, 0, 4, "glass"], [1, 1, 0, 1, 2, "win"], [1, 1, 18, 1, 2, "win"], [1, 1, 6, 2, 1, "door"], [1, 0, 1, 4, 1, "gap"], [1, 0, 4, 4, 1, "door"], [1, 1, 11, 0, 1, "door"], [1, 1, 11, 6, 1, "door"], [1, 0, 15, 4, 1, "door"], [1, 1, 6, 7, 1, "door"], [1, 1, 11, 7, 1, "door"], [1, 0, 7, 8, 3, "patio"], [1, 0, 1, 12, 4, "glass"], [1, 0, 12, 12, 4, "win"], [1, 1, 0, 9, 2, "win"], [1, 1, 18, 9, 2, "win"], [1, 1, 18, 5, 1, "win"], [1, 1, 0, 5, 1, "high"]]},
	# ------------------------------------------------ Shibuya: casas sobre terrenos angostos, sin garaje
	"kyomachiya": {"name": "Machiya", "style": "washitsu", "x0": -4.5, "h": 2.8, "roof": "flat", "gables": [[1, 0, 0, 9, 6, 0.55], [0, 0, 9, 9, 5, 0.5]], "lattice": true, "fix": [["jp_noren5", -3.0, -0.14, 180.0, 0.05], ["jp_farol1", -3.95, -0.42, 0.0, 2.55], ["jp_farol1", -2.05, -0.42, 0.0, 2.55]], "levels": [
			["HHHNNNNNN", "HHHNNNNNN", "HHHNNNNNN", "HHHNNNNNN", "HHHNNNNNN", "HHHNNNNNN", "KKKK_____", "KKKK_____", "KKKK_____", "JJJJJJJJJ", "BBBLLLLLL", "BBBLLLLLL", "BBBLLLLLL", "WWWLLLLLL"],
			["JJJDDDDDD", "JJ#DDDDDD", "JJ#DDDDDD", "JJ#EEEEEE", "JJ#EEEEEE", "JJJEEEEEE", ".........", ".........", ".........", ".........", ".........", ".........", ".........", "........."]], "stairs": [[0, 2, 1, "s", 4, 1]],
		"rooms": {"N": {"k": "dining", "irori": true}, "L": {"k": "tatami"}, "D": {"k": "bed", "floor": "tatami"}, "E": {"k": "bed", "floor": "tatami"}, "B": {"k": "bath", "onsen": true}, "H": {"k": "hall", "floor": "stoneware"}, "J": {"k": "hall", "floor": "walnut"}},
		"open": [[0, 0, 1, 0, 1, "front"], [0, 0, 4, 0, 4, "win"], [0, 1, 3, 5, 1, "shoji"], [0, 0, 0, 6, 2, "none"], [0, 1, 4, 7, 1, "patio"], [0, 0, 5, 6, 3, "patio"], [0, 0, 1, 9, 1, "gap"], [0, 0, 4, 9, 5, "patio"], [0, 0, 4, 10, 3, "shoji"], [0, 0, 1, 10, 1, "door"], [0, 0, 1, 13, 1, "door"], [0, 0, 4, 14, 4, "glass"], [0, 1, 0, 7, 1, "high"], [0, 1, 0, 11, 1, "high"],
			[1, 0, 0, 0, 2, "win"], [1, 0, 4, 0, 4, "win"], [1, 0, 4, 6, 4, "win"], [1, 1, 3, 0, 1, "door"], [1, 1, 3, 5, 1, "door"], [1, 1, 0, 3, 1, "high"], [1, 1, 9, 1, 1, "high"], [1, 1, 9, 4, 1, "high"]]},
	"minka": {"name": "Minka", "style": "washitsu", "x0": -6.5, "fix": [["jp_noren4", 0.0, -0.14, 180.0, 0.05], ["jp_farol0", -1.1, -0.35, 0.0, 2.6], ["jp_farol0", 1.1, -0.35, 0.0, 2.6]], "h": 2.85, "roof": "gable", "pitch": 0.9, "no_porch": true, "levels": [["_____HHH_____", "IIIIIHHHLLLLL", "IIIIIHHHLLLLL", "IIIIIHHHLLLLL", "IIIIIHHHLLLLL", "NNNNNNNNLLLLL", "NNNNNNNNLLLLL", "NNNNNNNNLLLLL", "NNNNNNNNLLLLL", "KKKKKJJJJJJJJ", "KKKKKBBBDDDDD", "KKKKKBBBDDDDD", "WWWWWBBBDDDDD", "WWWWWBBBDDDDD"]],
		"rooms": {"N": {"k": "dining", "irori": true, "floor": "walnut"}, "I": {"k": "tatami"}, "D": {"k": "bed", "floor": "tatami"}, "B": {"k": "bath", "onsen": true}, "H": {"k": "hall", "floor": "ledger"}},
		"open": [[0, 0, 6, 0, 1, "front"], [0, 0, 1, 1, 3, "patio"], [0, 0, 9, 1, 3, "patio"], [0, 1, 5, 2, 2, "shoji"], [0, 1, 8, 2, 2, "shoji"], [0, 0, 5, 5, 3, "none"], [0, 1, 8, 6, 2, "shoji"], [0, 0, 1, 9, 3, "none"], [0, 0, 6, 9, 1, "gap"], [0, 0, 6, 10, 1, "door"], [0, 0, 9, 10, 2, "shoji"], [0, 0, 10, 9, 1, "door"], [0, 0, 2, 12, 1, "door"],
			[0, 1, 0, 2, 2, "win"], [0, 1, 0, 6, 2, "win"], [0, 1, 0, 10, 1, "win"], [0, 1, 13, 3, 2, "win"], [0, 1, 13, 6, 2, "win"], [0, 1, 13, 9, 1, "win"], [0, 1, 13, 11, 2, "win"], [0, 0, 9, 14, 3, "win"], [0, 0, 6, 14, 1, "high"], [0, 0, 2, 14, 1, "high"]]},
	"angosta": {"name": "Casa angosta", "style": "japandi", "x0": -3, "h": 2.8, "roof": "flat", "levels": [
			["HHIIII", "HHIIII", "HHIIII", "HHIIII", "HHIIII", "HHIIII", "HHBBBB", "HHBBBB", "HHWWWW", "HHWWWW"],
			["LLLLLL", "#LLLLL", "#LLLLL", "#LLLLL", "#LLLLL", "#LLLLL", "JJKKKK", "JJKKKK", "JJKKKK", "JJKKKK"],
			["##DDDD", "##DDDD", "##DDDD", "##DDDD", "##DDDD", "##DDDD", "JJJJJJ", "EEEEEE", "EEEEEE", "EEEEEE"]], "stairs": [[0, 0, 1, "s", 5, 1], [1, 1, 1, "s", 5, 1]],
		"rooms": {"I": {"k": "otaku"}, "D": {"k": "bed"}, "E": {"k": "tatami"}},
		"open": [[0, 0, 1, 0, 1, "front"], [0, 0, 3, 0, 2, "win"], [0, 1, 2, 3, 1, "door"], [0, 1, 2, 7, 1, "door"], [0, 1, 2, 9, 1, "door"], [1, 0, 0, 0, 6, "glass"], [1, 0, 0, 6, 2, "none"], [1, 1, 2, 6, 4, "none"], [1, 0, 3, 10, 2, "win"], [2, 0, 0, 0, 2, "glass"], [2, 0, 2, 0, 4, "glass"], [2, 0, 3, 6, 1, "door"], [2, 0, 2, 7, 2, "shoji"], [2, 0, 2, 10, 2, "win"],
			[0, 1, 6, 8, 1, "high"], [1, 1, 6, 3, 1, "high"], [1, 1, 6, 8, 1, "high"], [2, 1, 6, 3, 1, "high"], [2, 1, 0, 8, 1, "high"], [2, 1, 6, 8, 1, "high"], [0, 0, 0, 10, 1, "high"]]},
	"dojo": {"name": "Casa con dōjō", "style": "washitsu", "x0": -6.5, "fix": [["jp_farol1", 3.2, 0.6, 0.0, 2.6], ["jp_farol1", 4.8, 0.6, 0.0, 2.6]], "h": 3.0, "roof": "gable", "pitch": 0.6, "no_porch": true, "levels": [["_____________", "OOOOOOOOOHHHH", "OOOOOOOOOHHHH", "OOOOOOOOOHHHH", "OOOOOOOOOHHHH", "OOOOOOOOOLLLL", "OOOOOOOOOLLLL", "OOOOOOOOOLLLL", "OOOOOOOOOLLLL", "JJJJJJJJJJJJJ", "DDDDDBBBKKKKK", "DDDDDBBBKKKKK", "DDDDDBBBKKKKK", "DDDDDWWWKKKKK"]],
		"rooms": {"O": {"k": "dojo"}, "D": {"k": "bed", "floor": "tatami"}, "B": {"k": "bath", "onsen": true}, "H": {"k": "hall", "floor": "stoneware"}, "J": {"k": "hall", "floor": "walnut"}},
		"open": [[0, 0, 10, 1, 1, "front"], [0, 0, 1, 1, 3, "patio"], [0, 0, 5, 1, 3, "patio"], [0, 1, 9, 2, 2, "shoji"], [0, 0, 10, 5, 2, "shoji"], [0, 0, 10, 9, 1, "gap"], [0, 0, 4, 9, 1, "shoji"], [0, 0, 2, 10, 1, "shoji"], [0, 0, 6, 10, 1, "door"], [0, 0, 9, 10, 3, "none"], [0, 0, 6, 13, 1, "door"],
			[0, 1, 0, 2, 2, "high"], [0, 1, 0, 6, 2, "high"], [0, 1, 13, 2, 2, "win"], [0, 1, 13, 6, 2, "win"], [0, 1, 13, 11, 2, "win"], [0, 1, 0, 11, 2, "win"], [0, 0, 1, 14, 3, "win"], [0, 0, 9, 14, 3, "win"], [0, 1, 0, 9, 1, "win"], [0, 1, 13, 9, 1, "win"], [0, 0, 6, 14, 1, "high"]]},
}
static var _grids: Dictionary = {}


static func has(t: String) -> bool: return P.has(t)
static func is_flat(t: String) -> bool: return P.has(t) and P[t].get("flat", false)


static func spec(t: String) -> Dictionary:
	var s: Dictionary = P[t].duplicate()
	var r := R.duplicate()
	r.merge(s.get("rooms", {}), true)
	s["rooms"] = r
	return s


## Plano listo para construir. `own`: diseño del jugador (mismo formato) en lugar de una distribucion del catalogo.
static func plan(t: String, style := "", seed_ := 0, own: Dictionary = {}) -> Dictionary:
	var s: Dictionary
	if own.is_empty():
		s = spec(t)
	else:
		s = own.duplicate()
		var r := R.duplicate()
		r.merge(s.get("rooms", {}), true)
		s["rooms"] = r
	if style == "":
		style = s.get("style", "nordic")
	var g := HomeGrid.make(s)
	g.prepare()
	var p := {"grid": g, "style": style, "seed": seed_, "flat": g.flat, "h": g.h, "levels": g.levels(), "w": float(g.nx), "d": g.z0 + g.nz, "led": HomeStyles.get_style(style).led, "extra": []}
	p["rooms"] = [[g.x0, g.z0, float(g.nx), float(g.nz)]]
	if s.has("pool"):
		p["pool"] = s.pool
	if not g.flat:
		p["roof"] = s.get("roof", "flat")
	p["lights"] = lamps(g, style)
	return p


## Una lampara por ambiente (dos en los largos): [x, y, z, energia, color, alcance, grupo]
static func lamps(g: HomeGrid, style: String) -> Array:
	var o := []
	var col: String = HomeStyles.get_style(style).light
	for i in g.rooms.size():
		var r: Dictionary = g.rooms[i]
		var n: int = r.cells.size()
		var rc: Rect2i = r.rect
		var k := 2 if n > 27 or maxi(rc.size.x, rc.size.y) > 7 else 1
		for q in k:
			var want := Vector2(rc.position) + Vector2(rc.size) * 0.5
			if k == 2:
				want[0 if rc.size.x >= rc.size.y else 1] = rc.position[0 if rc.size.x >= rc.size.y else 1] + rc.size[0 if rc.size.x >= rc.size.y else 1] * (0.25 + 0.5 * q)
			var best := Vector2(r.cells[0]) + Vector2(0.5, 0.5)
			for c: Vector2i in r.cells:
				if Rect2(Vector2(c), Vector2.ONE).has_point(want):
					best = want
					break
				var m := Vector2(c) + Vector2(0.5, 0.5)
				if m.distance_squared_to(want) < best.distance_squared_to(want):
					best = m
			var a := float(n) / k
			var p := g.at(best.x, best.y, g.floor_y(r.l) + g.h - 0.55)
			var hue: String = "ffffff" if r.k in ["garage", "gym"] else "fff0dc" if r.k in ["bath", "laundry", "kitchen"] else col
			o.append([p.x, p.y, p.z, 0.55 + sqrt(a) * 0.20, hue, clampf(2.6 + sqrt(a) * 1.05, 3.6, 8.5), r.group, i])
	return o
