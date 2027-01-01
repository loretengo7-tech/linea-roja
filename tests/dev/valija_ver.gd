extends Node3D
## Pasajeros con valija, de cerca: -- <salida.png>   Uno andando y uno parado de cada cuerpo, para ver que la mano agarre la manija. SOLO=3: el primero.
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GraphicsSettings.adaptive = false
	var f := ShibFolk.new()
	add_child(f)
	f.setup(ShibGraph.new())
	f.con_valijas()
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-42, 35, 0)
	add_child(luz)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.74)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.78, 0.82)
	add_child(we)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(40, 40)
	add_child(piso)
	var v0 := int(OS.get_environment("SOLO")) if OS.has_environment("SOLO") else 0
	var l: Array = [[v0, true], [v0, false], [v0 + 6, true], [v0 + 6, false]]
	f.folk.clear()
	for i in l.size():
		var o := ShibFolk.One.new()
		o.v = int(l[i][0]) % f._info.size()
		o.a = Vector3(-1.8 + i * 1.25, 0, 0)
		o.b = o.a
		o.walking = l[i][1]
		o.speed = 1.2
		o.seed = 0.11 + i * 0.13
		o.yaw = deg_to_rad(float(OS.get_environment("RUMBO")) if OS.has_environment("RUMBO") else 65.0)
		o.clip = 11 if o.walking else 12
		f.folk.append(o)
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	cam.look_at_from_position(Vector3(0.1, 1.3, 3.9), Vector3(0.1, 0.78, 0))
	f._rebuild(cam.position, -cam.basis.z)
	for i in 5: await get_tree().process_frame
	for m: ShaderMaterial in f._mats + [f._vmat]: m.set_shader_parameter("clock", 0.35)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
