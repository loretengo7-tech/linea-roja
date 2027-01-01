extends SceneTree
## La raya blanca de los callejones se metia en la boca de cada pasaje angosto y volvia a salir. tools/shibuya/lineas.py busca esos tramos y aca pasan a asfalto.
##   godot --headless --path . -s tools/shibuya/lineas.gd -- saca <carpeta> [barrio ...]        escribe los triangulos del suelo
##   python3 tools/shibuya/lineas.py <carpeta> [barrio ...]
##   godot --headless --path . -s tools/shibuya/lineas.gd -- pone <carpeta> [barrio ...]        guarda los vertices tocados en assets/<barrio>/lineas.bin
const ASFALTO := 1.0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for z: String in a.slice(2):
		var pack: ShibPack = load("res://assets/%s/mallas.res" % z)
		for extra: String in ["despejado", "rayas"]:
			if ResourceLoader.exists("res://assets/%s/%s.res" % [z, extra]):
				pack.parts.merge(load("res://assets/%s/%s.res" % [z, extra]).parts, true)
		var piezas := pack.parts.keys().filter(func(k: String) -> bool: return k.begins_with("suelo"))
		piezas.sort()
		if a[0] == "saca":
			_saca(pack, piezas, "%s/%s.suelo" % [a[1], z])
		else:
			_pone(pack, piezas, "%s/%s.lineas" % [a[1], z], z)
	quit()


func _saca(pack: ShibPack, piezas: Array, ruta: String) -> void:
	var f := PackedFloat32Array()
	for n in piezas.size():
		var r: Array = (pack.parts[piezas[n]] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = r[Mesh.ARRAY_VERTEX]
		var u: PackedVector2Array = r[Mesh.ARRAY_TEX_UV]
		var no: PackedVector3Array = r[Mesh.ARRAY_NORMAL]
		var x: PackedInt32Array = r[Mesh.ARRAY_INDEX]
		for i in range(0, x.size(), 3):
			if no[x[i]].y > 0.5:
				f.append_array([n, i, roundf(u[x[i]].x), v[x[i]].x, v[x[i]].z, v[x[i + 1]].x, v[x[i + 1]].z, v[x[i + 2]].x, v[x[i + 2]].z])
	FileAccess.open(ruta, FileAccess.WRITE).store_buffer(f.to_byte_array())


func _pone(pack: ShibPack, piezas: Array, ruta: String, z: String) -> void:
	var l := FileAccess.get_file_as_bytes(ruta).to_float32_array()
	var de := {}
	for i in range(0, l.size(), 9):      # pieza, triangulo, 0 = pasa a asfalto o 1 = se corre, y sus tres puntos
		if not de.has(int(l[i])): de[int(l[i])] = []
		de[int(l[i])].append(i)
	var o := {}      # por pieza, tiras seguidas de vertices: [desde, lugares, UV]. Solo esto viaja con el juego; Shibuya lo escribe sobre la malla ya cargada
	for n: int in de:
		var r := (pack.parts[piezas[n]] as ArrayMesh).surface_get_arrays(0)
		var x: PackedInt32Array = r[Mesh.ARRAY_INDEX]
		var v: PackedVector3Array = r[Mesh.ARRAY_VERTEX]
		var u: PackedVector2Array = r[Mesh.ARRAY_TEX_UV]
		var toca := {}
		for i: int in de[n]:
			for j in 3:
				var q := x[int(l[i + 1]) + j]
				toca[q] = true
				if l[i + 2] > 0.5: v[q] = Vector3(l[i + 3 + j * 2], v[q].y, l[i + 4 + j * 2])
				else: u[q].x = ASFALTO
		var k := toca.keys()
		k.sort()
		var tiras: Array = []
		var a: int = k[0]
		var p := a
		for q: int in k + [1 << 30]:
			if q - p > 48:
				tiras.append([a, v.slice(a, p + 1), u.slice(a, p + 1)])
				a = q
			p = q
		o[piezas[n]] = tiras
	var p := "res://assets/%s/lineas.bin" % z
	var f := FileAccess.open_compressed(p, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(o)
	f.close()
	print("#", z, " ", o.size(), " piezas de ", piezas.size(), " ", FileAccess.get_file_as_bytes(p).size() / 1024, " KB")
