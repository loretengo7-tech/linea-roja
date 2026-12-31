extends Node
## Lo que se hizo para que rinda mejor no puede esconder ni cambiar nada: paredes que tapan, locales y viviendas por cuadros y aviso de poca memoria.
## godot --headless --path . res://tests/rinde_test.tscn
var bien := 0
var mal := 0


## El GPS recorta la ruta que ya tiene en lugar de buscarla de nuevo.
func _ruta() -> void:
	var r := PackedVector3Array()
	for i in 40: r.append(Vector3(i * 20.0, 0, 0 if i < 20 else (i - 20) * 5.0))
	var q := OpenWorld.recorta(r, Vector3(130, 0, 3))
	t("la ruta empieza donde se esta y sigue igual", q[0] == Vector3(130, 0, 3) and q[1].is_equal_approx(Vector3(130, 0, 0)) and q[2] == r[7] and q[-1] == r[-1])
	t("fuera del camino se busca otra", OpenWorld.recorta(r, Vector3(130, 0, 30)).is_empty())
	var v := r
	var p := Vector3.ZERO
	for i in 120:
		p = Vector3(minf(i * 3.0, 380.0), 0, sin(i * 0.3) * 4.0)
		v = OpenWorld.recorta(v, p)
	t("andando se va acortando %d %.0f" % [v.size(), StreetGraph.length(v) - StreetGraph.length(r)], v.size() < 26 and absf(StreetGraph.length(v) - StreetGraph.length(r) + 357.0) < 14.0)


func t(q: String, ok: bool) -> void:
	bien += int(ok)
	mal += int(not ok)
	print("  %s %s" % ["bien" if ok else "MAL ", q])


func _ready() -> void:
	_ruta()
	ShibuyaPlan.ensure()
	CityPlan.ensure()
	var sin := []
	var viejas := []
	var tapadas := []
	for id: String in ShibuyaPlan.wards:
		if not ResourceLoader.exists("res://assets/%s/mallas.res" % id):
			continue
		if not ResourceLoader.exists(Oclusores.archivo(id)):
			sin.append(id)
			continue
		var w: Ward = ShibuyaPlan.wards[id]
		var parts: Dictionary = load("res://assets/%s/mallas.res" % id).parts.duplicate()
		for f: String in ["despejado", "rayas"]:
			if ResourceLoader.exists("res://assets/%s/%s.res" % [id, f]):
				parts.merge(load("res://assets/%s/%s.res" % [id, f]).parts, true)
		var pk := ShibPack.new()
		pk.parts = parts
		var o := Oclusores.de(id, pk)
		if o.get_child_count() != load(Oclusores.archivo(id)).parts.size():
			viejas.append(id)
		var tm: Array = []
		for n: OccluderInstance3D in o.get_children():
			var c := PackedVector3Array()
			var v: PackedVector3Array = n.occluder.get_vertices()
			for i in n.occluder.get_indices(): c.append(v[i])
			var m := TriangleMesh.new()
			m.create_from_faces(c)
			tm.append([m, AABB(v[0], Vector3.ZERO) if v.size() else AABB()])
		for q: Dictionary in CityPlan.venues.values():      # de la vereda al mostrador no puede haber pared
			if q.get("zone", "") != id: continue
			var a: Vector3 = q.out + Vector3.UP * 1.3 - w.origin
			var b := Vector3(q.center.x - w.origin.x, a.y, q.center.z - w.origin.z)
			for m: Array in tm:
				if m[0].intersect_segment(a, b): tapadas.append(q.id); break
		o.free()
	t("todos los barrios tienen sus paredes %s" % [sin], sin.is_empty())
	t("y son las de sus edificios de ahora (si no, correr tools/oclusores.gd) %s" % [viejas], viejas.is_empty())
	t("ninguna cierra la puerta de un local %s" % [tapadas], tapadas.is_empty())
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var igual := true
	var vs: Array = CityPlan.venues.values()
	var ps: Array = CityPlan.properties.values()
	for i in 60:
		var p: Vector3 = (vs if i & 1 else ps)[rng.randi() % (vs.size() if i & 1 else ps.size())]["out" if i & 1 else "origin"] + Vector3(rng.randf_range(-90, 90), 0, rng.randf_range(-90, 90))
		for r: float in [3.0, 42.0, 80.0, 300.0]:
			var l := vs.filter(func(v: Dictionary) -> bool: return Vector2(v.out.x - p.x, v.out.z - p.z).length() <= r).map(func(v: Dictionary) -> String: return v.id)
			var h := ps.filter(func(v: Dictionary) -> bool: return Vector2(v.origin.x - p.x, v.origin.z - p.z).length() <= r).map(func(v: Dictionary) -> String: return v.id)
			var l2 := CityPlan.locales_cerca(p, r).map(func(v: Dictionary) -> String: return v.id)
			var h2 := CityPlan.viviendas_cerca(p, r).map(func(v: Dictionary) -> String: return v.id)
			for q: Array in [l, h, l2, h2]: q.sort()
			igual = igual and l == l2 and h == h2
	t("los locales y viviendas cercanos son los mismos que recorriendo todos", igual)
	var lejos := 0.0
	for v: Dictionary in ps:
		if v.kind == "house": lejos = maxf(lejos, v.origin.distance_to(v.entry))
	t("la entrada de cada casa queda al alcance de la búsqueda (%.0f m)" % lejos, lejos < 50.0)
	SaveSystem.path = "user://test_rinde.json"
	GraphicsSettings.adaptive = false
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.apply()
	var antes := GraphicsSettings.scale
	var aviso := [0]
	GraphicsSettings.poca_memoria.connect(func() -> void: aviso[0] += 1)
	GraphicsSettings.notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
	GraphicsSettings.notification(MainLoop.NOTIFICATION_OS_MEMORY_WARNING)
	await get_tree().process_frame
	await get_tree().process_frame
	t("con el aviso de poca memoria se achica la imagen y se avisa una sola vez", aviso[0] == 1 and GraphicsSettings.scale < antes and GraphicsSettings.profile.shadow_size <= 1024)
	GraphicsSettings.apply()
	t("y no se vuelve a agrandar en la misma sesión", GraphicsSettings.scale < antes and GraphicsSettings.profile.shadow_size <= 1024)
	t("sin cambiar de nivel", GraphicsSettings.level == 2)
	print("RESULTADO rinde: %d bien, %d mal" % [bien, mal])
	get_tree().quit(1 if mal else 0)
