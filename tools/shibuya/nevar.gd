extends Node
## Ultima etapa de un lugar con montanas. Pone en cada vertice del horizonte cuanta nieve le toca por su altura de verdad (UV.y),
## asi la nieve baja de a poco y no por cuadros; y al Fuji lo levanta un poco, que es como se lo recuerda. Es seguro repetirlo.
## Uso: godot --headless --path . res://tools/shibuya/nevar.tscn -- <zona> <altura del pueblo sobre el mar> <0 o 1: pueblo nevado>
const OJO := 2.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var path := "res://assets/%s/mallas.res" % a[0]
	var pack: ShibPack = load(path)
	if pack.has_meta("nevado"):
		print(a[0], " ya estaba")
		get_tree().quit()
		return
	var base := float(a[1])
	var frio := a[2] == "1"
	var top := 0.0
	for k: String in pack.parts:
		if not k.begins_with("monte_"): continue
		var m: ArrayMesh = pack.parts[k]
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in v.size():
			var r := Vector2(v[i].x, v[i].z).length()
			var q := r if r < 1400.0 else 1400.0 * exp((r - 1400.0) / 2100.0 * log(20000.0 / 1400.0))
			var z := OJO + (v[i].y - OJO) * q / r      # altura sobre el pueblo
			top = maxf(top, z)
			if a[0] == "fuji" and q > 5000.0 and z > 500.0:
				v[i].y = OJO + (z + (z - 500.0) * 0.5 - OJO) * r / q
			uv[i].y = smoothstep(120.0, 620.0, z) if frio else smoothstep(2050.0, 3150.0, base + z) if a[0] == "fuji" else smoothstep(1650.0, 2700.0, base + z)
			if uv[i].x > 20.5 and uv[i].x < 21.5: uv[i].x = 20.0
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_TEX_UV] = uv
		var n := ArrayMesh.new()
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		pack.parts[k] = n
	pack.set_meta("nevado", true)
	var err := ResourceSaver.save(pack, path, ResourceSaver.FLAG_COMPRESS)
	print(a[0], " cumbre a ", roundi(top), " m sobre el lugar; ", error_string(err))
	get_tree().quit()
