class_name InteriorPlans
extends RefCounted
## Planos de viviendas y locales. Ejes locales: x a lo ancho, -Z la calle, +Z hacia adentro; origen = centro del frente.
## Muro: [x1, z1, x2, z2, [[posicion, ancho, tipo], ...]] con tipo door | gap | win | glass | slide | front | garage | band.
## Mueble: [id, x, z, giro] (+ altura y tinte opcionales). Giro 0 mira a +Z, 90 a +X, 180 a la calle.

const L := 0.5


static func home(t: String) -> Dictionary:
	match t:
		"room": return {"w": 4.6, "d": 6.0, "h": 2.75, "wall": "8f8a7c", "floor": "wood", "fcol": "4a3524", "flat": true,
			"rooms": [[-2.3, 0, 4.6, 6.0]], "walls": [[-2.3, 0, 2.3, 0, [[2.3, 2.0, "win"]]], [-2.3, 0, -2.3, 6, []], [2.3, 0, 2.3, 6, []], [-2.3, 6, 2.3, 6, [[1.2, 0.95, "front"]]], [0.5, 4.0, 2.3, 4.0, []], [0.5, 4.0, 0.5, 6.0, [[1.0, 0.85, "door"]]]],
			"tile": [[0.5, 4.0, 1.8, 2.0]], "base": [["bed_basic", -1.7, 1.4, 0], ["nightstand", -0.85, 0.55, 0], ["table_small", 1.6, 0.8, 0], ["chair", 1.0, 0.85, 90], ["fridge_small", 1.95, 2.0, -90], ["stove", 1.95, 2.75, -90], ["wardrobe", -1.95, 3.6, 90], ["shower", 1.75, 5.4, 180], ["toilet", 0.95, 5.6, 180], ["lamp_ceiling", -0.3, 2.4, 0, 2.75], ["lamp_ceiling", 1.4, 5.0, 0, 2.75], ["picture_1", -2.17, 2.3, 90], ["lamp_table", -0.85, 0.55, 0, 0.52]],
			"extra": [], "lights": [[-0.2, 2.1, 2.3, 1.0], [1.4, 2.1, 5.0, 0.5]]}
		"studio": return {"w": 7.0, "d": 7.6, "h": 2.8, "wall": "a7a196", "floor": "wood", "fcol": "6b4e35", "flat": true,
			"rooms": [[-3.5, 0, 7, 7.6]], "walls": [[-3.5, 0, 3.5, 0, [[3.5, 5.6, "glass"]]], [-3.5, 0, -3.5, 7.6, []], [3.5, 0, 3.5, 7.6, []], [-3.5, 7.6, 3.5, 7.6, [[2.6, 0.95, "front"]]], [0.9, 5.2, 3.5, 5.2, [[0.7, 0.85, "door"]]], [0.9, 5.2, 0.9, 7.6, []]],
			"tile": [[0.9, 5.2, 2.6, 2.4]], "base": [["kitchen_sink", -3.17, 4.4, 90], ["counter", -3.17, 5.33, 90], ["stove", -3.17, 6.1, 90], ["hood", -3.17, 6.1, 90], ["fridge", -3.1, 6.95, 90], ["shower", 2.95, 7.05, 180], ["toilet", 2.1, 7.2, 180], ["sink_bath", 1.15, 6.9, 90], ["lamp_ceiling", 0, 2.4, 0, 2.8], ["lamp_ceiling", -1.6, 5.8, 0, 2.8], ["lamp_ceiling", 2.2, 6.3, 0, 2.8], ["bed_basic", 2.4, 1.6, 0]],
			"extra": [["sofa_2", -2.6, 2.0, 90], ["table_coffee", -1.5, 2.0, 90], ["rug", -1.4, 2.0, 90], ["wardrobe", 3.1, 3.9, -90], ["tv_small", -0.2, 4.6, 180], ["plant_large", -3.0, 0.6, 0]], "lights": [[0, 2.2, 2.4, 1.1], [-1.4, 2.2, 5.6, 0.8], [2.2, 2.2, 6.3, 0.6]]}
		"flat": return {"w": 9.0, "d": 9.6, "h": 2.8, "wall": "b0aa9f", "floor": "wood", "fcol": "7a5a3c", "flat": true,
			"rooms": [[-4.5, 0, 9, 9.6]], "walls": [[-4.5, 0, 4.5, 0, [[2.6, 3.8, "glass"], [7.0, 2.4, "win"]]], [-4.5, 0, -4.5, 9.6, []], [4.5, 0, 4.5, 9.6, []], [-4.5, 9.6, 4.5, 9.6, [[3.2, 0.95, "front"]]], [0.9, 0, 0.9, 4.4, [[3.6, 0.9, "door"]]], [0.9, 4.4, 4.5, 4.4, []], [0.9, 5.0, 0.9, 9.6, [[0.7, 0.9, "door"], [3.4, 0.9, "door"]]], [0.9, 7.2, 4.5, 7.2, []], [0.9, 4.4, 0.9, 5.0, []]],
			"tile": [[0.9, 4.4, 3.6, 2.8]], "base": [["kitchen_sink", -4.17, 5.6, 90], ["counter", -4.17, 6.53, 90], ["stove", -4.17, 7.3, 90], ["hood", -4.17, 7.3, 90], ["fridge", -4.1, 8.1, 90], ["kitchen_upper", -4.17, 5.6, 90], ["bathtub", 3.4, 6.7, 180], ["toilet", 4.1, 5.2, -90], ["sink_bath", 2.3, 6.95, 180], ["lamp_ceiling", -1.8, 2.4, 0, 2.8], ["lamp_ceiling", -1.8, 6.6, 0, 2.8], ["lamp_ceiling", 2.7, 2.2, 0, 2.8], ["lamp_ceiling", 2.7, 5.8, 0, 2.8], ["lamp_ceiling", 2.7, 8.4, 0, 2.8], ["washer", 4.1, 8.9, -90]],
			"extra": [["sofa_3", -1.8, 4.0, 180], ["tv_large", -4.1, 1.8, 90], ["table_coffee", -1.8, 2.6, 0], ["rug_modern", -1.8, 2.8, 0], ["table_dining", -1.4, 6.6, 0], ["chair", -1.8, 5.9, 0], ["chair", -1.0, 7.3, 180], ["bed_double", 2.8, 1.5, 0], ["wardrobe", 4.1, 3.4, -90], ["plant_large", -3.9, 0.6, 0], ["picture_2", -0.4, 9.45, 180]], "lights": [[-1.8, 2.2, 2.4, 1.1], [-1.8, 2.2, 6.6, 1.0], [2.7, 2.2, 2.2, 0.8], [2.7, 2.2, 5.8, 0.6], [2.7, 2.2, 8.4, 0.5]]}
		"loft": return {"w": 11.0, "d": 10.4, "h": 3.2, "wall": "6b4a3c", "floor": "concrete", "fcol": "5b5a58", "flat": true, "led": "ff5a1e",
			"rooms": [[-5.5, 0, 11, 10.4]], "walls": [[-5.5, 0, 5.5, 0, [[5.5, 10.2, "glass"]]], [-5.5, 0, -5.5, 10.4, []], [5.5, 0, 5.5, 10.4, []], [-5.5, 10.4, 5.5, 10.4, [[4.2, 0.95, "front"]]], [2.2, 7.4, 5.5, 7.4, [[0.8, 0.9, "door"]]], [2.2, 7.4, 2.2, 10.4, []]],
			"tile": [[2.2, 7.4, 3.3, 3.0]], "base": [["kitchen_sink", -5.17, 6.2, 90], ["counter", -5.17, 7.13, 90], ["stove", -5.17, 7.9, 90], ["hood", -5.17, 7.9, 90], ["fridge", -5.1, 8.7, 90], ["island", -3.0, 7.2, 90], ["shower", 4.9, 9.8, 180], ["toilet", 3.9, 10.0, 180], ["sink_bath", 2.55, 9.4, 90], ["lamp_ceiling", -2.6, 3.0, 0, 3.2], ["lamp_ceiling", 2.8, 3.0, 0, 3.2], ["lamp_ceiling", -3.0, 7.4, 0, 3.2], ["lamp_ceiling", 3.8, 8.8, 0, 3.2]],
			"extra": [["sofa_leather", -2.6, 4.6, 180], ["table_neon", -2.6, 3.2, 0], ["rug_modern", -2.6, 3.4, 0], ["tv_wall", -5.38, 3.0, 90], ["bed_double", 4.2, 3.0, -90], ["neon_sign", 5.36, 5.6, -90], ["lamp_arc", -0.6, 4.4, 90], ["wardrobe", 5.1, 6.4, -90], ["plant_large", -4.8, 0.7, 0], ["stool", -1.9, 6.8, 90], ["stool", -1.9, 7.6, 90]], "lights": [[-2.6, 2.6, 3.0, 1.2], [2.8, 2.6, 3.0, 1.0], [-2.6, 2.6, 7.4, 1.1], [3.8, 2.4, 8.8, 0.6]]}
		"modern": return {"w": 12.4, "d": 10.8, "h": 2.95, "wall": "b9b8b4", "floor": "wood", "fcol": "8a7058", "flat": true, "led": "5fd0ff",
			"rooms": [[-6.2, 0, 12.4, 10.8]], "walls": [[-6.2, 0, 6.2, 0, [[6.2, 12.0, "glass"]]], [-6.2, 0, -6.2, 10.8, []], [6.2, 0, 6.2, 10.8, []], [-6.2, 10.8, 6.2, 10.8, [[5.2, 0.95, "front"]]], [1.6, 0.1, 1.6, 5.2, [[4.2, 0.95, "door"]]], [1.6, 5.2, 6.2, 5.2, []], [1.6, 5.2, 1.6, 10.8, [[1.2, 0.9, "door"], [4.4, 0.9, "door"]]], [1.6, 8.0, 6.2, 8.0, []]],
			"tile": [[1.6, 5.2, 4.6, 2.8]], "base": [["kitchen_sink", -5.87, 7.0, 90], ["counter", -5.87, 7.93, 90], ["stove", -5.87, 8.7, 90], ["hood", -5.87, 8.7, 90], ["fridge", -5.8, 9.5, 90], ["island", -3.6, 8.0, 90], ["stool", -2.5, 7.5, -90], ["stool", -2.5, 8.4, -90], ["bathtub", 5.2, 7.55, 180], ["shower", 5.65, 5.75, 0], ["toilet", 3.6, 7.6, 180], ["sink_bath", 2.7, 7.75, 180], ["lamp_ceiling", -2.4, 3.0, 0, 2.95], ["lamp_ceiling", -3.6, 8.0, 0, 2.95], ["lamp_ceiling", 3.9, 2.6, 0, 2.95], ["lamp_ceiling", 3.9, 6.6, 0, 2.95], ["lamp_ceiling", 3.9, 9.4, 0, 2.95]],
			"extra": [["sofa_l", -2.6, 5.2, 180], ["table_coffee", -2.6, 3.2, 0], ["rug_modern", -2.6, 3.2, 0], ["tv_large", -5.8, 3.0, 90], ["bed_luxury", 4.0, 1.5, 0], ["wardrobe_large", 5.85, 3.8, -90], ["desk_office", 4.2, 10.3, 180], ["computer", 4.2, 10.35, 180, 0.75], ["chair_gamer", 4.2, 9.4, 0], ["plant_large", -5.5, 0.7, 0], ["picture_2", -1.0, 10.66, 180], ["coffee_machine", -5.87, 7.95, 90, 0.9]], "lights": [[-2.6, 2.4, 3.0, 1.2], [-3.4, 2.4, 7.8, 1.1], [3.9, 2.4, 2.6, 0.9], [3.9, 2.4, 6.6, 0.7], [3.9, 2.4, 9.4, 0.6]]}
		"penthouse": return {"w": 17.6, "d": 14.0, "h": 3.3, "wall": "c4c1ba", "floor": "marble", "fcol": "b9b4aa", "flat": true, "led": "ffb060", "terrace": 6.0,
			"rooms": [[-8.8, 0, 17.6, 14]], "walls": [[-8.8, 0, 8.8, 0, [[6.4, 11.6, "glass"], [12.9, 1.3, "gap"], [15.6, 3.8, "glass"]]], [-8.8, 0, -8.8, 14, [[3.0, 4.6, "glass"]]], [8.8, 0, 8.8, 14, [[3.0, 4.6, "glass"]]], [-8.8, 14, 8.8, 14, [[8.8, 1.0, "front"]]], [3.4, 1.5, 3.4, 6.6, [[4.2, 1.0, "door"]]], [3.4, 6.6, 8.8, 6.6, []], [3.4, 6.6, 3.4, 14, [[1.4, 0.95, "door"], [5.6, 0.95, "door"]]], [3.4, 10.2, 8.8, 10.2, []], [-8.8, 9.6, -3.6, 9.6, [[4.2, 1.0, "gap"]]], [-3.6, 9.6, -3.6, 14, []]],
			"tile": [[3.4, 6.6, 5.4, 3.6]], "wood": [[3.4, 0.1, 5.4, 6.5], [-8.8, 9.6, 5.2, 4.4]],
			"base": [["kitchen_sink", -0.6, 13.6, 180], ["counter", -1.53, 13.6, 180], ["stove", 0.3, 13.6, 180], ["hood", 0.3, 13.6, 180], ["fridge", -2.4, 13.5, 180], ["counter", 1.6, 13.6, 180], ["island", -0.6, 11.3, 0], ["stool", -1.2, 10.3, 0], ["stool", 0.0, 10.3, 0], ["bathtub", 7.7, 9.7, 180], ["shower", 8.2, 7.2, 0], ["toilet", 5.4, 9.8, 180], ["sink_bath", 4.4, 9.95, 180], ["mirror", 6.3, 10.07, 180], ["chandelier", -3.2, 4.6, 0, 3.3], ["lamp_ceiling", -0.6, 11.3, 0, 3.3], ["lamp_ceiling", 6.1, 3.3, 0, 3.3], ["lamp_ceiling", 6.1, 8.4, 0, 3.3], ["lamp_ceiling", 6.1, 12.1, 0, 3.3], ["lamp_ceiling", -6.2, 11.8, 0, 3.3]],
			"extra": [["sofa_l", -4.4, 6.6, 180], ["sofa_leather", -7.2, 4.2, 90], ["table_marble", 0.8, 6.6, 0], ["chair_modern", 0.2, 5.7, 0], ["chair_modern", 1.4, 5.7, 0], ["chair_modern", 0.2, 7.5, 180], ["chair_modern", 1.4, 7.5, 180], ["table_neon", -4.4, 4.2, 0], ["rug_modern", -4.4, 4.2, 0], ["tv_wall", 3.28, 0.9, -90], ["piano", 1.8, 2.2, -90], ["bed_luxury", 6.2, 1.6, 0], ["nightstand", 4.4, 0.6, 0], ["nightstand", 8.0, 0.6, 0], ["lamp_table", 4.4, 0.6, 0, 0.52], ["wardrobe_large", 7.4, 13.6, 180], ["wardrobe_large", 4.9, 13.6, 180], ["dresser", 8.45, 11.6, -90], ["desk_office", -7.6, 11.6, 90], ["computer_gamer", -7.65, 11.6, 90, 0.75], ["chair_gamer", -6.6, 11.6, -90], ["bookcase", -4.1, 12.6, -90], ["lamp_holo", -8.2, 9.0, 0], ["plant_large", -8.1, 0.8, 0], ["plant_large", 2.6, 0.8, 0], ["aquarium", -3.3, 8.9, 180], ["picture_2", -6.2, 9.46, 180], ["coffee_machine", -1.53, 13.6, 180, 0.9], ["jacuzzi", 6.8, -3.4, 0], ["sunbed", -2.0, -4.3, 180], ["sunbed", -0.9, -4.3, 180], ["parasol", 0.6, -4.0, 0], ["sofa_out", -7.2, -1.0, 180], ["plant_neon", 3.6, -1.2, 0]], "pool": [-7.9, -5.6, 5.0, 3.2, 0.62],
			"lights": [[-4.2, 2.6, 4.4, 1.3], [0.6, 2.6, 6.4, 1.0], [-0.6, 2.6, 11.6, 1.1], [6.1, 2.6, 3.3, 0.9], [6.1, 2.6, 8.4, 0.7], [6.1, 2.6, 12.1, 0.6], [-6.2, 2.6, 11.8, 0.7]]}
		"house", "cabin", "beach_house":
			var cab := t == "cabin"
			return {"w": 12.0, "d": 9.4, "h": 2.9, "wall": {"house": "b3a68f", "cabin": "7a5233", "beach_house": "c9d2d2"}[t], "out": {"house": "9d8f78", "cabin": "4f3320", "beach_house": "b7c4c6"}[t], "floor": "wood", "fcol": "6e4c31" if cab else "8d6f50", "roof": "gable", "rcol": {"house": "3a1d16", "cabin": "1f1a16", "beach_house": "35434a"}[t],
				"rooms": [[-6, 0, 12, 9.4]], "walls": [[-6, 0, 6, 0, [[2.4, 2.2, "win"], [6.0, 1.0, "front"], [9.4, 2.4, "win"]]], [-6, 0, -6, 9.4, [[2.2, 1.8, "win"], [7.0, 1.6, "win"]]], [6, 0, 6, 9.4, [[2.2, 1.8, "win"], [7.2, 1.4, "win"]]], [-6, 9.4, 6, 9.4, [[3.4, 3.0, "win"], [6.4, 1.1, "gap"]]], [1.6, 0, 1.6, 9.4, [[2.0, 0.95, "door"], [5.2, 0.9, "door"], [8.2, 0.9, "door"]]], [1.6, 4.2, 6, 4.2, []], [1.6, 6.4, 6, 6.4, []]],
				"tile": [[1.6, 4.2, 4.4, 2.2]], "base": [["kitchen_sink", -3.6, 9.05, 180], ["counter", -4.53, 9.05, 180], ["counter", -2.67, 9.05, 180], ["stove", -1.9, 9.05, 180], ["hood", -1.9, 9.05, 180], ["fridge", -5.5, 9.0, 180], ["bathtub", 4.9, 5.9, 180], ["toilet", 3.6, 6.05, 180], ["sink_bath", 2.7, 6.2, 180], ["lamp_ceiling", -2.2, 2.4, 0, 2.9], ["lamp_ceiling", -2.2, 7.0, 0, 2.9], ["lamp_ceiling", 3.8, 2.2, 0, 2.9], ["lamp_ceiling", 3.8, 5.2, 0, 2.9], ["lamp_ceiling", 3.8, 7.9, 0, 2.9], ["washer", 5.6, 5.0, -90]],
				"extra": [["sofa_3", -2.6, 4.4, 180], ["armchair", -5.2, 2.6, 90], ["table_coffee", -2.6, 3.0, 0], ["rug_round" if cab else "rug_modern", -2.6, 2.8, 0], ["tv_large" if not cab else "bookcase", -2.6, 0.5, 0], ["table_dining", -3.2, 7.0, 0], ["chair", -3.7, 6.3, 0], ["chair", -2.7, 6.3, 0], ["chair", -3.2, 7.75, 180], ["bed_double", 3.9, 1.5, 0], ["wardrobe", 5.55, 3.4, -90], ["bed_single", 5.2, 8.0, 180], ["desk", 2.2, 6.95, 0], ["plant_large", 0.9, 0.7, 0], ["picture_2", 1.48, 3.4, -90], ["bbq", -4.0, 11.4, 180], ["sofa_out", -0.8, 11.6, 180], ["pet_bed", 0.9, 8.6, 0]], "lights": [[-2.4, 2.3, 2.6, 1.1], [-2.6, 2.3, 7.0, 1.0], [3.8, 2.3, 2.2, 0.8], [3.8, 2.3, 5.2, 0.6], [3.8, 2.3, 7.9, 0.7]], "deck": [-6, 9.5, 12, 4.0], "porch": true, "cars": [[9.6, -4.0, 0], [9.6, -10.5, 0]]}
		"modern_house": return {"w": 15.0, "d": 11.0, "h": 3.2, "wall": "c2c0bb", "out": "8f9094", "floor": "marble", "fcol": "aaa59b", "roof": "flat", "rcol": "17181a", "led": "5fd0ff",
			"rooms": [[-7.5, 0, 15, 11]], "walls": [[-7.5, 0, 7.5, 0, [[3.6, 6.4, "glass"], [8.4, 1.05, "front"], [12.2, 3.4, "glass"]]], [-7.5, 0, -7.5, 11, [[3.0, 4.0, "glass"]]], [7.5, 0, 7.5, 11, [[2.4, 2.4, "win"], [8.8, 2.0, "win"]]], [-7.5, 11, 7.5, 11, [[3.8, 6.6, "glass"], [8.0, 1.3, "gap"], [12.4, 2.4, "win"]]], [2.2, 0, 2.2, 11, [[3.6, 0.95, "door"], [6.0, 0.95, "door"], [8.4, 0.95, "door"]]], [2.2, 4.8, 7.5, 4.8, []], [2.2, 7.2, 7.5, 7.2, []]],
			"tile": [[2.2, 4.8, 5.3, 2.4]], "wood": [[2.2, 0.1, 5.3, 4.7], [2.2, 7.2, 5.3, 3.7]], "base": [["kitchen_sink", -7.17, 8.0, 90], ["counter", -7.17, 8.93, 90], ["stove", -7.17, 7.2, 90], ["hood", -7.17, 7.2, 90], ["fridge", -7.1, 9.8, 90], ["island", -4.7, 8.3, 90], ["stool", -3.6, 7.8, -90], ["stool", -3.6, 8.8, -90], ["bathtub", 6.4, 6.7, 180], ["shower", 6.95, 5.4, 0], ["toilet", 4.4, 6.8, 180], ["sink_bath", 3.4, 6.95, 180], ["lamp_ceiling", -3.4, 2.8, 0, 3.2], ["lamp_ceiling", -4.0, 8.2, 0, 3.2], ["lamp_ceiling", 4.9, 2.4, 0, 3.2], ["lamp_ceiling", 4.9, 6.0, 0, 3.2], ["lamp_ceiling", 4.9, 9.1, 0, 3.2]],
			"extra": [["sofa_l", -3.6, 5.0, 180], ["table_neon", -3.6, 3.0, 0], ["rug_modern", -3.6, 3.0, 0], ["tv_wall", -0.4, 0.16, 0], ["armchair", -6.4, 3.2, 90], ["table_marble", -0.6, 8.2, 90], ["chair_modern", -1.5, 7.6, 90], ["chair_modern", -1.5, 8.8, 90], ["chair_modern", 0.3, 7.6, -90], ["chair_modern", 0.3, 8.8, -90], ["bed_luxury", 5.0, 1.5, 0], ["wardrobe_large", 7.1, 3.6, -90], ["bed_double", 5.6, 9.9, 180], ["desk", 2.75, 9.8, 90], ["lamp_holo", -6.9, 5.9, 0], ["plant_large", -6.9, 0.8, 0], ["picture_2", 2.08, 2.0, -90], ["bbq", -6.0, 13.2, 180], ["sunbed", 1.5, 12.6, 180], ["sunbed", 2.6, 12.6, 180]], "pool": [-3.6, 13.8, 8.0, 4.2, 1.15], "lights": [[-3.6, 2.6, 3.0, 1.2], [-3.4, 2.6, 8.2, 1.2], [4.9, 2.6, 2.4, 0.8], [4.9, 2.6, 6.0, 0.6], [4.9, 2.6, 9.1, 0.8]], "deck": [-7.5, 11.1, 15, 3.0], "upper": true, "cars": [[10.4, -3.0, 0], [10.4, -9.0, 0]]}
		"mansion": return {"w": 24.0, "d": 13.0, "h": 3.7, "wall": "cbc6bb", "out": "a9a498", "floor": "marble", "fcol": "c0b8a8", "roof": "flat", "rcol": "1a1917", "led": "ffb060", "levels": 2,
			"rooms": [[-12, 0, 24, 13]], "stairs": [-1.5, 4.6, 3.0, 7.2],
			"walls": [[-12, 0, 12, 0, [[4.4, 6.6, "glass"], [12.0, 1.5, "front"], [19.6, 6.6, "glass"]]], [-12, 0, -12, 13, [[3.0, 3.6, "glass"], [9.6, 3.6, "glass"]]], [12, 0, 12, 13, [[3.0, 3.6, "win"], [10.0, 2.4, "win"]]], [-12, 13, 12, 13, [[4.4, 6.6, "glass"], [8.6, 1.4, "gap"], [19.6, 5.0, "glass"]]], [-3.4, 0, -3.4, 13, [[2.6, 2.4, "gap"], [9.6, 2.4, "gap"]]], [3.4, 0, 3.4, 13, [[2.6, 1.6, "gap"], [9.6, 1.1, "gap"]]], [-12, 6.6, -3.4, 6.6, [[6.6, 1.6, "gap"]]], [3.4, 6.2, 12, 6.2, []], [8.6, 6.2, 8.6, 13, [[4.0, 0.95, "door"]]]],
			"walls2": [[-12, 0, 12, 0, [[4.4, 6.6, "glass"], [12.0, 5.6, "glass"], [19.6, 6.6, "glass"]]], [-12, 0, -12, 13, [[3.0, 3.6, "glass"], [9.6, 2.4, "win"]]], [12, 0, 12, 13, [[3.0, 3.6, "win"], [10.0, 2.4, "win"]]], [-12, 13, 12, 13, [[4.4, 5.0, "glass"], [12.0, 4.0, "win"], [19.6, 5.0, "glass"]]], [-3.4, 0, -3.4, 13, [[2.6, 1.1, "door"], [10.4, 0.95, "door"]]], [3.4, 0, 3.4, 13, [[2.6, 1.1, "door"], [10.4, 0.95, "door"]]], [-12, 7.4, -3.4, 7.4, []], [3.4, 7.4, 12, 7.4, []]],
			"tile": [[8.6, 6.2, 3.4, 6.8]], "wood": [[-12, 6.6, 8.6, 6.4]],
			"base": [["kitchen_sink", 5.0, 12.6, 180], ["counter", 4.07, 12.6, 180], ["counter", 5.93, 12.6, 180], ["stove", 6.7, 12.6, 180], ["hood", 6.7, 12.6, 180], ["fridge", 7.6, 12.55, 180], ["island", 5.8, 9.6, 0], ["stool", 5.2, 8.6, 0], ["stool", 6.4, 8.6, 0], ["bathtub", 11.0, 12.5, 180], ["toilet", 11.6, 9.0, -90], ["sink_bath", 10.0, 6.45, 0], ["chandelier", 0.0, 2.4, 0, 3.7], ["lamp_ceiling", -7.6, 3.2, 0, 3.7], ["lamp_ceiling", -7.6, 9.8, 0, 3.7], ["lamp_ceiling", 7.6, 3.0, 0, 3.7], ["lamp_ceiling", 6.0, 9.6, 0, 3.7], ["lamp_ceiling", 10.3, 9.6, 0, 3.7], ["lamp_ceiling", -7.6, 3.4, 0, 7.6], ["lamp_ceiling", 7.6, 3.4, 0, 7.6], ["lamp_ceiling", -7.6, 10.2, 0, 7.6], ["lamp_ceiling", 7.6, 10.2, 0, 7.6], ["bathtub", 10.8, 12.4, 180, 3.9], ["shower", 4.1, 12.4, 180, 3.9], ["toilet", 7.6, 12.6, 180, 3.9], ["sink_bath", 6.3, 12.8, 180, 3.9]],
			"extra": [["sofa_l", -7.6, 5.4, 180], ["sofa_leather", -10.8, 3.0, 90], ["table_marble", 7.6, 3.0, 0], ["chair_modern", 6.8, 2.1, 0], ["chair_modern", 8.4, 2.1, 0], ["chair_modern", 6.8, 3.9, 180], ["chair_modern", 8.4, 3.9, 180], ["table_neon", -7.6, 3.2, 0], ["rug_modern", -7.6, 3.2, 0], ["tv_wall", -7.6, 0.2, 0, 0.0], ["piano", -4.8, 1.8, 180], ["pool_table", -8.4, 9.8, 0], ["bar", -11.2, 9.8, 90], ["bar_shelf", -11.75, 9.8, 90], ["arcade", -4.0, 12.2, 180], ["treadmill", -6.6, 12.2, 180], ["weights", -5.2, 8.0, 0], ["aquarium", 3.75, 5.2, 90], ["bed_luxury", -7.6, 1.6, 0, 3.9], ["wardrobe_large", -11.6, 5.6, 90, 3.9], ["wardrobe_large", -9.6, 7.05, 180, 3.9], ["sofa_2", -4.6, 5.2, -90, 3.9], ["bed_double", 7.8, 1.5, 0, 3.9], ["wardrobe", 11.6, 5.4, -90, 3.9], ["desk_office", -8.0, 11.6, 180, 3.9], ["computer_gamer", -8.0, 11.65, 180, 4.65], ["chair_gamer", -8.0, 10.6, 0, 3.9], ["bookcase", -11.75, 10.2, 90, 3.9], ["bookcase", -11.75, 11.1, 90, 3.9], ["plant_large", 2.6, 0.8, 0], ["plant_large", -2.6, 0.8, 0], ["rug_round", 0, 2.4, 0], ["picture_2", -3.52, 5.4, -90], ["fountain", 0.0, -8.4, 0], ["bbq", 4.0, 14.6, 180], ["sunbed", -8.6, 14.8, 180], ["sunbed", -7.4, 14.8, 180], ["sunbed", -6.2, 14.8, 180], ["jacuzzi", 8.6, 15.6, 0], ["parasol", -4.8, 15.0, 0], ["sofa_out", 1.2, 14.6, 180]],
			"pool": [-9.6, 16.6, 13.0, 5.0, 1.15], "deck": [-12, 13.1, 24, 3.2], "lights": [[-7.6, 2.9, 3.2, 1.3], [-7.6, 2.9, 9.8, 1.2], [0, 2.7, 2.4, 1.2], [7.6, 2.9, 3.0, 1.1], [6.0, 2.9, 9.6, 1.0], [10.3, 2.9, 9.6, 0.5], [-7.6, 6.7, 3.4, 1.0], [7.6, 6.7, 3.4, 0.9]], "cars": [[14.6, -4.0, 0], [14.6, -10.0, 0], [-14.6, -4.0, 0], [-14.6, -10.0, 0]]}
	return {}


static func _row(id: String, x: float, z0: float, n: int, step: float, rot: float) -> Array:
	var o := []
	for i in n:
		o.append([id, x, z0 + i * step, rot])
	return o


static func _line(id: String, x0: float, z: float, n: int, step: float, rot: float) -> Array:
	var o := []
	for i in n:
		o.append([id, x0 + i * step, z, rot])
	return o


## Local comercial segun su tipo y medidas. `do`: puntos de interaccion [accion, x, z, texto].
## Banco del aula (columna 0-4 desde la puerta, fila 0-4 desde el pizarron), en metros del local.
static func seat(c: int, r: int) -> Vector3:
	return Vector3(CLASS_AT.x + (-9.28 + c * 3.425 + 12.93) * 0.36, 0.0, CLASS_AT.z - (-9.18 + r * 3.425 + 18.8) * 0.36)


const CLASS_AT := Vector3(3.56, 0.0, 11.3)      ## esquina del pizarron junto a la puerta


static func shop(v: Dictionary) -> Dictionary:
	var w: float = v.w
	var d: float = v.d
	var h: float = minf(v.h - 0.35, 4.0)
	var x := w * 0.5
	var f: Array = []
	var staff: Array = []
	var guests: Array = []
	var act: Array = []
	var wall := "9a9c9e"
	var floor_ := "tile"
	var fcol := "8d9092"
	var led := "7fd8ff"
	var clerk := func(cx: float, cz: float, rot: float, outfit: String, anim := "wait") -> void: staff.append([cx, cz, rot, outfit, anim])
	match String(v.type):
		"supermarket", "convenience", "pharmacy", "hardware", "petshop", "electronics":
			var t: String = v.type
			var sh: String = "market_shelf1" if t in ["pharmacy", "electronics"] else "market_shelf0"
			f += _row(sh, -x + 0.45, 2.6, int((d - 3.4) / 1.85), 1.85, 90)
			f += _line("market_fridge" if t in ["supermarket", "convenience"] else sh, -x + 2.4, d - 0.62, int((w - 3.2) / 1.85), 1.85, 180)
			for r in int((w - 6.6) / 2.6) + 1:
				for s in [-0.27, 0.27]:
					f += _row(sh, -x + 2.9 + r * 2.6 + s, 3.4, int((d - 5.6) / 1.85), 1.85, 90 if s > 0 else -90)
			f += [["checkout" if t == "supermarket" else "shop_counter", x - 1.9, 2.3, 180]]
			if t == "supermarket": f += [["market_fruit", x - 1.1, 5.2, -90], ["market_fruit", x - 1.1, 7.0, -90], ["checkout", x - 1.9, 4.0, 180]]
			if t == "convenience": f += [["coffee_machine", x - 2.7, 2.3, 180, 0.95], ["atm", x - 0.6, 6.4, -90], ["vending", x - 0.6, 8.0, -90]]
			if t == "electronics": f += [["tv_wall", x - 0.12, 5.6, -90], ["tv_wall", x - 0.12, 7.8, -90], ["table_small", x - 1.0, 7.2, 0], ["computer", x - 1.0, 7.2, 180, 0.75]]
			if t == "petshop": f += [["cat_tree", x - 0.7, 5.0, -90], ["pet_bed", x - 1.0, 6.4, 0], ["pet_bed", x - 1.0, 7.6, 0], ["aquarium", x - 0.5, 9.2, -90]]; act.append(["adopt", x - 1.5, 6.9, "Adoptar una mascota"])
			clerk.call(x - 1.9, 3.1, 180, "Medical_Female_02" if t == "pharmacy" else "")
			act.append(["shop", x - 1.9, 1.75, "Comprar"])
			guests = [[-x + 1.6, 4.2, 90, "idle2"], [0.4, d - 1.7, 0, "wait"]]
		"clothes":
			floor_ = "wood"; fcol = "4c4038"; wall = "6d6864"; led = "ffc48a"
			f = _row("clothes_rack", -x + 0.8, 2.4, 4, 2.0, 90) + _row("clothes_rack", x - 0.8, 5.0, 2, 2.0, -90) + [["clothes_table", -1.6, 3.4, 0], ["clothes_table", 1.0, 5.2, 0], ["clothes_table", -1.6, 7.0, 0], ["mannequin", -x + 1.4, 0.9, 180], ["mannequin", -x + 2.6, 0.9, 180], ["mannequin", x - 1.4, 0.9, 180], ["shop_counter", x - 2.0, d - 2.2, 180], ["mirror", -1.0, d - 0.12, 180], ["mirror", 0.4, d - 0.12, 180], ["armchair", -3.0, d - 1.0, 180]]
			clerk.call(x - 2.0, d - 1.4, 180, "Business_Female_01")
			act = [["clothes", x - 2.0, d - 3.0, "Ver la ropa"], ["clothes", -0.3, d - 1.0, "Probador"]]
			guests = [[-x + 2.0, 4.6, -90, "idle2"]]
		"furniture":
			floor_ = "wood"; fcol = "6d5842"; led = "ffd0a0"
			f = [["sofa_3", -x + 2.0, 1.2, 0], ["sofa_l", -x + 2.4, 5.6, 180], ["table_coffee", -x + 2.2, 3.3, 0], ["rug_modern", -x + 2.2, 3.4, 0], ["bed_luxury", x - 2.4, d - 1.5, 180], ["nightstand", x - 4.2, d - 0.5, 180], ["table_marble", 1.2, 3.0, 0], ["chair_modern", 0.6, 2.1, 0], ["chair_modern", 1.8, 2.1, 0], ["lamp_arc", -x + 0.6, 7.6, 90], ["bookcase", -x + 0.4, 9.2, 90], ["wardrobe_large", -1.4, d - 0.5, 180], ["shop_counter", x - 1.9, 5.2, 180], ["plant_large", x - 0.8, 0.8, 0], ["lamp_holo", x - 0.7, 7.4, 0]]
			clerk.call(x - 1.9, 6.0, 180, "Business_Male_01")
			act = [["furniture", x - 1.9, 4.5, "Ver el catálogo"]]
			guests = [[-0.6, 6.8, 40, "idle2"]]
		"bank":
			floor_ = "marble"; fcol = "a8a398"; wall = "7d7a74"; led = "ffb060"
			f = _line("reception", -x + 2.2, d - 3.0, 4, 2.9, 180) + [["vault", 0, d - 0.35, 180], ["atm", -x + 0.6, 2.2, 90], ["atm", -x + 0.6, 3.4, 90], ["sofa_leather", x - 0.7, 3.0, -90], ["plant_large", x - 0.8, 0.9, 0], ["plant_large", -x + 0.8, 0.9, 0], ["table_coffee", x - 2.0, 3.0, 90]]
			for i in 4: clerk.call(-x + 2.2 + i * 2.9, d - 2.0, 180, "Business_Female_01" if i % 2 else "Business_Male_01", "work" if i % 2 else "wait")
			act = [["bank", -x + 2.2 + 2.9, d - 4.1, "Hablar con el banco"], ["bank", -x + 2.2 + 5.8, d - 4.1, "Hablar con el banco"], ["atm", -x + 1.5, 2.2, "Usar el cajero"], ["atm", -x + 1.5, 3.4, "Usar el cajero"]]
			guests = [[1.2, d - 4.4, 0, "wait"], [x - 0.95, 3.4, -90, "sit"]]
		"fastfood", "cafe":
			var cf: bool = v.type == "cafe"
			floor_ = "wood" if cf else "tile"; fcol = "3c2c20" if cf else "6a2c22"; wall = "57463a" if cf else "8c3a2a"; led = "ffb060" if cf else "ff4a1c"
			f = [["bar", -x + 3.0, d - 2.6, 180], ["bar_shelf", -x + 3.0, d - 0.22, 180], ["coffee_machine", -x + 1.8, d - 2.6, 180, 1.12], ["market_fridge", x - 1.4, d - 0.6, 180], ["stove", -x + 5.8, d - 0.4, 180], ["hood", -x + 5.8, d - 0.4, 180], ["vending", x - 0.6, d - 2.2, -90]]
			for i in 3:
				var tz := 1.7 + i * 2.1
				f += [["table_small", x - 1.6, tz, 0], ["chair_modern", x - 2.4, tz, 90], ["chair_modern", x - 0.8, tz, -90]]
				if i < 2: f += [["table_small", -x + 1.6, tz, 0], ["chair_modern", -x + 0.8, tz, 90], ["chair_modern", -x + 2.4, tz, -90]]
			clerk.call(-x + 2.6, d - 1.5, 180, ""); clerk.call(-x + 5.4, d - 1.2, 0, "", "work_mid")
			act = [["food", -x + 3.0, d - 3.6, "Pedir"]]
			guests = [[x - 2.4, 1.7, 90, "sit_table"], [-x + 2.4, 3.8, -90, "sit_table"], [x - 0.8, 5.9, -90, "sit_table"]]
		"restaurant", "bar", "club":
			var club: bool = v.type == "club"
			var bar: bool = v.type != "restaurant"
			floor_ = "marble" if not bar else "concrete"; fcol = "2a2624" if not bar else "17171c"; wall = "3d3230" if not bar else "1d1b26"; led = "ffb060" if not bar else "ff2aa0"
			f = [["bar", -x + 2.6, d - 2.4, 180], ["bar_shelf", -x + 2.6, d - 0.22, 180]] + _line("stool", -x + 1.2, d - 3.3, 4, 0.95, 0)
			if club:
				f += [["dj_booth", 2.6, d - 1.4, 180], ["speaker", 0.4, d - 0.8, 180], ["speaker", 4.8, d - 0.8, 180], ["booth_seat", x - 0.6, 2.4, -90], ["booth_seat", x - 0.6, 5.4, -90], ["neon_sign", -x + 0.12, 4.0, 90], ["neon_sign", -x + 0.12, 6.0, 90]]
				clerk.call(2.6, d - 0.7, 180, "Female_Party_02", "dance2")
				guests = [[1.0, 5.2, 0, "dance"], [2.4, 4.4, 160, "dance2"], [0.0, 3.6, 60, "dance2"], [3.4, 6.0, 200, "dance"], [-1.4, 5.6, 110, "dance"]]
				act = [["dance", 1.8, 5.0, "Bailar"]]
			else:
				for i in 4:
					var tx := -x + 2.2 + (i % 2) * 3.6 + (2.0 if i > 1 else 0.0)
					var tz := 1.8 + (i / 2) * 2.7
					f += [["table_dining", tx, tz, 0], ["chair_modern", tx - 0.45, tz - 0.8, 0], ["chair_modern", tx + 0.45, tz - 0.8, 0], ["chair_modern", tx - 0.45, tz + 0.8, 180], ["chair_modern", tx + 0.45, tz + 0.8, 180], ["dining_plant", tx, tz, 0, 0.75]]
				guests = [[-x + 1.75, 1.0, 0, "sit_table"], [-x + 2.65, 2.6, 180, "sit_table"], [1.45, 3.7, 0, "sit_table"]]
				f += [["pool_table", x - 2.2, d - 3.0, 90]] if bar else [["piano", x - 1.6, d - 2.4, -90], ["plant_large", x - 0.8, 0.8, 0]]
			clerk.call(-x + 2.6, d - 1.4, 180, "Business_Male_01")
			act.append(["food", -x + 2.6, d - 3.7, "Pedir"])
		"hotel":
			floor_ = "marble"; fcol = "8f867a"; wall = "5d5148"; led = "ffb060"
			f = [["reception", -1.5, d - 2.6, 180], ["reception", 1.5, d - 2.6, 180], ["sofa_leather", -x + 0.8, 3.4, 90], ["armchair", -x + 2.8, 2.2, 180], ["table_coffee", -x + 2.2, 3.5, 90], ["plant_large", x - 0.8, 0.8, 0], ["plant_large", -x + 0.8, 0.8, 0], ["chandelier", 0, 4.0, 0, h], ["atm", x - 0.6, 3.0, -90], ["rug_modern", 0, 4.0, 0]]
			clerk.call(-1.5, d - 1.5, 180, "Business_Female_01")
			act = [["hotel", -1.5, d - 3.7, "Pedir una habitación"], ["atm", x - 1.5, 3.0, "Usar el cajero"]]
			guests = [[-x + 1.0, 3.9, 90, "sit"]]
		"gym":
			floor_ = "concrete"; fcol = "24262a"; wall = "4a4d52"; led = "3affc0"
			f = _line("treadmill", -x + 1.2, 1.6, 4, 1.4, 180) + [["weights", x - 1.6, 4.6, -90], ["weights", x - 1.6, 7.0, -90], ["mirror", -x + 0.1, 6.0, 90], ["mirror", -x + 0.1, 6.9, 90], ["mirror", -x + 0.1, 7.8, 90], ["reception", x - 2.0, 1.8, 180], ["vending", -x + 0.6, d - 1.0, 90], ["speaker", 0, d - 0.3, 180]]
			clerk.call(x - 2.0, 2.9, 180, "Sports_Female_02")
			act = [["gym", -x + 1.2, 2.7, "Correr en la cinta"], ["gym", -x + 4.0, 2.7, "Correr en la cinta"], ["gym", x - 2.7, 4.6, "Levantar pesas"], ["shop", x - 2.0, 1.0, "Bebidas y pases"]]
			guests = [[-x + 2.6, 1.5, 180, "run_slow"], [-0.6, 7.2, 90, "stretch"]]
		"realty", "jobcenter", "office", "cityhall", "security", "business":
			floor_ = "carpet"; fcol = "3c4450"; wall = "8d929a"
			f = [["reception", 0, 3.6, 180], ["sofa_2", -x + 0.7, 2.4, 90], ["plant_large", x - 0.8, 0.8, 0], ["file_cabinet", x - 0.5, d - 0.6, 180], ["file_cabinet", x - 1.0, d - 0.6, 180], ["tv_wall", -x + 0.12, 5.6, 90]]
			for i in 3:
				var dx := -x + 2.4 + i * minf(3.8, (w - 3.6) / 2.0)
				f += [["desk", dx, 7.6, 180], ["computer", dx, 7.65, 180, 0.75], ["chair_modern", dx, 8.5, 180]]
				if v.type != "office" or i > 0: clerk.call(dx, 8.45, 180, "Business_Male_01" if i % 2 else "Business_Female_01", "sit_table")
			if v.type == "security": f += [["server", x - 0.5, 6.0, -90], ["alarm_panel", x - 0.1, 4.4, -90]]
			clerk.call(0, 4.7, 180, "Business_Female_01")
			act = [[{"realty": "realty", "jobcenter": "jobs", "office": "job_office", "cityhall": "cityhall", "security": "smart", "business": "business"}[v.type], 0, 2.4, {"realty": "Ver propiedades", "jobcenter": "Buscar trabajo", "office": "Recepción", "cityhall": "Trámites", "security": "Domótica y seguridad", "business": "Comprar un negocio"}[v.type]]]
			guests = [[-x + 0.95, 2.0, 90, "sit"]]
		"barber":
			f = _row("mirror", -x + 0.1, 2.6, 3, 2.2, 90) + _row("armchair", -x + 1.5, 2.6, 3, 2.2, -90) + [["reception", x - 2.0, 3.0, 180], ["sofa_2", x - 0.7, 6.6, -90], ["plant_large", x - 0.8, 0.8, 0]]
			clerk.call(-x + 2.4, 4.8, -90, "", "work_mid"); clerk.call(x - 2.0, 4.0, 180, "")
			act = [["barber", -x + 2.3, 2.7, "Cambiar el peinado"], ["barber", x - 2.0, 2.0, "Cambiar el peinado"]]
			guests = [[-x + 1.5, 4.8, -90, "sit"]]
		"arcade":
			floor_ = "carpet"; fcol = "1c1830"; wall = "221c38"; led = "a040ff"
			f = _row("arcade", -x + 0.6, 1.8, 5, 1.5, 90) + _row("arcade", x - 0.6, 3.6, 4, 1.5, -90) + [["pool_table", 0, 5.0, 90], ["shop_counter", 0, d - 2.0, 180], ["neon_sign", -2.0, d - 0.1, 180], ["neon_sign", 2.0, d - 0.1, 180], ["vending", x - 0.6, 1.6, -90]]
			clerk.call(0, d - 1.2, 180, "")
			act = [["arcade", -x + 1.5, 1.8, "Jugar una ficha ($1)"], ["arcade", -x + 1.5, 4.8, "Jugar una ficha ($1)"], ["arcade", x - 1.5, 5.1, "Jugar una ficha ($1)"]]
			guests = [[-x + 1.5, 6.3, -90, "work_mid"], [x - 1.5, 3.6, 90, "work_mid"]]
		"restoration", "workshop":
			floor_ = "concrete"; fcol = "4b4c4d"; wall = "6a6f73"; led = "ffd070"
			var n := 1 if w < 20 else 3
			for i in n:
				var cx := 0.0 if n == 1 else -x + 7.0 + i * 9.5
				f += [["car_lift", cx, d * 0.5 + 0.6, 90]]
				act.append(["garage", cx - 2.4, 2.2, "Servicio de taller"])
				clerk.call(cx + 1.6, d * 0.5 - 1.6, 90 + i * 40, "Construction_Male_02", "work_mid" if i % 2 == 0 else "work")
			f += _row("tool_cabinet", -x + 0.5, d - 5.0, 3, 1.3, 90) + [["tyre_rack", x - 0.5, d - 2.2, -90], ["tyre_rack", x - 0.5, d - 4.6, -90], ["shop_counter", x - 2.2, 2.6, 180]]
			clerk.call(x - 2.2, 3.4, 180, "Construction_Male_02")
			act.append(["shop", x - 2.2, 1.9, "Repuestos"])
		"garaje":
			floor_ = "concrete"; fcol = "a3a6aa"; wall = "9b9ea4"; led = "ff4a1c"
			f = _row("tool_cabinet", x - 0.5, 8.2, 3, 1.3, -90) + [["tyre_rack", x - 0.5, 12.4, -90], ["sofa_leather", -x + 0.9, 9.2, 90], ["table_neon", -x + 2.3, 9.2, 90], ["fridge_small", -x + 0.5, 11.2, 90], ["neon_sign", -x + 0.12, 9.2, 90], ["speaker", -x + 0.6, 12.4, 90], ["plant_large", -x + 0.8, 7.2, 0]]
			act = [["my_garage", 3.0, 8.6, "Tablero de llaves"], ["shop", x - 1.6, 9.5, "Repuestos y herramientas"]]
		"dealer_new", "dealer_lux", "used_cars":
			floor_ = "marble"; fcol = "77797c" if v.type != "dealer_lux" else "26262a"; wall = "a5a8ab" if v.type != "dealer_lux" else "2b2c31"; led = "ff4a1c" if v.type == "dealer_lux" else "bfe8ff"
			f = [["reception", 0, d - 3.2, 180], ["sofa_leather", -x + 1.0, d - 2.4, 90], ["plant_large", x - 0.9, 0.9, 0], ["plant_large", -x + 0.9, 0.9, 0], ["desk_office", x - 2.6, d - 2.2, 180], ["computer", x - 2.6, d - 2.15, 180, 0.75], ["chair_modern", x - 2.6, d - 3.2, 0]]
			clerk.call(0, d - 2.0, 180, "Business_Male_01"); clerk.call(-2.6, d - 5.4, 160, "Business_Female_01")
			act = [["dealer", 0, d - 4.3, "Hablar con ventas"]]
		"vet", "clinic", "hospital":
			wall = "b7c4c6"; fcol = "aeb6b8"; led = "9fe8ff"
			f = [["reception", 0, 3.8, 180]] + _line("chair_modern", -x + 0.9, 1.0, 4, 0.7, 0)
			var beds := int((w - 3.0) / 3.2)
			for i in beds:
				var bx := -x + 2.0 + i * 3.2
				f += [["hospital_bed", bx, d - 1.4, 180], ["monitor_med", bx + 0.9, d - 0.6, 180]]
			f += [["file_cabinet", x - 0.5, 4.0, -90], ["plant_large", x - 0.8, 0.8, 0]]
			clerk.call(0, 4.9, 180, "Medical_Female_02"); clerk.call(-x + 3.4, d - 2.8, 0, "Medical_Male_03", "wait")
			act = [["vet" if v.type == "vet" else "heal", 0, 2.6, "Consulta veterinaria" if v.type == "vet" else "Pedir atención"]]
			guests = [[-x + 1.6, 1.0, 0, "sit"]]
		"lobby":
			floor_ = "marble"; fcol = "7c766c"; wall = "5c5650"; led = "ffb060"
			f = [["reception", -x + 1.9, 4.6, 90], ["sofa_2", x - 0.7, 2.6, -90], ["plant_large", x - 0.8, 0.8, 0], ["rug", 0, 3.0, 90], ["picture_2", x - 0.12, 4.8, -90]]
			act = [["lift", 0.0, d - 1.2, "Llamar al ascensor"]]
		"gas":
			f = _row("market_shelf0", -x + 0.45, 2.6, 3, 1.85, 90) + _line("market_fridge", -x + 2.4, d - 0.62, 4, 1.85, 180) + [["market_shelf0", -1.6, 5.0, 90], ["market_shelf0", -2.14, 5.0, -90], ["shop_counter", x - 2.4, 2.8, 180], ["atm", x - 0.6, 6.0, -90], ["coffee_machine", x - 3.2, 2.8, 180, 0.95]]
			clerk.call(x - 2.4, 3.6, 180, "Construction_Male_02")
			act = [["shop", x - 2.4, 2.0, "Comprar"], ["atm", x - 1.5, 6.0, "Usar el cajero"], ["job_here", x - 4.6, 2.2, "Turno de playero"]]
		"school":
			floor_ = "wood"; fcol = "7d6a4c"; wall = "c9c2ae"; led = "ffe2b0"
			f = [["reception", -6.5, 5.6, 180], ["file_cabinet", -x + 0.5, 8.6, 90], ["file_cabinet", -x + 0.5, 9.4, 90], ["bookcase", -x + 0.4, 6.4, 90], ["school_board", -x + 0.1, 3.4, 90], ["vending", 2.9, 3.1, -90], ["plant_large", 2.8, 0.9, 0], ["picture_1", -3.0, d - 0.12, 180], ["picture_3", -6.0, d - 0.12, 180]] + _line("chair_modern", -5.0, d - 0.7, 6, 0.75, 180)
			clerk.call(-6.5, 6.6, 180, "Business_Female_01")
			staff.append([6.9, 9.9, 180, "Business_Male_01", "talk"])
			for q: Array in [[1, 1], [3, 1], [0, 2], [4, 2], [2, 3], [1, 4], [3, 3]]:
				var st_ := seat(q[0], q[1])
				guests.append([st_.x, st_.z, 0, "sit_table"])
			act = [["study", -6.5, 4.4, "Anotarse en un curso"], ["class_in", 2.2, 9.7, "Entrar al aula"], ["class_out", 5.2, 9.7, "Salir al hall"], ["study_seat", seat(2, 1).x, seat(2, 1).z, "Sentarse a estudiar"], ["study_seat", seat(2, 2).x, seat(2, 2).z, "Sentarse a estudiar"]]
		"depot", "busdepot", "airport", "marina":
			floor_ = "concrete"; fcol = "55585a"; wall = "7b8084"; led = "ffb060"
			f = [["reception", 0, 4.4, 180], ["sofa_2", -x + 0.8, 2.6, 90], ["file_cabinet", x - 0.5, 3.0, -90], ["vending", x - 0.6, 5.2, -90]]
			if v.type == "depot":
				for i in 9: f += [["pallet", -x + 3.0 + (i % 5) * 3.6, d - 3.0 - (i / 5) * 4.0, (i * 37) % 20 - 10], ["crate", -x + 4.4 + (i % 5) * 3.6, d - 2.6 - (i / 5) * 4.0, (i * 53) % 30]]
				f += [["forklift", x - 5.0, d - 9.0, 30]]
			elif v.type != "marina":
				for r in 3: f += _line("booth_seat", -x + 5.0, 7.6 + r * 1.9, int((w - 9.0) / 2.0), 2.0, 180)
			clerk.call(0, 5.5, 180, "Construction_Male_02" if v.type == "depot" else "Business_Female_01")
			act = [[{"depot": "job_here", "busdepot": "job_here", "airport": "airport", "marina": "marina"}[v.type], 0, 3.2, {"depot": "Presentarse a trabajar", "busdepot": "Presentarse a trabajar", "airport": "Comprar un pasaje", "marina": "Embarcaciones"}[v.type]]]
	# Luminarias
	var nx := maxi(2, int(w / 5.0))
	var nz := maxi(2, int(d / 4.5))
	var spots: Array = []
	for i in nx:
		for j in nz:
			spots.append([-x + w * (i + 0.5) / nx, d * (j + 0.5) / nz])
	var li: Array = []
	var many := w > 20.0
	for i in (3 if many else 2):
		for j in 2:
			li.append([-x + w * (i + 0.5) / (3 if many else 2), h - 0.7, d * (0.27 + j * 0.46), 1.3 if not many else 2.4, led if v.type in ["club", "bar", "arcade"] else "fff0dc", 14.0 if many else 8.0])
	var door := w * 0.5
	var walls := [[-x, 0, x, 0, [[door, 2.2 if w < 20 else 3.2, "slide"]]], [-x, 0, -x, d, []], [x, 0, x, d, []], [-x, d, x, d, []]]
	if v.type == "garaje":
		walls[0] = [-x, 0, x, 0, [[(x - 2.7) * 0.5 + 0.2, x - 3.1, "glass"], [x, 5.0, "garage"], [w - (x - 2.7) * 0.5 - 0.2, x - 3.1, "glass"]]]
	elif v.type in ["workshop"]:
		walls[0] = [-x, 0, x, 0, [[7.0, 4.6, "garage"], [16.5, 4.6, "garage"], [26.0, 4.6, "garage"], [33.0, 1.6, "gap"]]]
	else:
		walls[0][4] = [[(door - 1.2) * 0.5, door - 1.4, "glass"], [door, 2.2, "slide"], [w - (door - 1.2) * 0.5, door - 1.4, "glass"]] if w < 20 else [[(door - 1.8) * 0.5, door - 2.2, "glass"], [door, 3.2, "slide"], [w - (door - 1.8) * 0.5, door - 2.2, "glass"]]
	if v.type == "school":
		walls.append([3.45, 1.95, 3.45, d, []])
		walls.append([3.45, 1.95, x, 1.95, []])
		spots = spots.filter(func(q: Array) -> bool: return q[0] < 2.6)
		li = [[-7.5, h - 0.7, 3.4, 1.6, "ffe9c8", 9.0], [-2.0, h - 0.7, 3.4, 1.6, "ffe9c8", 9.0], [-5.0, h - 0.7, 9.0, 1.6, "ffe9c8", 9.0], [6.6, 2.9, 9.0, 1.3, "ffcf90", 7.0], [7.6, 2.9, 5.0, 1.3, "ffcf90", 7.0]]
	return {"class": v.type == "school", "w": w, "d": d, "h": h, "wall": wall, "floor": floor_, "fcol": fcol, "led": led, "rooms": [[-x, 0, w, d]], "walls": walls, "base": f, "extra": [], "lights": li, "panels": spots, "staff": staff, "guests": guests, "do": act, "shop": true}
