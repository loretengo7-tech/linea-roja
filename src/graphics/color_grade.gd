class_name ColorGrade
extends RefCounted
## Correccion de color por tabla 3D (la aplica el mismo paso del mapeo de tonos, casi gratis). Tres miradas: dia, atardecer y noche.

const N := 16
static var _tables: Array[PackedByteArray] = []


static func _look(c: Vector3, k: int) -> Vector3:
	var l := c.dot(Vector3(0.30, 0.59, 0.11))
	var sh := pow(1.0 - l, 3.0)
	var hi := l * l
	var con: float = [0.16, 0.12, 0.22][k]
	var sat: float = [1.10, 1.08, 1.12][k]
	var lo_t: Vector3 = [Vector3(-0.006, 0.004, 0.014), Vector3(0.016, -0.004, 0.030), Vector3(-0.004, 0.004, 0.030)][k]
	var hi_t: Vector3 = [Vector3(1.03, 1.0, 0.955), Vector3(1.06, 0.985, 0.90), Vector3(1.02, 0.985, 1.02)][k]
	var o := Vector3(l, l, l).lerp(c, sat)
	o = o * Vector3.ONE.lerp(hi_t, hi) + lo_t * sh
	for i in 3:
		var v := clampf(o[i], 0.0, 1.0)
		o[i] = lerpf(v, v * v * (3.0 - 2.0 * v), con)
	return o


static func _build() -> void:
	for k in 3:
		var t := PackedByteArray()
		t.resize(N * N * N * 3)
		var i := 0
		for b in N:
			for g in N:
				for r in N:
					var v := _look(Vector3(r, g, b) / (N - 1.0), k)
					t[i] = int(clampf(v.x, 0.0, 1.0) * 255.0 + 0.5)
					t[i + 1] = int(clampf(v.y, 0.0, 1.0) * 255.0 + 0.5)
					t[i + 2] = int(clampf(v.z, 0.0, 1.0) * 255.0 + 0.5)
					i += 3
		_tables.append(t)


## Mezcla de las tres miradas (pesos que suman 1).
static func texture(day: float, sunset: float, night: float) -> ImageTexture3D:
	if _tables.is_empty():
		_build()
	var o := PackedByteArray()
	o.resize(N * N * N * 3)
	var a := _tables[0]
	var b := _tables[1]
	var c := _tables[2]
	for i in o.size():
		o[i] = int(a[i] * day + b[i] * sunset + c[i] * night + 0.5)
	var im: Array[Image] = []
	for z in N:
		im.append(Image.create_from_data(N, N, false, Image.FORMAT_RGB8, o.slice(z * N * N * 3, (z + 1) * N * N * 3)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, N, N, N, false, im)
	return t
