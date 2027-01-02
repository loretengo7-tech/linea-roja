extends Node
## Guarda lo que el juego arma por codigo como escenas fijas, para verlas en el editor sin Play. -- carpeta [autos|personajes|aeropuerto|shibuya]
## Son una copia para mirar: cambiarlas no cambia el juego. Sin guiones; la luz y el cielo van en la escena.
var _malas := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var raiz := Node3D.new()
	raiz.name = "Vista_" + a[1]
	add_child(raiz)
	var we := WorldEnvironment.new()
	we.name = "Cielo"
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_SKY
	we.environment.sky = Sky.new()
	we.environment.sky.sky_material = ProceduralSkyMaterial.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-46, 28, 0)
	sol.light_energy = 1.5
	sol.shadow_enabled = true
	raiz.add_child(sol)
	match a[1]:
		"autos":
			var ids := VehicleRegistry.ids()
			for i in ids.size():
				var v := VehicleVisual.new()
				raiz.add_child(v)
				v.setup(VehicleRegistry.config(ids[i]))
				v.name = ids[i]
				v.rotation.y = PI
				v.position.x = (i - (ids.size() - 1) * 0.5) * 3.2
		"personajes":
			for i in 3:
				var id: String = ["prota_f", "prota_m", "akari"][i]
				var h := Human.create(StoryRun.look_of(id).duplicate(true) if id == "akari" else Gente.look(id))
				raiz.add_child(h)
				h.name = ["Ella", "El", "Akari"][i]
				h.play("idle")
				h.rotation.y = PI
				h.position.x = (i - 1) * 1.1
		"aeropuerto":
			Pais.ensure()
			var n := Aeropuerto.new()
			n.sitio = Aeropuerto.de("chitose")
			raiz.add_child(n)
			await n.armar()
			n.name = "Chitose"
			var m := Aeropuerto.marco(n.sitio)
			var caja := Node3D.new()
			caja.name = "Centrado"
			raiz.add_child(caja)
			caja.transform = m.affine_inverse()
			n.reparent(caja, false)
		"shibuya":
			CityPlan.ensure()
			Life.new_game(3, {"name": "Vista", "surname": "", "look": Look.default_look()}, "libre")
			Life.running = false
			var z := ShibZone.new()
			raiz.add_child(z)
			z.build(raiz, false)
			raiz.remove_child(z)
			var c := Node3D.new()
			c.name = "Centrado"
			raiz.add_child(c)
			c.add_child(z)
			c.position = -ShibuyaPlan.at(0, 0, 0)      # el cruce en el centro
			print("centro ", c.position)
			RenderingServer.global_shader_parameter_set("city_k", 1.0)
	for i in 30: await get_tree().process_frame
	_limpia(raiz, raiz)
	var p := PackedScene.new()
	print("empaca ", p.pack(raiz))
	var f := "%s/vista_%s.scn" % [a[0], a[1]]
	print("guarda ", ResourceSaver.save(p, f, ResourceSaver.FLAG_COMPRESS), " ", FileAccess.get_file_as_bytes(f).size() / 1000, " KB")
	print("nodos ", _cuenta(raiz))
	for d in ResourceLoader.get_dependencies(f): print("DEP ", d)
	print("sueltas ", _malas)
	get_tree().quit()


func _limpia(n: Node, raiz: Node) -> void:
	for h in n.get_children(true):
		if h is AudioStreamPlayer or h is AudioStreamPlayer3D or h is Timer or h is CollisionObject3D or h is SpringBoneSimulator3D or h is OccluderInstance3D:
			h.free()
			continue
		_limpia(h, raiz)
	if n.get_script(): n.set_script(null)
	if n is Node3D and n.get_child_count() == 0 and n.get_class() in ["Node3D", "SkeletonModifier3D", "BoneAttachment3D"] and n != raiz:
		n.free()
		return
	if n != raiz:
		n.scene_file_path = ""
		n.owner = raiz
	if n is GeometryInstance3D:
		var ms: Array = [n.material_override, n.material_overlay]
		if n is MeshInstance3D and n.mesh:
			for i in n.mesh.get_surface_count(): ms.append(n.get_active_material(i))
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
			for i in n.multimesh.mesh.get_surface_count(): ms.append(n.multimesh.mesh.surface_get_material(i))
		for m: Material in ms:
			if m is ShaderMaterial and m.shader:
				for u in m.shader.get_shader_uniform_list(): _mira(m.get_shader_parameter(u.name))
			elif m is BaseMaterial3D: _mira(m.albedo_texture)


func _mira(v: Variant) -> void:
	if v is Texture and (v.resource_path == "" or v.resource_path.contains("::")):
		var k: String = v.get_class() + " " + v.resource_path.get_slice("::", 0)
		_malas[k] = _malas.get(k, 0) + 1


func _cuenta(n: Node) -> int:
	var c := 1
	for h in n.get_children(true): c += _cuenta(h)
	return c
