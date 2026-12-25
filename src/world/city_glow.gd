class_name CityGlow
extends RefCounted
## Luz de la ciudad horneada al cargar: dos mapas chicos que leen piso, fachadas, autos y personas.
## `city_face`: color con el que brilla cada edificio y su altura (para los reflejos en la calle). `city_glow`: ese brillo ya esparcido.

const X0 := -760.0
const Z0 := -560.0
const W := 380
const H := 256
const CELL := 4.0

## Programas de iluminacion de fachada (los dibuja city_led.gdshaderinc)
enum Led { CASCADE, WAVE, EQUALIZER, GOLD, SCREEN, CROWN, DIAMOND, PLAIN }
const PAL := [Color(1.0, 0.58, 0.16), Color(0.04, 0.72, 1.0), Color(1.0, 0.10, 0.52), Color(1.0, 0.09, 0.05), Color(0.10, 0.26, 1.0), Color(1.0, 0.80, 0.55), Color(0.46, 0.18, 1.0), Color(0.06, 1.0, 0.58)]
const PAIRS := {0: [3, 5], 1: [4, 6, 2], 2: [6, 1, 4], 3: [0, 0, 5], 4: [1, 6], 5: [0], 6: [2, 4, 1], 7: [1, 0]}

static var glow_img: Image


## [color 1, color 2, programa] de un edificio, siempre igual para la misma semilla.
static func led_of(bd: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = int(float(bd.seed) * 1e6) + 17
	var gold: float = {"H": 0.55, "R": 0.45, "L": 0.5, "C": 0.2, "D": 0.25, "N": 0.15}.get(bd.district, 0.3)
	var a := 0 if r.randf() < gold else 1 + r.randi() % 7
	var b: int = PAIRS[a][r.randi() % PAIRS[a].size()]
	var tall: bool = bd.h > 60.0
	var p: int
	if tall:
		p = [Led.CASCADE, Led.WAVE, Led.EQUALIZER, Led.SCREEN, Led.CROWN, Led.DIAMOND, Led.CASCADE, Led.WAVE, Led.GOLD][r.randi() % 9]
	elif bd.district == "I":
		p = Led.PLAIN
	else:
		p = [Led.GOLD, Led.GOLD, Led.CROWN, Led.WAVE, Led.DIAMOND, Led.CASCADE][r.randi() % 6]
	if a == 0 and p == Led.EQUALIZER:
		p = Led.GOLD
	return [PAL[a], PAL[b], p, a, b]


## Color de instancia: acento + (programa, segundo color) en el alfa.
static func pack(a: Color, prog: int, second: int) -> Color:
	return Color(a.r, a.g, a.b, (prog * 8 + second + 0.5) / 64.0)


static func _splat(f: PackedFloat32Array, x0: float, z0: float, x1: float, z1: float, c: Color, e: float) -> void:
	for j in range(maxi(int((z0 - Z0) / CELL), 0), mini(int((z1 - Z0) / CELL) + 1, H)):
		for i in range(maxi(int((x0 - X0) / CELL), 0), mini(int((x1 - X0) / CELL) + 1, W)):
			var k := (j * W + i) * 3
			f[k] += c.r * e
			f[k + 1] += c.g * e
			f[k + 2] += c.b * e


static var _ward_img: Image
static var _ward_at := Vector2.ZERO
## Mapa de luz del barrio de Tokio que se muestra, achicado: 8 m por punto.
static func ward_light(im: Image, at_: Vector2) -> void:
	_ward_at = at_
	_ward_img = im


## La copia chica del mapa de luz que consulta el procesador (tools/shibuya/luces.py). Pedirsela a la placa la frenaba al entrar a cada zona.
static func small_light(zone: String) -> Image:
	return Image.create_from_data(128, 128, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes("res://assets/%s/luz.bin" % zone))


static var _open: Texture2D
## Cuanto cielo se ve desde cada calle de la zona que se muestra (tools/shibuya/cielo.py). Cada zona pone el suyo al aparecer.
static func open_sky(zone: String, r: Rect2) -> void:
	_open = load("res://assets/%s/cielo.png" % zone)      # se guarda: la placa no la retiene
	RenderingServer.global_shader_parameter_set("sky_open", _open)
	RenderingServer.global_shader_parameter_set("sky_at", Vector4(r.position.x, r.position.y, 1.0 / r.size.x, 1.0 / r.size.y))


static func town() -> void:
	open_sky("ciudad", Rect2(X0, Z0, 1520.0, 1024.0))
	_isle()


const ISLE_AT := Vector2(1414, 158)
static var _isle_tex: Array = []
## Mapa de luz de la isla de la bahia: los charcos de los faroles y el resplandor de los locales del parador. 4 m por punto, igual que los barrios.
static func _isle() -> void:
	if _isle_tex.is_empty():
		var e := PackedVector3Array()
		e.resize(65536)
		var fr := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for q: Array in ViaIsle.POLES:
			_pool(e, q[0], q[1], 21.0, Vector3(1.0, 0.86, 0.66) * 3.4)
		for q: Array in ViaTown.plan().luces:      # farolitos de Hoshimi-cho
			_pool(e, ViaTown.O.x + q[0], ViaTown.O.z + q[2], 14.0 if q[4] == 0.0 else 7.0, Vector3(1.0, 0.76, 0.48) * (2.6 if q[4] == 0.0 else 2.0))
		for v: Array in ViaIsle.VENUES:
			var c := Color(v[4])
			var fz: float = v[6] if v.size() > 6 else ViaIsle.FRONT_Z
			_pool(e, v[5], fz + 4.0, 12.0 if v.size() < 7 else 9.0, Vector3(c.r, c.g, c.b).lerp(Vector3(1.0, 0.85, 0.65), 0.55) * 2.6)
			fr.fill_rect(Rect2i(int((v[5] - 6.0 - ISLE_AT.x) / 4.0), int((fz - ISLE_AT.y) / 4.0) - 1, 3, 2), c.lerp(Color(1.0, 0.85, 0.65), 0.4))
		var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		im.fill(Color(0, 0, 0, (ViaPlan.IY + 24.0) / 64.0))
		for i in e.size():
			if e[i].x > 0.002:
				im.set_pixel(i % 256, i / 256, Color(sqrt(minf(e[i].x / 7.0, 1.0)), sqrt(minf(e[i].y / 7.0, 1.0)), sqrt(minf(e[i].z / 7.0, 1.0)), (ViaPlan.IY + 24.0) / 64.0))
		var chico := im.duplicate() as Image
		chico.resize(128, 128, Image.INTERPOLATE_BILINEAR)
		_isle_tex = [ImageTexture.create_from_image(im), ImageTexture.create_from_image(fr), chico]
	RenderingServer.global_shader_parameter_set("shib_light", _isle_tex[0])
	RenderingServer.global_shader_parameter_set("shib_alt", Vector2(-24, 64))
	RenderingServer.global_shader_parameter_set("shib_snow", 0.0)
	RenderingServer.global_shader_parameter_set("shib_neon", _isle_tex[1])
	RenderingServer.global_shader_parameter_set("shib_at", ISLE_AT)
	ward_light(_isle_tex[2], ISLE_AT)


static func _pool(e: PackedVector3Array, x: float, z: float, r: float, c: Vector3) -> void:
	var u := (x - ISLE_AT.x) / 4.0 - 0.5
	var v := (z - ISLE_AT.y) / 4.0 - 0.5
	var k := ceili(r / 2.0)
	for j in range(maxi(int(v) - k, 0), mini(int(v) + k + 1, 256)):
		for i in range(maxi(int(u) - k, 0), mini(int(u) + k + 1, 256)):
			var d := Vector2(i - u, j - v).length() * 4.0 / r
			e[j * 256 + i] += c * 2.2 / pow(1.0 + d * d * 1.6, 2.0)


static func build() -> void:
	town()
	var face := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var src := PackedFloat32Array()
	src.resize(W * H * 3)
	for bd: Dictionary in CityPlan.buildings:
		var l := led_of(bd)
		var m: Color = (l[0] as Color).lerp(l[1], 0.4)
		if l[2] == Led.PLAIN:
			m = Color(0.35, 0.28, 0.2)
		var x0: float = bd.c.x - bd.w * 0.5
		var z0: float = bd.c.z - bd.d * 0.5
		face.fill_rect(Rect2i(int((x0 - X0) / CELL), int((z0 - Z0) / CELL), ceili(bd.w / CELL), ceili(bd.d / CELL)), Color(m.r, m.g, m.b, minf(bd.h / 340.0, 1.0)))
		# Lo que llega a la calle crece con la altura, pero lo de arriba se pierde
		_splat(src, x0 - 6.0, z0 - 6.0, x0 + bd.w + 6.0, z0 + bd.d + 6.0, m, 0.55 + 0.75 * (1.0 - exp(-float(bd.h) / 60.0)))
	for v: Dictionary in CityPlan.venues.values():      # vidrieras y playones iluminados
		_splat(src, v.out.x - 8.0, v.out.z - 8.0, v.out.x + 8.0, v.out.z + 8.0, Color(1.0, 0.82, 0.6), 0.5)
	var g := Image.create_from_data(W, H, false, Image.FORMAT_RGBF, src.to_byte_array())
	# Esparcido barato: bajar y subir de resolucion suma tres radios de dispersion
	var near := g.duplicate() as Image
	near.resize(W / 4, H / 4, Image.INTERPOLATE_LANCZOS)
	near.resize(W, H, Image.INTERPOLATE_CUBIC)
	var wide := g.duplicate() as Image
	wide.resize(W / 16, H / 16, Image.INTERPOLATE_LANCZOS)
	wide.resize(W, H, Image.INTERPOLATE_CUBIC)
	var a := near.get_data().to_float32_array()
	var b := wide.get_data().to_float32_array()
	for i in a.size():
		a[i] = maxf(a[i] * 0.55 + b[i] * 0.45, 0.0)
	glow_img = Image.create_from_data(W, H, false, Image.FORMAT_RGBF, a.to_byte_array())
	var half := glow_img.duplicate() as Image
	half.resize(W / 2, H / 2, Image.INTERPOLATE_BILINEAR)
	half.convert(Image.FORMAT_RGBH)
	RenderingServer.global_shader_parameter_set("city_k", 1.0)
	RenderingServer.global_shader_parameter_set("city_glow", ImageTexture.create_from_image(half))
	RenderingServer.global_shader_parameter_set("city_face", ImageTexture.create_from_image(face))


## Color de la luz ambiente nocturna en un punto (lo usa el cielo para teñir a personas y autos).
static func at(p: Vector3) -> Color:
	if (p.x > 1660.0 or ShibuyaPlan.here(p)) and _ward_img:
		if absf(p.x - _ward_at.x - 512.0) > 520.0 or absf(p.z - _ward_at.y - 512.0) > 520.0:
			return Color(0.05, 0.05, 0.08)      # campo abierto
		var q := _ward_img.get_pixel(clampi(int((p.x - _ward_at.x) / 8.0), 0, 127), clampi(int((p.z - _ward_at.y) / 8.0), 0, 127))
		return Color(q.r * q.r, q.g * q.g, q.b * q.b) * 1.6
	if glow_img == null:
		return Color(0.25, 0.2, 0.35)
	var c := glow_img.get_pixel(clampi(int((clampf(p.x, -690.0, 690.0) - X0) / CELL), 0, W - 1), clampi(int((clampf(p.z, -490.0, 366.0) - Z0) / CELL), 0, H - 1))
	return Color(c.r, c.g, c.b)
