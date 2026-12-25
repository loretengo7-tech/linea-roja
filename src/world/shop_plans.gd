class_name ShopPlans
## Locales de la ciudad con mercaderia de verdad (tools/productos.py): gondolas, heladeras, verduleria, percheros, cartas luminosas.
## Cada plano: f = muebles [id, x, z, giro, altura], staff, guests, act (acciones) y el aspecto del salon. z = 0 es la vidriera.

const TYPES := ["supermarket", "convenience", "pharmacy", "hardware", "petshop", "electronics", "clothes", "furniture", "fastfood", "cafe", "restaurant", "bar", "club", "arcade", "barber", "gym", "gas", "hotel"]


static func _wall(ids: Array, x: float, z0: float, z1: float, rot: float, step := 1.86) -> Array:
	var o := []
	var n := mini(ids.size(), int((z1 - z0) / step + 0.02))
	for i in n:
		o.append([ids[i], x, (z0 + z1) * 0.5 + (i - (n - 1) * 0.5) * step, rot])
	return o


static func _back(ids: Array, x0: float, x1: float, z: float, rot := 180.0, step := 1.84) -> Array:
	var o := []
	var n := mini(ids.size(), int((x1 - x0) / step + 0.02))
	for i in n:
		o.append([ids[i], x0 + (i + 0.5) * step, z, rot])
	return o


## Gondola doble a lo largo del salon.
static func _aisle(a: Array, b: Array, x: float, z0: float, n: int) -> Array:
	var o := []
	for i in n:
		o += [[a[i % a.size()], x + 0.262, z0 + (i + 0.5) * 1.82, 90], [b[i % b.size()], x - 0.262, z0 + (i + 0.5) * 1.82, -90]]
	return o


static func _table(o: Array, table: String, chair: String, x: float, z: float, r: float, sides := 4, top := "", y := 0.75) -> void:
	o.append([table, x, z, 0])
	for i in sides:
		var a := TAU * i / sides + (PI * 0.5 if sides == 2 else 0.0)
		o.append([chair, x - sin(a) * r, z - cos(a) * r, rad_to_deg(a)])
	if top != "":
		o.append([top, x, z, 0, y])


static func make(v: Dictionary, w: float, d: float, h: float) -> Dictionary:
	var x := w * 0.5
	var wide := w > 12.0
	var deep := d > 10.0
	var pick := absi(hash(String(v.get("id", "")))) % 4
	var f := []
	var staff := []
	var guests := []
	var act := []
	var o := {"wall": "e4e4e0", "floor": "tile", "fcol": "c9cccb", "led": "dff4ff", "ceil": "d8d8d4", "band": "c8202a", "look": "market"}
	match String(v.type):
		"supermarket":
			o.band = ["c8202a", "2f8f4e", "1f6fc0", "e07a1e"][pick]
			f += _back(["gd_carnes", "gd_frio", "gd_heladera_l", "gd_heladera", "gd_carnes", "gd_heladera_l", "gd_heladera"], -x + 0.45, x - 0.3, d - 0.48)
			f += _wall(["gd_verdura", "gd_verdura_b", "gd_pan", "gd_verdura"], -x + 0.62, 1.7, d - 1.6, 90, 1.9)
			var n := 3 if deep else 2
			var runs := 4 if wide else 3
			var sets := [["gd_desayuno", "gd_ramen", "gd_almacen"], ["gd_snacks", "gd_almacen", "gd_desayuno"], ["gd_bebidas", "gd_snacks", "gd_vinos"], ["gd_limpieza", "gd_perfumeria", "gd_mascotas"], ["gd_limpieza", "gd_farmacia", "gd_perfumeria"]]
			var cat := ["desayuno", "almacen", "bebidas", "limpieza"]
			for r in runs:
				var cx := -x + 3.0 + r * 2.32
				var short := cx > x - 5.4
				f += _aisle(sets[r], sets[r + 1], cx, 3.4 if not short else 4.9, n if not short else n - 1)
				if cx < x - 1.7: f.append(["gd_cartel_" + cat[r], cx - 1.16, 5.6, 0, h])
			f += [["gd_freezer", x - 0.62, d - 2.3, -90], ["gd_freezer", x - 0.62, d - 4.2, -90]]
			f += [["gd_caja", x - 2.0, 2.0, 90], ["gd_impulso", x - 0.34, 3.7, -90], ["gd_canastos", 1.5, 0.55, 0], ["gd_carritos", -x + 1.9, 0.62, 90], ["ph_piso_mojado", -x + 2.0, d - 1.7, 30], ["gd_cartel_cajas", x - 2.4, 2.0, 0, h]]
			if wide: f += [["gd_caja", x - 4.4, 2.0, 90], ["gd_carrito", -x + 1.72, d - 5.0, 0], ["jp_baldes_flores", -1.6, 0.6, 0]]
			f += [["gd_mural_verdura", -x + 0.10, 3.9, 90, 2.55], ["gd_mural_carne", -x + 3.6, d - 0.10, 180, 2.95], ["gd_mural_sushi", x - 0.10, 7.6, -90, 2.4]]
			if wide: f.append(["gd_mural_pan", x - 3.4, d - 0.10, 180, 2.95])
			staff = [[x - 2.72, 1.9, 90, "", "wait"]] + ([[x - 5.12, 1.9, 90, "", "idle2"]] if wide else []) + [[-x + 1.75, d - 3.6, -90, "", "work_mid"]]
			act = [["shop", x - 1.15, 1.9, "Comprar"]]
			if wide: act.append(["shop", x - 3.55, 1.9, "Comprar"])
			guests = [[-x + 1.75, 4.4, 90, "idle2"], [-x + 4.2, d - 2.2 if deep else 6.6, 180, "wait"]]
		"convenience":
			o.band = ["1f8f5c", "1f6fc0", "e0701e", "c8202a"][pick]; o.fcol = "d2d4d2"
			f += _back(["gd_heladera", "gd_heladera", "gd_heladera_l", "gd_heladera", "gd_heladera_l", "gd_frio", "gd_frio"], -x + 0.3, x - 0.3, d - 0.44)
			f += _wall(["gd_pan", "gd_frio", "gd_frio", "gd_ramen"], -x + 0.5, 1.5, d - 1.2, 90, 1.9)
			f += [["gd_revistas", -x + 2.6, 0.36, 0], ["gd_revistas", -x + 4.44, 0.36, 0]]
			var n2 := 3 if deep else 2
			f += _aisle(["gd_ramen", "gd_almacen", "gd_desayuno"], ["gd_snacks", "gd_ramen", "gd_snacks"], -x + 3.2, 2.5, n2)
			f += _aisle(["gd_limpieza", "gd_farmacia", "gd_perfumeria"], ["gd_snacks", "gd_perfumeria", "gd_bebidas"], -x + 5.6, 2.5, n2)
			f += _aisle(["gd_vinos", "gd_bebidas"], ["gd_mascotas", "gd_electro"], -x + 8.0, 4.4, n2 - 1)
			f += [["jp_mostrador1", x - 2.4, 2.3, 0], ["jp_mostrador2", x - 4.26, 2.3, 0], ["gd_impulso", x - 0.34, 4.5, -90], ["gd_canastos", 1.5, 0.5, 0], ["atm", x - 0.5, 5.6, -90]]
			f += [["jp_expendedora0", x - 0.52, 6.8 if deep else 6.7, -90], ["gd_mural_cafe", x - 0.10, 3.4, -90, 2.5], ["gd_mural_sushi", -x + 0.10, 3.4, 90, 2.6], ["gd_mural_ramen", -x + 3.6, d - 0.10, 180, 2.9], ["gd_mural_matcha", x - 3.6, d - 0.10, 180, 2.9], ["gd_cartel_cajas", x - 3.2, 2.3, 180, h], ["ph_tacho", x - 0.5, 1.0, -90]]
			staff = [[x - 3.0, 1.45, 0, "", "wait"]]
			act = [["shop", x - 3.0, 3.15, "Comprar"], ["atm", x - 1.4, 5.6, "Usar el cajero"]]
			guests = [[-x + 1.7, 5.2, 90, "idle2"], [-x + 4.4, 1.05, 180, "wait"]]
		"pharmacy":
			o.band = "1f9a72"; o.led = "e6fff6"
			f += _wall(["gd_perfumeria", "gd_perfumeria", "gd_farmacia", "gd_limpieza"], -x + 0.34, 1.4, d - 1.0, 90)
			f += _wall(["gd_farmacia", "gd_limpieza", "gd_farmacia"], x - 0.34, 3.6, d - 2.9, -90)
			f += _back(["gd_farmacia", "gd_farmacia", "gd_farmacia", "gd_farmacia"], -0.9, x - 0.4, d - 0.34)
			var np := 2 if deep else 1
			f += _aisle(["gd_farmacia", "gd_perfumeria"], ["gd_perfumeria", "gd_limpieza"], -x + 3.3, 2.7, np)
			f += _aisle(["gd_perfumeria", "gd_farmacia"], ["gd_farmacia", "gd_perfumeria"], -x + 6.0, 2.7, np)
			f += _aisle(["gd_limpieza", "gd_farmacia"], ["gd_perfumeria", "gd_limpieza"], -x + 8.7, 2.7, np)
			f += [["jp_mostrador0", 0.6, d - 2.1, 180], ["jp_mostrador0", 2.44, d - 2.1, 180], ["jp_mostrador0", 4.28, d - 2.1, 180], ["gd_cartel_farmacia", 2.4, d - 2.1, 180, h], ["gd_cartel_perfumeria", -x + 2.0, 4.0, 0, h], ["ph_silla_plastica", x - 0.5, 1.2, -90], ["ph_silla_plastica", x - 0.5, 1.9, -90], ["ph_planta_1", x - 0.5, 2.8, 0], ["gd_mural_belleza", -x + 0.10, 4.2, 90, 2.5], ["clock_wall", x - 0.05, 2.4, -90]]
			staff = [[1.6, d - 1.3, 180, "Medical_Female_02", "wait"], [3.6, d - 1.2, 0, "Medical_Male_03", "work_mid"]]
			act = [["shop", 1.6, d - 3.0, "Comprar"]]
			guests = [[-x + 1.5, 3.4, 90, "idle2"], [3.4, d - 3.0, 0, "wait"]]
		"hardware":
			o.band = "e8a010"; o.floor = "concrete"; o.fcol = "8b8c8a"; o.wall = "cfccc2"; o.look = "deposito"
			f += _wall(["gd_herramientas", "gd_herramientas", "gd_herramientas", "gd_pinturas"], -x + 0.14, 1.4, d - 0.6, 90, 1.9)
			f += _back(["gd_pinturas", "gd_auto", "gd_pinturas", "gd_auto", "ph_estanteria"], -x + 2.0, x - 1.4, d - 0.34)
			f += _aisle(["gd_auto", "gd_pinturas"], ["gd_pinturas", "gd_auto"], -x + 3.7, 3.0, 2)
			f += _aisle(["gd_pinturas", "gd_electro"], ["gd_auto", "gd_limpieza"], -x + 6.5, 3.0, 2)
			f += [["gd_mostrador_b", x - 2.4, 2.6, 180], ["ph_carro_herr", x - 0.6, 5.2, -90], ["ph_estanteria_1", x - 0.32, 7.0, -90], ["ph_rack", x - 0.36, 8.3, -90], ["ph_garrafa", x - 0.5, 4.2, 0], ["ph_matafuego", x - 0.3, 3.7, -90], ["ph_barril", x - 0.6, 0.7, 0], ["ph_carton", x - 1.5, 0.6, 20], ["ph_caja_herr", x - 1.7, 2.6, 160, 0.94], ["ph_balde", -x + 2.0, 0.5, 0], ["ph_neumatico", -x + 2.7, 0.5, 0], ["ph_neumatico", -x + 2.7, 0.5, 40, 0.22], ["gd_cartel_ferreteria", -x + 2.2, 4.6, 0, h], ["gd_cartel_pinturas", -x + 5.1, 4.6, 0, h]]
			staff = [[x - 2.4, 3.4, 180, "Construction_Male_02", "wait"]]
			act = [["shop", x - 2.4, 1.85, "Comprar"]]
			guests = [[-x + 1.2, 3.9, 90, "idle2"]]
		"petshop":
			o.band = "e8703c"; o.wall = "eae2d2"; o.fcol = "c8bfae"
			f += _wall(["gd_mascotas", "gd_mascotas", "gd_mascotas", "gd_mascotas"], -x + 0.34, 1.4, d - 1.0, 90)
			f += _back(["gd_mascotas", "gd_mascotas", "gd_mascotas"], -x + 0.8, 0.4, d - 0.34)
			f += _aisle(["gd_mascotas"], ["gd_mascotas"], -x + 3.4, 3.4, 2)
			f += [["aquarium", x - 0.36, d - 1.2, -90], ["aquarium", x - 0.36, d - 2.7, -90], ["cat_tree", x - 0.5, d - 4.2, -90], ["cat_tree", x - 1.5, d - 0.5, 180], ["kennel", x - 2.8, d - 0.8, 180], ["pet_bed", x - 1.6, 6.0, 0], ["pet_bed", x - 0.7, 5.6, 0], ["pet_bowl", x - 2.3, 6.1, 0], ["ph_pelota", x - 2.2, 5.2, 0], ["gd_mostrador", x - 2.0, 2.6, 180], ["rug_round", x - 1.6, 6.0, 0], ["gd_cartel_mascotas", -x + 1.9, 4.6, 0, h], ["ph_planta_2", x - 0.6, 0.6, 0], ["ph_gato_piedra", -x + 1.2, 0.5, 20], ["ph_canasto", x - 3.4, 0.6, 0]]
			staff = [[x - 2.0, 3.4, 180, "", "wait"]]
			act = [["shop", x - 2.0, 1.85, "Comprar"], ["adopt", x - 1.9, 7.0, "Adoptar una mascota"]]
			guests = [[-x + 1.5, 5.6, 90, "idle2"]]
		"electronics":
			o.band = "2440a8"; o.wall = "dfe2e8"; o.fcol = "b9bdc4"; o.led = "9fd0ff"
			f += _wall(["gd_electro", "gd_electro", "gd_electro", "gd_electro"], -x + 0.34, 1.4, d - 2.6, 90)
			f += [["gd_mesa_tel", -3.2, 2.9, 90], ["gd_mesa_tel", -3.2, 5.3, 90], ["gd_mesa_tel", -0.7, 2.9, 90], ["gd_mesa_tel", -0.7, 5.3, 90]]
			f += [["gd_teles", -x + 2.5, d - 0.14, 180], ["gd_teles", -x + 6.5, d - 0.14, 180], ["speaker", -x + 0.4, d - 0.5, 180], ["speaker", x - 5.1, d - 0.5, 180], ["ph_sofa_cuero", -x + 4.5, d - 2.3, 180], ["jp_vitrina_figuras", x - 1.0, d - 0.3, 180], ["jp_vitrina_figuras", x - 2.0, d - 0.3, 180], ["jp_escritorio_otaku", x - 3.6, d - 0.5, 180]]
			f += _wall(["gd_electro", "gd_revistas"], x - 0.34, 4.4, d - 1.4, -90) + _aisle(["gd_electro"], ["gd_revistas", "gd_electro"], 2.6, 4.4, 2)
			f += [["gd_mostrador_c", x - 2.2, 2.6, 180], ["jp_mecha", x - 0.6, 0.6, 200], ["gd_cartel_electro", -x + 1.8, 4.6, 0, h], ["ph_camara_seg", x - 0.1, 1.0, -90, 0.4], ["ph_planta_1", -x + 0.6, 0.6, 0]]
			staff = [[x - 2.2, 3.4, 180, "Business_Male_01", "wait"]]
			act = [["shop", x - 2.2, 1.85, "Comprar"]]
			guests = [[-2.3, 3.0, -90, "work_mid"], [0.2, 5.4, -90, "idle2"]]
		"clothes":
			o.look = "calido"; o.floor = "wood"; o.fcol = "8a6a4c"; o.wall = ["ded6ca", "c8c4bc", "8a8278", "e6dccb"][pick]; o.led = "ffdcb0"; o.band = "2a2624"; o.ceil = "c9c4ba"
			f += _wall(["gd_pared_ropa", "gd_pared_ropa_b", "gd_pared_ropa", "gd_pared_ropa_b"], -x + 0.14, 1.3, d - 1.6, 90, 2.0)
			f += _wall(["gd_pared_ropa_b", "gd_zapatos", "gd_pared_ropa"], x - 0.14, 1.3, d - 2.8, -90, 2.0)
			f += [["gd_mesa_ropa", -2.6, 3.4, 90], ["gd_mesa_ropa_b", 1.6, 3.4, 90], ["gd_perchero", -2.6, 5.7, 0], ["gd_perchero_b", 1.6, 5.7, 0], ["jp_maniqui0", -4.6, 0.75, 170], ["jp_maniqui1", -3.6, 0.65, 190], ["jp_maniqui2", 3.6, 0.65, 175], ["jp_maniqui0", 4.7, 0.75, 190], ["rug_persian", -0.5, 4.4, 90]]
			f += [["jp_probador", -x + 1.9, d - 0.62, 180], ["jp_probador", -x + 3.2, d - 0.62, 180], ["mirror_full", -x + 4.3, d - 0.18, 180], ["ph_otomana", -x + 3.2, d - 2.2, 0], ["jp_mostrador0", x - 2.6, d - 1.5, 180], ["ph_planta_1", x - 0.6, d - 0.6, 0], ["ph_jarron_3", x - 1.9, d - 1.5, 0, 0.92], ["art_color", x - 2.6, d - 0.06, 180, 0.0], ["pendant_trio", -2.6, 3.4, 90, h], ["pendant_trio", 1.6, 3.4, 90, h]]
			staff = [[x - 2.6, d - 0.75, 180, "Business_Female_01", "wait"]]
			act = [["clothes", x - 2.6, d - 2.3, "Ver la ropa"], ["clothes", -x + 2.5, d - 1.7, "Probador"]]
			guests = [[-x + 1.6, 4.4, 90, "idle2"], [-0.6, 3.0, -90, "wait"]]
		"furniture":
			o.look = "calido"; o.floor = "wood"; o.fcol = "8f7252"; o.wall = "d9d2c6"; o.led = "ffd9a8"; o.band = "4a3a2c"; o.ceil = "ccc7bd"
			f = [["ph_sofa_cuero", -x + 2.0, 1.1, 0], ["ph_ratona", -x + 2.0, 2.5, 0], ["ph_sillon_lounge", -x + 3.9, 2.4, -110], ["rug_persian", -x + 2.2, 2.3, 0], ["ph_lampara_brazo", -x + 0.6, 2.4, 0], ["ph_jarron_2", -x + 2.0, 2.5, 0, 0.39],
				["ph_biblioteca", -x + 0.36, 4.4, 90], ["ph_mueble_chino", -x + 0.36, 6.2, 90], ["ph_reloj_pie", -x + 0.4, 7.4, 90],
				["bed_canopy", x - 1.6, d - 1.5, 180], ["ph_mesita", x - 3.0, d - 0.5, 180], ["ph_comoda", x - 4.2, d - 0.42, 180], ["ph_espejo", x - 4.2, d - 0.06, 180, 0.0], ["rug_berber", x - 2.2, d - 2.4, 90],
				["sofa_boucle", -x + 2.4, d - 0.75, 180], ["ph_ratona_clasica", -x + 2.4, d - 2.2, 180], ["plant_ficus", -x + 4.4, d - 0.7, 0], ["triptych", -x + 2.4, d - 0.06, 180, 0.0],
				["gd_mostrador", x - 1.9, 4.2, 180], ["ph_arana_1", 0.9, 2.9, 0, h], ["ph_farol_techo", -x + 2.0, 2.4, 0, h], ["ph_planta_1", x - 0.6, 0.7, 0], ["art_fuji", x - 0.06, 6.2, -90, 0.0]]
			_table(f, "ph_mesa_comedor", "ph_silla_comedor", 0.9, 2.9, 0.0, 0)
			for q: Array in [[-0.55, -0.85, 0], [0.55, -0.85, 0], [-0.55, 0.85, 180], [0.55, 0.85, 180]]: f.append(["ph_silla_comedor", 0.9 + q[0], 2.9 + q[1], q[2]])
			f += [["ph_jarron_bronce", 0.9, 2.9, 0, 0.76], ["ph_vitrina", x - 0.40, 1.9, -90], ["loveseat_velvet", -0.4, 6.9, 180], ["armchair_egg", 1.6, 6.2, -70], ["table_nest", -0.4, 5.6, 0], ["rug_geo", 0.0, 6.0, 90], ["lamp_tripod", -1.7, 7.0, 0], ["art_sakura", -x + 0.06, 3.0, 90, 0.0], ["gallery_wall", -0.4, d - 0.06, 180, 0.0], ["desk_wood", 0.6, d - 0.5, 180], ["chair_task", 0.6, d - 1.3, 0], ["lamp_desk", 0.2, d - 0.5, 180, 0.76], ["art_wave", x - 0.06, 7.4, -90, 0.0], ["pendant_globe", 0.0, 6.0, 0, h]]
			staff = [[x - 1.9, 5.0, 180, "Business_Male_01", "wait"]]
			act = [["furniture", x - 1.9, 3.4, "Ver el catálogo"]]
			guests = [[-0.8, 4.6, 40, "idle2"]]
		"fastfood":
			var ramen := String(v.get("name", "")).contains("Ramen")
			o.look = "calido" if ramen else "market"; o.floor = "wood" if ramen else "tile"; o.fcol = "6a4a34" if ramen else "c8c0b6"; o.wall = "b59a78" if ramen else "e8ddcc"; o.led = "ffb868"; o.band = "a01c1c" if ramen else "d8261c"; o.ceil = "8a7a68" if ramen else "d8d4cc"
			if ramen:
				f = [["jp_barra1", -x + 2.0, d - 2.7, 180], ["jp_barra1", -x + 4.4, d - 2.7, 180], ["jp_cocina_ramen", -x + 2.4, d - 0.45, 180], ["jp_estante_botellas", -x + 5.0, d - 0.3, 180], ["jp_neon_ramen", x - 0.08, 6.6, -90, 0.0], ["jp_noren0", 0, 0.35, 180, 0.62], ["jp_boletera", x - 0.5, 1.2, -90], ["jp_tiras_menu", -x + 0.06, 5.0, 90, 0.0], ["jp_maneki", -x + 5.4, d - 2.7, 180, 1.0]]
				for i in 6: f.append(["jp_banqueta0", -x + 1.2 + i * 0.82, d - 3.5, 0])
				f.append(["gd_carta_ramen", -x + 3.2, d - 0.10, 180, 2.95])
			else:
				f = [["jp_mostrador2", -x + 1.5, d - 2.7, 180], ["jp_mostrador1", -x + 3.36, d - 2.7, 180], ["jp_mostrador2", -x + 5.22, d - 2.7, 180], ["stove", -x + 1.6, d - 0.4, 180], ["hood", -x + 1.6, d - 0.4, 180], ["fridge_double", -x + 5.4, d - 0.5, 180], ["gd_carta_hambur", -x + 3.4, d - 1.9, 180, 2.85]]
				f += [["jp_tele_menu", x - 0.6, 0.9, -110], ["range_pro", -x + 3.4, d - 0.45, 180], ["gd_mural_hambur", x - 0.10, 5.4, -90, 2.2]]
			f += [["gd_heladera", x - 1.2, d - 0.44, 180], ["jp_expendedora1", x - 3.0, d - 0.5, 180], ["jp_bandeja_retorno", x - 4.3, d - 0.4, 180], ["ph_planta_2", x - 0.6, 0.6, 0] if ramen else ["ph_planta_1", -x + 0.6, 0.7, 0], ["ph_tacho", x - 5.1, d - 0.4, 180]]
			for i in 3: _table(f, "table_small", "ph_silla_verde" if ramen else "chair_modern", x - 1.55, 2.3 + i * 2.05, 0.72, 2, "cm_guiso" if ramen else "cm_hamburguesa")
			for i in 2: _table(f, "table_small", "ph_silla_verde" if ramen else "chair_modern", -x + 1.55, 1.7 + i * 2.05, 0.72, 2, ["cm_pizza", "cm_helado"][i] if not ramen else ["cm_gyoza", "cm_guiso"][i])
			if wide:
				for i in 2: _table(f, "ph_mesa_redonda_g", "ph_silla_verde" if ramen else "chair_modern", x - 4.6, 2.2 + i * 2.6, 0.92, 4, ["cm_guiso", "cm_gyoza"][i] if ramen else ["cm_pizza", "cm_hamburguesa"][i])
			for i in 3: f.append(["ph_lampara_fabrica" if not ramen else "jp_farol0", x - 1.55, 2.3 + i * 2.05, 0, h])
			f.append(["gd_mural_ramen" if ramen else "gd_mural_hambur", -x + 0.10, 3.0, 90, 2.3])
			staff = [[-x + 2.4, d - 1.75, 180, "", "wait"], [-x + 3.6, d - 1.45, 0, "", "work_mid"]]
			act = [["food", -x + 2.6, d - 4.1, "Pedir"]]
			guests = [[x - 2.27, 2.3, 90, "sit_table"], [-x + 2.27, 3.75, -90, "sit_table"], [x - 0.83, 6.4, -90, "sit_table"]]
		"cafe":
			o.look = "calido"; o.floor = "wood"; o.fcol = "7a5a40"; o.wall = ["cbb89c", "7d8a74", "b4a08c", "8a96a0"][pick]; o.led = "ffc890"; o.band = "4a3226"; o.ceil = "a89a88"
			f = [["jp_vitrina_postres", -x + 1.6, d - 2.6, 180], ["jp_vitrina_postres", -x + 3.2, d - 2.6, 180], ["jp_mostrador1", -x + 4.95, d - 2.6, 180], ["counter_w", -x + 1.2, d - 0.4, 180], ["counter_w", -x + 2.0, d - 0.4, 180], ["counter_w", -x + 2.8, d - 0.4, 180], ["counter_w", -x + 3.6, d - 0.4, 180], ["coffee_machine", -x + 1.4, d - 0.42, 180, 0.92], ["coffee_machine", -x + 1.9, d - 0.42, 180, 0.92], ["ph_pava", -x + 2.6, d - 0.42, 180, 0.92], ["gd_carta_cafe", -x + 3.0, d - 0.10, 180, 2.75], ["gd_pan", x - 1.2, d - 0.36, 180], ["gd_heladera_l", x - 3.1, d - 0.44, 180]]
			f += [["ph_sofa_cuero", x - 0.6, 3.0, -90], ["ph_ratona_clasica", x - 1.9, 3.0, 90], ["ph_sillon_moderno", x - 3.0, 3.4, 90], ["rug_persian", x - 1.8, 3.0, 90], ["ph_biblioteca", x - 0.36, 6.0, -90], ["ph_planta_1", x - 0.6, 0.8, 0], ["ph_planta_2", -x + 0.6, 0.6, 0], ["gd_mural_cafe", -x + 0.10, 3.2, 90, 2.35], ["ph_calatea", x - 1.9, 3.0, 0, 0.36], ["ph_pizarra", 1.9, 1.0, 200], ["cm_porcion", x - 1.7, 2.6, 0, 0.42]]
			for i in 3: _table(f, "ph_mesa_redonda_g" if i == 1 else "table_small", "chair_wishbone", -x + 1.7 + (0.0 if i < 2 else 2.9), 1.8 + (i % 2) * 2.4 + (1.2 if i == 2 else 0.0), 0.86 if i == 1 else 0.74, 4 if i == 1 else 2, ["cm_wafle", "cm_cafe", "cm_torta"][i])
			for q: Array in [[-x + 1.7, 1.8], [-x + 1.7, 4.2], [-x + 4.6, 3.0]]: f.append(["ph_colgante", q[0], q[1], 0, h])
			if wide:      # mesa larga para compartir, jardineras y un rincon de lectura
				f += [["table_farm", 1.5, 6.5, 90], ["pendant_trio", 1.5, 6.5, 90, h], ["cm_te", 1.4, 6.0, 0, 0.76], ["cm_porcion", 1.7, 6.9, 0, 0.76], ["ph_florero_bronce", 1.5, 6.5, 0, 0.76], ["planter_box", 3.6, 4.7, 0], ["planter_box", 2.2, 4.7, 0], ["armchair_wing", x - 1.0, 8.0, -90], ["ph_mesita_cubo", x - 0.7, 7.2, 0], ["rug_geo", x - 1.5, 7.8, 90], ["green_wall", x - 0.06, 8.2, -90, 0.0]]
				for i in 6: f.append(["chair_wishbone", 1.5 + (0.72 if i % 2 else -0.72), 5.7 + (i / 2) * 0.8, -90 if i % 2 else 90])
			f += [["string_lights", -x + 0.06, 6.0, 90, 0.4], ["gallery_wall", x - 0.06, 3.0, -90, 0.0]]
			staff = [[-x + 4.9, d - 1.75, 180, "", "wait"], [-x + 2.0, d - 1.3, 0, "", "work_mid"]]
			act = [["food", -x + 4.9, d - 3.6, "Pedir"]]
			guests = [[-x + 0.96, 1.8, 90, "sit_table"], [-x + 1.7, 5.06, 180, "sit_table"], [-x + 3.86, 3.0, 90, "sit_table"]]
		"restaurant":
			o.look = "calido"; o.floor = "marble" if pick % 2 else "wood"; o.fcol = "8a7c6a" if pick % 2 else "5c4030"; o.wall = ["9a7460", "7a8e80", "a8927a", "74829c"][pick]; o.led = "ffb060"; o.band = "2a1c14"; o.ceil = "8a7c6c"
			f = [["jp_barra0", -x + 1.6, d - 2.4, 180], ["jp_barra0", -x + 4.0, d - 2.4, 180], ["gd_vinos", -x + 1.4, d - 0.34, 180], ["gd_vinos", -x + 3.24, d - 0.34, 180], ["stool_back", -x + 1.2, d - 3.2, 0], ["stool_back", -x + 2.15, d - 3.2, 0], ["stool_back", -x + 3.1, d - 3.2, 0], ["stool_back", -x + 4.05, d - 3.2, 0], ["piano", x - 1.7, d - 1.7, 200], ["ph_barril_vino", -x + 5.2, d - 0.5, 0], ["ph_vinos", -x + 5.2, d - 0.5, 180, 0.88], ["ph_planta_1", x - 0.6, 0.7, 0], ["plant_ficus", -x + 0.7, 0.7, 0], ["ph_jarron_4", -x + 5.0, d - 2.2, 0, 1.0], ["fireplace", x - 0.32, 5.9, -90], ["ph_biombo", 1.9, 7.6, 60], ["gallery_wall", -0.4, d - 0.06, 180, 0.0], ["string_lights", -x + 0.06, 3.4, 90, 0.5], ["gd_carta_resto", -x + 0.10, d - 5.4, 90, 2.35], ["triptych", x - 0.06, 3.2, -90, 0.0]]
			var tops := ["cm_sushi", "cm_pescado", "cm_pizza", "cm_guiso", "cm_torta"]
			for i in 7:
				var tx: float = [-x + 2.0, -x + 2.0, x - 4.6, x - 1.6, x - 3.2, x - 1.7, 0.6][i]
				var tz: float = [1.9, 4.6, 1.9, 3.9, 5.9, 1.5, 4.4][i]
				_table(f, "ph_mesa_redonda_g" if i % 2 == 0 else "table_small", "ph_silla_comedor", tx, tz, 0.90 if i % 2 == 0 else 0.80, 4 if i % 2 == 0 else 2, tops[i % 5])
				f.append([["ph_farol_techo", "pendant_globe"][i % 2], tx, tz, 0, h])
			staff = [[-x + 2.6, d - 1.4, 180, "Business_Male_01", "wait"], [-2.0, d - 5.2, 200, "Business_Female_01", "idle2"]]
			act = [["food", -x + 2.6, d - 4.0, "Pedir"]]
			guests = [[-x + 2.0, 1.0, 0, "sit_table"], [-x + 1.1, 1.9, 90, "sit_table"], [x - 2.4, 3.9, 90, "sit_table"], [x - 4.1, 5.9, 90, "sit_table"]]
		"bar":
			o.look = "oscuro"; o.floor = "wood"; o.fcol = "7a5a46"; o.wall = "6a5a72"; o.led = "ff2aa0"; o.band = "2a2430"; o.ceil = "5a5464"
			o.lights = [[-x + 2.6, 2.7, d - 2.9, 2.2, "ffb878", 7.0], [x - 2.3, 2.6, d - 2.3, 1.8, "ffd9a0", 5.0], [-x + 2.4, 2.8, 2.4, 1.5, "ff6ab8", 7.0], [x - 2.6, 2.8, 2.4, 1.5, "7a8cff", 7.0]]
			f = [["jp_barra_bar0", -x + 1.6, d - 2.3, 180], ["jp_barra_bar1", -x + 4.0, d - 2.3, 180], ["bar_shelf", -x + 2.4, d - 0.2, 180], ["gd_vinos", -x + 5.4, d - 0.34, 180], ["pool_table", x - 2.3, d - 2.3, 90], ["ph_dardos", x - 0.06, 3.4, -90, 0.0], ["foosball", x - 1.2, 1.8, 90], ["jp_neon_gato", -x + 0.06, 3.0, 90, 0.0], ["neon_akai", x - 0.08, 6.0, -90, 0.0], ["ph_barril_vino", 0.4, d - 0.5, 0], ["ph_planta_2", -x + 0.6, 0.6, 0]]
			for i in 5: f.append(["jp_banqueta1", -x + 1.0 + i * 0.86, d - 3.1, 0])
			for i in 3: _table(f, "ph_mesa_redonda_g", "stool_back", -x + 1.6 + i * 2.5, 2.0 + (i % 2) * 1.5, 0.8, 3, ["cm_trago", "cm_brochetas", "cm_trago"][i])
			f.append(["ph_lampara_fabrica", x - 2.3, d - 2.3, 0, h])
			staff = [[-x + 2.6, d - 1.4, 180, "Business_Male_01", "wait"]]
			act = [["food", -x + 2.6, d - 3.9, "Pedir"]]
			guests = [[-x + 1.6, 1.2, 0, "sit_table"], [0.4, d - 3.4, 60, "idle2"]]
		"club":
			o.look = "oscuro"; o.floor = "concrete"; o.fcol = "5a5a6c"; o.wall = "5c5284"; o.led = "ff2aa0"; o.band = "1c1a28"; o.ceil = "4a4660"
			o.lights = [[-x + 2.6, 2.7, d - 2.9, 1.9, "ffb070", 6.0], [0.4, 3.0, 4.4, 2.2, "ff3ab0", 7.0], [4.0, 3.0, 4.6, 2.2, "4a9cff", 7.0], [-x + 2.2, 2.8, 2.6, 1.8, "a06aff", 7.0]]
			f = [["jp_barra_bar2", -x + 1.6, d - 2.3, 180], ["jp_barra_bar2", -x + 4.0, d - 2.3, 180], ["bar_shelf", -x + 2.6, d - 0.2, 180], ["jp_dj", 2.8, d - 1.2, 180], ["speaker", 0.8, d - 0.6, 180], ["speaker", 4.8, d - 0.6, 180], ["booth_seat", x - 0.6, 2.4, -90], ["booth_seat", x - 0.6, 4.6, -90], ["jp_luces", 2.4, 4.6, 0, h], ["jp_bola", 2.4, 3.8, 0, h], ["neon_sign", -x + 0.12, 4.0, 90], ["jp_neon_estrella", -x + 0.06, 2.2, 90, 0.0], ["neon_akai", x - 0.08, 6.6, -90, 0.0]]
			for i in 4: f.append(["jp_banqueta2", -x + 1.2 + i * 0.95, d - 3.1, 0])
			staff = [[2.8, d - 0.55, 180, "Female_Party_02", "dance2"], [-x + 2.6, d - 1.4, 180, "Business_Male_01", "wait"]]
			guests = [[1.0, 5.2, 0, "dance"], [2.4, 4.4, 160, "dance2"], [0.0, 3.6, 60, "dance2"], [3.4, 5.8, 200, "dance"], [-1.4, 5.4, 110, "dance"]]
			act = [["dance", 1.8, 5.0, "Bailar"], ["food", -x + 2.6, d - 3.9, "Pedir"]]
		"arcade":
			o.look = "oscuro"; o.floor = "carpet"; o.fcol = "4a4070"; o.wall = "5a4c8c"; o.led = "a040ff"; o.band = "201a34"; o.ceil = "3e3860"
			o.lights = [[-x + 2.4, 3.0, 3.0, 2.0, "b48cff", 7.5], [x - 2.4, 3.0, 3.0, 2.0, "6ab0ff", 7.5], [-x + 2.4, 3.0, d - 3.0, 2.0, "ff7ac8", 7.5], [x - 2.4, 3.0, d - 3.0, 2.0, "fff0dc", 7.5]]
			f = [["arcade", -x + 0.6, 1.6, 90], ["arcade", -x + 0.6, 2.8, 90], ["kn_fichin", -x + 0.75, 4.1, 90], ["kn_fichin", -x + 0.75, 5.2, 90], ["arcade", -x + 0.6, 6.4, 90], ["arcade", -x + 0.6, 7.6, 90], ["jp_garra0", x - 0.7, 3.4, -90], ["jp_garra1", x - 0.7, 4.9, -90], ["kn_garra", x - 0.75, 6.5, -90], ["kn_baile", -0.9, d - 1.3, 180], ["jp_taiko_juego", 1.4, d - 1.0, 180], ["jp_gachas", x - 0.4, 1.4, -90], ["kn_flipper", -1.8, 3.0, 90], ["kn_flipper", -1.8, 4.5, 90], ["kn_hockey", 1.2, 4.0, 90], ["kn_basquet", -x + 1.9, d - 1.5, 180], ["jp_mostrador3", x - 2.2, d - 1.6, 180], ["jp_vitrina_figuras", x - 1.4, d - 0.3, 180], ["kn_premios", x - 2.9, d - 0.5, 180], ["neon_akai", -x + 0.08, 3.4, 90, 0.0], ["jp_neon_estrella", x - 0.06, 5.4, -90, 0.0]]
			staff = [[x - 2.2, d - 0.98, 180, "", "wait"]]
			act = [["arcade", -x + 1.5, 1.6, "Jugar una ficha (¥150)"], ["arcade", -x + 1.7, 4.1, "Jugar una ficha (¥150)"], ["arcade", x - 1.7, 5.1, "Jugar una ficha (¥150)"]]
			guests = [[-x + 1.5, 6.4, -90, "work_mid"], [x - 1.6, 3.4, 90, "work_mid"]]
		"barber":
			o.look = "calido"; o.floor = "tile"; o.fcol = "5a5550"; o.wall = "a8b0a6"; o.led = "ffe0b8"; o.band = "2a2c2a"
			f = [["ph_barbero", -x + 1.5, 2.4, -90], ["ph_barbero", -x + 1.5, 4.6, -90], ["ph_barbero", -x + 1.5, 6.8, -90], ["jp_espejo_salon", -x + 0.22, 2.4, 90, 0.0], ["jp_espejo_salon", -x + 0.22, 4.6, 90, 0.0], ["jp_espejo_salon", -x + 0.22, 6.8, 90, 0.0], ["gd_perfumeria", 0.4, d - 0.34, 180], ["gd_perfumeria", 2.24, d - 0.34, 180], ["jp_mostrador0", x - 2.0, 3.0, 180], ["ph_sofa_cuero", x - 0.6, 6.6, -90], ["ph_ratona", x - 1.8, 6.6, 90], ["jp_revistas", x - 0.4, 8.6, -90], ["ph_planta_1", x - 0.6, 0.8, 0], ["ph_planta_2", -x + 0.6, 0.6, 0], ["ph_ventilador_techo", 0, 3.0, 0, h], ["gd_mural_belleza", x - 0.10, 6.6, -90, 2.3], ["ph_boombox", x - 1.6, 3.0, 180, 0.92], ["rug_persian", 0.2, 5.6, 90], ["ph_cuadro_1", x - 0.06, 4.6, -90, 0.0], ["ph_cuadro_2", x - 0.06, 8.6, -90, 0.0], ["ph_aparador", -2.6, d - 0.36, 180], ["ph_jarron_2", -3.2, d - 0.36, 0, 0.68], ["ph_reloj_mesa", -2.2, d - 0.36, 180, 0.68], ["triptych", -2.6, d - 0.06, 180, 0.3], ["ph_estufa_ceramica", x - 0.9, d - 0.9, 200], ["ph_vitrina", -x + 1.4, d - 0.40, 180], ["pendant_globe", 0.2, 5.6, 0, h], ["ph_sillon_lounge", 0.9, 6.6, 160], ["ph_mesita_cubo", -0.2, 6.6, 0]]
			staff = [[-x + 2.6, 4.6, -90, "", "work_mid"], [x - 2.0, 3.8, 180, "", "wait"]]
			act = [["barber", -x + 2.5, 2.4, "Cambiar el peinado"], ["barber", x - 2.0, 2.2, "Cambiar el peinado"]]
			guests = [[-x + 1.5, 4.6, -90, "sit"]]
		"gym":
			o.look = "deposito"; o.floor = "concrete"; o.fcol = "777a80"; o.wall = "a2a8ae"; o.led = "3affc0"; o.band = "2f6f5c"; o.ceil = "7a7e84"
			f = [["treadmill", -x + 1.2, 1.6, 180], ["treadmill", -x + 2.6, 1.6, 180], ["treadmill", -x + 4.0, 1.6, 180], ["bike_static", x - 1.2, 5.0, -90], ["bike_static", x - 1.2, 6.2, -90], ["bench_press", 0.6, 5.0, 0], ["bench_press", 0.6, 7.6, 0], ["dumbbells", 0.6, d - 0.4, 180], ["weights", x - 1.3, 8.0, -90], ["punching_bag", x - 1.4, d - 1.2, 0, 0.0], ["mirror", -x + 0.05, 4.4, 90], ["mirror", -x + 0.05, 5.1, 90], ["mirror", -x + 0.05, 5.8, 90], ["mirror", -x + 0.05, 6.5, 90], ["mirror", -x + 0.05, 7.2, 90], ["yoga_mat", -x + 1.6, 5.2, 90], ["yoga_mat", -x + 1.6, 6.5, 90], ["jp_mostrador0", x - 2.0, 2.4, 180], ["jp_expendedora1", -x + 0.55, d - 1.0, 90], ["speaker", -1.4, d - 0.4, 180], ["ph_planta_1", x - 0.6, 0.7, 0], ["gd_heladera", -x + 2.6, d - 0.44, 180], ["neon_akai", x - 0.08, 6.6, -90, 0.0]]
			staff = [[x - 2.0, 3.2, 180, "Sports_Female_02", "wait"]]
			act = [["gym", -x + 1.2, 2.7, "Correr en la cinta"], ["gym", -x + 4.0, 2.7, "Correr en la cinta"], ["gym", x - 2.3, 8.0, "Levantar pesas"], ["shop", x - 2.0, 1.6, "Bebidas y pases"]]
			guests = [[-x + 2.6, 1.5, 180, "run_slow"], [-x + 1.6, 6.5, 90, "stretch"]]
		"gas":
			o.band = "d8261c"
			f += _back(["gd_heladera", "gd_heladera", "gd_heladera_l", "gd_frio", "gd_heladera"], -x + 0.4, x - 5.4, d - 0.44)
			f += _wall(["gd_pan", "gd_snacks", "gd_ramen"], -x + 0.34, 1.6, d - 1.2, 90)
			f += _aisle(["gd_snacks", "gd_auto"], ["gd_ramen", "gd_bebidas"], -x + 3.4, 2.8, 2)
			f += _aisle(["gd_auto", "gd_limpieza"], ["gd_snacks", "gd_almacen"], -x + 6.2, 2.8, 2)
			f += [["gd_mostrador_b", x - 2.4, 2.8, 180], ["atm", x - 0.55, 6.0, -90], ["jp_expendedora0", x - 0.5, 7.4, -90], ["gd_carta_cafe", x - 0.10, 3.4, -90, 2.4], ["gd_mural_hambur", -x + 3.6, d - 0.10, 180, 2.9], ["gd_auto", x - 1.5, d - 0.34, 180], ["gd_auto", x - 3.34, d - 0.34, 180], ["gd_impulso", x - 4.2, 2.8, 180], ["ph_tacho", x - 0.5, 0.6, 0]]
			staff = [[x - 2.4, 3.6, 180, "Construction_Male_02", "wait"]]
			act = [["shop", x - 2.4, 2.0, "Comprar"], ["atm", x - 1.5, 6.0, "Usar el cajero"], ["job_here", x - 5.2, 1.4, "Turno de playero"]]
			guests = [[-x + 1.8, d - 1.9, 0, "wait"]]
		"hotel":
			o.look = "calido"; o.floor = "marble"; o.fcol = "a89c8a"; o.wall = ["7c6a5a", "4c5a60", "8a7260", "5a4a52"][pick]; o.led = "ffb868"; o.band = "2c2018"; o.ceil = "b8ac9a"
			f = [["reception", -1.5, d - 2.2, 180], ["reception", 1.5, d - 2.2, 180], ["triptych", 0, d - 0.06, 180, 0.0], ["ph_sofa_clasico", -x + 0.6, 2.6, 90], ["ph_sofa_clasico", -x + 0.6, 4.6, 90], ["ph_ratona_clasica", -x + 1.9, 3.6, 0], ["ph_sillon_moderno", -x + 3.2, 3.6, -90], ["rug_persian", -x + 2.0, 3.6, 90], ["ph_arana_china", 0, 3.6, 0, h], ["rug_persian", 0, 3.4, 90], ["ph_comoda_china", x - 0.42, 3.0, -90], ["ph_jarron_antiguo", x - 0.42, 3.0, 0, 0.9], ["ph_espejo", x - 0.06, 3.0, -90, 0.0], ["ph_reloj_pie", x - 0.4, 4.6, -90], ["ph_planta_1", x - 0.7, 0.8, 0], ["plant_ficus", -x + 0.7, 0.8, 0], ["atm", x - 0.55, 6.0, -90], ["ph_valija", 2.9, d - 3.2, 30], ["ph_jarron_1", -x + 1.9, 3.6, 0, 0.45], ["plant_ficus", x - 0.8, d - 0.7, 0], ["plant_ficus", -x + 0.8, d - 0.7, 0]]
			staff = [[-1.5, d - 1.1, 180, "Business_Female_01", "wait"]]
			act = [["hotel", -1.5, d - 3.3, "Pedir una habitación"], ["atm", x - 1.5, 6.0, "Usar el cajero"]]
			guests = [[-x + 0.75, 2.6, 90, "sit"]]
	o["f"] = f; o["staff"] = staff; o["guests"] = guests; o["act"] = act
	return o
