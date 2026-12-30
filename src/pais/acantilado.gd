class_name Acantilado
extends RefCounted
## Pared de roca con desplazamiento: una grilla que se hunde en las grietas y sale en los bloques, segun un mapa de alturas generado (celdas con
## borde, estratos y un ruido con crestas). Marco: x a lo ancho, y arriba, +z hacia quien mira.

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/roca.gdshader")
		_mat.set_shader_parameter("rock_tex", load("res://assets/textures/rock_albedo.png"))
		_mat.set_shader_parameter("noise_tex", load("res://assets/textures/noise.png"))
	_mat.set_shader_parameter("relieve", [0, 1, 5, 9][clampi(GraphicsSettings.look, 0, 3)])
	return _mat


## Devuelve [malla, cornisas]: las cornisas son lugares donde se sostiene una planta.
static func crear(ancho: float, alto: float, hondo: float, semilla: int, agua: float) -> Array:
	var paso := 1.5 if GraphicsSettings.look < 2 else 0.75
	var nx := int(ancho / paso)
	var ny := int((alto + hondo) / paso)
	var cel := FastNoiseLite.new()
	cel.seed = semilla
	cel.noise_type = FastNoiseLite.TYPE_CELLULAR
	cel.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cel.fractal_type = FastNoiseLite.FRACTAL_NONE
	cel.frequency = 0.13
	cel.domain_warp_enabled = true
	cel.domain_warp_amplitude = 9.0
	cel.domain_warp_frequency = 0.05
	var blo := cel.duplicate() as FastNoiseLite      # cada bloque, a su profundidad
	blo.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var cre := FastNoiseLite.new()
	cre.seed = semilla + 7
	cre.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	cre.frequency = 0.035
	cre.fractal_octaves = 4
	var v := PackedVector3Array()
	var k := PackedColorArray()
	for j in ny + 1:
		for i in nx + 1:
			var x := (float(i) / nx - 0.5) * ancho
			var y := float(j) / ny * (alto + hondo) - hondo
			var bo := absf(x) / (ancho * 0.5)
			var gr := smoothstep(0.02, 0.30, cel.get_noise_2d(x, y * 0.62) + 1.0)      # 0 en la grieta
			var es := fposmod(y * 0.21 + 0.6 * cre.get_noise_2d(x * 0.6, 40.0), 1.0)      # estratos: cada capa sobresale abajo y se mete arriba
			var d := blo.get_noise_2d(x, y * 0.62) * 1.5 + cre.get_noise_2d(x, y) * 2.2 + (1.0 - es) * 0.9 - (1.0 - gr) * 1.3
			var cae := smoothstep(agua * 0.75, agua * 0.35, absf(x))      # el canal por donde baja el agua, mas liso
			d = lerpf(d, -1.2 + 0.4 * d, cae)
			d += lerpf(3.0, -2.0, smoothstep(-hondo, alto, y)) - bo * bo * 5.0      # se recuesta hacia atras
			var tope := alto + cre.get_noise_2d(x * 1.7, 200.0) * 3.2 * (1.0 - cae) - bo * 4.0
			v.append(Vector3(x, minf(y, tope), d - maxf(y - tope, 0.0) * 2.2 - (3.0 if j == ny else 0.0)))
			k.append(Color(gr * clampf(0.75 + d * 0.12, 0.45, 1.0), clampf(smoothstep(agua * 1.5, agua * 0.5, absf(x)) + smoothstep(7.0, 0.0, y) * 0.6 * smoothstep(agua * 3.0, agua, absf(x)), 0.0, 1.0), 0))
	var ix := PackedInt32Array()
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			ix.append_array([a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2])
	var n := PackedVector3Array()
	n.resize(v.size())
	var cor: Array[Vector3] = []
	for j in ny + 1:
		for i in nx + 1:
			var a := j * (nx + 1) + i
			var h := v[j * (nx + 1) + mini(i + 1, nx)] - v[j * (nx + 1) + maxi(i - 1, 0)]
			var u := v[mini(j + 1, ny) * (nx + 1) + i] - v[maxi(j - 1, 0) * (nx + 1) + i]
			n[a] = h.cross(u).normalized()
			if n[a].y > 0.42 and v[a].y > 2.0 and absf(v[a].x) > agua * 0.7:
				cor.append(v[a])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = k
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material())
	return [m, cor]


static var _pied: Array[Mesh] = []


## Piedra suelta con facetas y grietas, de radio 1 y alto 1 (apoyada en y = 0).
static func piedra(cual: int) -> Mesh:
	if _pied.is_empty():
		for q in 4:
			var ru := FastNoiseLite.new()
			ru.seed = 90 + q
			ru.noise_type = FastNoiseLite.TYPE_CELLULAR
			ru.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
			ru.frequency = 0.75
			var arr := SphereMesh.new()
			arr.radius = 1.0
			arr.height = 2.0
			arr.radial_segments = 26
			arr.rings = 14
			var a := arr.get_mesh_arrays()
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var az := RandomNumberGenerator.new()
			az.seed = 40 + q
			var pl: Array[Plane] = []
			for i in 13:
				var d := Vector3(az.randf_range(-1, 1), az.randf_range(-0.5, 1), az.randf_range(-1, 1)).normalized()
				pl.append(Plane(d, az.randf_range(0.66, 0.92)))
			var k := PackedColorArray()
			for i in v.size():
				var p := v[i]
				var l := 1.0
				for e in pl:      # corta la bola con planos: caras partidas, no un huevo
					var c := e.normal.dot(p)
					if c > e.d:
						l = minf(l, e.d / c)
				var g := smoothstep(0.0, 0.22, ru.get_noise_3dv(p * 1.3) + 1.0)
				p *= l * lerpf(0.93, 1.0, g)
				v[i] = Vector3(p.x, (p.y + 0.45) / 1.35, p.z)
				k.append(Color(g * 0.8 + 0.2, smoothstep(0.42, 0.30, v[i].y) * 0.7, 0))
			var st := SurfaceTool.new()
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = v
			b[Mesh.ARRAY_COLOR] = k
			b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
			var m0 := ArrayMesh.new()
			m0.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			st.create_from(m0, 0)
			st.generate_normals()
			var m := st.commit()
			m.surface_set_material(0, material())
			_pied.append(m)
	return _pied[posmod(cual, 4)]
