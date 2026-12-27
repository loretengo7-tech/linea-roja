extends SceneTree
## Exporta triángulos en el orden de la malla para revisar_carteles.py.


func _initialize() -> void:
	for zona in OS.get_cmdline_user_args():
		var pack = load("res://assets/" + zona + "/mallas.res")
		for tipo in ["cartel", "edif"]:
			var f := FileAccess.open("user://" + zona + "_" + tipo + ".bin", FileAccess.WRITE)
			print(ProjectSettings.globalize_path(f.get_path()))
			for id in pack.parts:
				if not id.begins_with(tipo + "_"):
					continue
				var a: Array = pack.parts[id].surface_get_arrays(0)
				var vs := PackedVector3Array()
				for i in a[Mesh.ARRAY_INDEX]:
					vs.append(a[Mesh.ARRAY_VERTEX][i])
				f.store_buffer(vs.to_byte_array())
			f.close()
	quit()
