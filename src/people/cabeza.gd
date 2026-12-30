class_name Cabeza
## Cabezas propias: la cara y el cuello de un personaje van sobre cualquier conjunto (cada conjunto trae una cara de fabrica).
## Se corta a mitad del cuello: del conjunto queda todo menos la cabeza, y del personaje solo la cabeza.

static var _mallas := {}


## Altura del corte en ese esqueleto.
static func _corte(sk: Skeleton3D) -> float:
	var n := sk.get_bone_global_rest(sk.find_bone("Bip01 Neck")).origin.y
	return lerpf(n, sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).origin.y, 0.45)


## `sola`: solo la cabeza; si no, todo lo demas. `clave` guarda el resultado.
static func malla(clave: String, m: Mesh, sk: Skeleton3D, piel: Skin, sola: bool) -> ArrayMesh:
	clave += "s" if sola else "r"
	if _mallas.has(clave):
		return _mallas[clave]
	var y := _corte(sk)
	var cab := {}
	for i in piel.get_bind_count():
		if _hueso(sk, piel, i) == "Bip01 Head":
			cab[i] = true
	var o := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var paso := b.size() / v.size()
		var es := PackedByteArray()
		es.resize(v.size())
		for i in v.size():
			var zona := roundi(c[i].r * 8.0) if not c.is_empty() else 5
			var k := 0.0
			for q in paso:
				if cab.has(b[i * paso + q]):
					k += w[i * paso + q]
			var ropa := zona >= 1 and zona <= 3
			if not sola and not c.is_empty():      # cuello y escote: que no se note la union
				c[i].g = smoothstep(-0.17, -0.09, v[i].y - y) * (1.0 - smoothstep(0.10, 0.19, absf(v[i].x))) if zona == 5 else 0.0
			es[i] = 1 if not ropa and (k > 0.5 and v[i].y > y or zona == 5 and v[i].y > y - (0.016 if sola else 0.0) and absf(v[i].x) < 0.13) else 0
		var n := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var t := es[ix[i]] + es[ix[i + 1]] + es[ix[i + 2]]
			if (t == 3) == sola:
				n.append_array([ix[i], ix[i + 1], ix[i + 2]])
		if n.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = n
		a[Mesh.ARRAY_COLOR] = c if not c.is_empty() else a[Mesh.ARRAY_COLOR]
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	o.custom_aabb = m.get_aabb()
	_mallas[clave] = o
	return o


static func _hueso(sk: Skeleton3D, piel: Skin, i: int) -> String:
	var n := String(piel.get_bind_name(i))
	return n if n != "" else sk.get_bone_name(piel.get_bind_bone(i))


## La misma piel, atada por nombre: sirve en un esqueleto con otra cantidad de huesos.
static func por_nombre(sk: Skeleton3D, piel: Skin, destino: Skeleton3D) -> Skin:
	var o := Skin.new()
	for i in piel.get_bind_count():
		var n := _hueso(sk, piel, i)
		while destino.find_bone(n) < 0:      # la punta de los dedos, por ejemplo: va con el hueso de antes
			n = sk.get_bone_name(sk.get_bone_parent(sk.find_bone(n)))
		o.add_named_bind(n, piel.get_bind_pose(i))
	return o
