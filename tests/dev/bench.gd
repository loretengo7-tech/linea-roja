extends Node
## Banco de medidas de los dos mapas: dibujo, triangulos, sombras, memoria y tiempo de la placa (por software) en los mismos puntos y calidades.
## godot --path . res://tests/dev/bench.tscn -- <niveles, ej 0,2> <hora> <clima> [ciudad|shibuya|todo] [partes]
const VIEWS := {
	"cruce": [5996, -4, 40], "center": [5938, -62, 60], "dogen": [5850, 52, 70], "r246": [5905, 290, -70], "meiji": [6120, 60, 20], "alto": [0, 0, 0],
	"c_nucleo": [6, -88, 90], "c_oeste": [-300, -103, -90], "c_centro": [106, 6, 0], "c_playa": [-300, 380, 180], "c_este": [506, 106, 45]}
var w: OpenWorld


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://bench_%d.json" % OS.get_process_id()
	SaveSystem.data = SaveSystem.DEFAULTS.duplicate(true)
	SaveSystem.data.settings.dynamic_resolution = false
	SaveSystem.data.settings.quality = int(a[0].get_slice(",", 0))
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	Life.dir = "user://bench_"
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "libre")
	Life.s.minutes = float(a[1]) * 60.0
	Life.s.weather = a[2]
	get_viewport().disable_3d = true
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	var rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var which := a[3] if a.size() > 3 else "todo"
	for k: String in VIEWS:
		var city := k.begins_with("c_")
		if OS.has_environment("VISTAS") and not k in OS.get_environment("VISTAS").split(","): continue
		if k == "alto" or (which == "ciudad" and not city) or (which == "shibuya" and city):
			continue
		var v: Array = VIEWS[k]
		get_viewport().disable_3d = true
		var p := Vector3(v[0], 0.3, v[1])
		if not city: p = ShibuyaPlan.at(p.x - 6000.0, p.z, 0.2)      # las vistas estan anotadas en metros del barrio + 6000
		w.teleport(p, deg_to_rad(v[2]))
		w.cam.yaw = deg_to_rad(v[2])
		w.cam.pitch = deg_to_rad(-2.0)
		await get_tree().create_timer(1.6).timeout
		for l: String in a[0].split(","):
			SaveSystem.set_setting("quality", int(l))
			await get_tree().create_timer(0.4).timeout
			get_viewport().disable_3d = false
			var base := await _measure(rid)
			printerr("BANCO %-9s nivel %s  %s" % [k, l, _txt(base)])
			if OS.has_environment("PENUMBRA"):      # sombra con penumbra variable contra filtro parejo, en el mismo cuadro
				for g: float in [0.0, 0.5, 0.0, 0.5]:
					w.sky.sun.light_angular_distance = g
					await get_tree().create_timer(0.3).timeout
					printerr("  penumbra %.1f  %s" % [g, _txt(await _measure(rid))])
					get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [OS.get_environment("PENUMBRA"), k, l, int(g * 10)])
			if a.size() > 4 and w.shib and not city:
				await _parts(rid, base)
			elif a.size() > 4:
				await _groups(rid, base, {"moblaje": [w.sectors.field], "gente": [w.crowd], "transito": [w.traffic], "ciudad": [w.city], "afueras": [w.outskirts]})
				var sueltos := {}      # el resto del mundo, pieza por pieza
				for n: Node in w.city.get_children() + w.outskirts.get_children() + w.get_children():
					if n is GeometryInstance3D or n is Node3D and n.get_child_count() and not n in [w.city, w.outskirts, w.crowd, w.traffic]: sueltos[String(n.name)] = [n]
				await _groups(rid, base, sueltos)
			get_viewport().disable_3d = true
	printerr("MEMORIA video %d MB texturas %d buferes %d, ram %d" % [_mb(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _mb(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), _mb(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), OS.get_static_memory_usage() >> 20])
	if OS.has_environment("TEXTURAS_LISTA"): _loaded("res://")
	Life.delete_game(0)
	get_tree().quit()


static func _mb(i: int) -> int: return RenderingServer.get_rendering_info(i) >> 20


func _measure(rid: RID) -> Array:
	w.process_mode = Node.PROCESS_MODE_DISABLED
	var r := await _frames(rid)
	w.process_mode = Node.PROCESS_MODE_INHERIT
	return r


func _frames(rid: RID) -> Array:
	for i in 2: await get_tree().process_frame
	var best := INF
	for i in 3:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	var vis := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var sh := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var dc := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var pr := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	return [best, RenderingServer.viewport_get_render_info(rid, vis, dc), RenderingServer.viewport_get_render_info(rid, vis, pr), RenderingServer.viewport_get_render_info(rid, sh, dc), RenderingServer.viewport_get_render_info(rid, sh, pr), RenderingServer.viewport_get_measured_render_time_cpu(rid)]


func _txt(m: Array) -> String: return "placa %5.0f ms  tandas %4d  tri %7d  | sombra tandas %4d tri %7d | cpu dibujo %.2f" % m


func _groups(rid: RID, base: Array, g: Dictionary) -> void:
	for k: String in g:
		var on: Array = []
		for n: Variant in g[k]:
			if n is Node3D and n.visible:
				on.append(n)
				n.visible = false
		var m := await _measure(rid)
		for n: Node3D in on: n.visible = true
		printerr("    sin %-10s ahorra placa %5.0f ms  tandas %4d  tri %7d | sombra tandas %4d tri %7d" % [k, base[0] - m[0], base[1] - m[1], base[2] - m[2], base[3] - m[3], base[4] - m[4]])


func _parts(rid: RID, base: Array) -> void:
	var g := {"edificios": [], "lejos": [], "carteles": [], "suelo": [], "sombras": [], "moblaje": [w.shib.street], "gente": [w.shib.folk], "transito": [w.shib.traffic], "vecinos": [w.shib.crowd], "varios": []}
	for n in w.shib.map.get_children():
		if n is MeshInstance3D:
			var s := String(n.name)
			g["sombras" if s.ends_with("_sombra") else {"edif": "edificios", "lejos": "lejos", "cartel": "carteles", "suelo": "suelo", "campo": "suelo"}[s.get_slice("_", 0)]].append(n)
	for n in w.shib.get_children():
		if n is MultiMeshInstance3D or n is MeshInstance3D: g.varios.append(n)
	await _groups(rid, base, g)


## Que texturas del proyecto quedaron en memoria (TEXTURAS_LISTA=1): sirve para comparar versiones.
func _loaded(dir: String) -> void:
	for f in DirAccess.get_directories_at(dir):
		if not f.begins_with("."): _loaded(dir.path_join(f))
	for f in DirAccess.get_files_at(dir):
		var p := dir.path_join(f)
		if f.get_extension() in ["png", "webp", "jpg", "jpeg", "exr", "hdr", "svg", "res", "tres", "ctex"] and ResourceLoader.has_cached(p):
			var t := load(p) as Texture2D
			if t:
				var im := t.get_image()
				printerr("TEX %7d KB %dx%d %s" % [im.get_data_size() >> 10 if im else 0, t.get_width(), t.get_height(), p])
