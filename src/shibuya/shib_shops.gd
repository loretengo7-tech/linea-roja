class_name ShibShops
extends RefCounted
## Locales de Shibuya: cada tema tiene su receta (barra de ramen, konbini, casa de anime, sento...) y un acomodador que respeta
## puertas, pasillos y medidas reales del hueco. Devuelve el mismo plano que InteriorPlans.shop.

## Lo que se pide o se compra en cada tema.
const MENU := {
	"cabinas": ["r_tonkotsu", "kaedama", "egg_aji", "beer", "matcha"], "chuka": ["r_shoyu", "gyoza", "chahan", "dimsum", "beer", "cola"], "barra_mayu": ["r_mayu", "egg_aji", "gyoza", "beer"], "barra_gyokai": ["r_gyokai", "egg_aji", "onigiri", "beer"],
	"llamas": ["r_miso", "gyoza", "egg_aji", "beer", "highball"], "tsukemen": ["r_tsukemen", "kaedama", "gyoza", "ramune"], "rojo": ["r_tantan", "r_miso", "dimsum", "beer"], "blanco": ["r_yuzu", "r_shio", "egg_aji", "umeshu"], "montana": ["r_jiro", "egg_aji", "cola"],
	"luna": ["r_shio", "r_yuzu", "onigiri", "matcha"], "cinta": ["sushi_salmon", "maki", "tamago", "sushi_set", "matcha", "beer"], "barra": ["sushi_set", "sushi_salmon", "maki", "tamago", "sake"], "gyukatsu": ["gyukatsu", "bento", "beer"], "gyudon": ["gyudon", "egg_aji", "tea"],
	"soba": ["soba", "udon", "onigiri", "tea"], "udon": ["udon", "tendon", "onigiri", "tea"], "takoyaki": ["takoyaki", "ramune", "beer"], "curry": ["curry", "egg_aji", "latte"], "tempura": ["tendon", "soba", "tea"], "okonomi": ["okonomi", "yakitori", "beer"],
	"yakiniku": ["yakiniku", "gyoza", "beer", "highball"], "nabe": ["nabe", "oden", "sake"], "hamburguesa": ["burger", "snack", "cola", "icecream"], "karaage": ["karaage", "beer", "ramune"], "omurice": ["omurice", "melon_soda", "parfait"], "unagi": ["unagi", "sake", "tea"],
	"familiar": ["burger", "omurice", "curry", "parfait", "melon_soda", "latte"], "izakaya": ["yakitori", "karaage", "gyoza", "sushi_set", "beer", "sake", "highball"], "yokocho": ["yakitori", "okonomi", "oden", "r_shoyu", "beer", "sake"], "taberna": ["oden", "yakitori", "sake", "beer", "umeshu"],
	"whisky": ["highball", "wine", "umeshu"], "discobar": ["highball", "beer", "umeshu"], "club": ["highball", "energy", "beer", "water"], "livehouse": ["beer", "highball", "cola"],
	"cruce": ["latte", "matcha", "cake", "sando", "cookie_"], "kissa": ["siphon", "melon_soda", "pancake", "sandwich"], "kawaii": ["parfait", "candyfloss", "melon_soda", "cake"], "maid": ["omurice", "parfait", "latte", "melon_soda"], "gatos": ["latte", "cake", "juice"], "matcha": ["matcha", "dango", "wagashi", "icecream"],
	"perlas": ["boba", "matcha", "juice"], "crepes": ["crepe", "icecream", "juice"], "taiyaki": ["taiyaki", "tea", "icecream"], "donas": ["donut", "latte", "juice"], "helados": ["icecream", "parfait", "melon_soda"], "panaderia": ["melonpan", "croiss", "sando", "latte"], "wagashi": ["wagashi", "dango", "matcha"],
	"dulces": ["candyfloss", "chocolate", "icecream"], "tete": ["matcha", "wagashi", "dango", "tea"], "konbini": ["onigiri", "bento", "sando", "melonpan", "snack", "water", "tea", "cola", "energy", "coffee", "beer", "manga", "flowers", "bandage", "mask"],
	"depachika": ["bento", "sushi_set", "dimsum", "wagashi", "cake", "fruit", "bread", "meat", "fish", "chicken", "cheese", "eggs", "rice", "tomato", "lettuce", "potato", "milk", "tea_bags", "sake", "chocolate", "bouquet_big"],
	"donki": ["snack", "cola", "energy", "cosmetics", "mask", "chocolate", "capsule_toy", "headset", "book", "soap", "pet_food", "stationery", "fan", "ramune"], "farmacia": ["medkit", "bandage", "vitamins", "soap", "mask", "cosmetics", "water"], "cosmetica": ["cosmetics", "mask", "soap", "vitamins"],
	"cienyen": ["stationery", "snack", "soap", "fan", "tea_bags", "pet_ball", "chocolate"], "sake": ["sake", "umeshu", "beer", "wine", "highball"], "zakka": ["stationery", "fan", "omamori", "chocolate", "book"], "manos": ["toolbox", "stationery", "repair_kit", "book"],
	"libros": ["book", "light_novel", "manga", "stationery", "latte"], "manga": ["manga", "light_novel", "cards", "stationery"], "mandala": ["manga", "light_novel", "cards", "capsule_toy"], "shonen": ["manga", "cards", "fan"], "cartas": ["cards", "manga", "ramune"], "flores": ["flowers", "bouquet_big"],
	"mascotas": ["pet_food", "pet_treat", "pet_ball", "pet_shampoo"], "camara": ["camera_pro", "headset", "vitamins"], "fruta": ["headset", "camera_pro"], "cine": ["snack", "cola", "chocolate", "icecream"], "joyas": ["ring", "omamori"], "lentes": ["fan", "ring"], "sento": ["milk", "ramune", "soap", "icecream"], "santuario": ["omamori", "fan"],
	"componentes": ["toolbox", "repair_kit", "headset"], "gamer": ["headset", "energy", "camera_pro"], "kebab": ["kebab", "karaage", "cola", "ramune", "beer"], "trenes": ["toolbox", "book", "capsule_toy"], "recuerdos": ["fan", "omamori", "stationery", "chocolate", "wagashi", "tea_bags", "capsule_toy"], "dagashi": ["ramune", "snack", "chocolate", "candyfloss", "capsule_toy", "cards", "pet_ball"],
}
## Muebles que vende cada tema (se entregan en tu casa).
const GOODS := {
	"figuras": ["jp_figura", "jp_mecha", "jp_vitrina_figuras", "jp_estante_cubos"], "robots": ["jp_mecha", "jp_afiche4", "jp_vitrina_figuras"], "monstruos": ["jp_peluche", "jp_alfombra0", "jp_alfombra1"], "juguetes": ["jp_peluche", "teddy", "play_tent", "slide", "jp_taiko"],
	"manga": ["jp_estante_manga", "jp_afiche", "jp_tapiz"], "mandala": ["jp_estante_manga", "jp_figura", "jp_vitrina_figuras", "jp_tele", "ph_tele_retro"], "shonen": ["jp_afiche", "jp_figura", "jp_tapiz", "jp_mecha"], "idols": ["jp_afiche0", "jp_afiches", "jp_neon_estrella", "jp_silla_rosa", "jp_karaoke", "jp_tapiz"],
	"consolas": ["console", "ph_consola", "jp_escritorio_otaku", "chair_gamer", "setup_gamer", "tv_large", "jp_alfombra"], "retro": ["ph_tele_retro", "jp_candy", "kn_fichin", "ph_consola", "arcade", "kn_flipper"], "zakka": ["jp_maneki", "jp_darumas", "jp_kokeshi", "jp_furin", "vase_flowers", "jp_farol", "ph_reloj_mesa"],
	"manos": ["shelf_ladder", "jp_estante_cubos", "desk_wood", "jp_celosia", "easel"], "cienyen": ["jp_farol", "jp_furin", "jp_abanico", "ph_canasto", "ph_maceta", "vase_big"], "torre": ["record_player", "ph_boombox", "speaker", "jp_vinilos"], "usados": ["record_player", "jp_vinilos", "ph_casetera"], "instrumentos": ["guitar", "drums", "piano", "ph_ukelele", "jp_taiko", "jp_guitarras"],
	"camara": ["tv_large", "tv_wall", "console", "microwave", "robot", "ph_proyector", "computer_gamer"], "fruta": ["computer", "setup_gamer", "smart_hub", "speaker"], "componentes": ["ph_pc_vieja", "computer", "smart_hub", "robot", "ph_boombox", "ph_walkman"], "gamer": ["setup_gamer", "computer_gamer", "chair_gamer", "jp_escritorio_otaku", "table_neon", "led_strip", "tv_large"], "trenes": ["jp_mecha", "jp_estante_cubos", "ph_reloj_mesa"], "recuerdos": ["jp_maneki", "jp_darumas", "jp_kokeshi", "jp_farol", "jp_abanico", "jp_furin", "jp_noren"], "tete": ["jp_chabudai", "jp_zabuton", "jp_tokonoma", "jp_ikebana"], "kimono": ["jp_kimono", "jp_rollo", "jp_abanico", "jp_biombo", "screen_byobu"],
}


class Room:
	var x: float
	var w: float
	var d: float
	var h: float
	var dx := 0.0                ## centro de la puerta
	var f: Array = []            ## [id, x, z, giro, y]
	var occ: Array = []          ## [Rect2, y0, y1]
	var out: Array = []          ## lo que va afuera, en la vereda o sobre el frente
	var staff: Array = []
	var guests: Array = []
	var act: Array = []
	var fit := ""                ## ropa del personal
	var rng := RandomNumberGenerator.new()

	func _init(w_: float, d_: float, h_: float, door: float, seed_: int) -> void:
		w = w_
		x = w_ * 0.5
		d = d_
		h = h_
		dx = clampf(door, -x + 1.0, x - 1.0)
		rng.seed = seed_
		occ.append([Rect2(dx - 0.75, -0.2, 1.5, 1.5), 0.0, 2.3])

	static func foot(id: String, px: float, pz: float, rot: float) -> Rect2:
		var a := Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3.ZERO) * Models.furn_box(id)
		return Rect2(px + a.position.x, pz + a.position.z, a.size.x, a.size.z)

	func ok(r: Rect2, y0: float, y1: float) -> bool:
		if r.position.x < -x - 0.02 or r.end.x > x + 0.02 or r.position.y < 0.02 or r.end.y > d + 0.02:
			return false
		r = r.grow(-minf(0.006, minf(r.size.x, r.size.y) * 0.4))
		for o: Array in occ:
			if o[2] > y0 + 0.02 and o[1] < y1 - 0.02 and (o[0] as Rect2).intersects(r):
				return false
		return true

	func put(id: String, px: float, pz: float, rot: float, y := 0.0) -> void:
		var b := Models.furn_box(id)
		f.append([id, px, pz, rot, y])
		occ.append([foot(id, px, pz, rot), b.position.y + y, b.end.y + y])

	func try_(id: String, px: float, pz: float, rot: float, y := 0.0, front := 0.0) -> bool:
		var b := Models.furn_box(id)
		var r := foot(id, px, pz, rot)
		if not ok(r, b.position.y + y, b.end.y + y):
			return false
		if front > 0.0:      # que quede paso por delante
			var o := Vector2(sin(deg_to_rad(rot)), cos(deg_to_rad(rot))) * front
			if not ok(r.expand(r.position + o).expand(r.end + o).grow(0.1).intersection(Rect2(-x, 0.03, w, d - 0.05)), 0.0, 1.2):
				return false
		put(id, px, pz, rot, y)
		return true

	static func turn(s: String) -> float: return {"L": 90.0, "R": -90.0, "B": 180.0, "F": 0.0}[s]
	func span(s: String) -> float: return d if s in ["L", "R"] else w

	func at(s: String, a: float, deep: float) -> Vector2:
		match s:
			"L": return Vector2(-x + deep, a)
			"R": return Vector2(x - deep, a)
			"B": return Vector2(-x + a, d - deep)
		return Vector2(-x + a, deep)

	## Fila contra una pared: "id*3,otro". Lo que no entra se saltea.
	func row(s: String, ids: String, a := 0.14, b := 99.0, gap := 0.04, lift := 0.0, back := 0.1) -> void:
		var e := minf(b, span(s) - 0.12)
		for tok: String in ids.split(",", false):
			var id := tok.get_slice("*", 0).strip_edges()
			var n := int(tok.get_slice("*", 1)) if tok.contains("*") else 1
			var bx := Models.furn_box(id)
			for i in n:
				while a + bx.size.x <= e:
					var c := a + bx.size.x * 0.5 + (bx.get_center().x if s in ["L", "B"] else -bx.get_center().x)
					var p := at(s, c, back - bx.position.z)
					if try_(id, p.x, p.y, turn(s), lift):
						a += bx.size.x + gap
						break
					a += 0.12

	## Cuadros, afiches y luces de pared repartidos en lo que quedo libre.
	func art(ids: String, sides := "LRB", gap := 0.45, lift := 0.0) -> void:
		var l := ids.split(",")
		var k := rng.randi() % l.size()
		for s in sides:
			var a := 0.35 + rng.randf() * 0.3
			while a < span(s) - 0.6:
				var id := l[k % l.size()].strip_edges()
				var bx := Models.furn_box(id)
				if a + bx.size.x > span(s) - 0.2:
					break
				var p := at(s, a + bx.size.x * 0.5, 0.1 - bx.position.z)
				if try_(id, p.x, p.y, turn(s), lift):
					a += bx.size.x + gap
					k += 1
				else:
					a += 0.2

	## Mostrador o barra paralela a una pared: atras `backs`, en el medio el personal, adelante banquetas. Devuelve el punto de atencion.
	func counter(s: String, id: String, backs := "", stool := "", a := 0.14, b := 99.0, n := 9, aisle := 0.8) -> Vector2:
		var e := minf(b, span(s) - 0.12)
		row(s, backs, a, e)
		var deep := 0.1
		for t: String in backs.split(",", false):
			var q := Models.furn_box(t.get_slice("*", 0).strip_edges())
			if q.position.y < 0.9:
				deep = maxf(deep, 0.1 + q.size.z)
		var bx := Models.furn_box(id)
		var dc := deep + aisle - bx.position.z
		var c := a
		var first := -1.0
		var last := 0.0
		var k := 0
		while c + bx.size.x <= e and k < n:
			var p := at(s, c + bx.size.x * 0.5, dc)
			if try_(id, p.x, p.y, turn(s)):
				first = c if first < 0.0 else first
				c += bx.size.x
				last = c
				k += 1
			elif first >= 0.0:
				break
			else:
				c += 0.12
		if first < 0.0:
			return Vector2(dx, 2.0)
		var p0 := at(s, first, deep)
		var p1 := at(s, last, dc)
		occ.append([Rect2(minf(p0.x, p1.x), minf(p0.y, p1.y), absf(p0.x - p1.x), absf(p0.y - p1.y)), 0.0, 2.0])
		var front := dc + bx.end.z
		if stool != "":
			for i in int((last - first - 0.2) / 0.7):
				var q := at(s, first + 0.45 + i * 0.7, front + 0.26)
				if try_(stool, q.x, q.y, turn(s)):
					guests.append([q.x, q.y, turn(s) + 180.0, "sit_table", 0.22])
		else:
			occ.append([Rect2(at(s, first, front), Vector2.ZERO).expand(at(s, last, front + 0.6)), 0.0, 2.0])
		for i in k:
			if i % 2 == 0:
				var q := at(s, first + bx.size.x * (i + 0.5), deep + aisle * 0.5)
				staff.append([q.x, q.y, turn(s), fit, "work_mid" if i == 0 and stool != "" else "wait"])
		return at(s, (first + last) * 0.5, front + (0.75 if stool == "" else 0.8))

	## Muebles sueltos en el centro, por filas.
	func isl(ids: String, rot: float, gx := 1.0, gz := 0.9, x0 := -99.0, z0 := 1.7, x1 := 99.0, z1 := 99.0, most := 99) -> void:
		var l := ids.split(",")
		rot = 180.0 if rot == 0.0 else rot      # la cara buena mira a la puerta
		var k := 0
		var z := z0
		while z < minf(z1, d) and k < most:
			var px := maxf(x0, -x + 0.9)
			var tall := 0.0
			while px < minf(x1, x - 0.5) and k < most:
				var id := l[k % l.size()].strip_edges()
				var r := foot(id, 0, 0, rot)
				if ok(Rect2(px, z, r.size.x, r.size.y).grow_individual(0.72, 0.5, 0.72, 0.5), 0.0, 1.0) and px + r.size.x < x1:
					put(id, px - r.position.x, z - r.position.y, rot)
					k += 1
					px += r.size.x + gx
					tall = maxf(tall, r.size.y)
				else:
					px += 0.15
			z += tall + gz if tall > 0.0 else 0.2

	## Mesa con sillas en el lugar libre que encuentre. `n`: sillas (2 o 4).
	func tables(table: String, chair: String, most := 9, n := 2, z0 := 1.5, side := false) -> void:
		var t := Models.furn_box(table).size
		var cs := Models.furn_box(chair).size
		var half := Vector2(t.x * 0.5 + cs.z * 0.72, t.z * 0.5) if side else Vector2(t.x * 0.5, t.z * 0.5 + cs.z * 0.72)
		var k := 0
		var z := z0 + half.y
		while z < d - half.y - 0.1 and k < most:
			var px := -x + 0.2 + half.x
			var any := false
			while px < x - half.x - 0.15 and k < most:
				if ok(Rect2(px - half.x, z - half.y, half.x * 2.0, half.y * 2.0).grow_individual(0.55, 0.2, 0.55, 0.2).intersection(Rect2(-x, 0.03, w, d - 0.05)), 0.0, 1.2):
					put(table, px, z, 0.0)
					for i in n:
						var u := (0.0 if n == 2 else (-0.25 if i < 2 else 0.25) * (t.x if not side else t.z))
						var g := -1.0 if i % 2 == 0 else 1.0
						var cp := Vector2(px + u, z + g * (t.z * 0.5 + cs.z * 0.18)) if not side else Vector2(px + g * (t.x * 0.5 + cs.z * 0.18), z + u)
						var r := (0.0 if g < 0.0 else 180.0) if not side else (90.0 if g < 0.0 else -90.0)
						put(chair, cp.x, cp.y, r)
						guests.append([cp.x, cp.y, r, "sit_table"])
					k += 1
					any = true
					px += half.x * 2.0 + 0.5
				else:
					px += 0.15
			z += half.y * 2.0 + 0.45 if any else 0.2

	## Lamparas o adornos colgados en fila a lo largo del local.
	func hang(id: String, n: int, px := 0.0, y := 0.0, along := "z", z := -1.0) -> void:
		for i in n:
			var u := (i + 0.5) / n
			f.append([id, px if along == "z" else -x + w * u, d * u if along == "z" else (z if z >= 0.0 else d * 0.5), 0.0, minf(y, h) if y > 0.0 else h])

	func ask(kind: String, p: Vector2, text: String, data := {}) -> void: act.append([kind, p.x, p.y, text, data])
	func outside(id: String, px: float, z: float, y := -0.15, rot := 180.0) -> void: out.append([id, px, z, rot, y])


static func plan(v: Dictionary) -> Dictionary:
	var t: String = v.tema
	if t == "mall":
		return ShibMall.plan(v)
	var w: float = v.w
	var d: float = v.d
	var h: float = 2.95 if w < 6.0 else (3.15 if w < 9.5 else 3.55)
	var small := w < 7.6
	# Cada barra necesita la puerta corrida hacia el lado libre
	var side_door: bool = small and t in ["cabinas", "chuka", "barra", "llamas", "tsukemen", "rojo", "blanco", "montana", "luna", "gyukatsu", "gyudon", "soba", "tempura", "karaage", "curry", "unagi", "taberna", "whisky", "discobar", "perlas", "crepes", "taiyaki", "helados", "matcha", "wagashi", "takoyaki", "dulces", "donas", "panaderia"]
	var r := Room.new(w, d, h, (w * 0.5 - 1.15) if side_door else 0.0, hash(v.nombre))
	var c := {"floor": "tile", "fcol": "8d9092", "wall": "d8d4cc", "led": "fff0d8", "front": String(v.color), "style": "glass", "panels": true, "warm": "fff0dc", "power": 1.3}
	_recipe(t, v, r, c)
	_fill(t, r, c)
	# Se comparte el mostrador accesible sin crear otro local en la partida.
	if t == "libros":
		for accion: Array in r.act:
			if accion[0] == "shop":
				r.ask("academy", Vector2(accion[1], accion[2]), "Academia · tomar un curso", {"sede": v.nombre})
				break
	c.warm = Color(c.warm).lerp(Color("fff4e6"), 0.45).to_html(false)
	var data := {}
	if MENU.has(t):
		data.stock = MENU[t].filter(func(k: String) -> bool: return Life.data.items.has(k))
	if GOODS.has(t):
		data.goods = GOODS[t]
	for a: Array in r.act:
		var q: Dictionary = data.duplicate()
		q.merge(a[4], true)
		a[4] = q
	return _close(v, r, c)


## Rincones vacios: se completan con cosas que pegan con el rubro.
static func _fill(t: String, r: Room, c: Dictionary) -> void:
	if t == "lobby" or t == "koban":
		return
	var food: bool = MENU.has(t) and not t in ["konbini", "depachika", "donki", "farmacia", "cosmetica", "cienyen", "zakka", "manos", "libros", "manga", "mandala", "shonen", "cartas", "flores", "mascotas", "camara", "fruta", "cine", "joyas", "lentes", "sento"]
	var l := "jp_barriles_sake,jp_paraguero,ph_cajon_b,jp_ikebana,jp_getabako,ph_maceta_grande"
	if food and c.style != "wood":
		l = "plant_monstera,jp_paraguero,jp_expendedora1,plant_ficus,ph_estanteria"
	elif t in ["club", "livehouse", "discobar", "karaoke", "ritmo", "garras", "vr", "pachinko", "retro"]:
		l = "speaker,jp_expendedora0,jp_gachas,speaker,jp_candy1"
	elif not food:
		l = "plant_ficus,jp_gachas,jp_estante_cubos,plant_monstera,jp_vitrina_figuras"
	var ids := l.split(",")
	var k := r.rng.randi() % ids.size()
	var left := int(r.w * r.d / 11.0)
	for side in "RLB":
		var a := 1.5 if side != "B" else 0.3
		while a < r.span(side) - 0.6 and left > 0:
			var b := Models.furn_box(ids[k % ids.size()])
			var p := r.at(side, a + b.size.x * 0.5, 0.1 - b.position.z)
			if r.try_(ids[k % ids.size()], p.x, p.y, Room.turn(side), 0.0, 0.8):
				left -= 1
				k += 1
				a += b.size.x + 1.6
			else:
				a += 0.25


## Los tonos muy oscuros no dejan ver nada de noche: se aclaran sin perder el matiz.
static func _lift(hex: String, least: float) -> String:
	var q := Color(hex)
	if q.v < least:
		q = Color.from_hsv(q.h, q.s * 0.85, least)
	q.s = minf(q.s, 0.62)
	return q.to_html(false)


static func _close(v: Dictionary, r: Room, c: Dictionary) -> Dictionary:
	var w := r.w
	var d := r.d
	var h := r.h
	var x := r.x
	var spots := []
	if c.panels:
		var nx := maxi(2, int(w / 3.4))
		var nz := maxi(2, int(d / 3.2))
		for i in nx:
			for j in nz:
				spots.append([-x + w * (i + 0.5) / nx, d * (j + 0.5) / nz])
	var li := []
	for j in 2:
		li.append([0.0 if w < 9.0 else (-w * 0.2 if j == 0 else w * 0.2), h - 0.7, d * (0.25 + j * 0.48), float(c.power) * (1.0 if c.panels else 1.9), c.warm, maxf(7.5, maxf(w, d) * 0.8)])
	var dw := 1.5
	var door := r.dx + x
	var ops := []
	var kind: String = {"glass": "glass", "wood": "lattice", "open": "kiosk", "solid": ""}[c.style]
	if kind != "":
		for q: Array in [[0.25, door - dw * 0.5 - 0.15], [door + dw * 0.5 + 0.15, w - 0.25]]:
			if q[1] - q[0] > 0.7:
				ops.append([(q[0] + q[1]) * 0.5, q[1] - q[0], kind])
	ops.append([door, dw, "slide"])
	var walls := [[-x, 0, x, 0, ops, c.front], [-x, 0, -x, d, []], [x, 0, x, d, []], [-x, d, x, d, []]]
	return {"class": false, "w": w, "d": d, "h": h, "front_h": 3.47 if w < 5.0 else 4.17, "wall": _lift(c.wall, 0.46), "floor": c.floor, "fcol": _lift(c.fcol, 0.44), "trad": c.style == "wood", "ceil": c.get("ceil", "5a4030" if c.style == "wood" else ("3a3a44" if not c.panels else "c8c6c2")), "led": c.led, "rooms": [[-x, 0, w, d]], "walls": walls, "base": r.f + r.out, "extra": [], "lights": li, "panels": spots, "staff": r.staff, "guests": r.guests, "do": r.act, "shop": true, "zone": true, "maqueta": c.get("maqueta", [])}


## Frente tradicional: alero de tejas, noren, faroles y pizarra.
static func _trad(r: Room, noren: int, lamp := 0, alero := 0, board := 0, flags := -1) -> void:
	var n := int(r.w / 2.42)
	for i in n:
		r.outside("jp_alero%d" % alero, (i - (n - 1) * 0.5) * 2.4, -0.1, 0.42)
	r.outside("jp_noren%d" % noren, r.dx, -0.12, 0.38)
	for s: float in [-1.0, 1.0]:
		var px := r.dx + s * 1.05
		if absf(px) < r.x - 0.1:
			r.outside("jp_farol%d" % lamp, px, -0.55, 2.62)
	_ware(r, "jp_atril%d" % board, "jp_nobori%d" % flags if flags >= 0 else "")


## Lo que va en la vereda, del lado que no tapa la puerta.
static func _ware(r: Room, board := "", flag := "", extra := "") -> void:
	var s := -1.0 if r.dx >= 0.0 else 1.0
	var px := r.dx + s * 1.45
	for id: String in [board, extra, flag]:
		if id == "":
			continue
		var b := Models.furn_box(id)
		if absf(px) + b.size.x * 0.5 < r.x:
			r.outside(id, px, -0.12 - b.end.z)
			px += s * (b.size.x + 0.35)


static func _awning(r: Room, k: int) -> void:
	var n := int(r.w / 2.42)
	for i in n:
		r.outside("jp_toldo%d" % k, (i - (n - 1) * 0.5) * 2.4, -0.1, 0.0)


static func _look(c: Dictionary, floor_: String, fcol: String, wall: String, warm := "fff0dc", style := "glass", panels := true, front := "") -> void:
	c.floor = floor_
	c.fcol = fcol
	c.wall = wall
	c.warm = warm
	c.led = warm
	c.style = style
	c.panels = panels
	if front != "":
		c.front = front


static func _recipe(t: String, v: Dictionary, r: Room, c: Dictionary) -> void:
	var x := r.x
	var d := r.d
	var wide := r.w >= 6.4
	match t:
		# ============================================================ ramen
		"cabinas":
			_look(c, "wood", "2c1712", "5a1c16", "ffb070", "wood", false, "2a0f0d"); r.fit = "Construction_Male_02"
			r.ask("food", r.counter("L", "jp_cabina_ramen", "jp_cocina_ramen*2", "jp_banqueta0", 1.4), "Pedir en tu cabina")
			if wide: r.row("R", "jp_boletera", 1.7); r.row("R", "jp_expendedora0,jp_paraguero", d - 2.2)
			r.row("R", "jp_boletera", 1.5); r.art("jp_afiche7,jp_tiras_menu,jp_menu_luz0", "R"); r.hang("jp_farol0", 4, x - 1.5, 3.5); _trad(r, 0, 0, 2, 0, 0)
		"chuka":
			_look(c, "tile", "9a3a2c", "e8dcc4", "ffd8a0", "wood", true, "a82018")
			r.ask("food", r.counter("L", "jp_barra0", "jp_cocina_ramen*2", "jp_banqueta0", 1.4, d - 0.2), "Pedir")
			r.row("R", "jp_box0*2", d - 4.4) if wide else r.tables("table_small", "ph_taburete_metal", 2)
			r.row("R", "jp_heladera", 1.6, 3.4); r.art("jp_tiras_menu,jp_menu_luz0,ph_reloj_pared,jp_afiche7,jp_abanico", "RB"); r.hang("jp_faroles_fila", 2, x - 1.7, 3.7); _trad(r, 6 if String(v.nombre).contains("Gyoza") else 0, 0, 2, 0, 2)
			if v.d > 8.9: r.outside("jp_sampuru", -x + 0.95, -0.36)
		"barra":
			if v.tipo == "sushi":
				_look(c, "wood", "8a6a44", "e8dcc0", "ffe0b0", "wood", false, "1c3a5a"); r.ask("food", r.counter("L", "jp_barra_sushi", "jp_estante_botellas,jp_heladera", "jp_banqueta1", 1.4), "Pedir al itamae")
				r.art("jp_rollo4,jp_katanas,jp_tiras_menu,art_wave", "RB"); r.row("R", "jp_ikebana,jp_barriles_sake", d - 2.6); r.hang("lamp_paper", 3, 0.0, 3.6); _trad(r, 1, 1, 0, 1, 1)
			else:
				var cat: bool = v.caldo == "mayu"
				_look(c, "concrete" if cat else "wood", "2a2c30" if cat else "6a4c34", "1e2024" if cat else "c8b494", "ffc890", "wood", false, "15161a" if cat else "3a2a1e")
				r.ask("food", r.counter("L", "jp_barra2" if cat else "jp_barra1", "jp_cocina_ramen*2", "jp_banqueta2" if cat else "jp_banqueta1", 1.4), "Pedir", {"stock": MENU["barra_mayu" if cat else "barra_gyokai"]})
				r.row("R", "jp_boletera", 1.6); r.row("R", "jp_maneki" if cat else "jp_barriles_sake", d - 1.8); r.art("jp_rollo7,jp_neon_gato,jp_afiche5,jp_neon_ramen" if cat else "jp_tiras_menu,jp_rollo1,ph_reloj_pared,jp_rollo3", "RB"); r.hang("jp_farol1", 3, x - 1.4, 3.5); _trad(r, 0, 1, 0, 0, 0)
		"llamas":
			_look(c, "wood", "3a2418", "6a3a20", "ff9a50", "wood", false, "5a1c0c"); r.ask("food", r.counter("L", "jp_barra2", "jp_cocina_ramen*3", "jp_banqueta0", 1.4), "Pedir miso flameado")
			r.row("R", "jp_box0*2", d - 4.4); r.row("R", "jp_armadura,jp_barriles_sake", 1.6); r.art("jp_afiche1,jp_tiras_menu,jp_rollo2,jp_neon_ramen", "RB"); r.hang("jp_farol0", 5, 0.6, 3.6); _trad(r, 0, 0, 2, 0, 0)
		"tsukemen":
			_look(c, "tile", "4a5a6a", "d8e0e8", "fff0d8", "wood", true, "1c3a78"); r.ask("food", r.counter("L", "jp_barra3", "jp_cocina_ramen*2", "jp_banqueta2", 1.4), "Pedir tsukemen")
			r.row("R", "jp_boletera,jp_tele_menu", 1.6); r.tables("table_small", "ph_taburete_metal", 2, 2, 4.0); r.art("jp_menu_luz0,jp_afiche7,ph_ballena,jp_noren4,jp_koinobori", "RB"); r.row("R", "ph_elefante,ph_maceta_grande", d - 1.0); _trad(r, 4, 1, 0, 0, 0)
		"rojo":
			_look(c, "concrete", "3a1210", "a01c14", "ff8a60", "glass", false, "7a0c0a"); r.ask("food", r.counter("L", "jp_barra0", "jp_cocina_ramen*2", "jp_banqueta0", 1.4), "Pedir tantanmen")
			r.row("R", "jp_boletera", 1.6); r.art("jp_neon_torii,jp_afiche6,jp_neon_ramen,jp_rollo2", "RB"); r.hang("jp_farol0", 6, 0.8, 3.7); r.outside("jp_noren0", r.dx, -0.12, 0.38); _ware(r, "jp_letrero0", "jp_nobori0")
		"blanco":
			_look(c, "marble", "c8c4b8", "f0eee6", "fff4e0", "glass", true, "f0eee6"); r.ask("food", r.counter("L", "jp_barra1", "jp_cocina_ramen*2", "jp_banqueta1", 1.4), "Pedir")
			r.row("R", "jp_tele_menu", 1.6); r.tables("table_small", "chair_wishbone", 3, 2, 2.6); r.art("art_leaf,jp_rollo1,art_hills,jp_rollo5", "RB"); r.row("R", "plant_monstera,plant_ficus", d - 1.4); r.hang("pendant_globe", 3, 0.9, 4.1); r.outside("jp_noren5", r.dx, -0.12, 0.38); _ware(r, "jp_atril0", "", "ph_cantero_1")
		"montana":
			_look(c, "tile", "8a8478", "ffd21c", "fff4d8", "glass", true, "ffd21c"); r.ask("food", r.counter("L", "jp_barra0", "jp_cocina_ramen*2", "jp_banqueta0", 1.4), "Pedir con todo")
			r.row("R", "jp_boletera,jp_expendedora2", 1.6); r.art("jp_menu_luz0,jp_afiche7,ph_reloj_pared,jp_afiche3", "RB"); r.outside("jp_noren6", r.dx, -0.12, 0.38); _ware(r, "jp_atril0", "jp_nobori2", "ph_cajon_b")
		"luna":
			_look(c, "wood", "22303a", "1c3040", "a8d8ff", "wood", false, "122430"); r.ask("food", r.counter("L", "jp_barra1", "jp_cocina_ramen*2", "jp_banqueta1", 1.4), "Pedir ramen de sal")
			r.row("R", "jp_bola,aquarium", 1.6); r.row("R", "jp_ikebana", d - 1.0); r.art("jp_neon_torii,jp_rollo4,art_wave,jp_neon_estrella", "RB"); r.hang("lamp_paper", 4, 0.8, 3.7); _trad(r, 1, 1, 0, 0)
		# ============================================================ comidas
		"cinta":
			_look(c, "tile", "a8b4bc", "e8f0f4", "fff4e4", "glass", true, "1c5a9a"); r.fit = "Medical_Male_03"; r.ask("food", r.counter("L", "jp_cinta_sushi", "jp_cocina_ramen*4", "jp_banqueta2", 1.7), "Tomar platitos")
			r.row("R", "jp_box1*4", 1.7); r.row("B", "jp_heladera", 4.4); r.row("F", "jp_tele_menu", x + 1.2); r.art("jp_menu_luz3,art_wave,jp_koinobori,jp_tiras_menu", "RB"); r.outside("jp_noren1", r.dx, -0.12, 0.38); _ware(r, "jp_atril1", "jp_nobori1", "jp_sampuru")
		"hamburguesa":
			_look(c, "tile", "8a3a28", "f0e0c0", "fff0d0", "glass", true, "d8281c"); r.ask("food", r.counter("B", "jp_mostrador2", "stove,stove,jp_heladera,coffee_machine", "", 1.0, r.w - 1.0), "Pedir un combo"); r.art("jp_menu_luz3", "B", 0.06, 0.5)
			r.row("L", "jp_tele_menu,jp_tele_menu", 1.6); r.row("L", "jp_box3*2", 3.2, d - 3.0); r.row("R", "jp_box3*3", 1.6, d - 3.0); r.tables("table_small", "chair_modern", 2, 2, 2.0); r.row("R", "jp_bandeja_retorno", d - 3.4); r.art("jp_afiche4,jp_menu_luz3,art_city", "LR"); _awning(r, 0); _ware(r, "jp_atril3")
		"gyudon", "curry", "karaage", "soba", "tempura", "gyukatsu", "unagi":
			var k: Array = {"gyudon": ["tile", "a89a88", "f4ead8", "jp_barra0", "jp_banqueta0", 2, 3, "ff7a10"], "curry": ["wood", "6a4a2c", "f0d890", "jp_barra1", "jp_banqueta1", 4, 3, "c89010"], "karaage": ["tile", "a87848", "ffe8a8", "jp_barra0", "jp_banqueta0", 2, 1, "d8a020"], "soba": ["concrete", "4a5058", "d8dce0", "jp_barra1", "", 4, 1, "22384e"],
				"tempura": ["wood", "7a5a38", "ecdcb8", "jp_barra1", "jp_banqueta1", 4, 1, "6a4418"], "gyukatsu": ["wood", "2e2018", "3a2a22", "jp_barra2", "jp_banqueta2", 2, 1, "4a1810"], "unagi": ["wood", "4a3524", "c8b48c", "jp_barra1", "jp_banqueta1", 7, 1, "2e2014"]}[t]
			_look(c, k[0], k[1], k[2], "ffe2b4", "wood" if t in ["tempura", "gyukatsu", "unagi", "soba"] else "glass", t in ["gyudon", "karaage", "curry"], k[7]); r.ask("food", r.counter("L", k[3], "jp_cocina_ramen*2", k[4], 1.4), "Pedir")
			if t in ["gyudon", "curry", "soba"]: r.row("R", "jp_boletera", 1.6)
			if t == "unagi": r.row("R", "jp_tatami_mesa*2", d - 4.3)
			elif wide: r.row("R", "jp_box%d*2" % (3 if t == "gyudon" else 0), d - 4.4)
			else: r.tables("table_small", "ph_taburete_metal", 1, 2, 3.4)
			r.art("jp_tiras_menu,jp_menu_luz3,ph_reloj_pared,jp_abanico,jp_rollo3" if t != "unagi" else "jp_tiras_menu,jp_rollo4,art_wave", "RB"); r.hang("jp_farol1" if t != "karaage" else "jp_farol0", 3, 0.7, 3.6)
			if c.style == "wood": _trad(r, k[5], 1, 0, k[6])
			else: r.outside("jp_noren%d" % k[5], r.dx, -0.12, 0.38); _ware(r, "jp_atril%d" % k[6], "jp_nobori2")
			if t == "tempura": r.outside("jp_sampuru", -x + 0.95, -0.36)
		"udon":
			_look(c, "wood", "8a6a48", "f0e6d0", "fff0d0", "wood", true, "d8c8a0"); r.ask("food", r.counter("B", "jp_barra1", "jp_cocina_ramen*2,jp_heladera", "", 0.3), "Pedir udon"); r.row("L", "jp_boletera,jp_bandeja_retorno", 1.6); r.row("R", "jp_box0*3", 1.6, d - 3.0); r.tables("ph_mesa_madera", "ph_banquito", 3, 2, 2.4)
			r.art("jp_tiras_menu,jp_noren4,jp_rollo6", "LRB"); r.hang("lamp_paper", 3, 0.0, 3.7); _trad(r, 4, 1, 0, 1, 1)
		"takoyaki", "crepes", "taiyaki", "perlas", "helados", "dulces":
			var k: Array = {"takoyaki": ["f0d8a8", "jp_plancha_takoyaki", "jp_cocina_ramen", 0, 6, 1, "e0381c", "jp_box0"], "crepes": ["ffd8e8", "jp_crepera", "jp_estante_botellas,fridge", 3, 5, 2, "ff8ac0", "jp_box2"], "taiyaki": ["e8d4b0", "jp_plancha_takoyaki", "jp_cocina_ramen", 5, 0, 2, "8a4a20", "jp_box0"],
				"perlas": ["e8d8c4", "jp_mostrador1", "jp_estante_botellas,jp_heladera", 5, 5, 2, "a87848", "jp_box1"], "helados": ["ffe0ec", "jp_vitrina_postres", "jp_heladera,jp_estante0", 3, 5, 2, "ff70b0", "jp_box2"], "dulces": ["d8c8ff", "jp_mostrador3", "jp_estante0*2", 3, 5, 2, "c050ff", "jp_box2"]}[t]
			_look(c, "tile", "d8ccc0" if t != "dulces" else "ffb8e0", k[0], "fff2e0", "glass", true, k[6]); r.ask("food", r.counter("L", k[1], k[2], "", 1.6, 99.0, 2, 0.75), "Pedir")
			r.row("R", k[7] + "*2", d - 4.3) if r.w > 5.4 else r.row("B", "jp_box2", r.w - 2.2); r.art("jp_menu_luz2,jp_neon_estrella,jp_afiche5,jp_neon_gato,art_cat" if t != "takoyaki" else "jp_menu_luz3,jp_noren6,jp_tiras_menu,jp_faroles_fila", "RB")
			if t == "dulces": r.row("L", "jp_peluche_gigante", d - 1.6); r.row("B", "jp_gondola0", 1.8)
			_awning(r, k[3]); _ware(r, "jp_atril%d" % k[5], "jp_nobori%d" % (2 if t == "takoyaki" else 3)); r.hang("jp_farol0" if t in ["takoyaki", "taiyaki"] else "pendant_globe", 3, 0.6, 3.7 if t in ["takoyaki", "taiyaki"] else 4.1)
			if t == "takoyaki": r.outside("jp_noren6", r.dx, -0.14, 0.3)
		"okonomi", "yakiniku", "nabe":
			var ok_: bool = t == "okonomi"
			_look(c, "wood", "4a3424" if t != "yakiniku" else "26221f", "c8a884" if ok_ else ("2a2220" if t == "yakiniku" else "b89a78"), "ffc080", "wood", false, "a03048" if ok_ else ("2a100a" if t == "yakiniku" else "5a1a14"))
			r.ask("food", r.counter("B", "jp_barra%d" % (1 if ok_ else 2), "jp_cocina_ramen,jp_estante_botellas,jp_heladera", "jp_banqueta1", 0.3), "Pedir")
			if t == "nabe": r.row("L", "jp_tatami_mesa*3", 1.6, d - 3.2); r.row("R", "jp_tatami_mesa*3", 1.6, d - 3.2)
			else: r.tables("jp_teppan" if ok_ else "jp_parrilla_mesa", "jp_zabuton" if ok_ else "ph_banqueta", 7, 0 if ok_ else 4, 1.6)
			for q: Array in r.f:
				if q[0] in ["jp_teppan", "jp_tatami_mesa"]: r.guests.append([q[1] - 0.3, q[2] - 0.62, 0, "floor", 0.14 if q[0] == "jp_tatami_mesa" else 0.06])
			r.art("jp_tiras_menu,jp_abanico,jp_rollo5,jp_koinobori,jp_rollo2" if t != "yakiniku" else "jp_neon_torii,jp_tiras_menu,jp_afiche1", "LRB"); r.hang("jp_farol%d" % (2 if ok_ else 0), 4, 0.0, 3.6); _trad(r, 2, 0 if not ok_ else 2, 2 if not ok_ else 0, 1, 2)
		"omurice", "familiar":
			var fam: bool = t == "familiar"
			_look(c, "wood" if not fam else "carpet", "8a6a4a" if not fam else "7a3c30", "fff0c0" if not fam else "f4e4c8", "fff0d0", "glass", true, String(v.color)); r.ask("food", r.counter("B", "jp_mostrador1", "stove,fridge,jp_estante_botellas,coffee_machine", "", 0.4), "Pedir"); r.row("L", "jp_box%d*4" % (3 if fam else 1), 1.6, d - 2.8); r.row("R", "jp_box%d*4" % (3 if fam else 1), 1.6, d - 2.8)
			if fam: r.isl("jp_box3", 90, 1.0, 0.5, -1.4, 2.0, 1.4, d - 3.2); r.row("F", "jp_gachas", x + 1.2)
			r.art("jp_menu_luz2,art_color,jp_afiche5,art_hills,art_cat", "LRB"); r.hang("pendant_trio", 3, 0.0, 4.1); _awning(r, 0 if fam else 5); _ware(r, "jp_atril2", "", "jp_sampuru")
		"izakaya", "yokocho":
			_look(c, "wood", "3e2a1c", "6a4a30", "ffb060", "wood", false, "3a1a10"); r.ask("food", r.counter("L", "jp_barra1", "jp_yakitori,jp_cocina_ramen,jp_estante_botellas", "jp_banqueta1", 1.6, d - 0.2), "Pedir"); r.row("R", "jp_tatami_mesa*2,jp_box0*3", 1.6)
			if t == "yokocho": r.row("B", "jp_yatai1", r.w - 3.4, 99.0, 0.1, 0.0, 1.0); r.tables("ph_mesa_rustica", "ph_taburete", 3, 2, 1.8)
			for q: Array in r.f:
				if q[0] == "jp_tatami_mesa": r.guests.append([q[1] - 0.6, q[2] - 0.3, 90, "floor", 0.14])
			r.row("B", "jp_barriles_sake,jp_heladera", r.w - 3.0); r.art("jp_tiras_menu,jp_afiche7,jp_rollo3,jp_abanico,jp_tiras_menu,jp_neon_torii", "LRB", 0.25); r.hang("jp_farol0", 6, -0.2, 3.5); r.hang("jp_faroles_fila", 2, 1.6, 3.8); _trad(r, 2, 0, 0, 1, 1); r.outside("jp_barriles_sake", -x + 0.75, -0.4)
		"taberna":
			_look(c, "wood", "33231a", "7a5638", "ffa050", "wood", false, "2a1a10"); r.ask("food", r.counter("L", "jp_barra1", "jp_estante_botellas,jp_heladera", "jp_banqueta1", 1.3, 99.0, 9, 0.7), "Pedir"); r.art("jp_tiras_menu,jp_rollo6,jp_afiche7,ph_reloj_pared,jp_rollo7", "LRB", 0.2); r.row("R", "jp_maneki,ph_boombox", d - 1.2); r.hang("jp_farol0", 2, x - 1.2, 2.9)
			r.outside("jp_noren%d" % (2 + r.rng.randi() % 2 * 5), r.dx, -0.12, 0.38); r.outside("jp_farol0", r.dx - 1.1, -0.4, 2.7); _ware(r, "jp_letrero0", "", "ph_cajon_b")
		"whisky", "discobar":
			var bar: bool = t == "whisky"
			_look(c, "wood" if bar else "concrete", "2a1a12" if bar else "16141e", "3a2820" if bar else "241c34", "ffb060" if bar else "c080ff", "solid" if bar else "glass", false, "1e140e" if bar else "1a1426"); r.fit = "Business_Male_01"
			r.ask("food", r.counter("L", "jp_barra_bar0" if bar else "jp_barra_bar1", "jp_estante_botellas*3", "stool", 1.4), "Pedir un trago"); r.row("R", "sofa_chester" if bar else "jp_vinilos,record_player", 1.8); r.row("R", "record_player" if bar else "jp_dj", d - 2.6); r.art("art_arcs,ph_cuadro_1,ph_marco" if bar else "jp_neon_estrella,neon_akai,jp_afiches", "RB"); r.hang("pendant_globe" if bar else "jp_bola", 3 if bar else 1, 0.4, 0.0)
			if not bar: r.ask("dance", Vector2(0.8, d - 2.0), "Bailar")
			r.outside("jp_farol1", r.dx - 1.0, -0.4, 2.8); _ware(r, "jp_letrero0")
		# ============================================================ cafes
		"cruce":
			_look(c, "wood", "6a4c34", "e0d8c8", "ffe8c8", "glass", true, "1f5a44"); r.ask("food", r.counter("B", "jp_mostrador1", "jp_estante_botellas,coffee_machine,fridge", "", 0.4, r.w * 0.62), "Pedir un café"); r.row("B", "jp_vitrina_postres", r.w * 0.64); r.row("L", "ph_sofa_cuero,ph_almohadones,bookcase", 1.6, d - 2.8); r.row("R", "ph_sofa_cuero", 1.6, 5.0); r.tables("ph_mesa_madera", "chair_wishbone", 5, 2, 1.7)
			r.art("art_city,art_leaf,gallery_wall,art_hills", "LRB"); r.hang("pendant_globe", 5, 0.0, 4.1); r.row("R", "plant_monstera,plant_ficus", d - 1.6); _ware(r, "jp_atril2", "", "ph_cantero_1")
		"kissa":
			_look(c, "wood", "4a2e1e", "6a4630", "ffc080", "wood", false, "2a3a6a"); r.fit = "Business_Male_01"; r.ask("food", r.counter("L", "jp_barra_bar0", "jp_estante_botellas*2,coffee_machine", "jp_banqueta0", 1.4, d * 0.72), "Pedir café de sifón"); r.row("R", "jp_box0*4", 1.5); r.row("B", "piano,ph_reloj_pie,record_player", 0.3); r.art("ph_cuadro_1,ph_cuadro_2,ph_marco,ph_reloj_pared", "LRB"); r.hang("chandelier_ring", 2, 0.0, 0.0); r.outside("jp_letrero0", -x + 0.6, -0.4); _ware(r, "jp_atril2", "", "jp_sampuru")
		"kawaii":
			_look(c, "carpet", "ff8ad0", "b8e8ff", "ffe0f4", "glass", false, "ff5ac0"); r.fit = "Female_Party_02"; r.ask("food", r.counter("B", "jp_mostrador3", "jp_estante0,jp_heladera,jp_vitrina_postres", "", 0.4), "Pedir algo monstruoso"); r.row("L", "jp_box2*3", 1.6, d - 2.8); r.row("R", "jp_peluche_gigante,jp_box2*2", 1.6, d - 2.8); r.isl("jp_box2,jp_peluche_gigante", 90, 1.0, 0.6, -1.6, 2.2, 1.6, d - 3.0)
			r.art("jp_neon_estrella,jp_neon_gato,art_color,jp_afiche0", "LRB"); r.hang("jp_farol2", 5, -1.6, 3.8); r.hang("jp_bola", 2, 1.2, 0.0); _awning(r, 3); _ware(r, "jp_atril2", "jp_nobori3")
		"maid":
			_look(c, "wood", "c8a888", "ffe0ec", "fff0e8", "glass", true, "ff8ac8"); r.fit = "Business_Female_01"; r.ask("food", r.counter("B", "jp_mostrador3", "jp_estante_botellas,fridge,coffee_machine", "", 0.4, r.w * 0.6), "Pedir"); r.row("B", "jp_escenario", r.w * 0.55); r.row("L", "jp_box2*3", 1.6, d - 2.9); r.tables("table_round", "chair_velvet", 3, 2, 1.9); r.ask("song", Vector2(x - 1.6, d - 3.0), "Ver el show de la casa"); r.art("jp_afiche5,jp_neon_gato,art_sakura,jp_afiche3", "LRB"); r.hang("chandelier_ring", 2, 0.0, 0.0); _awning(r, 3); _ware(r, "jp_atril2")
		"gatos":
			_look(c, "wood", "b8906a", "f4e8dc", "ffeed8", "glass", true, "ff9a68"); r.ask("food", r.counter("L", "jp_mostrador1", "fridge,coffee_machine,jp_estante0", "", 1.6, 5.2), "Pedir algo"); r.row("R", "cat_tree,cat_tree,ph_sofa_cuero,cat_tree", 1.6); r.row("B", "cat_tree,jp_estante_manga,cat_tree", 0.4); r.isl("jp_kotatsu,ph_mesa_redonda", 0, 0.8, 0.8, -1.4, 3.2, 3.0, d - 1.4, 3); r.ask("cats", Vector2(0.6, d * 0.62), "Acariciar a los gatos"); r.art("art_cat,jp_neon_gato,jp_afiche5,jp_rollo7", "LRB"); r.row("L", "pet_bed,pet_bed,pet_bowl", d - 2.6); _ware(r, "jp_atril2", "", "ph_gato_piedra")
		"matcha", "wagashi", "tete":
			_look(c, "wood", "9a7a54" if t != "wagashi" else "4a2e34", "e8e4cc" if t != "wagashi" else "e8d8d0", "fff0d0", "wood", false, {"matcha": "3a5a2c", "wagashi": "4a2434", "tete": "3a3a26"}[t]); r.ask("food", r.counter("L", "jp_vitrina_postres" if t == "wagashi" else "jp_mostrador1", "jp_estante_botellas,jp_tansu", "", 1.5, 5.0), "Pedir")
			if t == "tete": r.row("B", "jp_tokonoma,jp_shoji", 0.4); r.isl("jp_irori", 0, 1.0, 1.0, 0.0, 3.4, 3.4, 6.0, 1); r.row("R", "jp_tatami_mesa*2", 2.0)
			else: r.row("R", "jp_tatami_mesa*2", d - 4.3); r.row("B", "jp_shoji,jp_ikebana", 0.4)
			for q: Array in r.f:
				if q[0] == "jp_tatami_mesa": r.guests.append([q[1] - 0.6, q[2] - 0.3, 90, "floor", 0.14])
			r.art("jp_rollo0,jp_rollo5,jp_abanico,jp_rollo1", "LRB"); r.hang("lamp_paper", 3, 0.5, 3.7); _trad(r, 5, 1, 1, 2, 3); r.outside("bamboo", -x + 0.6, -0.5)
		"donas", "panaderia":
			var pan: bool = t == "panaderia"
			_look(c, "wood" if pan else "tile", "a88458" if pan else "f0c878", "f0e4cc" if pan else "fff0b8", "fff0d4", "glass", true, "6a4020" if pan else "e89a1c"); r.ask("food", r.counter("L", "jp_vitrina_postres", "ph_estanteria,coffee_machine,ph_cocina" if pan else "jp_estante_botellas,coffee_machine", "", 1.5, 5.4), "Pedir"); r.row("R", "kn_pan" if pan else "jp_box3*2", 2.0); r.row("B", "ph_estanteria,ph_alacena" if pan else "jp_box3", 0.3)
			for q: Array in r.f.duplicate():
				if q[0] in ["ph_estanteria"]:
					for i in 4: r.f.append([["cm_pan", "ph_croissant", "cm_magdalenas", "cm_torta"][i], q[1] + (i - 1.5) * 0.42 * cos(deg_to_rad(q[3])), q[2] - (i - 1.5) * 0.42 * sin(deg_to_rad(q[3])), q[3], 1.0])
			r.art("jp_menu_luz2,art_hills,jp_neon_estrella" if not pan else "jp_menu_luz2,ph_reloj_pared,art_leaf", "LRB"); r.hang("pendant_trio", 2, 0.4, 0.0); _awning(r, 5 if pan else 0); _ware(r, "jp_atril2", "", "ph_canasto")
		# ============================================================ compras de todos los dias
		"konbini":
			_look(c, "tile", "d4d8dc", "eef0f2", "ffffff", "glass", true, "f4f4f4"); c.power = 1.7; r.ask("shop", r.counter("L", "jp_mostrador0", "coffee_machine,kn_exhibidor,jp_estante1", "", 1.6, 5.6), "Comprar"); r.row("F", "jp_revistas*2", x + 0.9); r.row("B", "jp_heladera*4,jp_frio_abierto", 0.2); r.row("R", "jp_frio_abierto*2,jp_estante0,jp_estante1", 1.6, d - 0.9); r.isl("jp_gondola0,jp_gondola1", 90, 0.02, 0.2, 0.0, 2.2, 1.0, d - 1.2)
			_double(r); r.row("L", "atm,kn_boletos,jp_gachas", 5.8, d - 0.9); r.row("L", "jp_estante1,jp_estante0", 6.0, d - 0.9); _ware(r, "jp_reciclaje", "jp_nobori3"); r.outside("ph_tacho", x - 0.9, -0.4)
		"depachika":
			_look(c, "marble", "c8c0b0", "e8e0d0", "fff0d8", "glass", true, "8a6a30"); r.fit = "Business_Female_01"; r.ask("shop", r.counter("L", "jp_vitrina_postres", "jp_estante_botellas,jp_estante0,jp_estante1,ph_estanteria", "", 1.8), "Comprar"); r.ask("food", r.counter("R", "jp_barra_sushi", "jp_cocina_ramen*4", "jp_banqueta1", 1.8), "Comer en el mostrador"); r.isl("kn_fruta,kn_pan,kn_flores,jp_vitrina_postres,kn_fruta,jp_barriles_sake", 0, 0.9, 1.0, -2.6, 2.4, 3.2, d - 2.2); r.row("B", "jp_heladera*2,jp_frio_abierto*3", 3.6); r.art("jp_menu_luz2,art_fuji,jp_noren5,jp_noren1", "LRB", 0.6, 0.5); r.hang("jp_farol1", 6, -1.6, 3.7); r.hang("jp_farol1", 6, 1.6, 3.7); _ware(r, "jp_atril2", "", "ph_cantero_1")
		"donki":
			_look(c, "tile", "c8c050", "ffd800", "ffffff", "glass", true, "ffd800"); r.ask("shop", r.counter("R", "jp_mostrador0", "jp_estante1,jp_estante0", "", 1.8, 7.5), "Comprar"); r.row("L", "jp_estante1,jp_estante0,jp_estante_juegos,jp_gondola1,aquarium,jp_estante0,jp_perchero0,jp_estante1", 1.6); r.row("B", "jp_heladera*2,jp_gondola0*2,jp_estante_juegos,jp_garra1,jp_garra0", 0.2); r.row("R", "jp_gachas,jp_estante_juegos*2", 7.6); r.isl("jp_gondola0,jp_mesa_manga,jp_gondola1,kn_canasto,jp_peluches", 90, 0.9, 0.35, -5.0, 2.2, 4.0, d - 1.4); _double(r)
			r.art("jp_afiches,jp_menu_luz3,jp_neon_gato,jp_neon_estrella,jp_koinobori", "LRB", 0.2, 0.4); r.hang("jp_faroles_fila", 4, -1.5, 4.0); r.hang("jp_faroles_fila", 4, 2.0, 4.0); r.outside("jp_peluche_gigante", -x + 1.2, -0.7); _ware(r, "jp_atril3", "jp_nobori0", "kn_canasto")
		"farmacia", "cosmetica":
			var ph: bool = t == "farmacia"
			_look(c, "tile", "e0e4e8" if ph else "f4d8e4", "f4f6f8" if ph else "ffe4f0", "ffffff", "glass", true, String(v.color)); c.power = 1.6; r.fit = "Medical_Female_02" if ph else "Business_Female_01"; r.ask("shop", r.counter("B", "jp_mostrador0" if ph else "jp_mostrador3", "jp_estante1*4" if ph else "jp_estante0*4", "", 0.4), "Comprar"); r.row("L", "jp_estante%d*6" % (1 if ph else 0), 1.6, d - 2.4); r.row("R", "jp_estante%d*6" % (1 if ph else 0), 1.6, d - 2.4); r.isl("jp_gondola0,jp_gondola1" if ph else "jp_mostrador3,vanity", 90 if ph else 0, 0.6, 0.6, -0.9, 2.3, 1.6, d - 3.0)
			if not ph: r.row("F", "jp_espejo_salon", 0.3); r.art("jp_neon_estrella,art_sakura", "LR", 0.5, 0.6)
			_awning(r, 1 if ph else 3); _ware(r, "kn_canasto", "jp_nobori3", "jp_gondola0")
		"cienyen", "zakka", "manos":
			_look(c, "wood" if t != "cienyen" else "tile", "b8946a" if t == "zakka" else ("a89878" if t == "manos" else "e0dcd8"), "f8f0e0" if t != "cienyen" else "fff4f8", "fff6e8", "glass", true, String(v.color)); r.ask("shop", r.counter("R", "jp_mostrador%d" % (1 if t != "cienyen" else 0), "jp_estante0,jp_estante_cubos", "", 1.7, 5.6), "Comprar")
			r.ask("furniture", Vector2(0.4, d - 2.2), "Ver cosas para tu casa"); r.row("L", {"cienyen": "jp_gondola0,jp_estante0,jp_gondola1,jp_estante1,jp_gondola0,jp_estante0", "zakka": "jp_estante_cubos,shelf_ladder,jp_tansu,jp_estante_cubos,bookcase,jp_estante_manga", "manos": "tool_cabinet,ph_estanteria,tool_cabinet,shelf_ladder,ph_rack,easel"}[t], 1.6)
			r.row("B", {"cienyen": "jp_estante0*2,jp_estante1*2,jp_estante_juegos", "zakka": "jp_vitrina_figuras,jp_getabako,vase_big,jp_lampara_shoji,ph_mueble_chino,screen_byobu", "manos": "ph_estanteria,ph_rack,ph_pc_vieja,ph_estanteria"}[t], 0.3); r.row("R", "jp_revistas,jp_estante0*2,jp_gachas", 5.8)
			r.isl({"cienyen": "jp_gondola0,jp_gondola1", "zakka": "jp_mesa_manga,ph_mesa_redonda,clothes_table,kn_flores", "manos": "ph_mesa_rustica,jp_gondola1,crate,jp_gondola0"}[t], 90 if t == "cienyen" else 0, 0.95, 0.5, -3.6, 2.2, 2.6, d - 1.6)
			if t == "cienyen": _double(r)
			for q: Array in r.f.duplicate():
				if q[0] in ["ph_mesa_redonda", "clothes_table", "ph_mesa_rustica", "jp_getabako"]:
					for i in 3: r.f.append([["jp_maneki", "jp_darumas", "jp_ikebana", "jp_kokeshi", "ph_florero_bronce", "ph_ajedrez"][(i + r.f.size()) % 6], q[1] + (i - 1) * 0.36, q[2], q[3], Models.furn_box(q[0]).end.y if q[0] != "jp_getabako" else 0.98])
			r.art("jp_abanico,jp_koinobori,art_sakura,jp_rollo7,art_color,gallery_wall", "LRB"); r.hang("jp_farol1" if t == "zakka" else "pendant_trio", 3, 0.0, 3.9 if t == "zakka" else 0.0); _ware(r, "kn_canasto", "", "jp_perchero2")
		"sake":
			_look(c, "wood", "4a3626", "c8a878", "ffd8a0", "wood", false, "3a2616"); r.ask("shop", r.counter("L", "jp_mostrador1", "jp_estante_botellas*2", "", 1.4, 5.4), "Comprar"); r.row("R", "jp_estante_botellas*4", 1.8); r.row("B", "jp_barriles_sake,jp_heladera*2", 0.2); r.row("L", "jp_barriles_sake", 5.6); r.isl("ph_barril_vino,ph_barril", 0, 0.8, 1.2, 0.0, 3.0, 2.0, d - 2.0, 3); r.art("jp_noren7,jp_rollo6,jp_tiras_menu", "LRB"); r.hang("jp_farol1", 3, 0.4, 3.6); _trad(r, 7, 1, 0, 1); r.outside("jp_barriles_sake", -x + 0.8, -0.4)
		"mascotas":
			_look(c, "tile", "d0e4e0", "e4f8f4", "ffffff", "glass", true, String(v.color)); r.ask("shop", r.counter("R", "jp_mostrador1", "jp_gondola1,jp_estante1", "", 1.7, 5.2), "Comprar"); r.row("L", "aquarium,aquarium,kennel,pet_bed,pet_bed,cat_tree,cat_tree", 1.7); r.row("B", "jp_gondola1,cat_tree,jp_gondola0,kennel", 0.3); r.ask("adopt", Vector2(-0.4, d - 2.4), "Adoptar una mascota"); r.isl("jp_gondola1,pet_bed", 90, 0.8, 0.6, -0.6, 2.8, 1.0, d - 2.8); r.art("art_cat,jp_rollo7,jp_neon_gato", "LRB"); _awning(r, 1); _ware(r, "jp_atril2", "", "ph_gato_piedra")
		"flores":
			_look(c, "concrete", "a8a49a", "e8ece0", "fff4e4", "glass", true, "3a6a44"); r.ask("shop", r.counter("B", "jp_mostrador1", "ph_estanteria,shelf_ladder", "", 0.3), "Comprar flores"); r.row("L", "jp_baldes_flores*3", 1.4, d - 2.0); r.row("R", "jp_baldes_flores*2,plant_monstera,plant_ficus", 1.6, d - 2.0); r.isl("kn_flores", 0, 1.0, 1.0, -0.9, 2.2, 1.6, d - 3.0, 1); r.art("green_wall,art_leaf,plant_hanging", "LRB"); r.hang("plant_hanging", 3, -0.6, 0.0); _awning(r, 1); r.outside("jp_baldes_flores", -x + 0.95, -0.6); _ware(r, "jp_atril2", "", "ph_maceta_grande")
		# ============================================================ ropa
		"gal", "basico", "urbano", "vintage":
			var i := ["gal", "urbano", "vintage", "basico"].find(t)
			_look(c, ["marble", "concrete", "wood", "tile"][i], ["f0b8d8", "3a3c40", "7a5838", "e8eaec"][i], ["ffd8ec", "4a4c52", "c8b08a", "f8f8f8"][i], ["ffe8f4", "f0f4ff", "ffd8a8", "ffffff"][i], "glass", true, ["ff2a7a", "18191c", "8a5a28", "e01020"][i]); r.fit = "Female_Party_02" if t == "gal" else ""
			r.ask("clothes", r.counter("B", "jp_mostrador%d" % [3, 2, 1, 0][i], "jp_estante_cubos,shelf_ladder", "", 0.3, r.w * 0.55), "Ver la ropa"); r.row("B", "jp_probador*3", r.w * 0.56); r.ask("clothes", Vector2(r.w * 0.2, d - 1.9), "Probador"); r.row("L", "jp_perchero%d*8" % [0, 1, 2, 3][i], 1.7, d - 2.6, 0.3); r.row("R", "jp_perchero%d*3,wardrobe_open,jp_perchero%d*3" % [[0, 1, 2, 3][i], [0, 1, 2, 3][i]], 1.7, d - 2.0, 0.3)
			r.row("F", "jp_maniqui%d*2" % mini(i, 2), 0.5, x - 0.9, 0.35); r.row("F", "jp_maniqui%d*2" % mini(i, 2), x + 1.1, 99.0, 0.35); r.isl("clothes_table,kn_mesa_ropa,jp_perchero%d" % [0, 1, 2, 3][i], 0, 1.0, 1.0, -2.6, 2.4, 2.8, d - 2.6)
			for q: Array in r.f: q[3] = 180.0 if String(q[0]).begins_with("jp_maniqui") else q[3]
			r.art(["jp_neon_estrella,art_color,jp_afiche0", "art_akai,jp_afiches,neon_sign", "ph_cuadro_1,art_hills,ph_marco", "art_arcs,art_city"][i], "LRB", 0.6, 0.35); r.hang(["jp_bola", "pendant_trio", "ph_lampara_fabrica", "pendant_globe"][i], 3, 0.0, 0.0); _ware(r, "jp_perchero%d" % i if i != 3 else "jp_atril2")
		"zapatillas":
			_look(c, "wood", "8a6a48", "e8e8ea", "ffffff", "glass", true, String(v.color)); r.row("L", "jp_zapatillas*5", 1.4, d - 2.2); r.row("R", "jp_zapatillas*5", 1.4, d - 2.2); r.ask("clothes", r.counter("B", "jp_mostrador2", "jp_zapatillas*3", "", 0.3), "Ver zapatillas", {"cat": "shoes"}); r.isl("ph_banco,bench_bed,pouf", 0, 0.8, 1.1, -1.0, 2.2, 1.8, d - 3.0); r.hang("pendant_trio", 3, 0.0, 0.0); r.row("F", "jp_maniqui1", 0.6); _ware(r, "jp_atril3")
		"kimono":
			_look(c, "wood", "a8825a", "f0e4d4", "ffeccc", "wood", false, "6a1c30"); r.ask("clothes", r.counter("B", "jp_mostrador1", "jp_tansu*2,jp_tokonoma", "", 0.3), "Probarse un kimono"); r.row("L", "jp_kimono*4", 1.6, d - 2.6, 0.2); r.row("R", "jp_kimono*2,jp_tansu,mirror_full,jp_kimono", 1.6, d - 2.4, 0.2); r.isl("jp_tatami_mesa,jp_kimono", 0, 1.0, 1.0, -1.0, 2.4, 1.6, d - 3.2, 2); r.art("jp_abanico,jp_rollo5,jp_rollo0", "LRB"); r.hang("lamp_paper", 3, 0.0, 3.7); _trad(r, 5, 2, 2, 2); r.outside("jp_paraguero", -x + 0.4, -0.3)
		"cosplay":
			_look(c, "carpet", "3a2a5a", "e0d0ff", "f0e0ff", "glass", true, "8a4aff"); r.ask("clothes", r.counter("B", "jp_mostrador2", "jp_estante_cubos,jp_estante_juegos", "", 0.3, r.w * 0.6), "Ver disfraces"); r.row("B", "jp_probador", r.w * 0.62); r.row("L", "jp_perchero0,jp_katanas,jp_armadura,jp_perchero0,jp_perchero2,jp_vitrina_figuras", 1.6, d - 2.0, 0.2); r.row("R", "jp_perchero0*2,mirror_full,vanity,jp_perchero1", 1.6, d - 1.8, 0.2); r.row("F", "jp_maniqui0*2", 0.4, x - 0.9, 0.3); r.art("jp_afiches,jp_afiche1,jp_neon_estrella,jp_afiche6,jp_tapiz", "LRB", 0.3); r.isl("clothes_table", 0, 1.0, 1.4, -0.8, 2.6, 1.6, d - 3.0); _ware(r, "jp_atril2", "jp_nobori3")
		"lentes", "joyas":
			var le: bool = t == "lentes"
			_look(c, "wood" if le else "marble", "c8a880" if le else "2a2430", "f4f6f8" if le else "3a3244", "ffffff" if le else "ffe8d0", "glass", true, String(v.color) if le else "1e1a28"); r.fit = "Business_Female_01"; r.ask("clothes" if le else "shop", r.counter("B", "jp_mostrador0" if le else "jp_vitrina_joyas", "jp_anteojos*2" if le else "jp_vitrina_figuras,shelf_wall", "", 0.3), "Probarse anteojos" if le else "Ver las joyas", {"cat": "acc"}); r.row("L", "jp_anteojos*3" if le else "jp_vitrina_joyas*3", 1.5, d - 2.2); r.row("R", "jp_anteojos*3" if le else "jp_vitrina_joyas*3", 1.5, d - 2.2)
			r.isl("jp_vitrina_joyas" if not le else "clothes_table", 90, 1.0, 1.0, -0.6, 2.6, 1.0, d - 2.8, 1); r.art("mirror,art_arcs" if le else "art_stars,ph_espejo,sconce", "LRB"); r.hang("pendant_trio" if le else "chandelier_ring", 2, 0.0, 0.0); _ware(r, "jp_atril2")
		"salon":
			_look(c, "wood", "b89878", "eef6f2", "fff6ea", "glass", true, "5ab8a8"); r.ask("barber", r.counter("L", "jp_mostrador1", "jp_estante0", "", 1.6, 3.8), "Cambiar el peinado"); r.row("R", "jp_espejo_salon*5", 1.7, 99.0, 0.55); r.row("B", "jp_espejo_salon*2,shelf_ladder", 0.6, 99.0, 0.5)
			for q: Array in r.f.duplicate():
				if q[0] == "jp_espejo_salon":
					var o := Vector2(q[1], q[2]) + Vector2(sin(deg_to_rad(q[3])), cos(deg_to_rad(q[3]))) * 0.95
					if r.try_("jp_camilla", o.x, o.y, q[3] + 180.0): r.guests.append([o.x, o.y, q[3] + 180.0, "sit"]); r.ask("barber", o + Vector2(-0.6, 0), "Sentarse a cortar")
			r.row("L", "sofa_2,plant_ficus", 4.2); r.art("mirror,art_arcs,art_leaf,jp_afiche3", "LRB"); r.hang("pendant_globe", 3, -0.4, 4.1); _ware(r, "jp_atril2", "", "ph_cantero_1")
		# ============================================================ anime y juegos
		"manga", "mandala", "shonen", "libros":
			var i := ["manga", "mandala", "shonen", "libros"].find(t)
			_look(c, "wood" if i == 3 else "carpet", ["3a4a8a", "4a2a24", "c84a20", "8a6a48"][i], ["e8ecff", "e8d8c8", "ffe078", "f0e8dc"][i], "fff8ec", "glass", true, String(v.color)); r.ask("shop", r.counter("B", "jp_mostrador%d" % [0, 1, 0, 1][i], ["jp_estante_manga*4", "jp_estante_manga*2,jp_vitrina_figuras*2", "jp_estante_juegos*3", "bookcase*3"][i], "", 0.3, r.w * 0.7), "Comprar"); r.row("B", "jp_cartas" if i < 3 else "sofa_leather", r.w * 0.72)
			var sh: String = ["jp_estante_manga", "jp_estante_manga", "jp_estante_juegos", "ph_biblioteca"][i]; r.row("L", sh + "*9", 1.5, d - 2.2); r.row("R", ("jp_revistas,%s*4,jp_vitrina_figuras*3" if i < 3 else "jp_revistas*2,%s*6") % sh, 1.5, d - 2.0); r.isl("jp_mesa_manga,jp_estante_manga,jp_mesa_manga" if i < 3 else "jp_mesa_manga,ph_mesa_redonda", 0, 0.9, 0.9, -2.8, 2.3, 3.0, d - 2.8)
			if i < 3: r.ask("furniture", Vector2(0.0, d * 0.45), "Pósters y coleccionables para tu casa")
			r.art("jp_afiche0,jp_afiche1,jp_afiche2,jp_afiche4,jp_afiche6,jp_tapiz" if i < 3 else "art_city,ph_cuadro_1,ph_reloj_pared", "LRB", 0.15, 0.55 if i < 3 else 0.7); r.hang("pendant_trio", 3, 0.0, 0.0); _ware(r, "jp_atril2" if i == 3 else "jp_revistas", "jp_nobori%d" % (i % 4))
			if i < 3: r.outside("jp_gachas", -x + 1.05, -0.4)
		"figuras", "robots", "monstruos", "juguetes", "idols":
			var i := ["figuras", "robots", "monstruos", "juguetes", "idols"].find(t)
			_look(c, ["carpet", "concrete", "tile", "tile", "carpet"][i], ["2a2a34", "3a4048", "a8e0f0", "ffe078", "ffb0e0"][i], ["3a3444", "d8dce4", "d8f4ff", "fff4d0", "ffe0f4"][i], "ffffff", "glass", true, String(v.color)); r.ask("furniture", r.counter("B", "jp_mostrador%d" % [2, 2, 0, 0, 3][i], ["jp_estante_juegos*4", "jp_estante_juegos*4", "jp_estante_juegos*2,jp_estante_cubos", "jp_estante_juegos*3", "jp_estante0*3"][i], "", 0.3, r.w * 0.72), "Comprar para tu casa")
			r.row("L", ["jp_vitrina_figuras*9", "jp_vitrina_figuras*2,jp_estante_juegos*4", "jp_peluches*5", "jp_peluches,jp_estante_juegos*3,jp_gachas", "jp_vitrina_figuras*2,jp_perchero0,jp_estante_juegos*2"][i], 1.6, d - 2.0); r.row("R", ["jp_estante_cubos*2,jp_vitrina_figuras*6", "jp_estante_juegos*2,jp_vitrina_figuras*3", "jp_estante_cubos,jp_peluches*4", "jp_estante_juegos*2,jp_peluches*2", "jp_estante_cubos*2,jp_vinilos,jp_estante0"][i], 1.6, d - 1.8)
			r.isl(["jp_vitrina_figuras,jp_mesa_manga", "jp_mecha_grande,jp_mesa_manga", "jp_peluche_gigante,jp_mesa_manga,jp_peluches", "jp_peluche_gigante,kn_canasto,jp_mesa_manga,play_tent", "jp_mesa_manga,jp_escenario"][i], 0, 0.9, 0.9, -2.8, 2.4, 3.0, d - 2.8); r.art(["jp_afiche6,jp_afiche2,jp_afiche4", "jp_afiche4,jp_tapiz,jp_neon_estrella", "art_cat,jp_afiche5,jp_neon_estrella", "art_color,jp_koinobori", "jp_afiche0,jp_afiche3,jp_neon_estrella,jp_tapiz"][i], "LRB", 0.2, 0.55); r.hang("jp_bola" if i == 4 else "pendant_trio", 2, 0.0, 0.0)
			r.outside(["jp_garra1", "jp_mecha_grande", "jp_peluche_gigante", "jp_peluche_gigante", "jp_garra0"][i], -x + 0.9, -0.75); _ware(r, "", "jp_nobori3", "jp_gachas")
		"consolas", "retro":
			var nu: bool = t == "consolas"
			_look(c, "carpet", "5a1c20" if nu else "3a3020", "f4f4f6" if nu else "ffe0a8", "ffffff" if nu else "fff0d0", "glass", true, String(v.color)); r.ask("furniture", r.counter("B", "jp_mostrador%d" % (0 if nu else 1), "jp_estante_juegos*4", "", 0.3), "Consolas y juegos para tu casa"); r.row("L", "jp_estante_juegos*2,jp_pared_teles,jp_estante_juegos*2" if nu else "jp_candy0,jp_candy1,kn_fichin,jp_estante_juegos*3", 1.6, d - 2.2); r.row("R", "jp_pared_teles,jp_estante_juegos*4" if nu else "ph_rack,jp_estante_juegos*2,jp_vitrina_figuras*2", 1.6, d - 2.0); r.isl("jp_mesa_manga,pouf,jp_mecha_grande" if nu else "ph_mesa_rustica,jp_mesa_manga", 0, 0.9, 1.0, -1.6, 2.6, 2.2, d - 2.8)
			for q: Array in r.f.duplicate():
				if q[0] == "ph_mesa_rustica": r.f.append(["ph_tele_retro", q[1] - 0.25, q[2], 0.0, 0.8]); r.f.append(["ph_consola", q[1] + 0.3, q[2] + 0.1, 0.0, 0.8])
			if not nu: r.ask("arcade", Vector2(-x + 2.0, 2.4), "Jugar una ficha (¥150)")
			else: r.ask("arcade", Vector2(-x + 1.2, 5.4), "Probar un juego", {"free": true})
			r.art("jp_afiche4,jp_afiche7,jp_neon_estrella,jp_tapiz", "LRB", 0.3, 0.55); _ware(r, "jp_atril3", "", "jp_gachas")
		"componentes":
			_look(c, "tile", "a8acb0", "dfe4dc", "f4ffff", "open", true, String(v.color)); c.power = 1.6; r.ask("furniture", r.counter("B", "jp_mostrador2", "ph_rack*2,jp_estante_cubos*2", "", 0.3, r.w * 0.75), "Armar tu computadora"); r.row("L", "jp_estante_cubos*2,ph_rack,jp_estante_cubos*3,ph_pc_vieja", 1.5, d - 2.2); r.row("R", "ph_rack,jp_estante_cubos*3,jp_camaras,jp_estante_cubos", 1.5, d - 2.0); r.isl("ph_mesa_rustica,ph_mesa_madera", 0, 0.9, 0.8, -1.8, 2.0, 2.4, d - 2.6)
			for q: Array in r.f.duplicate():
				if String(q[0]).begins_with("ph_mesa_"):
					for k in 4: r.f.append([["ph_walkman", "ph_casetera", "ph_camara", "ph_canasto"][(k + r.f.size()) % 4], q[1] + (k - 1.5) * 0.36, q[2] + (k % 2) * 0.16 - 0.08, 180.0 - 20.0 * (k % 3), 0.8])
			r.ask("shop", Vector2(0.0, 2.0), "Revolver los cajones de repuestos"); r.art("jp_menu_luz3,jp_afiche7,ph_reloj_pared", "LRB", 0.4, 0.4); r.hang("ph_lampara_fabrica", 4, 0.0, 0.0); _awning(r, 2); _ware(r, "jp_atril3", "jp_nobori0", "ph_cajon_b")
		"gamer":
			_look(c, "carpet", "16181e", "20242e", "b0ffe8", "glass", false, String(v.color)); c.power = 1.25; r.ask("furniture", r.counter("B", "jp_mostrador2", "jp_estante_juegos*2,jp_pared_teles", "", 0.3, r.w * 0.7), "Ver computadoras y sillas"); r.row("L", "setup_gamer*3", 1.7, d - 2.2, 0.5); r.row("R", "jp_escritorio_otaku,setup_gamer,jp_escritorio_otaku", 1.7, d - 2.0, 0.5)
			for q: Array in r.f.duplicate():
				if q[0] in ["setup_gamer", "jp_escritorio_otaku"]:
					var p := Vector2(q[1] + sin(deg_to_rad(q[3])) * 0.95, q[2] + cos(deg_to_rad(q[3])) * 0.95)
					if r.try_("chair_gamer", p.x, p.y, q[3] + 180.0) and r.guests.size() < 4: r.guests.append([p.x, p.y, q[3] + 180.0, "sit_table"])
			r.isl("chair_gamer,jp_mesa_manga,chair_gamer", 0, 0.9, 1.0, -1.4, 2.4, 2.2, d - 2.6, 4); r.ask("arcade", Vector2(-x + 2.0, 3.2), "Jugar una partida de prueba", {"free": true}); r.ask("shop", Vector2(x - 2.0, 2.4), "Auriculares y accesorios"); r.art("jp_neon_estrella,neon_sign,jp_afiche4,jp_afiche7,neon_akai", "LRB", 0.4, 0.5); r.hang("jp_luces", 2, 0.0, 0.0); r.outside("led_strip", 0.0, -0.12, 2.6); _ware(r, "jp_atril2", "jp_nobori1")
		"kebab":
			_look(c, "tile", "c8a070", "f0d8a0", "ffe8c0", "open", true, String(v.color)); r.ask("food", r.counter("L", "jp_barra2", "ph_cocina,jp_yakitori,fridge,jp_estante_botellas", "jp_banqueta2", 1.4), "Pedir un kebab"); r.row("R", "jp_banqueta1*3,ph_maceta_grande", 1.8, d - 0.6, 0.5); r.row("B", "jp_heladera", r.w - 1.7); r.tables("ph_mesa_redonda", "ph_taburete", 2, 2, 2.0)
			r.art("jp_tiras_menu,jp_menu_luz2,jp_neon_estrella,jp_afiche7", "RB", 0.3); r.hang("jp_farol2", 3, 0.4, 0.0); _awning(r, 1); _ware(r, "jp_atril1", "jp_nobori2")
		"trenes":
			_look(c, "wood", "8a6a48", "dfe8ea", "fff4e0", "glass", true, String(v.color)); r.ask("furniture", r.counter("B", "jp_mostrador1", "jp_estante_juegos*2,shelf_wall", "", 0.3, r.w * 0.7), "Comprar para tu casa"); r.occ.append([Rect2(-1.35, 2.0, 2.7, 1.7), 0.0, 1.4]); c["maqueta"] = [[0.0, 2.85, 2.4, 1.3, 0.0]]; r.row("L", "jp_vitrina_figuras*2,jp_estante_juegos*2,jp_estante_cubos", 1.5, d - 2.0); r.row("R", "jp_estante_juegos*2,jp_vitrina_figuras*2,jp_gachas", 1.5, d - 1.8)
			r.ask("toytrain", Vector2(0.0, 1.75), "Manejar la maqueta"); r.ask("shop", Vector2(x - 1.3, 4.2), "Comprar herramientas de modelismo"); r.guests.append([1.0, 4.0, 200, "think"]); r.art("jp_afiche4,ph_reloj_pared,art_fuji,ph_cuadro_1", "LRB", 0.4, 0.5); r.hang("ph_lampara_fabrica", 3, 0.0, 0.0); _ware(r, "jp_atril0", "", "jp_gachas")
		"recuerdos":
			_look(c, "wood", "a8804e", "f0e2c8", "fff0d0", "open", true, String(v.color)); r.ask("shop", r.counter("B", "jp_mostrador1", "jp_estante0*2,jp_estante_cubos", "", 0.3, r.w * 0.7), "Comprar recuerdos"); r.row("L", "jp_estante0,jp_darumas,jp_estante_cubos*2,jp_maneki,jp_estante0,jp_kimono", 1.4, d - 2.0); r.row("R", "jp_estante_cubos,jp_katanas,jp_estante0*2,jp_armadura,jp_gachas", 1.4, d - 1.8); r.isl("jp_mesa_manga,kn_canasto,jp_mesa_manga", 0, 0.9, 0.8, -1.8, 2.2, 2.4, d - 2.4)
			r.ask("furniture", Vector2(-x + 1.4, 3.6), "Adornos para tu casa"); r.art("jp_rollo2,jp_abanico,jp_koinobori,art_fuji,jp_tapiz", "LRB", 0.2, 0.3); r.hang("jp_farol0", 5, 0.0, 0.0); r.hang("jp_furin", 5, -1.6, 0.0); _awning(r, 0); r.outside("jp_maneki", -x + 0.8, -0.4); _ware(r, "jp_atril0", "jp_nobori2", "kn_canasto")
		"dagashi":
			_look(c, "wood", "7a5636", "d8c098", "ffe0a8", "wood", false, "5a3a22"); r.ask("shop", r.counter("B", "jp_mostrador1", "jp_estante0,jp_tansu", "", 0.3, r.w * 0.7), "Comprar golosinas"); r.row("L", "jp_estante0*2,kn_canasto,jp_gachas*2", 1.4, d - 1.8); r.row("R", "jp_estante0,kn_canasto,jp_heladera,jp_candy1", 1.4, d - 1.6); r.isl("kn_canasto,jp_mesa_manga", 0, 0.8, 0.7, -1.0, 2.1, 1.6, d - 2.2, 3); r.ask("gacha", Vector2(-x + 1.3, 3.8), "Girar una cápsula (¥600)"); r.ask("arcade", Vector2(x - 1.4, d - 2.2), "Jugar una ficha (¥150)")
			r.art("jp_koinobori,jp_rollo7,ph_reloj_pared,jp_afiche7", "LRB", 0.3, 0.2); r.hang("jp_farol1", 3, 0.0, 3.7); r.hang("jp_furin", 3, 1.2, 0.0); _trad(r, 3, 1, 1, 1, 2); r.outside("jp_gachas", -x + 1.0, -0.4)
		"cartas":
			_look(c, "carpet", "2a2448", "4a3a7a", "d8d0ff", "glass", true, "5a2aff"); r.ask("shop", r.counter("L", "jp_cartas", "jp_estante_juegos*4", "", 1.6), "Comprar sobres"); r.ask("cards", Vector2(x - 1.6, d * 0.6), "Jugar un duelo de cartas"); r.tables("ph_mesa_madera", "chair_modern", 6, 2, 1.8); r.row("B", "jp_vitrina_figuras*2,jp_expendedora2", r.w - 3.2); r.art("jp_afiche6,jp_afiche1,jp_neon_estrella,jp_afiche2", "RB", 0.3); _ware(r, "jp_atril2", "jp_nobori3")
		"gacha":
			_look(c, "tile", "ffe8a0", "fff8e0", "ffffff", "glass", true, "ffb81c"); r.row("L", "jp_gachas*6", 1.4); r.row("R", "jp_gachas*6", 1.4); r.row("B", "jp_gachas*3", 0.5); r.isl("jp_gachas", 90, 0.02, 0.02, -0.55, 2.4, 0.1, d - 2.4); _double(r, "jp_gachas"); r.ask("gacha", Vector2(-x + 1.2, 3.0), "Girar una cápsula (¥600)"); r.ask("gacha", Vector2(x - 1.2, 5.2), "Girar una cápsula (¥600)"); r.ask("gacha", Vector2(0, d - 1.4), "Girar una cápsula (¥600)"); r.art("jp_neon_estrella,jp_afiche5,jp_koinobori", "LRB", 0.3, 0.4); r.outside("jp_gachas", -x + 1.05, -0.4)
		"garras", "ritmo", "vr", "purikura", "pachinko":
			var i := ["garras", "ritmo", "vr", "purikura", "pachinko"].find(t)
			_look(c, "carpet" if i != 3 else "tile", ["2a1838", "141a2a", "10202a", "ffd0e8", "5a1c1c"][i], ["ff5a8a", "201c3c", "182a3a", "ffe4f4", "7a2a1c"][i], ["ffd0f0", "a0b8ff", "80f0ff", "fff0fa", "ffd890"][i], "glass", i != 1 and i != 2, String(v.color)); c.power = 1.1
			match i:
				0: r.row("L", "jp_garra0,jp_garra1,jp_garra0,jp_garra1,jp_garra0,jp_garra1,jp_garra0,jp_garra1,jp_garra0", 1.6); r.row("R", "jp_garra1,jp_garra0,jp_garra1,jp_gachas,jp_garra0,jp_garra1,jp_garra0,jp_garra1", 1.6); r.isl("jp_garra0,jp_garra1", 180, 0.03, 1.5, -1.6, 3.0, 1.7, d - 3.0); r.row("B", "jp_peluches,jp_estante_cubos,kn_premios,jp_peluche_gigante", 1.6); r.ask("claw", Vector2(-x + 1.6, 3.2), "Jugar a la garra (¥300)"); r.ask("claw", Vector2(x - 1.6, 5.6), "Jugar a la garra (¥300)"); r.ask("claw", Vector2(0, 4.8), "Jugar a la garra (¥300)")
				1: r.row("L", "jp_baile_juego,jp_taiko_juego,jp_candy1*4", 1.6); r.row("R", "jp_taiko_juego*2,jp_volante*2,jp_candy0*2", 1.6); r.row("B", "jp_volante*3,jp_candy1*2", 1.4); r.isl("jp_candy0,jp_candy1", 0, 0.1, 1.1, -1.7, 2.8, 1.8, d - 3.6); r.ask("rhythm", Vector2(-x + 2.6, 2.6), "Bailar con la máquina (¥300)"); r.ask("rhythm", Vector2(x - 1.6, 2.5), "Tocar los tambores (¥300)"); r.ask("arcade", Vector2(-x + 2.0, 6.0), "Jugar una ficha (¥150)"); r.ask("arcade", Vector2(0, d - 2.9), "Correr una carrera (¥150)")
				2: r.row("L", "jp_volante*2,ph_pantalla,jp_volante", 1.8); r.row("R", "jp_pared_teles,jp_baile_juego,jp_volante", 1.6); r.isl("massage_chair", 0, 1.0, 1.0, -1.4, 3.0, 2.4, d - 3.0, 4); r.row("B", "jp_mostrador2", 2.6); r.ask("rhythm", Vector2(0, d * 0.5), "Entrar a la realidad virtual (¥300)"); r.ask("arcade", Vector2(-x + 2.4, 3.0), "Correr una carrera (¥150)"); r.hang("jp_luces", 3, 0.0, 0.0)
				3: r.row("L", "jp_purikura*3", 1.5); r.row("R", "vanity*2,jp_purikura*2", 1.5); r.row("B", "jp_purikura,jp_gachas", 0.6); r.ask("photo", Vector2(-0.4, 3.0), "Sacarse fotos (¥750)"); r.ask("photo", Vector2(-0.4, 6.0), "Sacarse fotos (¥750)")
				4: r.row("L", "jp_pachinko*6", 1.6); r.row("R", "jp_pachinko*6", 1.6); r.isl("jp_pachinko", 90, 0.02, 0.05, -0.95, 2.6, 0.2, d - 2.4); r.isl("jp_pachinko", -90, 0.02, 0.05, 0.1, 2.6, 1.3, d - 2.4); r.ask("pachinko", Vector2(-x + 2.0, 3.4), "Jugar pachinko (¥750)"); r.ask("pachinko", Vector2(x - 2.0, 5.4), "Jugar pachinko (¥750)"); r.row("B", "kn_premios,jp_mostrador2", 3.0)
			if i in [0, 1]: r.row("F", "jp_gachas", 0.4)
			for q: Array in r.f:
				if q[0] in ["jp_pachinko"] and r.guests.size() < 6: r.guests.append([q[1] + sin(deg_to_rad(q[3])) * 0.62, q[2] + cos(deg_to_rad(q[3])) * 0.62, q[3] + 180.0, "sit_table"])
				if q[0] in ["jp_garra0", "jp_candy0", "jp_taiko_juego"] and r.guests.size() < 5: r.guests.append([q[1] + sin(deg_to_rad(q[3])) * 1.0, q[2] + cos(deg_to_rad(q[3])) * 1.0, q[3] + 180.0, "work_mid"])
			r.art("jp_neon_estrella,jp_neon_gato,neon_sign,jp_afiche2", "LRB", 0.4, 0.75); r.hang("jp_faroles_fila" if i == 4 else "led_strip", 3, 0.0, 3.9); r.outside("jp_garra0" if i != 4 else "jp_barriles_sake", -x + 0.8, -0.75); _ware(r, "jp_atril3", "jp_nobori%d" % (3 if i in [0, 3] else 0))
		"karaoke", "mangacafe", "capsula":
			_look(c, "carpet", {"karaoke": "5a1c44", "mangacafe": "3a4a3a", "capsula": "8a8e92"}[t], {"karaoke": "c83a8a", "mangacafe": "d8d0b8", "capsula": "f0f2f4"}[t], "ffe8d8" if t != "karaoke" else "ffb0e0", "glass", t != "karaoke", String(v.color) if t != "capsula" else "2a2e34"); r.fit = "Business_Female_01"
			var p := r.counter("R", "jp_mostrador%d" % {"karaoke": 2, "mangacafe": 1, "capsula": 0}[t], "jp_estante_botellas" if t == "karaoke" else "jp_lockers", "", 1.6, 4.4)
			match t:
				"karaoke": r.ask("karaoke", p, "Alquilar una sala (¥1.800)"); r.row("B", "jp_karaoke,jp_karaoke", 0.6, 99.0, 0.6); r.row("L", "sofa_chester,jp_expendedora0,sofa_chester", 1.8); r.tables("table_neon", "pouf", 3, 2, 4.8); r.ask("karaoke", Vector2(0, d - 1.6), "Cantar (¥1.800)"); r.row("R", "jp_box2*2", 5.4); r.art("jp_afiche0,jp_neon_estrella,jp_afiche3,jp_neon_gato", "LRB", 0.4); r.hang("jp_bola", 3, 0.0, 0.0)
				"mangacafe": r.ask("mangaroom", p, "Alquilar una cabina"); r.row("L", "jp_cabina_manga*7", 1.7); r.row("B", "jp_estante_manga*4", 2.4); r.row("R", "jp_estante_manga*5,jp_expendedora1", 4.8); r.isl("jp_estante_manga", 90, 0.04, 0.05, 0.2, 2.6, 0.9, d - 2.0); _double(r, "jp_estante_manga"); r.ask("mangaroom", Vector2(-x + 2.2, 5.0), "Ir a tu cabina"); r.art("jp_afiche2,jp_afiche6", "LRB", 0.4, 0.4)
				"capsula": r.ask("hotel", p, "Alquilar una cápsula"); r.row("L", "jp_capsulas*5", 1.7); r.row("B", "jp_capsulas*2", 2.6); r.row("R", "jp_lockers*2,vanity_oak,jp_expendedora1", 4.8); r.isl("ph_banco,pouf", 0, 1.0, 1.4, 0.2, 5.0, 1.8, d - 3.0); r.art("art_arcs,ph_reloj_pared", "RB")
			_ware(r, "jp_atril2", "", "jp_letrero0")
		# ============================================================ noche, cine y musica
		"club", "livehouse":
			var cl: bool = t == "club"
			_look(c, "concrete", "14131a", "1c1830" if cl else "2a1c1c", "c060ff" if cl else "ff8060", "solid", false, "100e18"); c.power = 1.6; r.fit = "Female_Party_02"; r.ask("food", r.counter("L", "jp_barra_bar1" if cl else "jp_barra_bar2", "jp_estante_botellas*4", "stool", 1.8, d - 4.0), "Pedir un trago"); r.row("B", "speaker,jp_dj,speaker" if cl else "speaker,jp_escenario,speaker,drums", 3.4); r.row("R", "booth_seat*3" if cl else "ph_barril,ph_barril,jp_vinilos", 2.0, d - 3.0)
			if cl: r.ask("dance", Vector2(1.0, d * 0.55), "Bailar"); r.staff.append([0.4 + 3.4 - x + 1.6, d - 0.55, 180.0, "Female_Party_02", "dance2"])
			else: r.ask("song", Vector2(0.4, d - 3.2), "Ver a la banda"); r.staff.append([3.4 - x + 2.4, d - 1.0, 180.0, "Female_Party_02", "sing"])
			for i in 6: r.guests.append([0.4 + (i % 3) * 1.1, d * 0.42 + (i / 3) * 1.2, r.rng.randi() % 360, ["dance", "dance2", "clap_dance", "step_dance"][i % 4]])
			r.art("jp_neon_estrella,neon_akai,neon_sign,jp_neon_torii,jp_afiche2" if cl else "jp_afiche1,jp_afiche6,jp_afiches,jp_guitarras", "LRB", 0.6); r.hang("jp_luces", 2, 0.6, 0.0); r.hang("jp_bola", 1, 0.6, 0.0); r.outside("led_strip", 0.0, -0.12, 2.6); _ware(r, "jp_letrero0")
		"cine":
			_look(c, "carpet", "5a1018", "3a1418", "ffc890", "glass", false, "6a0c14"); r.ask("cinema", r.counter("L", "jp_mostrador2", "kn_expendedora,jp_heladera", "", 1.6, 5.4), "Comprar una entrada (¥2.100)"); r.row("B", "jp_pantalla_cine*2", x - 2.4 if r.w < 11.0 else x - 4.9); r.isl("jp_butacas", 0, 0.2, 0.42, -x + 1.0, d - 6.2, x - 0.4, d - 2.2); r.row("R", "jp_gachas,jp_estante_juegos,jp_expendedora0", 1.7, 6.4); r.art("jp_afiche0,jp_afiche1,jp_afiche2,jp_afiche4,jp_afiche6,jp_afiche3", "LR", 0.12); r.row("R", "jp_pared_teles", d - 5.0); r.hang("sconce", 0, 0.0, 0.0); r.hang("pendant_globe", 3, 0.0, 0.0); _ware(r, "jp_atril3", "", "jp_letrero0")
			for q: Array in r.f: q[3] = 180.0 if q[0] == "jp_butacas" else q[3]
		"torre", "usados", "instrumentos":
			var i := ["torre", "usados", "instrumentos"].find(t)
			_look(c, "wood" if i else "tile", ["d8b020", "6a4a30", "5a3c28"][i], ["ffe060", "c8b494", "d8c8b0"][i], "fff4e0", "glass", true, String(v.color)); r.ask("furniture", r.counter("B", "jp_mostrador%d" % (1 if i else 2), "jp_estante_manga*2,shelf_wall" if i < 2 else "jp_guitarras*2", "", 0.3, r.w * 0.7), "Comprar para tu casa"); r.row("L", ["jp_vinilos*6", "jp_vinilos*4", "jp_guitarras*4"][i], 1.6, d - 2.2); r.row("R", ["jp_vinilos*2,jp_revistas,jp_vinilos*3", "jp_vinilos*2,record_player,ph_boombox", "drums,piano,ph_ukelele,speaker,drums"][i], 1.6, d - 1.8)
			if i == 2: r.row("L", "speaker,speaker,speaker,guitar,guitar,guitar", 1.6, d - 2.2, 0.5)
			r.isl("jp_vinilos" if i < 2 else "ph_banco", 0, 0.9, 1.0, -2.8, 2.6, 3.0, d - 2.8); r.ask("listen", Vector2(0.2, 2.2), "Escuchar un disco" if i < 2 else "Probar un instrumento"); r.art("jp_afiches,jp_afiche0,neon_akai,jp_afiche3,art_akai", "LRB", 0.3, 0.55); r.hang("pendant_trio", 3, 0.0, 0.0); _ware(r, "jp_atril2", "", "jp_letrero0")
		# ============================================================ electronica y muebles
		"camara", "fruta":
			var fr: bool = t == "fruta"
			_look(c, "wood" if fr else "tile", "d8c0a0" if fr else "e8e8ea", "f8f8fa" if fr else "fff0f0", "ffffff", "glass", true, "e8eaee" if fr else String(v.color)); c.power = 1.6; r.ask("shop", r.counter("R", "jp_mostrador0", "jp_estante1" if not fr else "", "", 1.8, 5.8), "Comprar")
			if fr: r.isl("table_farm", 0, 1.2, 1.3, -3.2, 2.4, 2.2, d - 1.4); r.row("L", "shelf_wall*3", 1.8, 99.0, 0.6); r.row("B", "tv_wall,jp_pared_teles", 1.2, 99.0, 0.6); r.row("R", "plant_ficus,plant_ficus", d - 1.6)
			else: r.row("L", "jp_pared_teles*2,jp_camaras*3,jp_estante_juegos", 1.7); r.row("B", "jp_pared_teles,jp_estante1,ph_rack,jp_camaras*2", 0.4); r.row("R", "jp_camaras*3,microwave", 6.0); r.isl("jp_camaras,jp_gondola1,jp_mesa_manga", 90, 1.0, 0.6, -2.8, 2.4, 2.2, d - 1.6)
			for q: Array in r.f.duplicate():
				if q[0] == "table_farm":
					for k in 3: r.f.append([["computer", "ph_camara", "tv_small", "ph_walkman"][(k + r.f.size()) % 4], q[1] + (k - 1) * 0.55, q[2], 180.0 * (k % 2), 0.76])
			r.ask("furniture", Vector2(0.2, d - 2.0), "Equipos para tu casa"); r.art("jp_menu_luz3,jp_afiche4,art_city" if not fr else "art_color", "LRB", 0.5, 0.5); _ware(r, "jp_atril3" if not fr else "", "jp_nobori0" if not fr else "")
		"nordico":
			_look(c, "wood", "d0b48c", "f0eeea", "fff4e4", "glass", true, "1c5ab0"); r.ask("furniture", r.counter("R", "jp_mostrador1", "jp_estante_cubos", "", 1.7, 5.4), "Ver el catálogo", {}); r.row("L", "sofa_sage,ph_auxiliar,bed_platform,nightstand_round,wardrobe,desk_wood", 1.7, 99.0, 0.3); r.row("B", "kitchen_sink,stove,counter,fridge,bookcase_wide,tv_unit", 1.6, 99.0, 0.1); r.row("R", "sofa_boucle,shelf_ladder,bed_kid", 5.8, 99.0, 0.3); r.isl("rug_berber,table_round,table_nest,armchair_rattan,table_farm", 0, 1.0, 1.0, -2.6, 2.6, 2.6, d - 2.6); r.art("art_leaf,gallery_wall,art_hills,clock_wall,art_arcs", "LRB"); r.hang("pendant_globe", 4, 0.0, 0.0); _ware(r, "jp_atril2", "", "ph_banco")
		# ============================================================ servicios
		"ryokan":
			_look(c, "wood", "a8845c", "e8dcc0", "ffdca8", "wood", false, "3a2a1c"); r.fit = "Business_Female_01"; r.ask("hotel", r.counter("L", "jp_mostrador1", "jp_tansu,jp_getabako", "", 1.8, 5.4), "Pedir una habitación"); r.row("B", "jp_tokonoma,jp_shoji,jp_fusuma0,jp_fusuma2", 0.4); r.row("R", "jp_getabako,jp_armadura,jp_tatami_mesa*2,jp_shoji", 1.6); r.isl("jp_irori,jp_piedras", 0, 1.0, 1.2, -0.8, 3.0, 2.6, d - 2.4, 2); r.art("jp_rollo0,jp_abanico,art_fuji,jp_rollo5", "LRB"); r.hang("jp_lampara_shoji", 0, 0.0); r.hang("lamp_paper", 3, 0.0, 3.6); _trad(r, 3, 1, 1, 1); r.outside("jp_shishiodoshi", -x + 0.9, -0.7); r.outside("bamboo", x - 0.7, -0.5)
		"sento":
			_look(c, "tile", "a8c8d4", "d8e8ee", "fff4e4", "wood", true, "22507a"); r.ask("sento", r.counter("L", "jp_mostrador1", "jp_heladera", "", 1.5, 3.8), "Entrar a los baños (¥900)"); r.row("R", "jp_estante_onsen*2,massage_chair", 1.6, 4.8); r.row("B", "jp_pileta_sento*2", 0.7, 99.0, 0.1); r.art("jp_mural_fuji", "B", 0.05, 0.25); r.row("L", "jp_duchas*2", 4.2, d - 2.2); r.row("R", "jp_duchas*2", 5.0, d - 2.2); r.art("jp_noren3,ph_reloj_pared,jp_rollo4", "LR"); r.ask("sento", Vector2(0, d - 2.6), "Meterse al agua (¥900)"); _trad(r, 3, 1, 0, 1)
		"gimnasio":
			_look(c, "concrete", "2a2c30", "4a4d52", "e8f4ff", "glass", true, "c01c1c"); r.fit = "Sports_Female_02"; r.ask("shop", r.counter("R", "jp_mostrador2", "jp_lockers", "", 1.6, 4.2), "Bebidas", {"stock": ["water", "energy", "juice", "vitamins"]}); r.row("L", "treadmill*4,bike_static*2", 1.7, 99.0, 0.35); r.row("B", "weights,bench_press,dumbbells,weights", 0.8, 99.0, 0.6); r.row("R", "punching_bag,jp_expendedora2,dumbbells,mirror_full", 4.8, 99.0, 0.3); r.isl("yoga_mat,bench_press", 0, 0.9, 1.0, -1.4, 3.4, 2.4, d - 3.0); r.ask("gym", Vector2(-x + 2.6, 3.4), "Entrenar"); r.ask("gym", Vector2(0.4, d - 2.6), "Levantar pesas"); r.art("mirror,neon_akai,jp_afiche1", "LRB", 0.3, 0.2); r.guests = [[-x + 1.2, 2.2, 90, "run_slow", 0.19], [0.6, d - 3.4, 20, "stretch"]]; _ware(r, "jp_atril3")
		"inmobiliaria", "banco", "koban", "juku":
			var i := ["inmobiliaria", "banco", "koban", "juku"].find(t)
			_look(c, ["wood", "marble", "tile", "tile"][i], ["b8986c", "b8b0a4", "a8acb0", "c0b8a8"][i], ["f0f4ec", "e4e0d8", "dce0e4", "f0eee4"][i], "fff8ec", "glass", true, ["2a8a48", "2a6a4a", "e8eaee", "2050b0"][i]); r.fit = "Business_Male_01"
			match i:
				0: r.ask("realty", r.counter("B", "jp_mostrador1", "file_cabinet*4,bookcase", "", 0.4), "Ver propiedades del barrio", {"zone": v.get("zona", "shibuya")}); r.row("L", "ph_sofa_cuero,plant_ficus", 1.6, d - 2.4); r.tables("desk_office", "chair_task", 2, 2, 2.6); r.art("art_city,jp_menu_luz2,ph_reloj_pared,art_hills", "LRB"); _ware(r, "jp_atril2", "", "jp_revistas")
				1: r.ask("bank", r.counter("B", "jp_mostrador1", "file_cabinet*3,server,file_cabinet*3", "", 0.6), "Hablar con el banco"); r.row("L", "atm*4", 1.8, 99.0, 0.5); r.row("R", "sofa_leather,plant_large,sofa_leather", 1.8, 99.0, 0.4); r.ask("atm", Vector2(-x + 1.4, 2.4), "Usar el cajero"); r.isl("ph_mesa_redonda,ph_banco", 0, 1.0, 1.4, -1.6, 3.2, 2.0, d - 3.4, 2); r.art("art_sakura,ph_reloj_pared,art_fuji", "LRB"); r.row("F", "plant_ficus", 0.5)
				2: r.ask("koban", r.counter("B", "jp_mostrador0", "file_cabinet*3,jp_lockers", "", 0.3), "Pedir indicaciones"); r.staff[0][3] = "Business_Male_01"; r.row("L", "ph_silla_plastica,ph_silla_plastica,file_cabinet", 1.5, d - 2.0, 0.2); r.row("R", "jp_bicis", 1.6, d - 1.6); r.art("ph_reloj_pared,ph_tablero,cam_security,art_city", "LRB"); r.outside("ph_faroluz", -x + 0.4, -0.12, 0.5); _ware(r, "", "", "jp_bicis")
				3: r.row("B", "school_board", 1.6); r.isl("jp_pupitre", 0, 0.55, 0.45, -x + 0.6, 2.4, x, d - 2.0); r.row("L", "bookcase*2", 1.5, 3.8); r.ask("study", Vector2(0, d - 1.5), "Tomar una clase"); r.staff.append([0.6, d - 0.8, 180.0, "Business_Female_01", "talk"]); r.art("ph_reloj_pared,art_stars,ph_tablero", "LR"); _ware(r, "jp_atril2")
					
			if i == 3:
				for q: Array in r.f:
					if q[0] == "jp_pupitre": q[2] -= 0.0; q[3] = 180.0; if r.guests.size() < 5: r.guests.append([q[1], q[2] - 0.5, 0.0, "sit_table"])
		"lobby":
			_look(c, "marble", "8a8478", "6a6258", "ffd8a0", "glass", true, "3a342c"); r.row("L", "reception", 2.6, 5.4); r.row("R", "sofa_2,plant_large,mailbox", 1.6, 5.0, 0.3); r.row("R", "jp_ikebana", 5.0); r.art("art_sakura,picture_2,art_fuji", "LR"); r.ask("lift", Vector2(0, r.d - 1.2), "Llamar al ascensor"); r.hang("chandelier_ring", 1, 0.0, 0.0); r.outside("ph_cantero_2", -r.x + 0.6, -0.5); r.outside("ph_cantero_2", r.x - 0.6, -0.5)
		_:
			push_warning("Local sin receta: " + t)
			r.ask("shop", r.counter("B", "jp_mostrador0", "jp_estante0*3"), "Comprar")


## Gondolas espalda con espalda: duplica cada isla hacia el otro lado.
static func _double(r: Room, only := "jp_gondola") -> void:
	for q: Array in r.f.duplicate():
		if String(q[0]).begins_with(only) and is_equal_approx(q[3], 90.0) and q[1] > -r.x + 0.8:
			var b := Models.furn_box(q[0])
			var px: float = q[1] - b.size.z - 0.01
			if r.ok(Rect2(px - b.size.z * 0.5 + 0.04, q[2] - b.size.x * 0.5 + 0.02, b.size.z - 0.1, b.size.x - 0.04), 0.0, 1.0):
				r.put(q[0], px, q[2], -90.0)
