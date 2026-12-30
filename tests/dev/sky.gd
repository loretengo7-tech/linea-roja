extends Node3D
## Capturas del cielo solo: -- carpeta "nombre,dias,hora,clima,x,z,giro,altura;..."   (x,z: donde se esta: cuanta luz de ciudad hay)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.path = "user://dev_sky.json"
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	CityGlow.build()
	var sk := WorldSky.new()
	add_child(sk)
	var c := Camera3D.new()
	c.fov = 66
	add_child(c)
	c.make_current()
	for q: String in a[1].split(";"):
		var p := q.split(",")
		sk.days = float(p[1]) + float(p[2]) / 24.0
		sk.spot = Vector3(float(p[4]), 0, float(p[5]))
		sk._px = 0.0
		sk.snap(float(p[2]), p[3])
		if p.size() > 8:
			sk.indoor = false
			sk._met = 0.0
			sk._met_t = -1.0
		c.rotation_degrees = Vector3(float(p[7]), float(p[6]), 0)
		if p.size() > 8 and p[8] == "luna":
			c.look_at(sk.moon_dir)
			c.fov = float(p[9])
		elif p.size() > 8 and p[8] == "galaxia":
			c.look_at(sk.galaxy_dir)
			c.fov = float(p[9])
		elif p.size() > 8 and p[8] == "via":
			c.look_at(WorldSky.star_turn(int(sk.days - 0.4), sk.hour).transposed() * (Vector3(0.8944, 0.0, -0.4472) * cos(0.24 * TAU) + Vector3(-0.0976, 0.9759, -0.1952) * sin(0.24 * TAU)))
			c.fov = float(p[9])
		else:
			c.fov = 66
		for i in 6:
			await get_tree().process_frame
		print("#%s fase %s %s luz %.2f" % [p[0], WorldSky.moon_name(sk.days), sk.moon_dir, sk.pollution])
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], p[0]])
	get_tree().quit()
