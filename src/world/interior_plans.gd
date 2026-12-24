class_name InteriorPlans
extends RefCounted
## Planos de los locales comerciales (las viviendas estan en HomePlans). Ejes locales: x a lo ancho, -Z la calle, +Z hacia adentro; origen = centro del frente.
## Muro: [x1, z1, x2, z2, [[posicion, ancho, tipo], ...]] con tipo door | gap | win | glass | slide | front | garage | band.
## Mueble: [id, x, z, giro] (+ altura y tinte opcionales). Giro 0 mira a +Z, 90 a +X, 180 a la calle.

const L := 0.5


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


## Deja libre el paso de cada puerta: lo que quedo en el medio se corre al costado (con lo que tenga encima y quien lo este usando) y, si no
## hay lugar, se saca.
static func clear_way(pl: Dictionary) -> Dictionary:
	if pl.get("class", false) or not pl.has("base"):
		return pl
	for wl: Array in pl.walls:
		if absf(float(wl[1])) > 0.05 or absf(float(wl[3])) > 0.05:
			continue
		for o: Array in wl[4]:
			if not o[2] in ["slide", "door", "front", "gap"]:
				continue
			var x: float = minf(wl[0], wl[2]) + float(o[0]) if wl[0] <= wl[2] else float(wl[0]) - float(o[0])
			_free_strip(pl, Rect2(x - 0.6, -0.3, 1.2, 2.5))
	return pl


static func _solid_box(e: Array) -> Rect2:
	var b := Models.furn_box(e[0])
	var y: float = (float(e[4]) if e.size() > 4 else 0.0) + b.position.y
	if b.size.y < 0.12 or y > 1.95 or y + b.size.y < 0.1:
		return Rect2()
	return HomeFurnish.rect(e[0], e[1], e[2], e[3])


static func _free_strip(pl: Dictionary, way: Rect2) -> void:
	var base: Array = pl.base
	var gone := {}
	var room := Rect2(-float(pl.w) * 0.5 + 0.08, 0.06, float(pl.w) - 0.16, float(pl.d) - 0.12)
	for i in base.size():
		var r := _solid_box(base[i])
		if gone.has(i) or r.size == Vector2.ZERO or not r.intersects(way) or r.get_center().y < 0.0:
			continue
		var with := [i]          # lo apoyado encima va junto
		for j in base.size():
			if j != i and base[j].size() > 4 and float(base[j][4]) > 0.3 and r.has_point(Vector2(base[j][1], base[j][2])):
				with.append(j)
		var c := r.get_center().x
		var best := Vector2.INF
		for dz: float in [0.0, 0.5, 1.0, 1.5]:
			for s: float in ([1.0, -1.0] if c >= way.get_center().x else [-1.0, 1.0]):
				var dx: float = (way.end.x + 0.02 - r.position.x) if s > 0.0 else (way.position.x - 0.02 - r.end.x)
				var q := Rect2(r.position + Vector2(dx, dz), r.size)
				if best == Vector2.INF and room.encloses(q) and _alone(base, q, with, gone):
					best = Vector2(dx, dz)
			var deep := way.end.y + 0.02 - r.position.y
			if best == Vector2.INF and dz == 0.0 and deep < 1.2 and _alone(base, Rect2(r.position + Vector2(0, deep), r.size), with, gone) and room.encloses(Rect2(r.position + Vector2(0, deep), r.size)):
				best = Vector2(0, deep)
		if best == Vector2.INF:
			for j: int in with:
				gone[j] = true
			best = Vector2.ZERO
		else:
			for j: int in with:
				var e: Array = base[j].duplicate()
				e[1] = float(e[1]) + best.x
				e[2] = float(e[2]) + best.y
				base[j] = e
		var at := r.get_center()
		for k: String in ["guests", "do"]:
			for j in range(pl.get(k, []).size() - 1, -1, -1):
				var g: Array = pl[k][j]
				var off := 0 if k == "guests" else 1
				if g.size() > off + 1 and (g[off] is float or g[off] is int) and Vector2(g[off], g[off + 1]).distance_to(at) < (0.5 if k == "guests" else 0.9):
					if gone.has(i) and k == "guests":
						pl[k].remove_at(j)
					else:
						var n := g.duplicate()
						n[off] = float(n[off]) + best.x
						n[off + 1] = float(n[off + 1]) + best.y
						pl[k][j] = n
	if not gone.is_empty():
		var left := []
		for i in base.size():
			if not gone.has(i):
				left.append(base[i])
		pl.base = left


static func _alone(base: Array, q: Rect2, skip: Array, gone: Dictionary) -> bool:
	for j in base.size():
		if j in skip or gone.has(j):
			continue
		var r := _solid_box(base[j])
		if r.size != Vector2.ZERO and r.intersects(q.grow(-0.02)):
			return false
	return true


static func shop(v: Dictionary) -> Dictionary:
	if v.has("raw"):
		var raw: Dictionary = v.raw.duplicate()
		raw["zona"] = v.zone
		return clear_way(ShibShops.plan(raw))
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
	var look := {}
	if v.type in ShopPlans.TYPES:
		look = ShopPlans.make(v, w, d, h)
		f = look.f; staff = look.staff; guests = look.guests; act = look.act; wall = look.wall; floor_ = look.floor; fcol = look.fcol; led = look.led
	match String(v.type):
		"bank":
			floor_ = "marble"; fcol = "a8a398"; wall = "7d7a74"; led = "ffb060"
			f = _line("reception", -x + 2.2, d - 3.0, 4, 2.9, 180) + [["vault", 0, d - 0.35, 180], ["atm", -x + 0.6, 2.2, 90], ["atm", -x + 0.6, 3.4, 90], ["sofa_leather", x - 0.7, 3.0, -90], ["plant_large", x - 0.8, 0.9, 0], ["plant_large", -x + 0.8, 0.9, 0], ["table_coffee", x - 2.0, 3.0, 90]]
			for i in 4: clerk.call(-x + 2.2 + i * 2.9, d - 2.0, 180, "Business_Female_01" if i % 2 else "Business_Male_01", "work" if i % 2 else "wait")
			act = [["bank", -x + 2.2 + 2.9, d - 4.1, "Hablar con el banco"], ["bank", -x + 2.2 + 5.8, d - 4.1, "Hablar con el banco"], ["atm", -x + 1.5, 2.2, "Usar el cajero"], ["atm", -x + 1.5, 3.4, "Usar el cajero"]]
			guests = [[1.2, d - 4.4, 0, "wait"], [x - 0.95, 3.4, -90, "sit"]]
		"realty", "jobcenter", "office", "cityhall", "security", "business":
			floor_ = "carpet"; fcol = "3c4450"; wall = "8d929a"
			f = [["reception", 0, 3.6, 180], ["sofa_2", -x + 0.7, 2.4, 90], ["plant_large", x - 0.8, 0.8, 0], ["file_cabinet", x - 0.5, d - 0.6, 180], ["file_cabinet", x - 1.0, d - 0.6, 180], ["tv_wall", -x + 0.12, 5.6, 90]]
			for i in 3:
				var dx := -x + 2.4 + i * minf(3.8, (w - 3.6) / 2.0)
				f += [["desk", dx, 7.6, 0], ["computer", dx, 7.55, 0, 0.75], ["chair_modern", dx, 8.5, 180]]
				if v.type != "office" or i > 0: clerk.call(dx, 8.45, 180, "Business_Male_01" if i % 2 else "Business_Female_01", "sit_table")
			if v.type == "security": f += [["server", x - 0.5, 6.0, -90], ["alarm_panel", x - 0.1, 4.4, -90]]
			clerk.call(0, 4.7, 180, "Business_Female_01")
			act = [[{"realty": "realty", "jobcenter": "jobs", "office": "job_office", "cityhall": "cityhall", "security": "smart", "business": "business"}[v.type], 0, 2.4, {"realty": "Ver propiedades", "jobcenter": "Buscar trabajo", "office": "Recepción", "cityhall": "Trámites", "security": "Domótica y seguridad", "business": "Comprar un negocio"}[v.type]]]
			guests = [[-x + 0.95, 2.0, 90, "sit"]]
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
			f = [["reception", 0, d - 3.2, 180], ["sofa_leather", -x + 1.0, d - 2.4, 90], ["plant_large", x - 0.9, 0.9, 0], ["plant_large", -x + 0.9, 0.9, 0], ["desk_office", x - 2.6, d - 2.2, 0], ["computer", x - 2.6, d - 2.25, 0, 0.75], ["chair_modern", x - 2.6, d - 3.2, 0]]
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
	# Los que no venden mercaderia tambien llevan terminacion y cuadros
	if look.is_empty() and w < 17.0 and not v.type in ["garaje", "lobby", "marina", "used_cars"]:
		var sick: bool = v.type in ["vet", "clinic"]
		look = {"look": "market" if sick else "calido", "band": "2f8fa8" if sick else "3a2c22", "ceil": "d8dad8" if sick else "c4beb2"}
		f += [["ph_planta_1", -x + 0.6, 0.7, 0], ["ph_reloj_pared", 0.0, d - 0.06, 180, 0.0], ["art_leaf" if sick else "art_city", x - 0.06, 5.6, -90, 0.0], ["ph_planta_2", x - 0.6, d - 1.8, 0]]
		if not sick:
			wall = {"bank": "b8ae9c", "security": "8e98a4", "office": "a8b0b8"}.get(v.type, "c2b8a6")
			f += [["rug_modern", 0.0, 1.6, 0], ["triptych", x - 0.06, 3.4, -90, 0.0], ["ph_matafuego", x - 0.3, 6.8, -90]]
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
	if look.has("lights"):
		li = look.lights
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
	return clear_way({"class": v.type == "school", "w": w, "d": d, "h": h, "wall": wall, "floor": floor_, "fcol": fcol, "led": led, "rooms": [[-x, 0, w, d]], "walls": walls, "base": f, "extra": [], "lights": li, "panels": spots, "staff": staff, "guests": guests, "do": act, "shop": true}.merged({"ceil": look.ceil, "band": look.band, "look": look.look} if look else {}))
