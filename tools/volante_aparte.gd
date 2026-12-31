@tool
extends EditorScenePostImport
## Al importar el modelo de un auto con interior propio, saca el volante de la carroceria (Body_LOD0) y lo deja en un nodo aparte, «Volante»,
## con el centro en su eje: asi puede girar. El .glb no se toca. Las medidas estan en src/vehicle/cabina_propia.gd.
const Datos := preload("res://src/vehicle/cabina_propia.gd")


func _post_import(raiz: Node) -> Object:
	var id := get_source_file().get_base_dir().get_file()
	var cuerpo := raiz.find_child("Body_LOD0", true, false) as MeshInstance3D
	if cuerpo == null or not Datos.DE.has(id): return raiz
	var d: Array = Datos.DE[id].volante
	var c: Vector3 = d[0]
	var n := Datos.eje(d[1])
	var queda := ArrayMesh.new()
	var sale := ArrayMesh.new()
	var cuantos := 0
	for s in cuerpo.mesh.get_surface_count():
		var a := cuerpo.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var m := cuerpo.mesh.surface_get_material(s)
		var es := PackedByteArray()
		es.resize(v.size())
		for k in v.size():
			var q := v[k] - c
			var h := q.dot(n)
			es[k] = int(h > -float(d[3]) and h < 0.07 and (q - n * h).length() < float(d[2]))
		var si := PackedInt32Array()
		var no := PackedInt32Array()
		var vidrio := m != null and m.resource_name in ["LR_glass", "LR_lightglass"]
		for k in range(0, ix.size(), 3):
			(si if not vidrio and es[ix[k]] and es[ix[k + 1]] and es[ix[k + 2]] else no).append_array([ix[k], ix[k + 1], ix[k + 2]])
		cuantos += si.size() / 3
		_suma(queda, a, no, m, Vector3.ZERO)
		_suma(sale, a, si, m, c)
	if cuantos == 0:
		push_error("volante_aparte: no hay volante en " + id)
		return raiz
	cuerpo.mesh = queda
	var mi := MeshInstance3D.new()
	mi.name = "Volante"
	mi.mesh = sale
	mi.position = c
	cuerpo.get_parent().add_child(mi)
	mi.owner = raiz
	print("VOLANTE ", id, " ", cuantos, " triangulos")
	return raiz


## Copia a `m` solo los triangulos `ix`, sin los vertices que sobran, corridos -c.
func _suma(m: ArrayMesh, a: Array, ix: PackedInt32Array, mat: Material, c: Vector3) -> void:
	if ix.is_empty(): return
	var nuevo := {}
	var orden := PackedInt32Array()
	var i2 := PackedInt32Array()
	for k in ix:
		if not nuevo.has(k):
			nuevo[k] = orden.size()
			orden.append(k)
		i2.append(nuevo[k])
	var total: int = a[Mesh.ARRAY_VERTEX].size()
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	for t in Mesh.ARRAY_MAX:
		if t == Mesh.ARRAY_INDEX or a[t] == null: continue
		var de: Variant = a[t]
		var por: int = de.size() / total
		if por == 0: continue
		var b: Variant = de.duplicate()
		b.resize(orden.size() * por)
		for k in orden.size():
			for j in por: b[k * por + j] = de[orden[k] * por + j]
		if t == Mesh.ARRAY_VERTEX and c != Vector3.ZERO:
			for k in b.size(): b[k] -= c
		o[t] = b
	o[Mesh.ARRAY_INDEX] = i2
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	m.surface_set_material(m.get_surface_count() - 1, mat)
