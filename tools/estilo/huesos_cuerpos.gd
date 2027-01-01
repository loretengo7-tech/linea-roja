extends Node3D
## Como huesos_ropa.gd, pero con el esqueleto propio de cada conjunto de fabrica, para tools/estilo/viva.py:  -- carpeta f_buzo,m_buzo,...
func _ready() -> void:
	Estilo.anime = true
	var a := OS.get_cmdline_user_args()
	for cuerpo: String in a[1].split(","):
		var x := cuerpo.left(1)
		var h := Human.create({"sex": x, "a_body": cuerpo, "a_de": Look.faces(x)[0], "outfit": Look.faces(x)[0], "hair": 0, "a_hair": "corto", "acc": [], "height": 1.0}, true)
		add_child(h)
		await get_tree().process_frame
		var sk := h.skeleton
		for c in sk.get_children():
			if c is SkeletonModifier3D: c.free()
		var d := {"huesos": [], "reposo": [], "anims": {}}
		for i in sk.get_bone_count():
			d.huesos.append(sk.get_bone_name(i))
			d.reposo.append(_m(sk.get_bone_global_rest(i)))
		for m: Array in [["idle", "idle"], ["stroll", "stroll"], ["u_walk_f", "u_walk_f" if x == "f" else "u_walk"], ["u_jog", "u_jog"], ["u_sprint", "u_sprint"]]:
			var an := h.anim.get_animation(m[1])
			var n := clampi(int(an.length * 20.0), 12, 20)
			var l := []
			h.anim.play(m[1], 0.0)
			for q in n:
				h.anim.seek(an.length * q / n, true)
				sk.force_update_all_bone_transforms()
				l.append(range(sk.get_bone_count()).map(func(i: int) -> Array: return _m(sk.get_bone_global_pose(i))))
			d.anims[m[0]] = {"largo": an.length, "cuadros": l}
		var f := FileAccess.open(a[0].path_join(cuerpo + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(d))
		f.close()
		print(cuerpo, " ", sk.get_bone_count())
		h.free()
	get_tree().quit()


func _m(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z].map(func(x: float) -> float: return snappedf(x, 0.00001))
