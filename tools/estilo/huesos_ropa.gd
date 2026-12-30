extends Node3D
## Guarda el esqueleto anime y sus poses al caminar y correr, para que tools/estilo/ropa.py simule la tela encima:  -- salida.json [prenda de mujer con cuerpo propio, por ejemplo f_tejido]
const BASE := {"f": "f_toalla_blanco", "m": "m_toalla_buzo"}
const QUIETAS := ["sit", "sit_relax", "sit_table", "drive", "ride", "sit_habla", "sit_escribe", "e_llora_piso", "e_piso", "e_medita", "e_reza", "e_agotada", "e_agotada_piso", "e_tiembla", "e_herida", "e_baranda", "e_ayuda", "llora_rodillas", "floor", "warm", "swing", "crouch", "u_crouch", "kneel", "squat"]      ## poses donde la pollera se apoya: alcanza un cuadro
const MUEVE := ["sit_down", "stand_up", "e_arrodilla", "e_camina_feliz", "e_camina_herida", "e_camina_cuidado", "e_camina_suelta", "e_camina_f", "e_camina_mensaje", "e_tambalea", "e_corre_f", "e_corre_anime", "u_crouch_walk"]
func _ready() -> void:
	Estilo.anime = true
	var o := {}
	var propio: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for x: String in BASE if propio == "" else {"f": ""}:
		var h := Human.create({"sex": x, "a_toalla": BASE[x], "outfit": Look.faces(x)[0], "build": 0.45, "height": 1.0} if propio == "" else {"sex": "f", "a_body": propio, "a_de": Look.faces("f")[0], "outfit": Look.faces("f")[0], "hair": 7, "a_hair": "akai", "acc": [], "height": 1.0}, true)
		add_child(h)
		await get_tree().process_frame
		var sk := h.skeleton
		var d := {"huesos": [], "reposo": [], "anims": {}}
		for i in sk.get_bone_count():
			d.huesos.append(sk.get_bone_name(i))
			d.reposo.append(_m(sk.get_bone_global_rest(i)))
		for a: String in ["idle", "stroll", "u_walk_f" if x == "f" else "u_walk", "u_jog", "u_sprint"] + QUIETAS + MUEVE:
			if not h.knows(a):
				continue
			var nueva: String = {"u_walk_f": "n_walk", "u_jog": "n_jog", "u_sprint": "n_sprint"}.get(a, a) if propio != "" else a      # los cuerpos propios caminan con tools/anim/marcha.gd; en el json va con el nombre de siempre
			var an := h.anim.get_animation(nueva)
			var quieta := a in QUIETAS
			var n := 1 if quieta else (12 if a in MUEVE else clampi(int(an.length * (24.0 if nueva == a else 40.0)), 12, 32))
			var l := []
			h.anim.play(nueva, 0.0)
			for q in n:
				h.anim.seek(an.length * q / (n if an.loop_mode else n - 1) if n > 1 else 0.0, true)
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
