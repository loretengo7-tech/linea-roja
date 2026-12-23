extends Node
## Busca posturas rotas (NaN) en las animaciones nuevas.
func _ready() -> void:
	for sex in ["m", "f"]:
		var h := Human.create(Look.default_look(sex))
		add_child(h)
		for n: String in PoseMove.P:
			h.knows(n)
			h.anim.play(n, 0.0)
			var an := h.anim.get_animation(n)
			for i in 61:
				h.anim.seek(an.length * i / 60.0, true)
				var low := 9.0
				var who := ""
				for b in h.skeleton.get_bone_count():
					var t := h.skeleton.get_bone_global_pose(b)
					if not t.is_finite():
						print("#NaN ", sex, " ", n, " ", i, " ", h.skeleton.get_bone_name(b), " ", h.skeleton.get_bone_pose_rotation(b))
						break
					if t.origin.y < low:
						low = t.origin.y
						who = h.skeleton.get_bone_name(b)
				if low < -0.02 and i % 6 == 0: print("#bajo ", sex, " ", n, " ", i, " ", snappedf(low, 0.01), " ", who)
	get_tree().quit()
