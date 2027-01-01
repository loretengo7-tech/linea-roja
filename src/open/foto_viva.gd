class_name FotoViva
extends RefCounted
## Alguien que anda por la calle saca una foto con el celular y quien juega puede salir atras. Es un solo cuadro del mundo de verdad,
## con la hora y el clima que haya, desde la altura de los ojos de una persona. Se hace al abrir Mado, como mucho una cada cinco horas del juego.

const LADO := 480


static func saca(w: OpenWorld) -> bool:
	if DisplayServer.get_name() == "headless" or not Life.mado.toca_viva() or w.walker.mode != Walker.Mode.FOOT or w.insides.at != "":
		return false
	var p := w.walker.global_position
	var z := w.zone_of(p)
	if z in ["", "pais"]:
		return false
	var e := lugar(w.get_world_3d().direct_space_state, p, [w.walker.get_rid()] if w.walker is CollisionObject3D else [])
	if e.is_empty():
		return false
	Life.mado.rec()["ult"] = Life.s.minutes      # aunque salga mal, no insiste
	var v := SubViewport.new()
	v.size = Vector2i(LADO, int(LADO * 0.8))
	v.world_3d = w.get_world_3d()
	v.msaa_3d = Viewport.MSAA_2X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Camera3D.new()
	c.fov = 56.0
	c.far = 1500.0
	v.add_child(c)
	w.add_child(v)
	c.look_at_from_position(e.ojo, e.mira)
	c.rotate_object_local(Vector3.BACK, deg_to_rad(randf_range(-4.5, 4.5)))      # nadie saca derecho
	c.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(v):
		return false
	var im := v.get_texture().get_image()
	v.queue_free()
	if im == null or im.is_empty():
		return false
	var ruta := Life.mado.guardar_foto(im)
	if ruta == "":
		return false
	var b: Dictionary = Life.data.mado.vivas
	Life.mado.viva(b.de.pick_random(), String(b.t.pick_random()).replace("{zona}", ShibuyaPlan.infos[z].name), ruta, z, [[b.de.pick_random(), b.c.pick_random()]])
	return true


## Un punto a unos metros, con la vista libre hasta la persona y con piso: {ojo, mira}. Vacio si no hay.
static func lugar(s: PhysicsDirectSpaceState3D, p: Vector3, menos: Array) -> Dictionary:
	var desde := randf() * TAU
	for i in 12:
		var d := Vector3(sin(desde + i * TAU / 12.0), 0, cos(desde + i * TAU / 12.0))
		var q := p + d * randf_range(4.5, 8.0)
		var abajo := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.9, q + Vector3.DOWN * 1.6)
		abajo.exclude = menos
		var h := s.intersect_ray(abajo)
		if h.is_empty() or (h.normal as Vector3).y < 0.8:
			continue
		var ojo: Vector3 = h.position + Vector3.UP * 1.5
		var ve := PhysicsRayQueryParameters3D.create(ojo, p + Vector3.UP * 1.3)
		ve.exclude = menos
		if not s.intersect_ray(ve).is_empty():
			continue
		return {"ojo": ojo, "mira": p + Vector3.UP * 1.15 + d.cross(Vector3.UP) * randf_range(0.7, 1.5) * (1.0 if randf() < 0.5 else -1.0)}      # no apunta a quien juega: sale de costado
	return {}
