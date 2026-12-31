extends Node3D
## -- [carpeta]   Mide cuanto titilan las sombras: 1) camara quieta y el reloj corriendo, 2) camara que gira despacio, 3) camara que avanza.
## Numero = cambio de ida y vuelta entre cuadros seguidos en los pixeles (0 = quieto); el piso es liso: solo cuentan los bordes de las sombras.
var _s: WorldSky
var _cam: Camera3D
func _ready() -> void:
	SaveSystem.data.settings.quality = int(OS.get_environment("Q")) if OS.has_environment("Q") else 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	_s = WorldSky.new()
	add_child(_s)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(300, 300)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.6, 0.6)
	piso.material_override = m
	add_child(piso)
	for i in 26:
		var b := MeshInstance3D.new()
		var x := BoxMesh.new()
		x.size = Vector3(0.12, 5.0, 0.12) if i % 3 else Vector3(4, 7, 4)
		b.mesh = x
		b.material_override = m
		b.position = Vector3(-26 + (i % 7) * 8.5, x.size.y * 0.5, -8 - (i / 7) * 14.0)
		add_child(b)
	for i in 6:
		var t := MeshInstance3D.new()
		t.mesh = Models.tree("zelkova")[0]
		t.position = Vector3(-24 + i * 9.0, 0, -13 - (i % 3) * 13)
		add_child(t)
	_cam = Camera3D.new()
	_cam.fov = 60
	add_child(_cam)
	Viento.fuerza = 0.0
	RenderingServer.global_shader_parameter_set("viento", 0.0)
	_s.set_process(OS.get_environment("PRUEBA") == "")
	_s.snap(16.0, "clear")
	if OS.has_environment("VER"):      # VER="sesgo_normal,sesgo,alcance,corte;..." una foto con cada ajuste
		var k := 0
		for q: String in OS.get_environment("VER").split(";"):
			var v := q.split(",")
			_s.set_process(false)
			_s.snap(float(v[4]) if v.size() > 4 else 16.0, "clear")
			_s.sun.shadow_normal_bias = float(v[0]); _s.sun.shadow_bias = float(v[1])
			_s.sun.directional_shadow_max_distance = float(v[2]); _s.sun.directional_shadow_split_1 = float(v[3])
			if v.size() > 5: _s.sun.shadow_blur = float(v[5]); _s.sun.light_angular_distance = float(v[6])
			if v.size() > 7: RenderingServer.directional_soft_shadow_filter_set_quality(int(v[7]) as RenderingServer.ShadowQuality)
			_cam.look_at_from_position(Vector3(-6, 2.4, 2), Vector3(-9, 0, -14))
			for i in 4: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/ver%d.png" % k)
			k += 1
		get_tree().quit()
		return
	for modo in ["reloj", "giro", "paso"]:
		_s.hour = 16.0
		_pone(modo, 0)
		for i in 5: await RenderingServer.frame_post_draw
		var a: Image; var b: Image; var suma := 0.0; var n := 0
		for f in 26:
			_pone(modo, f)
			if modo == "reloj": _s.hour = 16.0 + f / 30.0 / 60.0
			match OS.get_environment("PRUEBA"):
				"sin": _s.sun.shadow_enabled = false
				"dura": _s.sun.light_angular_distance = 0.0; _s.sun.shadow_blur = 0.0
				"blur": _s.sun.light_angular_distance = 0.0
				"angulo5": _s.sun.light_angular_distance = 0.5
				"una": _s.sun.directional_shadow_blend_splits = false
			for i in 1: await RenderingServer.frame_post_draw
			var c := get_viewport().get_texture().get_image()
			c.convert(Image.FORMAT_L8)
			if a and b:
				suma += _vaiven(a, b, c); n += 1
			a = b; b = c
			if f == 12 and OS.get_cmdline_user_args().size(): get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/sombra_%s.png" % modo)
		print("SOMBRAS ", modo, " estilo ", Estilo.mundo, " look ", GraphicsSettings.look, " blur ", _s.sun.shadow_blur, " ang ", _s.sun.light_angular_distance, " %.4f" % (suma / n))
	get_tree().quit()

func _pone(modo: String, f: int) -> void:
	var p := Vector3(0, 1.7, 6) + (Vector3(0, 0, -f * 0.045) if modo == "paso" else Vector3.ZERO)
	_cam.look_at_from_position(p, p + Vector3(sin(f * 0.004 if modo == "giro" else 0.0), -0.12, -1.0))

## Diferencia segunda, por la mitad de abajo de la pantalla.
func _vaiven(a: Image, b: Image, c: Image) -> float:
	var x := a.get_data(); var y := b.get_data(); var z := c.get_data(); var t := 0; var n := x.size()
	for i in range(n / 2, n, 3): t += absi(x[i] - 2 * y[i] + z[i])
	return t * 3.0 / (n / 2)
