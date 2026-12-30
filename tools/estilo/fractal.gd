extends SceneTree
## godot --headless --path . -s tools/estilo/fractal.gd : arboles fractales -> assets/real/fractal.scn (una malla por especie, `id` de cerca, `id_l` de lejos).
## Cada rama se parte en ramas mas cortas y finas, giradas con el angulo aureo; las gruesas llevan mas lados. Usa la hoja de assets/real/arboles.webp
## (corteza en UV.x >= 10, flores y hojas en sus celdas) y el mismo material que tools/arboles_real.py. COLOR = tinte, sombra y viento.
const AUREO := 2.39996
const HOJA := Vector2(2048, 1536)
## alto del tronco, radio, niveles, hijas por rama, largo de la hija, apertura, cuanto busca la luz, corteza, celda (x, y, lado) o nada, tamaño del ramillete, tinte
const IDS := {
	"invierno_a": [3.0, 0.21, 6, 3, 0.74, 0.62, 0.20, 0, null, 0.0, Color(0.62, 0.58, 0.56)],
	"invierno_b": [2.2, 0.13, 6, 3, 0.70, 0.46, 0.34, 0, null, 0.0, Color(0.80, 0.77, 0.74)],
	"cerezo_f": [1.9, 0.24, 5, 3, 0.80, 0.88, 0.05, 2, Vector3(1024, 0, 512), 1.15, Color.WHITE],
	"sakura": [2.0, 0.17, 5, 3, 0.80, 0.80, 0.10, 2, Vector3(1024, 0, 512), 1.30, Color.WHITE],      # pisan a los de arboles.scn, que quedaban aplastados
	"momiji": [1.7, 0.13, 5, 3, 0.79, 0.74, 0.16, 2, Vector3(1536, 0, 512), 1.25, Color.WHITE],
	"sauce": [2.1, 0.20, 4, 4, 0.60, 0.66, 0.34, 0, Vector3(1536, 1024, -1), 0.62, Color.WHITE],      # -1: tiras que cuelgan (tools/estilo/sauce.py)
	"zelkova_f": [3.2, 0.26, 5, 3, 0.78, 0.60, 0.22, 0, Vector3(1024, 512, 512), 1.35, Color(0.50, 0.62, 0.32)]}

var v: PackedVector3Array
var n: PackedVector3Array
var u: PackedVector2Array
var c: PackedColorArray
var ix: PackedInt32Array
var puntas: Array
var az := RandomNumberGenerator.new()


func _init() -> void:
	var r := Node3D.new()
	for id: String in IDS:
		for lejos: bool in [false, true]:
			var d: Array = IDS[id]
			az.seed = hash(id)
			v = []
			n = []
			u = []
			c = []
			ix = []
			puntas = []
			_rama(Vector3(0, -0.25, 0), Vector3(0.04, 1, 0.02).normalized(), d[0], d[1], int(d[2]) - (1 if lejos else 0), 0, d, lejos)
			if d[8] != null and d[8].z < 0.0:
				_cae(d, lejos)
			elif d[8] != null:
				_hojas(d, lejos)
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_TEX_UV] = u
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_INDEX] = ix
			var im := ImporterMesh.new()      # niveles de detalle con meshoptimizer, que ya viene adentro de Godot
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
			im.generate_lods(25.0, 60.0, [])
			var niveles := range(im.get_surface_lod_count(0)).map(func(k: int) -> int: return im.get_surface_lod_indices(0, k).size() / 3)
			var m := im.get_mesh()
			var i := MeshInstance3D.new()
			i.name = id + ("_l" if lejos else "")
			i.mesh = m
			r.add_child(i)
			i.owner = r
			print(i.name, " tri ", ix.size() / 3, " niveles ", niveles, " ", m.get_aabb().size.snappedf(0.1))
	var p := PackedScene.new()
	p.pack(r)
	print(error_string(ResourceSaver.save(p, "res://assets/real/fractal.scn", ResourceSaver.FLAG_COMPRESS)))
	r.free()
	quit()


## Un tramo torcido con sus hijas en la punta; la recursion termina en ramitas de tres lados.
func _rama(at: Vector3, dir: Vector3, largo: float, radio: float, quedan: int, nivel: int, d: Array, lejos: bool) -> void:
	var lados := maxi((5 if lejos else 8) - nivel * 2, 3)
	var tramos := 1 if lejos or nivel > 2 else 3 if nivel == 0 else 2
	var fin := radio * (0.62 if quedan > 1 else 0.25)
	var lado := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var ini := v.size()
	var cor := 10.0 + 20.0 * float(d[7])
	var viento := clampf((nivel - 1) * 0.16, 0.0, 0.7)
	for t in tramos + 1:
		var f := float(t) / tramos
		if t > 0:
			dir = (dir + Vector3(az.randf_range(-1, 1), az.randf_range(-0.3, 0.7), az.randf_range(-1, 1)) * 0.13).normalized()
			at += dir * largo / tramos
		lado = (lado - dir * lado.dot(dir)).normalized()
		var ot := dir.cross(lado)
		var ra := lerpf(radio, fin, f) * (1.0 + (0.55 if nivel == 0 and t == 0 else 0.0))      # el pie se ensancha
		for k in lados + 1:
			var a := k * TAU / lados
			var o := lado * cos(a) + ot * sin(a)
			v.append(at + o * ra)
			n.append(o)
			u.append(Vector2(cor + float(k) / lados * maxf(roundf(radio * 5.0), 1.0), at.y * 0.55 + f * 0.1))
			var s := 1.0 - 0.18 * nivel / 4.0
			c.append(Color((d[10] as Color).r * s if d[8] == null else s * 0.8, (d[10] as Color).g * s if d[8] == null else s * 0.8, (d[10] as Color).b * s if d[8] == null else s * 0.8, viento * f))
	for t in tramos:
		for k in lados:
			var a := ini + t * (lados + 1) + k
			var b := a + lados + 1
			ix.append_array([a, b, a + 1, a + 1, b, b + 1])
	if quedan <= 1:
		puntas.append([at, dir])
		return
	var hijas: int = d[3]
	var giro := az.randf() * TAU
	for h in hijas + (1 if nivel == 0 else 0):
		var ap := float(d[5]) * az.randf_range(0.75, 1.2) * (0.35 if h == 0 and nivel > 0 else 1.0)      # una sigue casi derecho
		var ax := lado.rotated(dir, giro + h * AUREO)
		var q := (dir.rotated(ax, ap) + Vector3.UP * float(d[6])).normalized()
		_rama(at - dir * fin * 0.4, q, largo * float(d[4]) * az.randf_range(0.82, 1.12), fin * (0.88 if h == 0 else 0.72), quedan - 1, nivel + 1, d, lejos)


## Ramilletes recortados en cada punta: dos laminas cruzadas, con la normal de la copa entera para que la luz haga volumen.
func _hojas(d: Array, lejos: bool) -> void:
	var lo := Vector3.INF
	var hi := -lo
	for p: Array in puntas:
		lo = lo.min(p[0])
		hi = hi.max(p[0])
	var mid := (lo + hi) * 0.5
	mid.y = lerpf(lo.y, hi.y, 0.3)
	var me := (hi - lo) * 0.5 + Vector3.ONE * 0.8
	var cel: Vector3 = d[8]
	for p: Array in puntas:
		for k in 1 if lejos else 3:
			var s := float(d[9]) * az.randf_range(0.8, 1.2) * (1.35 if lejos else 1.0)
			var at: Vector3 = p[0] - (p[1] as Vector3) * k * 0.38 + Vector3(az.randf_range(-1, 1), az.randf_range(-0.6, 0.6), az.randf_range(-1, 1)) * 0.16 * k
			var x := Vector3(az.randf_range(-1, 1), az.randf_range(-0.35, 0.35), az.randf_range(-1, 1)).normalized()
			var y := ((p[1] as Vector3) + Vector3(az.randf_range(-0.6, 0.6), az.randf_range(-0.3, 0.5), az.randf_range(-0.6, 0.6))).normalized()
			x = (x - y * x.dot(y)).normalized()
			var i := v.size()
			for e: Vector2 in [Vector2(-0.5, -0.35), Vector2(0.5, -0.35), Vector2(0.5, 0.65), Vector2(-0.5, 0.65)]:
				var q := at + (x * e.x + y * e.y) * s
				var r := (q - mid) / me
				var som := clampf(0.42 + 0.50 * r.length() + 0.16 * r.y, 0.36, 1.0)
				v.append(q)
				n.append((r.normalized() * Vector3(1, 0.8, 1) + Vector3.UP * 0.28).normalized())
				u.append(Vector2(cel.x + (e.x + 0.5) * (cel.z - 8) + 4, cel.y + (0.65 - e.y) * (cel.z - 8) + 4) / HOJA)
				c.append(Color((d[10] as Color).r * som, (d[10] as Color).g * som, (d[10] as Color).b * som, clampf(q.y / 12.0 + 0.35, 0.1, 1.0)))
			ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


## Sauce lloron: de cada ramita caen tiras largas que se curvan hacia afuera arriba y quedan a plomo abajo, hasta casi tocar el suelo.
func _cae(d: Array, lejos: bool) -> void:
	var cel: Vector3 = d[8]
	var alto := 0.0
	for p: Array in puntas: alto = maxf(alto, p[0].y)
	for p: Array in puntas:
		for k in 2 if lejos else 4:
			var at: Vector3 = p[0] - (p[1] as Vector3) * az.randf_range(0.0, 0.5)
			var f := Vector3(at.x, 0, at.z).normalized().rotated(Vector3.UP, az.randf_range(-0.9, 0.9))
			var w := float(d[9]) * az.randf_range(0.8, 1.2) * (1.9 if lejos else 1.0) * 0.5
			var x := Vector3(-f.z, 0, f.x).rotated(Vector3.UP, az.randf_range(-0.8, 0.8)) * w
			var largo := minf(az.randf_range(1.3, 3.1), at.y - 0.75)
			var tira := az.randi() % 4
			var pasos := 2 if lejos else 4
			var ini := v.size()
			var luz := az.randf_range(0.80, 1.12)
			for t in pasos + 1:
				var h := float(t) / pasos
				var q := at + f * (0.55 * (1.0 - pow(1.0 - h, 2.6))) + Vector3.DOWN * largo * pow(h, 1.35)
				var som := clampf((0.50 + 0.30 * Vector2(q.x, q.z).length() / 2.2 + 0.24 * (1.0 - h)) * luz, 0.40, 1.0)
				for e: float in [-1.0, 1.0]:
					v.append(q + x * e * (1.0 - 0.25 * h))
					n.append((Vector3(q.x, 0, q.z).normalized() + Vector3.UP * lerpf(1.1, 0.25, h)).normalized())
					u.append(Vector2(cel.x + tira * 128 + 4 + (e + 1.0) * 60.0, cel.y + 4 + h * 504) / HOJA)
					c.append(Color(som, som, som * 0.92, clampf(h * 1.1, 0.05, 1.0)))
			for t in pasos:
				var i := ini + t * 2
				ix.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
