extends Node3D
## Recorre viviendas: -- carpeta hora plantilla[:estilo[:semilla]] ...   Guarda planta y una vista por ambiente grande.
## VISTAS=n limita las vistas por casa (0 = solo planta); FUERA=1 suma la fachada.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.apply()
	var lim := int(OS.get_environment("VISTAS")) if OS.has_environment("VISTAS") else 4
	var s := WorldSky.new()
	add_child(s)
	s.snap(float(a[1]), "clear")
	var cam := Camera3D.new()
	add_child(cam)
	if OS.has_environment('CAZA'):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new(); qm.size = Vector2(4, 4)
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled; uniform sampler2D s : hint_screen_texture, filter_nearest, repeat_disable; void vertex(){ POSITION = vec4(VERTEX.xy, 1.0, 1.0); } void fragment(){ vec3 c = textureLod(s, SCREEN_UV, 0.0).rgb; float m = max(c.r, max(c.g, c.b)); bool bad = any(isnan(c)) || any(isinf(c)); ALBEDO = bad ? vec3(1.0, 0.0, 0.0) : m > 100.0 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, clamp(m * 0.05, 0.02, 0.2)); }"
		var sm := ShaderMaterial.new(); sm.shader = sh; sm.render_priority = 127
		qm.material = sm
		q.mesh = qm; q.extra_cull_margin = 9999.0
		cam.add_child(q); q.position.z = -1.0
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(120, 120)
	g.mesh = pm
	g.material_override = StandardMaterial3D.new()
	g.material_override.albedo_color = Color(0.12, 0.16, 0.09)
	add_child(g)
	if OS.has_environment('VIDRIO'):
		for k in ['glass', 'glassdark', 'water']: (WorldMaterials.get_role(k) as StandardMaterial3D).roughness = float(OS.get_environment('VIDRIO'))
	var plan_too := not OS.has_environment('SINPLANTA')
	for h in range(2, a.size()):
		var w := a[h].split(":")
		var p := HomePlans.plan(w[0], w[1] if w.size() > 1 else "", int(w[2]) if w.size() > 2 else 1)
		var gr: HomeGrid = p.grid
		var recs := HomeFurnish.make(gr, p.style, p.seed)
		var n := Interior.new()
		add_child(n)
		n.setup(w[0], p, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
		n.furnish(recs)
		n.settle()
		g.visible = not gr.flat
		var file := "%s/%s" % [a[0], a[h].replace(":", "_")]
		var c := gr.at(gr.nx * 0.5, gr.nz * 0.5)
		cam.fov = 40.0
		n.animate(c, 0.3)
		for l in gr.levels() if plan_too else 0:
			for i in gr.rooms.size():
				var q := n._furn_root.get_node_or_null("Ambiente%d" % i) as MeshInstance3D
				if q: q.visible = gr.rooms[i].l <= l
			n.windows.visible = false
			(n.get_node("Fachada") as Node3D).visible = false
			for k in n._furn_root.get_children():
				if String(k.name).begins_with("Muebles") and l < gr.levels() - 1:
					k.visible = false
			if l < gr.levels() - 1:      # planta baja sola: muebles de ese piso
				for lay: int in n._by_layer(recs):
					var part: Array = n._by_layer(recs)[lay].filter(func(f: Dictionary) -> bool: return float(f.y) < gr.floor_y(l) + gr.h - 0.05)
					var m := MeshInstance3D.new()
					m.mesh = HomePack.mesh(HomePack.gather(part)); m.layers = lay; m.name = "Solo%d" % lay
					n._furn_root.add_child(m)
			for L in n.lights: L.visible = true
			await _shot(s, cam, c + Vector3(0, maxf(gr.nx * 0.62, gr.nz) * 1.45 + gr.floor_y(l) + 2.0, 0.01), c + Vector3(0, gr.floor_y(l), 0), true, "%s_p%d.png" % [file, l])
			for k in n._furn_root.get_children():
				if String(k.name).begins_with("Solo"): k.free()
				elif String(k.name).begins_with("Muebles") or String(k.name).begins_with("Ambiente"): k.visible = true
		n.windows.visible = true
		(n.get_node("Fachada") as Node3D).visible = true
		cam.fov = 70.0
		var order := range(gr.rooms.size())
		order.sort_custom(func(x: int, y: int) -> bool: return gr.rooms[x].cells.size() > gr.rooms[y].cells.size())
		if OS.has_environment("SOLO"): order = order.filter(func(x: int) -> bool: return gr.rooms[x].k in OS.get_environment("SOLO").split(","))
		for k in mini(lim, order.size()):
			var r: Dictionary = gr.rooms[order[k]]
			var best := Vector3.ZERO
			var bd := -1.0
			var mid := Vector3.ZERO
			for q: Vector2i in r.cells: mid += gr.at(q.x + 0.5, q.y + 0.5)
			mid /= r.cells.size()
			for q: Vector2i in r.cells:
				var v := gr.at(q.x + 0.5, q.y + 0.5)
				var d := v.distance_to(mid) + (0.6 if q.y > r.rect.position.y + r.rect.size.y / 2 else 0.0)
				if d > bd:
					bd = d; best = v
			best = mid + (best - mid) * (1.0 + 0.25 / maxf(bd, 0.5))
			var y := gr.floor_y(r.l) + 0.15
			await _shot(s, cam, best + Vector3(0, y + 1.95, 0), mid + (mid - best) * 0.15 + Vector3(0, y + 0.8, 0), true, "%s_v%d_%s.png" % [file, k, r.k], n)
		if OS.has_environment("FUERA"):
			cam.fov = 50.0
			await _shot(s, cam, c + Vector3(-gr.nx * 0.75, 3.4 + gr.levels() * 1.5, -gr.nz * 0.5 - 13.0), c + Vector3(0, 2.4, -2), false, file + "_f.png", n)
			await _shot(s, cam, c + Vector3(gr.nx * 0.8, 5.5, gr.nz * 0.5 + 12.0), c + Vector3(0, 1.6, 2), false, file + "_t.png", n)
		print("#", a[h], " ", recs.size(), " muebles ", gr.area(), " m2 ", recs.map(func(f: Dictionary) -> String: return f.id).size())
		if OS.has_environment('DIAG') and h == a.size() - 1:
			var pos := cam.position
			await _shot(s, cam, Vector3(0, 900, 0), Vector3(0, 2000, 1), false, a[0] + "/d1_vacio.png", null)
			await _shot(s, cam, pos, pos + Vector3(1, -0.4, 0), true, a[0] + "/d2_vuelve.png", n)
			s.env.glow_enabled = false
			for q in 3: await get_tree().process_frame
			s.env.glow_enabled = true
			await _shot(s, cam, pos, pos + Vector3(1, -0.4, 0), true, a[0] + "/d3_glow_reiniciado.png", n)
			get_viewport().scaling_3d_scale *= 0.99
			await _shot(s, cam, pos, pos + Vector3(1, -0.4, 0), true, a[0] + "/d4_otro_tamano.png", n)
		n.free()
	get_tree().quit()
func _shot(s: WorldSky, cam: Camera3D, p: Vector3, t: Vector3, ins: bool, f: String, n: Interior = null) -> void:
	cam.look_at_from_position(p, t, Vector3.UP if absf((t - p).normalized().y) < 0.98 else Vector3.FORWARD)
	s.indoor = ins
	s.indoor_light = 1.0 if ins else 0.0
	s.refresh()
	if OS.has_environment('NOLUT'): s.env.adjustment_enabled = false
	if OS.has_environment('NOGLOW'): s.env.glow_enabled = false
	if n: n.animate(p, 0.3)
	if n and OS.has_environment('SINSONDA'):
		for q in n.find_children('*', 'ReflectionProbe', true, false): q.visible = false
	for q in int(OS.get_environment('CUADROS')) if OS.has_environment('CUADROS') else 9:
		s.follow(cam.global_transform, Vector3.ZERO, Vector3.ZERO)
		await get_tree().process_frame
		if OS.has_environment('CAZA'):
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var bad := []; var hot := 0
			for y in im.get_height():
				for x in im.get_width():
					var k := im.get_pixel(x, y)
					if k.r > 0.6: bad.append(Vector2i(x, y))
					elif k.g > 0.6: hot += 1
			if bad.size() > 0 or hot > 0: print('# cuadro ', q, ' malos ', bad.size(), ' ', bad.slice(0, 4), ' muy brillantes ', hot)
	get_viewport().get_texture().get_image().save_png(f)
	print('#', f.get_file(), ' flash ', s._flash, ' fog ', s.env.fog_density, ' amb ', s.env.ambient_light_energy, ' exp ', s.env.tonemap_exposure, ' glow ', s.env.glow_intensity, ' ', s.env.glow_bloom)
