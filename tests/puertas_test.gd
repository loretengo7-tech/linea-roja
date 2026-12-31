extends Node
## Entra caminando a todos los locales, como lo haria una persona: de frente, corrido y en diagonal. Dice que cosa frena.
## godot --headless --path . --fixed-fps 60 res://tests/puertas_test.tscn -- ciudad | shibuya | akihabara | tokio
var w: OpenWorld


func _ready() -> void:
	var part: String = (OS.get_cmdline_user_args() + PackedStringArray(["shibuya"]))[0]
	SaveSystem.path = "user://test_puertas_%s.json" % part
	Life.dir = "user://puertas_%s_" % part
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.s.minutes = 13.0 * 60.0
	Life.s.needs_on = false
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var zone := "" if part == "ciudad" else part
	var bad := 0
	var n := 0
	if zone != "":
		w.teleport(ShibuyaPlan.WARDS[zone].origin + Vector3(0, 30, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
	var arg := OS.get_cmdline_user_args()
	var cut := (arg[1] if arg.size() > 1 else "0/1").split("/")      # parte/partes, para correrla repartida
	var k_ := -1
	Life.s.minutes = Life.day() * 1440.0 + 60.0 * float(OS.get_environment("HORA") if OS.get_environment("HORA") != "" else "12.5")      # los bares abren de noche
	for id: String in CityPlan.venues:
		var v: Dictionary = CityPlan.venues[id]
		if v.get("zone", "") != zone: continue
		k_ += 1
		if k_ % int(cut[1]) != int(cut[0]): continue
		n += 1
		w.teleport(v.out + Vector3.UP * 0.2, 0.0)
		for i in 400:
			if w.insides.live.has(id) and not w.insides.live[id].busy(): break
			OS.delay_msec(4)      # el plano lo hace otro hilo: sin pantalla, 400 cuadros pasan antes de que termine
			await get_tree().process_frame
		if not w.insides.live.has(id):
			bad += 1
			printerr("FALLA ", id, " ", v.name, ": no se armo")
			continue
		var it: Interior = w.insides.live[id]
		it.set_locked(false)
		it.settle()
		for c in it._closed: c.disabled = true
		var door := _door(it)
		var res := []
		for e: Array in [[0.0, 0.0], [-0.55, 0.0], [0.55, 0.0], [-1.1, 0.5], [1.1, -0.5]]:      # corrimiento lateral y angulo
			var why := _walk(it, door, e[0], e[1])
			if why != "": res.append("%.1f/%.0f° %s" % [e[0], rad_to_deg(e[1]), why])
		if not res.is_empty():
			bad += 1
			printerr("FALLA %s %s (%s) puerta x=%.1f ancho %.1f: %s" % [id, v.name, v.get("raw", {}).get("tema", v.type), door.x, door.y, " | ".join(res)])
	printerr("RESULTADO puertas %s: %d bien, %d mal" % [part, n - bad, bad])
	Life.running = false
	Life.active = false
	get_tree().quit(1 if bad else 0)


## Centro y ancho de la entrada en coordenadas del local.
func _door(it: Interior) -> Vector2:
	for wl: Array in it.plan.walls:
		if absf(float(wl[1])) < 0.05 and absf(float(wl[3])) < 0.05:
			for o: Array in wl[4]:
				if o[2] in ["slide", "door", "front", "gap", "garage"]:
					return Vector2(minf(wl[0], wl[2]) + float(o[0]) if wl[0] <= wl[2] else float(wl[0]) - float(o[0]), o[1])
	return Vector2(0, 0)


## Simula el paso cuadro por cuadro con la misma capsula y los mismos escalones del jugador. "" si llego adentro.
func _walk(it: Interior, door: Vector2, side: float, ang: float) -> String:
	var k := w.walker
	var from := it.global_transform * Vector3(door.x + side * minf(1.0, door.y * 0.5), 0.3, -1.7 if not String(it.plan.get("foco", "")) == "torre" else -4.5)
	from.y = w.surface_y(from) + 0.05 if w.has_method("surface_y") else from.y
	k.global_position = from
	k.velocity = Vector3.ZERO
	k.force_update_transform()
	var goal := it.global_transform * Vector3(door.x, 0.2, 1.5)
	var hit := ""
	k.set_physics_process(false)
	k.sprint = side != 0.0 and ang == 0.0      # de costado y corriendo es lo mas dificil
	for i in 200:
		var to := goal - k.global_position
		to.y = 0
		if to.length() < 0.35 or (it.global_transform.affine_inverse() * k.global_position).z > 1.2:
			k.move = Vector2.ZERO
			return ""
		var dir := to.normalized().rotated(Vector3.UP, ang if i < 25 else 0.0)
		k.view_yaw = atan2(-dir.x, -dir.z)
		k.move = Vector2(0, 1)
		k._physics_process(1.0 / 60.0)
		for c in k.get_slide_collision_count():
			var q := k.get_slide_collision(c)
			if absf(q.get_normal().y) < 0.5:
				var s := q.get_collider_shape() as CollisionShape3D
				var lp := it.global_transform.affine_inverse() * q.get_position()
				hit = "%s/%s en %s" % [(q.get_collider() as Node).get_parent().name, (q.get_collider() as Node).name, lp.snapped(Vector3.ONE * 0.1)]
				if s and s.shape is BoxShape3D: hit += " caja %s" % (s.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.1)
	return "frenado a %s por %s" % [(it.global_transform.affine_inverse() * k.global_position).snapped(Vector3.ONE * 0.1), hit]
