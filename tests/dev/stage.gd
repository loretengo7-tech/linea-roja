extends Node3D
var cam := Camera3D.new()
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	if Estilo.anime:      # la luz de dia de WorldSky._a_lo_anime
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.tonemap_exposure = 1.16
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.70, 0.73, 0.98)
		e.ambient_light_energy = 0.80
		e.glow_intensity = 0.35
		e.glow_hdr_threshold = 1.1
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 25, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.945, 0.84)
	add_child(sun)
	var fl := MeshInstance3D.new()
	fl.mesh = PlaneMesh.new()
	fl.mesh.size = Vector2(200, 200)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.26, 0.28)
	fl.material_override = m
	add_child(fl)
	add_child(cam)
	await shot(a)
	await get_tree().create_timer(0.4).timeout
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
func shot(_a: PackedStringArray) -> void: pass
