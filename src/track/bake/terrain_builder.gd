class_name TerrainBuilder
extends RefCounted
## Relieve por tema. La altura natural se funde con la calzada para que nunca queden huecos.

const CELL := 11.0
const CHUNK := 20   ## celdas por lado

var t: TrackData
var theme: String
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var margin := 620.0
var _coarse := PackedInt32Array()
var _grid := {}
var _nodes := {}


func _init(track: TrackData, theme_name: String) -> void:
	t = track
	theme = theme_name
	n1.seed = hash(t.id) % 10000
	n1.frequency = 1.0 / 260.0
	n1.fractal_octaves = 5
	n2.seed = n1.seed + 9
	n2.frequency = 1.0 / 60.0
	n2.fractal_octaves = 4
	ridge.seed = n1.seed + 21
	ridge.frequency = 1.0 / 330.0
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 5
	for i in range(0, t.count, 6):
		_coarse.append(i)
	# Indice espacial para distancias cortas
	for i in t.count:
		var k := Vector2i(floori(t.pos[i].x / 48.0), floori(t.pos[i].z / 48.0))
		if not _grid.has(k):
			_grid[k] = PackedInt32Array()
		_grid[k].append(i)


## Muestra de pista mas cercana en planta: (indice, distancia). Exacta hasta ~48 m; aproximada mas lejos.
func road_dist(x: float, z: float) -> Vector2:
	var best := -1
	var bd := INF
	var kx := floori(x / 48.0)
	var kz := floori(z / 48.0)
	for a in range(-1, 2):
		for b in range(-1, 2):
			var arr: PackedInt32Array = _grid.get(Vector2i(kx + a, kz + b), PackedInt32Array())
			for i in arr:
				var d := Vector2(t.pos[i].x - x, t.pos[i].z - z).length_squared()
				if d < bd:
					bd = d
					best = i
	if best < 0:
		for i in _coarse:
			var d := Vector2(t.pos[i].x - x, t.pos[i].z - z).length_squared()
			if d < bd:
				bd = d
				best = i
	return Vector2(best, sqrt(bd))


## Promedio gaussiano de las alturas de la pista: el relieve general sigue al trazado.
func _base(x: float, z: float) -> float:
	var gx := x / 32.0
	var gz := z / 32.0
	var ix := floori(gx)
	var iz := floori(gz)
	return lerpf(lerpf(_node(ix, iz), _node(ix + 1, iz), gx - ix), lerpf(_node(ix, iz + 1), _node(ix + 1, iz + 1), gx - ix), gz - iz)


func _node(ix: int, iz: int) -> float:
	var key := Vector2i(ix, iz)
	if not _nodes.has(key):
		_nodes[key] = _base_exact(ix * 32.0, iz * 32.0)
	return _nodes[key]


func _base_exact(x: float, z: float) -> float:
	var s := 0.0
	var w := 0.0
	for i in _coarse:
		var p := t.pos[i]
		var d2 := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
		var k := 1.0 / (d2 * d2 + 4.0e6)
		s += p.y * k
		w += k
	return s / w


func coast(z: float) -> float:
	return -62.0 + 26.0 * sin(z / 170.0) + 12.0 * n2.get_noise_2d(0, z)


func natural(x: float, z: float, d: float) -> float:
	match theme:
		"city":
			return -0.25
		"coastal":
			var h := _base(x, z) + n1.get_noise_2d(x, z) * 26.0 * smoothstep(8.0, 120.0, d) + ridge.get_noise_2d(x, z) * 60.0 * smoothstep(60.0, 420.0, d) + n2.get_noise_2d(x, z) * 5.0 * smoothstep(6.0, 40.0, d)
			h += smoothstep(150.0, 700.0, x) * 40.0 * smoothstep(80.0, 400.0, d)
			var c := x - coast(z)
			var inlet := exp(-pow((z + 530.0) / 58.0, 2.0)) * smoothstep(190.0, 70.0, x)   # Bahia bajo el puente
			h = lerpf(h, -14.0, inlet)
			return lerpf(-16.0, maxf(h, 5.0) if inlet < 0.2 else h, smoothstep(-16.0, 9.0, c + n2.get_noise_2d(x * 2.0, z * 2.0) * 9.0))
		"mountain":
			var h := _base(x, z)
			h += ridge.get_noise_2d(x, z) * 95.0 * smoothstep(25.0, 330.0, d) + n1.get_noise_2d(x, z) * 46.0 * smoothstep(8.0, 90.0, d) + n2.get_noise_2d(x, z) * 9.0 * smoothstep(5.0, 40.0, d)
			return h + smoothstep(120.0, 560.0, d) * 60.0
		"desert":
			var h := _base(x, z) + n2.get_noise_2d(x * 0.6, z * 0.6) * 5.0 * smoothstep(6.0, 60.0, d)
			var m := n1.get_noise_2d(x * 0.75 + 300.0, z * 0.75) + smoothstep(200.0, 560.0, d) * 0.16
			var plate := smoothstep(0.13, 0.17, m) * 42.0 + smoothstep(0.23, 0.265, m) * 46.0   # Mesetas escalonadas
			return h + plate * smoothstep(45.0, 90.0, d) + smoothstep(0.02, 0.13, m) * 12.0 * smoothstep(35.0, 90.0, d)
		_:
			return _base(x, z) + n1.get_noise_2d(x, z) * 9.0 * smoothstep(30.0, 200.0, d) + smoothstep(140.0, 600.0, d) * 34.0 * (0.6 + n1.get_noise_2d(x * 0.7, z * 0.7))


func edge(i: int) -> float:
	return t.half_width[i] + maxf(t.shoulder_l[i], t.shoulder_r[i])


## Altura final del terreno.
func height(x: float, z: float) -> float:
	var rd := road_dist(x, z)
	return height_at(x, z, int(rd.x), rd.y)


func height_at(x: float, z: float, i: int, d: float) -> float:
	var hn := natural(x, z, d)
	var hr := t.pos[i].y
	var e := edge(i)
	if theme == "city":
		return hn
	match t.kind[i]:
		1:   # Tunel: el cerro pasa por encima
			var cover := hr + 13.0 + n2.get_noise_2d(x, z) * 5.0
			return lerpf(maxf(cover, hn), maxf(hn, hr), smoothstep(26.0, 80.0, d))
		2:   # Puente: el valle pasa por debajo
			return lerpf(minf(hn, hr - 7.0), hn, smoothstep(18.0, 60.0, d))
	var blend := smoothstep(e + 3.0, e + (26.0 if theme != "raceway" else 60.0), d)
	return lerpf(hr - 0.35, hn, blend)


func build(parent: Node3D, root: Node, mat: Material) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in t.pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	lo -= Vector2.ONE * margin
	hi += Vector2.ONE * margin
	var nx := ceili((hi.x - lo.x) / CELL / CHUNK) * CHUNK
	var nz := ceili((hi.y - lo.y) / CELL / CHUNK) * CHUNK
	var hs := PackedFloat32Array()
	var ds := PackedFloat32Array()
	var ii := PackedInt32Array()
	for zz in nz + 1:
		for xx in nx + 1:
			var x := lo.x + xx * CELL
			var z := lo.y + zz * CELL
			var rd := road_dist(x, z)
			hs.append(height_at(x, z, int(rd.x), rd.y))
			ds.append(rd.y)
			ii.append(int(rd.x))
	var w := nx + 1
	for cz in nz / CHUNK:
		for cx in nx / CHUNK:
			var mb := MeshBuffer.new()
			for a in CHUNK + 1:
				for b in CHUNK + 1:
					var gx := cx * CHUNK + b
					var gz := cz * CHUNK + a
					var k := gz * w + gx
					var hl := hs[gz * w + maxi(gx - 1, 0)]
					var hr := hs[gz * w + mini(gx + 1, nx)]
					var hu := hs[maxi(gz - 1, 0) * w + gx]
					var hd := hs[mini(gz + 1, nz) * w + gx]
					var nr := Vector3(hl - hr, 2.0 * CELL, hu - hd).normalized()
					var x := lo.x + gx * CELL
					var z := lo.y + gz * CELL
					var curv := (hl + hr + hu + hd) * 0.25 - hs[k]
					var ao := clampf(1.0 - curv * 0.09, 0.45, 1.0)
					var rock := smoothstep(0.80, 0.66, nr.y)
					if theme == "coastal":
						rock = maxf(rock, smoothstep(6.0, 1.0, hs[k]))
					var dirt := smoothstep(28.0, 10.0, ds[k]) * 0.7 + clampf(n2.get_noise_2d(x * 1.3, z * 1.3) * 1.6, 0.0, 0.6)
					mb.vert(Vector3(x, hs[k], z), nr, Vector2(x, z), Color(rock, clampf(dirt, 0, 1), ao, 1.0))
			var cw := CHUNK + 1
			for a in CHUNK:
				for b in CHUNK:
					var skip := false
					var under := true
					for o: Array in [[0, 0], [0, 1], [1, 0], [1, 1]]:
						var k := (cz * CHUNK + a + int(o[0])) * w + cx * CHUNK + b + int(o[1])
						var i := ii[k]
						if t.kind[i] == 1 and ds[k] < edge(i) + 4.0:   # Boca de tunel libre
							skip = true
						if hs[k] > -13.0:
							under = false
						if t.kind[i] != 1 and _near_kind(i, 1, 5) and ds[k] < edge(i) + 3.0:
							skip = true
					if skip or under:
						continue
					var q := a * cw + b
					mb.idx.append_array([q, q + 1, q + cw + 1, q, q + cw + 1, q + cw])
			if mb.empty():
				continue
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mb.arrays())
			mesh.surface_set_material(0, mat)
			var mi := MeshInstance3D.new()
			mi.name = "Terrain_%d_%d" % [cx, cz]
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if theme in ["mountain", "desert"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			mi.owner = root


func _near_kind(i: int, k: int, r: int) -> bool:
	for a in range(-r, r + 1):
		if t.kind[t.wrap_index(i + a)] == k:
			return true
	return false
