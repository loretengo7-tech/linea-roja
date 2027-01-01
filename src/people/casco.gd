class_name Casco
## Casco integral de moto: calota que envuelve la nuca y el menton, visor con burlete, franja y acolchado. Va centrado en la cabeza (no en los ojos)
## y el pelo se acomoda adentro: lo que sobra sale por debajo, atras (shaders/person_anime.gdshaderinc, `casco`).

const CENTRO := Vector3(0, 0.035, -0.093)      ## del punto medio de los ojos al centro de la cabeza, medido en los 23 cuerpos
const R := Vector3(0.134, 0.152, 0.150)        ## la cabeza mas grande mide 0.109 de medio ancho
static var _hechos: Dictionary = {}


## Punto de la calota. `az`: 0 al frente, positivo a la izquierda de quien lo lleva; `t`: -1 el borde de abajo, 0 el ancho maximo, 1 la coronilla.
static func _p(az: float, t: float, k := 1.0) -> Vector3:
	var f := cos(az)
	var s: float
	var y: float
	if t >= 0.0:
		y = sin(t * PI * 0.5) * R.y
		s = cos(t * PI * 0.5)
	else:
		y = t * lerpf(0.098, 0.132, smoothstep(-0.6, 0.5, f))      # atras termina en la nuca; adelante tapa el menton
		s = 1.0 - 0.15 * t * t
	var q := Vector3(sin(az) * s * R.x, y, f * s * R.z) * k
	q.z += 0.014 * maxf(f, 0.0) * maxf(f, 0.0) * smoothstep(-0.088, -0.118, y)      # la mentonera sale hacia adelante
	return q


static func _n(az: float, t: float) -> Vector3:
	if t > 0.97: return Vector3.UP
	return (_p(az + 0.02, t) - _p(az - 0.02, t)).cross(_p(az, minf(t + 0.02, 1.0)) - _p(az, maxf(t - 0.02, -1.0))).normalized()


## A que `t` queda una altura en ese rumbo.
static func _t(az: float, y: float) -> float:
	return asin(clampf(y / R.y, 0.0, 1.0)) / (PI * 0.5) if y >= 0.0 else maxf(y / lerpf(0.098, 0.132, smoothstep(-0.6, 0.5, cos(az))), -1.0)


## Cuadrilatero con el frente hacia donde apuntan sus normales.
static func _q(b: MeshBuffer, i: int, j: int, k: int, l: int) -> void:
	var d := (b.v[k] - b.v[i]).cross(b.v[l] - b.v[j])
	if d.dot(b.n[i] + b.n[j] + b.n[k] + b.n[l]) >= 0.0: b.quad(i, j, k, l)
	else: b.quad(l, k, j, i)


static func _grilla(b: MeshBuffer, filas: int, cols: int, dar: Callable) -> void:
	var base := b.v.size()
	for j in filas + 1:
		for i in cols + 1:
			var r: Array = dar.call(i, j)
			b.vert(r[0], r[1], Vector2(float(i) / cols, float(j) / filas), r[2])
	for j in filas:
		for i in cols:
			var p := base + j * (cols + 1) + i
			_q(b, p, p + 1, p + cols + 2, p + cols + 1)


static func malla(col: Color) -> Mesh:
	var clave := col.to_html(false)
	if _hechos.has(clave): return _hechos[clave]
	var g := MeshBuffer.new()
	var m := MeshBuffer.new()
	var d := MeshBuffer.new()
	var goma := Color(0.016, 0.016, 0.019)
	var claro := Color(0.82, 0.82, 0.84) if col.get_luminance() < 0.4 else Color(0.10, 0.11, 0.13)
	const T := [-1.0, -0.88, -0.74, -0.5, -0.2, 0.0, 0.18, 0.36, 0.54, 0.70, 0.84, 0.94, 1.0]
	_grilla(g, T.size() - 1, 28, func(i: int, j: int) -> Array: return [_p(TAU * i / 28, T[j]), _n(TAU * i / 28, T[j]), col])
	# Burlete del borde y acolchado: por abajo no se ve hueco
	const L := [[0.0, 1.0, 1.012], [-0.006, 1.0, 1.0], [-0.004, 0.86, 0.0], [0.035, 0.80, 0.0]]
	_grilla(m, 3, 28, func(i: int, j: int) -> Array:
		var az := TAU * i / 28
		var p := _p(az, -1.0)
		var e := Vector3(sin(az), 0, cos(az))
		return [Vector3(p.x * L[j][1], p.y + L[j][0], p.z * L[j][1]) + e * (0.002 if j < 2 else 0.0), e if j == 0 else (e + Vector3.DOWN).normalized() if j == 1 else (Vector3.DOWN - e * (1.0 if j == 3 else 0.2)).normalized(), goma])
	# Visor de puntas redondeadas y su marco. Los ojos quedan 3,5 cm por debajo del centro
	var en := func(ang: float, r: float, sale: float) -> Array:
		var x := signf(cos(ang)) * pow(absf(cos(ang)), 0.45) * r
		var y := signf(sin(ang)) * pow(absf(sin(ang)), 0.45) * r
		var az := x * 1.22
		var t := _t(az, -0.020 + y * 0.056 - 0.010 * x * x)
		return [_p(az, t) + _n(az, t) * sale, _n(az, t)]
	_grilla(d, 5, 32, func(i: int, j: int) -> Array: return en.call(TAU * i / 32, maxf(j / 5.0, 0.001), 0.005) + [Color(0.05, 0.055, 0.07)])
	_grilla(m, 2, 32, func(i: int, j: int) -> Array: return en.call(TAU * i / 32, 1.0 + j * 0.045, [0.005, 0.0065, 0.0][j]) + [goma])
	# Franja de la frente a la nuca
	_grilla(g, 16, 2, func(i: int, j: int) -> Array:
		var a := lerpf(0.30, PI * 0.5 + 1.75, j / 16.0)      # por arriba, de adelante hacia atras
		var p := Vector3(0, sin(a) * R.y, cos(a) * R.z) if a < PI else _p(PI, -(a - PI) * 1.6)
		var n := Vector3(0, sin(a) / R.y, cos(a) / R.z).normalized()
		return [p + n * (0.0035 if i == 1 else 0.0016) + Vector3((i - 1) * 0.017, 0, 0), n, claro])
	_hechos[clave] = Models.mesh_from({WorldMaterials.get_role("gloss"): g, WorldMaterials.get_role("matte"): m, WorldMaterials.get_role("glassdark"): d})
	return _hechos[clave]
