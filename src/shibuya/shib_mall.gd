class_name ShibMall
extends RefCounted
## Centros comerciales: un patio central con escaleras mecanicas que suben de verdad, galerias en dos pisos, locales a los costados
## y dos grandes al fondo (supermercado abajo, patio de comidas arriba). Devuelve el mismo plano que los demas locales, con "mall" de mas.

const UP := 4.8                ## altura del segundo piso
const TOP := 9.7               ## cielorraso
const TH := 0.34               ## espesor de la losa
const RISE := 0.2
const RUN := 0.3464            ## escalon a treinta grados
const LONG := UP / RISE * RUN  ## largo en planta de la escalera
const SPEED := 0.75
const BACK := 6.5              ## fondo de los locales grandes

## Que hay en cada centro: planta baja y primer piso (cuatro por lado), los dos del fondo y lo que se ve en el medio del patio.
const SHOPS := {
	"tecno": [["camara", "componentes", "gamer", "farmacia", "fruta", "consolas", "cienyen", "perlas"], ["figuras", "gacha", "garras", "libros", "retro", "robots", "cartas", "donas"], "jp_mecha_grande"],
	"anime": [["figuras", "manga", "kawaii", "crepes", "monstruos", "gacha", "idols", "dagashi"], ["cartas", "garras", "purikura", "robots", "ritmo", "cosplay", "retro", "perlas"], "jp_mecha_grande"],
	"moda": [["cosmetica", "joyas", "flores", "cruce", "gal", "zapatillas", "lentes", "wagashi"], ["basico", "juguetes", "libros", "matcha", "urbano", "zakka", "purikura", "helados"], "jp_ikebana"],
	"recuerdos": [["recuerdos", "wagashi", "dagashi", "sake", "zakka", "kimono", "cienyen", "taiyaki"], ["figuras", "gacha", "matcha", "juguetes", "monstruos", "purikura", "libros", "helados"], "jp_barriles_sake"],
}
## [nombre, japones, color, pared del fondo, costado izquierdo, costado derecho, centro, mostrador, accion, texto, adornos]
const STALL := {
	"camara": ["Fotos y Teles", "カメラ館", "e01020", "jp_camaras*3", "jp_pared_teles,jp_camaras", "jp_camaras*2", "jp_camaras", "jp_mostrador0", "shop", "Comprar equipos", "jp_menu_luz3,jp_afiche4"],
	"componentes": ["Chips y Cables", "電子部品", "30c060", "ph_rack*2,jp_estante_cubos", "jp_estante_cubos*3", "ph_rack,jp_estante_cubos*2", "ph_mesa_madera", "jp_mostrador2", "furniture", "Armar tu computadora", "jp_afiche7,ph_tablero"],
	"gamer": ["PC Gamer", "ゲーミングPC", "00e0a0", "jp_pared_teles,jp_estante_juegos", "setup_gamer,chair_gamer", "jp_escritorio_otaku,jp_estante_juegos", "chair_gamer", "jp_mostrador2", "furniture", "Ver computadoras", "jp_neon_estrella,jp_afiche4,neon_sign"],
	"farmacia": ["Salud y Belleza", "薬局", "20a060", "jp_estante1*3", "jp_estante1*2", "jp_estante0*2", "jp_gondola1", "jp_mostrador0", "shop", "Comprar", "jp_menu_luz3"],
	"fruta": ["Manzana y Pera", "果物電気", "d8dce0", "shelf_wall*2", "tv_wall", "shelf_wall*2", "table_farm", "jp_mostrador0", "shop", "Comprar", "art_color,art_arcs"],
	"consolas": ["Mundo Consola", "ゲーム館", "e01030", "jp_estante_juegos*3", "jp_pared_teles,jp_estante_juegos", "jp_estante_juegos*2", "jp_mesa_manga", "jp_mostrador0", "furniture", "Consolas y juegos", "jp_afiche4,jp_neon_estrella"],
	"cienyen": ["Todo a cien", "百円均一", "ff5a8a", "jp_estante0*3", "jp_estante0*2", "jp_estante1*2", "jp_gondola0", "jp_mostrador0", "shop", "Todo a ¥150", "jp_menu_luz3,jp_koinobori"],
	"perlas": ["Té con perlas", "タピオカ", "c08050", "jp_estante_botellas,fridge,coffee_machine", "jp_banqueta2*3", "ph_maceta_grande", "ph_mesa_redonda", "jp_mostrador3", "food", "Pedir un té", "jp_menu_luz2,jp_neon_gato"],
	"figuras": ["Casa de Figuras", "フィギュア", "4a6aff", "jp_vitrina_figuras*2,jp_estante_juegos*2", "jp_vitrina_figuras,jp_peluches,jp_estante_juegos", "jp_estante_cubos*2", "jp_vitrina_figuras", "jp_mostrador2", "furniture", "Comprar para tu casa", "jp_afiche6,jp_afiche2"],
	"gacha": ["Mil cápsulas", "ガチャの森", "ffb81c", "jp_gachas*4", "jp_gachas*2", "jp_gachas*2", "", "", "gacha", "Girar una cápsula (¥600)", "jp_neon_estrella,jp_koinobori"],
	"garras": ["Garras Neko", "クレーンゲーム", "ff2a9a", "jp_garra0,jp_garra1,jp_garra0,jp_garra1", "jp_garra1,jp_garra0,jp_garra1", "jp_garra0,jp_garra1,jp_garra0", "jp_garra1", "", "claw", "Jugar a la garra (¥300)", "jp_neon_gato,jp_afiche5"],
	"libros": ["Librería Kumo", "書店", "3a6ea0", "jp_estante_manga*3", "bookcase_wide,jp_estante_manga", "jp_estante_manga*2", "jp_mesa_manga", "jp_mostrador1", "shop", "Comprar libros", "art_city,ph_reloj_pared"],
	"retro": ["Retro 8 bits", "レトロゲーム", "ff8a1c", "jp_candy0,jp_candy1,kn_fichin", "jp_candy1,kn_flipper", "jp_candy0*2", "ph_mesa_rustica", "", "arcade", "Jugar una ficha (¥150)", "jp_afiche4,jp_neon_estrella"],
	"robots": ["Taller Mecha", "ロボット模型", "3aa0ff", "jp_estante_juegos*3", "jp_vitrina_figuras,jp_estante_juegos", "jp_vitrina_figuras*2", "jp_mecha", "jp_mostrador2", "furniture", "Comprar un robot", "jp_afiche4,jp_tapiz"],
	"cartas": ["Duelo de Cartas", "カードショップ", "6a3aff", "jp_cartas*2", "jp_cartas,jp_vitrina_figuras", "jp_expendedora2,jp_cartas", "ph_mesa_madera", "jp_mostrador2", "cards", "Jugar un duelo de cartas", "jp_afiche6,jp_afiche1"],
	"donas": ["Aros de Azúcar", "ドーナツ", "e89a1c", "jp_estante_botellas,coffee_machine", "jp_box3", "jp_box3", "ph_mesa_redonda", "jp_vitrina_postres", "food", "Pedir", "jp_menu_luz2,jp_neon_estrella"],
	"manga": ["Manga Tower", "漫画", "ff4a1c", "jp_estante_manga*3", "jp_estante_manga*2", "jp_estante_manga*2", "jp_mesa_manga", "jp_mostrador2", "shop", "Comprar manga", "jp_afiche0,jp_afiche2,jp_afiche6"],
	"kawaii": ["Café Kawaii", "カワイイ喫茶", "ff8ac8", "jp_estante_botellas,fridge", "jp_box2", "jp_box2", "table_round", "jp_mostrador3", "food", "Pedir", "jp_neon_estrella,jp_neon_gato"],
	"crepes": ["Crepes Mimi", "クレープ", "ff9ab0", "fridge,jp_estante_botellas", "jp_banqueta2*3", "ph_maceta_grande", "ph_mesa_redonda", "jp_crepera", "food", "Pedir una crepe", "jp_menu_luz2,jp_neon_estrella"],
	"monstruos": ["Monstruitos", "モンスター", "40c0e0", "jp_peluches*3", "jp_peluches*2", "jp_estante_cubos,jp_peluches", "jp_peluche_gigante", "jp_mostrador0", "furniture", "Adoptar un peluche", "jp_afiche5,art_cat"],
	"idols": ["Idol Shop", "アイドル", "ff4ac0", "jp_estante0*2,jp_vitrina_figuras", "jp_vitrina_figuras,jp_perchero0", "jp_estante_cubos,jp_vinilos", "jp_mesa_manga", "jp_mostrador3", "furniture", "Comprar para tu casa", "jp_afiche0,jp_afiche3,jp_neon_estrella"],
	"dagashi": ["Dagashi", "駄菓子", "ff9a30", "jp_estante0*3", "kn_canasto,jp_estante0", "jp_gachas,jp_estante0", "kn_canasto", "jp_mostrador1", "shop", "Comprar golosinas", "jp_koinobori,jp_rollo7"],
	"purikura": ["Purikura", "プリクラ", "ff6ab0", "jp_purikura*2", "vanity*2", "jp_purikura", "", "", "photo", "Sacarse fotos (¥750)", "jp_neon_estrella,jp_neon_gato"],
	"ritmo": ["Ritmo Center", "音楽ゲーム", "5a7aff", "jp_taiko_juego,jp_baile_juego", "jp_volante*2", "jp_taiko_juego,jp_candy1", "", "", "rhythm", "Tocar los tambores (¥300)", "jp_afiche4,jp_neon_estrella"],
	"cosplay": ["Cosplay Lab", "コスプレ", "8a4aff", "jp_perchero0*2,jp_probador", "jp_katanas,jp_perchero0", "jp_perchero0,mirror_full", "clothes_table", "jp_mostrador2", "clothes", "Ver disfraces", "jp_afiche1,jp_tapiz"],
	"cosmetica": ["Belleza Sakura", "化粧品", "ff7aa0", "jp_estante1*2,vanity", "vanity,jp_estante1", "jp_estante1*2", "jp_gondola1", "jp_mostrador3", "shop", "Comprar", "art_sakura,ph_espejo"],
	"joyas": ["Joyería Hoshi", "宝石", "c0a060", "jp_vitrina_figuras*2,shelf_wall", "jp_vitrina_joyas*2", "jp_vitrina_joyas*2", "", "jp_vitrina_joyas", "shop", "Ver las joyas", "art_stars,ph_espejo"],
	"flores": ["Flores Hana", "花屋", "60b060", "jp_baldes_flores*2", "kn_flores", "kn_flores", "kn_flores", "jp_mostrador1", "shop", "Comprar flores", "art_leaf,art_sakura"],
	"cruce": ["Café del Patio", "珈琲", "7a5030", "jp_estante_botellas,coffee_machine,fridge", "sofa_boucle", "jp_box0", "table_round", "jp_mostrador1", "food", "Pedir un café", "jp_menu_luz2,art_hills"],
	"gal": ["Brillo", "ギャル服", "ff2a7a", "jp_perchero0*2,jp_probador", "jp_perchero0*2", "jp_perchero0,wardrobe_open", "clothes_table", "jp_mostrador3", "clothes", "Ver la ropa", "art_color,jp_neon_estrella"],
	"zapatillas": ["Zapas", "スニーカー", "ff5a1c", "jp_zapatillas*3", "jp_zapatillas*2", "jp_zapatillas*2", "ph_banco", "jp_mostrador2", "clothes", "Ver zapatillas", "art_akai"],
	"lentes": ["Óptica Mira", "眼鏡", "3a8ad0", "jp_anteojos*2", "jp_anteojos*2", "jp_anteojos*2", "", "jp_mostrador0", "clothes", "Probarse anteojos", "art_arcs,ph_espejo"],
	"wagashi": ["Wagashi Tsuki", "和菓子", "4a2434", "jp_estante_botellas,jp_tansu", "jp_vitrina_postres", "jp_tatami_mesa", "", "jp_vitrina_postres", "food", "Pedir un dulce", "jp_rollo5,jp_abanico"],
	"basico": ["Básicos", "服", "e01020", "jp_perchero3*2,jp_probador", "jp_perchero3*2", "jp_perchero3*2", "kn_mesa_ropa", "jp_mostrador0", "clothes", "Ver la ropa", "art_arcs,art_city"],
	"juguetes": ["Juguetería Poko", "おもちゃ", "ffc81c", "jp_estante_juegos*3", "jp_peluches,jp_estante_juegos", "jp_estante_juegos,jp_peluches", "kn_canasto", "jp_mostrador0", "furniture", "Comprar juguetes", "art_color,jp_koinobori"],
	"matcha": ["Matcha Midori", "抹茶", "3a5a2c", "jp_estante_botellas,jp_tansu", "jp_tatami_mesa", "jp_tatami_mesa", "", "jp_mostrador1", "food", "Pedir", "jp_rollo0,jp_abanico"],
	"urbano": ["Calle 13", "ストリート服", "18191c", "jp_perchero1*2,jp_probador", "jp_perchero1*2", "jp_zapatillas,jp_perchero1", "clothes_table", "jp_mostrador2", "clothes", "Ver la ropa", "art_akai,neon_sign"],
	"zakka": ["Zakka Mono", "雑貨", "a07850", "jp_estante_cubos*2,jp_maneki", "ph_estanteria,jp_estante_cubos", "jp_estante_cubos,ph_mueble_chino", "table_round", "jp_mostrador1", "furniture", "Comprar para tu casa", "jp_rollo7,art_leaf"],
	"helados": ["Helados Yuki", "アイス", "7ad0ff", "jp_heladera,jp_estante_botellas", "jp_box3", "jp_banqueta2*3", "ph_mesa_redonda", "jp_vitrina_postres", "food", "Pedir un helado", "jp_menu_luz2,jp_neon_estrella"],
	"recuerdos": ["Recuerdos", "おみやげ", "ff4a1c", "jp_estante0*2,jp_estante_cubos", "jp_estante_cubos,jp_darumas", "jp_estante0,jp_maneki", "jp_mesa_manga", "jp_mostrador1", "shop", "Comprar recuerdos", "jp_rollo2,jp_abanico,jp_koinobori"],
	"sake": ["Sake Kura", "日本酒", "2a3a5a", "jp_barriles_sake,jp_heladera", "jp_estante_botellas*2", "jp_barriles_sake", "", "jp_barra1", "shop", "Comprar una botella", "jp_afiche7,jp_rollo3"],
	"kimono": ["Kimonos Aya", "着物", "6a1c30", "jp_tansu*2", "jp_kimono*2", "jp_kimono*2", "jp_tatami_mesa", "jp_mostrador1", "clothes", "Probarse un kimono", "jp_abanico,jp_rollo0"],
	"taiyaki": ["Taiyaki Gin", "たい焼き", "b05a20", "jp_plancha_takoyaki,fridge", "jp_banqueta1*3", "ph_maceta_grande", "ph_mesa_redonda", "jp_mostrador1", "food", "Pedir un taiyaki", "jp_tiras_menu,jp_koinobori"],
}
## Puestos del patio de comidas: [tema, japones, color, barra, atras]
const COURT := [["gyudon", "牛丼", "e0701c", "jp_barra0", "jp_cocina_ramen*2,jp_estante_botellas"], ["chuka", "ラーメン", "e02020", "jp_barra1", "jp_cocina_ramen*3"], ["hamburguesa", "バーガー", "ffb01c", "jp_barra2", "ph_cocina,fridge,jp_estante_botellas"], ["karaage", "唐揚げ", "20a060", "jp_barra3", "jp_cocina_ramen*2,fridge"]]


static func plan(v: Dictionary) -> Dictionary:
	var w: float = v.w
	var d: float = v.d
	var x := w * 0.5
	var set_: Array = SHOPS.get(v.get("foco", "tecno"), SHOPS.tecno)
	var deep := snappedf(w * 0.232, 0.1)                 # fondo de los locales de los costados
	var walk := 3.0                                      # ancho de las galerias
	var hole := x - deep - walk                          # medio ancho del vacio
	var z1 := d - BACK - 2.6                             # borde del vacio donde llegan las escaleras
	var m := {"deep": deep, "hole": hole, "z0": 4.6, "z1": z1, "cells": [], "color": String(v.color), "walk": walk, "jp": String(v.jp)}
	var o := {"f": [], "staff": [], "guests": [], "act": []}
	var n := 4
	var span := (d - BACK - 0.7) / n
	for up in 2:
		for s in 2:
			for i in n:
				var t: String = set_[up][s * n + i]
				var zc := 0.7 + (i + 0.5) * span
				var xf := Transform3D(Basis(Vector3.UP, (-1.0 if s == 0 else 1.0) * PI * 0.5), Vector3((-1.0 if s == 0 else 1.0) * (x - deep), up * UP, zc))
				_stall(t, xf, span - 0.16, deep - 0.12, hash([v.nombre, t, i]), o)
				m.cells.append([STALL[t][0], STALL[t][1], STALL[t][2], xf, span, deep])
	_market(Transform3D(Basis.IDENTITY, Vector3(0, 0, d - BACK)), w, o, hash(v.nombre))
	m.cells.append(["Mercado", "食品館", "20a040", Transform3D(Basis.IDENTITY, Vector3(0, 0, d - BACK)), w, BACK])
	_court(Transform3D(Basis.IDENTITY, Vector3(0, UP, d - BACK)), w, o, hash(v.nombre) + 1)
	m.cells.append(["Patio de comidas", "フードコート", "ff7a1c", Transform3D(Basis.IDENTITY, Vector3(0, UP, d - BACK)), w, BACK])
	_atrium(String(set_[2]), m, o, v)
	var li := []
	for y: float in [UP - 0.9, TOP - 1.0]:      # seis en total: el telefono admite ocho por malla
		for k: float in [0.16, 0.5, 0.86]:
			li.append([0.0, y, d * k, 2.1, "fff2e2", 15.0])
	var door := x
	var ops := [[door, 3.0, "slide"], [(door - 1.5) * 0.5, door - 2.1, "glass"], [w - (door - 1.5) * 0.5, door - 2.1, "glass"]]
	var walls := [[-x, 0, x, 0, ops, v.color], [-x, 0, -x, d, []], [x, 0, x, d, []], [-x, d, x, d, []]]
	return {"class": false, "w": w, "d": d, "h": TOP, "front_h": TOP, "wall": "dcd8d0", "floor": "marble", "fcol": "cfcac0", "trad": false, "ceil": "d6d4ce", "led": "fff0dc", "rooms": [[-x, 0, w, d]], "walls": walls,
		"base": o.f, "extra": [], "lights": li, "panels": [], "staff": o.staff, "guests": o.guests, "do": o.act, "shop": true, "zone": true, "mall": m}


## Pasa lo acomodado en un local chico a las coordenadas del centro comercial.
static func _drop(r: ShibShops.Room, xf: Transform3D, o: Dictionary) -> void:
	var turn := rad_to_deg(xf.basis.get_euler().y)
	for q: Array in r.f + r.out:
		var p := xf * Vector3(q[1], q[4], q[2])
		o.f.append([q[0], p.x, p.z, q[3] + turn, p.y])
	for q: Array in r.staff:
		var p := xf * Vector3(q[0], 0, q[1])
		o.staff.append([p.x, p.z, float(q[2]) + turn, q[3], q[4], p.y])
	for q: Array in r.guests:
		var p := xf * Vector3(q[0], 0, q[1])
		o.guests.append([p.x, p.z, float(q[2]) + turn, q[3], p.y + (float(q[4]) if q.size() > 4 else 0.0)])
	for q: Array in r.act:
		var p := xf * Vector3(q[1], 0, q[2])
		o.act.append([q[0], p.x, p.z, q[3], q[4], p.y])


static func _data(t: String) -> Dictionary:
	var o := {}
	if ShibShops.MENU.has(t):
		o.stock = ShibShops.MENU[t].filter(func(k: String) -> bool: return Life.data.items.has(k))
	if ShibShops.GOODS.has(t):
		o.goods = ShibShops.GOODS[t]
	if t in ["zapatillas", "lentes"]:
		o.cat = "shoes" if t == "zapatillas" else "acc"
	return o


static func _stall(t: String, xf: Transform3D, w: float, d: float, seed_: int, o: Dictionary) -> void:
	var s: Array = STALL[t]
	var r := ShibShops.Room.new(w, d, 3.2, 0.0, seed_)
	r.occ.append([Rect2(-w * 0.5 + 0.9, 0.0, w - 1.8, 0.9), 0.0, 2.3])      # el frente queda abierto
	var at := Vector2(0, 1.7)
	if s[7] != "":
		at = r.counter("B", s[7], s[3], "", 0.12, w * 0.62, 2)
		r.row("B", s[3], w * 0.64)
	else:
		r.row("B", s[3], 0.12)
		at = Vector2(0, d - 1.9)
	r.row("L", s[4], 0.25, d - 0.3)
	r.row("R", s[5], 0.25, d - 0.3)
	if s[6] != "":
		r.isl(s[6], 0, 0.8, 0.9, -0.9, 1.3, 1.4, d - 2.3, 1)
	r.art(s[10], "LRB", 0.4, 0.2)
	if s[8] in ["gacha", "claw", "arcade", "rhythm", "photo"]:
		r.guests.append([at.x + 0.7, at.y + 0.2, 0.0, "work_mid"])
	r.ask(s[8], at, s[9], _data(t))
	_drop(r, xf, o)


static func _market(xf: Transform3D, w: float, o: Dictionary, seed_: int) -> void:
	var d := BACK - 0.12
	var r := ShibShops.Room.new(w, d, 3.6, 0.0, seed_)
	r.row("B", "jp_heladera*3,jp_frio_abierto*4,jp_heladera*3,jp_estante1*3,jp_estante0*2,jp_estante1*2", 0.3)
	var a := r.counter("L", "jp_mostrador0", "jp_estante1", "", 1.2, d - 1.2, 2)
	r.row("R", "jp_vitrina_postres*2,jp_barriles_sake", 1.0, d - 1.0)
	r.isl("kn_fruta,jp_gondola0,kn_pan,jp_gondola1,kn_flores,jp_gondola0,kn_fruta", 0, 0.95, 1.0, -w * 0.5 + 3.2, 1.5, w * 0.5 - 1.6, d - 1.4, 9)
	r.ask("shop", a, "Hacer las compras", _data("depachika"))
	r.ask("shop", Vector2(w * 0.28, d - 1.5), "Hacer las compras", _data("depachika"))
	for i in 4:
		r.guests.append([-w * 0.3 + i * w * 0.19, 1.0 + (i % 2) * 2.6, r.rng.randi() % 360, ["wait", "think", "phone", "wait"][i]])
	_drop(r, xf, o)


static func _court(xf: Transform3D, w: float, o: Dictionary, seed_: int) -> void:
	var d := BACK - 0.12
	var r := ShibShops.Room.new(w, d, 3.6, 0.0, seed_)
	var part := (w - 0.6) / COURT.size()
	for i in COURT.size():
		var q: Array = COURT[i]
		var a := 0.4 + i * part
		var at := r.counter("B", q[3], q[4], "", a, a + part - 0.5, 3)
		r.ask("food", at, "Pedir en " + String(q[1]), _data(q[0]))
	r.tables("ph_mesa_madera", "chair_modern", 8, 2, 0.35)
	_drop(r, xf, o)


## El patio: lo que se exhibe en el centro, bancos, plantas y colgantes.
static func _atrium(star: String, m: Dictionary, o: Dictionary, v: Dictionary) -> void:
	var put := func(id: String, x: float, z: float, rot: float, y := 0.0) -> void: o.f.append([id, x, z, rot, y])
	var h: float = m.hole
	var z0: float = m.z1 - LONG
	var mid := (4.0 + z0) * 0.5
	m["star"] = [star, mid]
	for s: float in [-1.0, 1.0]:
		put.call("ph_banco", s * (h - 0.2), mid, 90.0 * s)
		put.call("plant_ficus", s * (h + 0.4), 2.2, 0.0)
		put.call("jp_expendedora%d" % (0 if s < 0.0 else 1), s * (h - 0.6), 0.75, 0.0) if h > 3.6 else null
		put.call("ph_banco", s * (h + 1.4), m.z1 - 3.0, 90.0 * s, UP)
		put.call("plant_ficus", s * (h + 0.55), 5.4, 0.0, UP)
	for i in 3:
		put.call("jp_koinobori" if v.get("foco", "") in ["recuerdos", "moda"] else "jp_bola", 0.0, 5.6 + i * 3.4, 0.0, TOP - 0.2)
	var g := RandomNumberGenerator.new()
	g.seed = hash([v.nombre, "g"])
	for i in 9:
		var up := i % 2
		var s := -1.0 if g.randf() < 0.5 else 1.0
		o.guests.append([s * (h + g.randf_range(0.7, 2.2)), g.randf_range(2.0, m.z1), g.randi() % 360, ["phone", "wait", "talk", "think", "wait"][i % 5], up * UP])


## Losas, barandas, tabiques, carteles y escaleras. Lo llama Interior al levantar el local.
static func build(it: Interior, get: Callable, p: Dictionary) -> void:
	var m: Dictionary = p.mall
	var body := it.body
	var w: float = p.w
	var d: float = p.d
	var x := w * 0.5
	var hole: float = m.hole
	var deep: float = m.deep
	var matte: MeshBuffer = get.call("matte")
	var gloss: MeshBuffer = get.call("marble")
	var metal: MeshBuffer = get.call("metal")
	var glass: MeshBuffer = get.call("glass")
	var emit: MeshBuffer = get.call("emit")
	var white := Color("dedad2").srgb_to_linear()
	var tone := Color(p.fcol).srgb_to_linear()
	var accent := Color(m.color).srgb_to_linear()
	var at := func(c: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, c)
	# Losa del primer piso, con el vacio en el medio
	for q: Rect2 in [Rect2(-x, 0, w, m.z0), Rect2(-x, m.z1, w, d - m.z1), Rect2(-x, m.z0, x - hole, m.z1 - m.z0), Rect2(hole, m.z0, x - hole, m.z1 - m.z0)]:
		var c := q.get_center()
		matte.box(at.call(Vector3(c.x, UP - TH * 0.5 - 0.01, c.y)), Vector3(q.size.x, TH, q.size.y), white * 0.9, true)
		it._floor(get, [q.position.x, q.position.y, q.size.x, q.size.y], "marble", tone, UP, 1)
		Models.box_shape(body, Vector3(q.size.x, TH, q.size.y), at.call(Vector3(c.x, UP - TH * 0.5, c.y)))
	# Baranda de vidrio alrededor del vacio, con luz en el canto
	var rail := func(a: Vector3, b: Vector3) -> void:
		var c := (a + b) * 0.5
		var l := a.distance_to(b)
		if l < 0.1:
			return
		var bs := Basis((b - a) / l, Vector3.UP, ((b - a) / l).cross(Vector3.UP))
		glass.box(Transform3D(bs, c + Vector3.UP * 0.53), Vector3(l, 1.0, 0.03), Color.WHITE, true)
		metal.box(Transform3D(bs, c + Vector3.UP * 1.06), Vector3(l, 0.05, 0.08), Color(0.62, 0.60, 0.56), true)
		emit.box(Transform3D(bs, c + Vector3(0, -0.17, 0)), Vector3(l, 0.05, 0.36), Color(1.0, 0.86, 0.64) * 0.9, true)
		Models.box_shape(body, Vector3(l, 1.25, 0.12), Transform3D(bs, c + Vector3.UP * 0.62))
	var z0: float = m.z0
	var z1: float = m.z1
	rail.call(Vector3(-hole, UP, z0), Vector3(hole, UP, z0))
	rail.call(Vector3(-hole, UP, z0), Vector3(-hole, UP, z1))
	rail.call(Vector3(hole, UP, z0), Vector3(hole, UP, z1))
	for q: Array in [[-hole, -LANE - HALF], [-LANE + HALF, LANE - HALF], [LANE + HALF, hole]]:
		rail.call(Vector3(q[0], UP, z1), Vector3(q[1], UP, z1))
	# Columnas
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var z := lerpf(z0 + 0.3, z1 - 0.3, k * 0.5)
			var c := Vector3(s * (hole + 0.32), TOP * 0.5, z)
			gloss.box(at.call(c), Vector3(0.46, TOP, 0.46), white * 0.8, true)
			Models.box_shape(body, Vector3(0.46, TOP, 0.46), at.call(c))
	# Claraboya sobre el patio y paneles de las galerias
	for k in 4:
		var z := lerpf(z0 + 1.0, z1 - 1.0, (k + 0.5) / 4.0)
		emit.box(at.call(Vector3(0, TOP - 0.05, z)), Vector3(hole * 1.7, 0.06, (z1 - z0) / 4.0 - 0.7), Color(0.72, 0.84, 1.0) * 0.85, true)
	for y: float in [UP - TH - 0.02, TOP - 0.03]:
		for s: float in [-1.0, 1.0]:
			for k in 6:
				emit.box(at.call(Vector3(s * (hole + float(m.walk) * 0.5), y, d * (k + 0.5) / 6.6)), Vector3(0.24, 0.05, 1.7), Color(1.0, 0.94, 0.84) * 0.85, true)
	# La pieza del patio: grande, sobre una tarima redonda con luz
	var mid: float = m.star[1]
	for k in 2:
		var rr := 1.75 - k * 0.35
		it._pipe(gloss if k == 1 else matte, Vector3(0, k * 0.22, mid), Vector3(0, k * 0.22 + 0.22, mid), rr, Color(0.24, 0.24, 0.26) if k == 0 else white, 32)
		it._pipe(emit, Vector3(0, k * 0.22 + 0.16, mid), Vector3(0, k * 0.22 + 0.18, mid), rr + 0.012, accent.lerp(Color.WHITE, 0.4) * 1.3, 32)
	Models.box_shape(body, Vector3(2.7, 1.2, 2.7), at.call(Vector3(0, 0.6, mid)))
	var bb := Models.furn_box(m.star[0])
	var big_ := clampf(3.4 / bb.size.y, 1.0, 2.6)
	var st := MeshInstance3D.new()
	st.mesh = Models.furn(m.star[0])
	st.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * big_), Vector3(0, 0.44 - bb.position.y * big_, mid))
	st.layers = 1 << 7
	it.add_child(st)
	# Banderas colgadas con el nombre del lugar
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var c := Vector3(s * (hole - 0.7), 7.2, lerpf(z0 + 1.6, z1 - 1.8, float(k)))
			matte.box(at.call(c), Vector3(1.0, 3.6, 0.03), accent * 0.85, true)
			matte.box(at.call(c + Vector3(0, 1.72, 0)), Vector3(1.0, 0.16, 0.036), white, true)
			metal.box(at.call(Vector3(c.x, (9.0 + TOP) * 0.5, c.z)), Vector3(0.015, TOP - 9.0, 0.015), Color(0.2, 0.2, 0.2))
			var t := _text("\n".join(String(m.jp).substr(0, 7).split("")), 0.0062 if String(m.jp).length() < 6 else 0.0050)
			t.position = c + Vector3(0, -0.05, -0.02)
			t.rotation.y = PI
			it.add_child(t)
	# Tabiques y carteles de cada local
	for q: Array in m.cells:
		var xf: Transform3D = q[3]
		var half: float = float(q[4]) * 0.5
		var col := Color(q[2]).srgb_to_linear()
		var hi := (UP - TH if xf.origin.y < 1.0 else TOP - UP)
		var big := float(q[4]) > 12.0
		matte.box(xf * at.call(Vector3(0, (3.35 + hi) * 0.5, 0.06)), Vector3(half * 2.0, hi - 3.35, 0.14), white * 0.75, true)
		matte.box(xf * at.call(Vector3(0, 3.02, -0.02)), Vector3(half * 2.0 - 0.3, 0.62, 0.16), col * 0.9, true)
		emit.box(xf * at.call(Vector3(0, 2.68, -0.02)), Vector3(half * 2.0 - 0.3, 0.035, 0.18), col.lerp(Color.WHITE, 0.45) * 1.1, true)
		var deep_: float = q[5]
		var paint := white.lerp(col, 0.42 if absf(col.get_luminance() - 0.4) < 0.45 else 0.2) * 0.72
		matte.box(xf * at.call(Vector3(0, 1.75, deep_ - 0.13)), Vector3(half * 2.0 - 0.14, 3.3, 0.02), paint, true)
		(gloss if big else it_floor(get, col)).box(xf * at.call(Vector3(0, 0.006, deep_ * 0.5 + 0.1)), Vector3(half * 2.0 - 0.14, 0.012, deep_ - 0.24), Color(0.52, 0.42, 0.32) if col.v < 0.75 else tone.lerp(col, 0.22), true)
		for k in 2:
			emit.box(xf * at.call(Vector3(0, hi - 0.06, deep_ * (0.3 + k * 0.4))), Vector3(half * 1.1, 0.05, 0.12), Color(1.0, 0.95, 0.88), true)
		for s: float in [-1.0, 1.0]:
			if big:
				continue
			var c := Vector3(s * half, hi * 0.5, float(q[5]) * 0.5)
			matte.box(xf * at.call(c), Vector3(0.12, hi, float(q[5])), white * 0.72, true)
			Models.box_shape(body, Vector3(0.12, hi, float(q[5])), xf * at.call(c))
			var j := Vector3(s * (half - 0.1), 1.6, 0.0)
			metal.box(xf * at.call(j), Vector3(0.2, 3.2, 0.22), col * 0.5, true)
			Models.box_shape(body, Vector3(0.2, 3.2, 0.22), xf * at.call(j))
		var l := _text("%s  %s" % [q[1], q[0]], 0.0052 if not big else 0.0066)
		l.transform = xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 3.03, -0.115))
		it.add_child(l)
	_stairs(it, get, m, accent)


static func it_floor(get: Callable, col: Color) -> MeshBuffer: return get.call("wood" if col.v < 0.75 else "gloss")


static func _text(t: String, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/noto-sans-jp-rotulos.otf")
	l.font_size = 64
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = Color(1.25, 1.2, 1.12)
	l.line_spacing = -14.0
	l.visibility_range_end = 34.0
	return l


const LANE := 1.25             ## eje de cada escalera respecto del centro
const HALF := 0.62


static func _stairs(it: Interior, get: Callable, m: Dictionary, accent: Color) -> void:
	var metal: MeshBuffer = get.call("metal")
	var glass: MeshBuffer = get.call("glass")
	var matte: MeshBuffer = get.call("matte")
	var emit: MeshBuffer = get.call("emit")
	var zb: float = m.z1 - LONG
	var dir := Vector3(0, UP, LONG).normalized()
	var nrm := Vector3(0, dir.z, -dir.y)
	var bs := Basis(Vector3.RIGHT, nrm, dir)
	var len_ := Vector3(0, UP, LONG).length()
	var steps := MeshBuffer.new()
	var n := int(UP / RISE) + 1
	for i in n:      # escalon con canto amarillo; el juego entero se corre un escalon por vuelta
		var y := (i - 1) * RISE
		steps.box(Transform3D(Basis.IDENTITY, Vector3(0, y + RISE * 0.5 - 0.002, (i - 0.5) * RUN)), Vector3(HALF * 2.0 - 0.12, RISE, RUN), Color(0.16, 0.165, 0.175))
		steps.box(Transform3D(Basis.IDENTITY, Vector3(0, y + RISE + 0.0, (i - 0.97) * RUN)), Vector3(HALF * 2.0 - 0.12, 0.008, 0.03), Color(0.95, 0.68, 0.06))
	var mesh := Models.mesh_from({WorldMaterials.get_role("metal"): steps})
	for s: float in [-1.0, 1.0]:
		var up := s < 0.0
		var ox := s * LANE
		var c := Vector3(ox, UP * 0.5, zb + LONG * 0.5)
		# Cuerpo: cuña cerrada hasta el piso y plano que arrastra
		var b := StaticBody3D.new()
		b.constant_linear_velocity = it.global_transform.basis * (dir * (SPEED if up else -SPEED)) if it.is_inside_tree() else it.transform.basis * (dir * (SPEED if up else -SPEED))
		var sh := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for sx: float in [-HALF, HALF]:
			pts.append(Vector3(ox + sx, 0.0, zb - 0.02))
			pts.append(Vector3(ox + sx, UP, m.z1))
			pts.append(Vector3(ox + sx, UP - 0.6, m.z1))
			pts.append(Vector3(ox + sx, 0.0, m.z1 - 0.6 / UP * LONG))
		cv.points = pts
		sh.shape = cv
		b.add_child(sh)
		it.add_child(b)
		for sx: float in [-1.0, 1.0]:
			var px := ox + sx * (HALF - 0.02)
			glass.box(Transform3D(bs, Vector3(px, UP * 0.5 + 0.02, zb + LONG * 0.5) + nrm * 0.52), Vector3(0.025, 0.86, len_), Color.WHITE, true)
			metal.box(Transform3D(bs, Vector3(px, UP * 0.5, zb + LONG * 0.5) + nrm * 0.96), Vector3(0.09, 0.06, len_ + 0.5), Color(0.02, 0.02, 0.022), true)
			metal.box(Transform3D(bs, Vector3(px, UP * 0.5, zb + LONG * 0.5) + nrm * 0.02), Vector3(0.13, 0.22, len_ + 0.2), Color(0.55, 0.55, 0.57), true)
			emit.box(Transform3D(bs, Vector3(px + sx * 0.07, UP * 0.5, zb + LONG * 0.5) - nrm * 0.1), Vector3(0.012, 0.03, len_), accent.lerp(Color.WHITE, 0.35) * 1.2, true)
			Models.box_shape(it.body, Vector3(0.09, 1.0, len_), Transform3D(bs, Vector3(px, UP * 0.5, zb + LONG * 0.5) + nrm * 0.5))
		# costados y panza
		var tri := [Vector3(0, 0, zb), Vector3(0, UP, m.z1), Vector3(0, UP - 0.6, m.z1), Vector3(0, 0, m.z1 - 0.6 / UP * LONG)]
		for sx: float in [-1.0, 1.0]:
			var e := Vector3(ox + sx * (HALF + 0.03), 0, 0)
			var a := [tri[0] + e, tri[1] + e, tri[2] + e, tri[3] + e]
			if sx > 0.0:
				a.reverse()
			matte.quad_pts(a[0], a[1], a[2], a[3], Vector2(4, 2), Color(0.50, 0.49, 0.47))
		var e0 := Vector3(ox, 0, 0)
		var hw := Vector3(HALF + 0.03, 0, 0)
		matte.quad_pts(tri[2] + e0 - hw, tri[2] + e0 + hw, tri[3] + e0 + hw, tri[3] + e0 - hw, Vector2(1, 5), Color(0.42, 0.41, 0.40))
		matte.quad_pts(tri[2] + e0 + hw, tri[2] + e0 - hw, tri[1] + e0 - hw, tri[1] + e0 + hw, Vector2(1, 1), Color(0.42, 0.41, 0.40))
		for z: float in [zb - 0.25, float(m.z1) + 0.22]:      # placas de peine
			metal.box(Transform3D(Basis.IDENTITY, Vector3(ox, (0.0 if z < zb else UP) + 0.012, z)), Vector3(HALF * 2.0, 0.03, 0.62), Color(0.42, 0.42, 0.44), true)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = Vector3(ox, 0, zb)
		mi.layers = 1 << 7
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		mi.set_meta("esc", [mi.position, 1.0 if up else -1.0])
		mi.add_to_group("esc_%d" % it.get_instance_id())
		it.add_child(mi)


## Mueve los escalones y esconde lo que no se alcanza a ver: el otro piso (salvo desde el patio) y la gente lejana.
static func roll(it: Interior, l: Vector3) -> void:
	var t := Time.get_ticks_msec() / 1000.0 * SPEED / Vector2(RISE, RUN).length()
	for n: Node3D in it.get_tree().get_nodes_in_group("esc_%d" % it.get_instance_id()):
		var e: Array = n.get_meta("esc")
		n.position = e[0] + Vector3(0, RISE, RUN) * fposmod(t * float(e[1]), 1.0)
	var f := Engine.get_process_frames()
	if f % 9 != 0 and it.has_meta("seen"):
		return
	it.set_meta("seen", true)
	var m: Dictionary = it.plan.mall
	var high := l.y > UP - 1.0
	var poor := GraphicsSettings.level <= 1      # telefonos modestos: menos cosas a la vez
	var open := absf(l.x) < float(m.hole) + 0.8 and l.z > float(m.z0) - 1.5 and l.z < float(m.z1) + 1.5 or l.y > 0.9 and l.y < UP - 0.6
	for n: Node in it.get_tree().get_nodes_in_group("packs_%d" % it.get_instance_id()):
		var top := int(n.get_meta("zone", 0)) >= 64
		(n as Node3D).visible = (open or top == high) and (not poor or _pack_near(n, l))
	for h: Node in it.get_children():
		if h is Human:
			var p := (h as Node3D).position
			var same := (p.y > UP - 1.0) == high
			var on := p.distance_to(l) < ((19.0 if same else 13.0) if not poor else 10.0) and (same or open)
			if on != (h as Node3D).visible:
				(h as Node3D).visible = on
				h.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


static func _pack_near(n: Node, l: Vector3) -> bool:
	if not n.has_meta("mid"):
		n.set_meta("mid", (n as MeshInstance3D).mesh.get_aabb().get_center())
	var c: Vector3 = n.get_meta("mid")
	return Vector2(c.x - l.x, c.z - l.z).length() < 17.0
