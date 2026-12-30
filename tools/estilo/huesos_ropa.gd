extends Node3D
## Guarda el esqueleto anime y sus poses al caminar y correr, para que tools/estilo/ropa.py simule la tela encima:  -- salida.json
const BASE := {"f": "f_toalla_blanco", "m": "m_toalla_buzo"}
func _ready() -> void:
	Estilo.anime = true
	var o := {}
	for x: String in BASE:
		var h := Human.create({"sex": x, "a_toalla": BASE[x], "outfit": Look.faces(x)[0], "build": 0.45, "height": 1.0}, true)
		add_child(h)
		await get_tree().process_frame
		var sk := h.skeleton
		var d := {"huesos": [], "reposo": [], "anims": {}}
		for i in sk.get_bone_count():
			d.huesos.append(sk.get_bone_name(i))
			d.reposo.append(_m(sk.get_bone_global_rest(i)))
		for a: String in ["idle", "stroll", "u_walk_f" if x == "f" else "u_walk", "u_jog", "u_sprint"]:
			if not h.knows(a):
				continue
			var an := h.anim.get_animation(a)
			var n := clampi(int(an.length * 24.0), 12, 32)
			var l := []
			h.anim.play(a, 0.0)
			for q in n:
				h.anim.seek(an.length * q / n, true)
				sk.force_update_all_bone_transforms()
				l.append(range(sk.get_bone_count()).map(func(i: int) -> Array: return _m(sk.get_bone_global_pose(i))))
			d.anims[a] = {"largo": an.length, "cuadros": l}
			print(x, " ", a, " ", an.length, " s, ", n, " cuadros")
		o[x] = d
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	f.close()
	get_tree().quit()


func _m(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z].map(func(x: float) -> float: return snappedf(x, 0.00001))
