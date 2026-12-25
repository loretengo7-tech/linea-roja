extends Node3D
## Hoja de los objetos japoneses (tools/objetos_japon.py). Uso: xvfb-run godot ... res://tests/dev/objetos.tscn -- salida.png [id...]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Estilo.anime = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fc4ee")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	add_child(sun)
	var ids := a.slice(1) if a.size() > 1 else PackedStringArray(Models.japon_ids())
	for i in ids.size():
		var n := MeshInstance3D.new()
		n.mesh = Models.japon(ids[i])
		var b := n.mesh.get_aabb()
		var k := 2.4 / maxf(b.size.x, maxf(b.size.y, b.size.z))
		n.scale = Vector3.ONE * k
		n.position = Vector3((i % 5) * 3.0, -(i / 5) * 3.2, 0)
		n.rotation.y = -0.35
		add_child(n)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 13.0
	c.position = Vector3(6, -3.6, 20)
	add_child(c)
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
