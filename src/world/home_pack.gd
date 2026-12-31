class_name HomePack
extends RefCounted
## Junta los muebles de un ambiente en una sola malla por material: una casa llena de cosas se dibuja con pocas llamadas.
## `gather` arma los vertices (se puede correr en otro hilo) y `mesh` los sube a la placa.
## Al decorar se usan nodos sueltos (Interior.add_piece); al terminar se vuelven a juntar.

const TINTED := ["tint", "cortina", "fabric", "leather", "wood", "paint", "emit", "marble"]


## recs: registros del mismo ambiente. Devuelve {rol: [posiciones, normales, colores, uv, indices]} en coordenadas de la casa.
static func gather(recs: Array) -> Dictionary:
	var by := {}
	for f: Dictionary in recs:
		var x := Interior.xf_of(f)
		var nb := Transform3D(x.basis, Vector3.ZERO)
		var tint := String(f.get("tint", ""))
		var tc := Color(tint).srgb_to_linear() if tint != "" else Color.WHITE
		for s: Array in Models.furn_data(f.id):
			var role: String = s[0]
			if not by.has(role):
				by[role] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
			var o: Array = by[role]
			var base: int = o[0].size()
			o[0].append_array(x * (s[1] as PackedVector3Array))
			o[1].append_array(nb * (s[2] as PackedVector3Array))
			var col: PackedColorArray = s[3]
			if tint != "" and role in TINTED:
				col = col.duplicate()
				for i in col.size():      # misma cuenta que el tinte del material, resuelta por vertice
					var c := col[i]
					col[i] = tc * (clampf((c.r + c.g + c.b) * 0.528 + 0.15, 0.0, 1.3) if role != "emit" else 1.0)
					if role == "cortina": col[i].a = c.a
			if role == "cortina":      # hacia que lado se infla: el cuarto de vuelta, en los dos bits de arriba
				var lado := posmod(roundi(float(f.rot) / 90.0), 4) * 64.0 / 255.0
				col = col.duplicate()
				for i in col.size(): col[i].a += lado
			o[2].append_array(col)
			o[3].append_array(s[4] as PackedVector2Array)
			var ix: PackedInt32Array = (s[5] as PackedInt32Array).duplicate()
			for i in ix.size():
				ix[i] += base
			o[4].append_array(ix)
	return by


static func mesh(by: Dictionary) -> ArrayMesh:
	var am := ArrayMesh.new()
	for role: String in by:
		var o: Array = by[role]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = o[0]
		a[Mesh.ARRAY_NORMAL] = o[1]
		a[Mesh.ARRAY_COLOR] = o[2]
		a[Mesh.ARRAY_TEX_UV] = o[3]
		a[Mesh.ARRAY_INDEX] = o[4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, WorldMaterials.get_role(role))
	return am


## Igual que `gather` + `mesh`, con versiones livianas para verlo de lejos (se calcula en el hilo; se sube con get_mesh()).
static func gather_lods(recs: Array) -> ImporterMesh:
	var by := gather(recs)
	var im := ImporterMesh.new()
	for role: String in by:
		var o: Array = by[role]
		if o[4].is_empty():
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = o[0]
		a[Mesh.ARRAY_NORMAL] = o[1]
		a[Mesh.ARRAY_COLOR] = o[2]
		a[Mesh.ARRAY_TEX_UV] = o[3]
		a[Mesh.ARRAY_INDEX] = o[4]
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, role)
	im.generate_lods(25.0, 60.0, [])
	return im


static func mesh_lods(im: ImporterMesh) -> ArrayMesh:
	var am := im.get_mesh()
	for i in am.get_surface_count():
		am.surface_set_material(i, WorldMaterials.get_role(im.get_surface_name(i)))
	return am
