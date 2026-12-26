extends SceneTree
## godot --headless --path . -s tools/estilo/arboles_scn.gd : separa assets/real/arboles.glb (una malla con todas las especies) en
## assets/real/arboles.scn (una malla por especie). Separarlas durante el juego obliga a leer la malla del servidor de dibujo y, desde
## un hilo que arma terreno mientras el principal lo espera, eso traba el juego.
func _init() -> void:
	var r := Node3D.new()
	var g := (load("res://assets/real/arboles.glb") as PackedScene).instantiate()
	for n: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for q in n.mesh.get_surface_count():
			var k := ArrayMesh.new()
			k.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, n.mesh.surface_get_arrays(q))
			var i := MeshInstance3D.new()
			i.name = n.mesh.surface_get_material(q).resource_name
			i.mesh = k
			r.add_child(i)
			i.owner = r
	var p := PackedScene.new()
	p.pack(r)
	print("arboles.scn ", r.get_child_count(), " ", error_string(ResourceSaver.save(p, "res://assets/real/arboles.scn", ResourceSaver.FLAG_COMPRESS)))
	g.free()
	r.free()
	quit()
