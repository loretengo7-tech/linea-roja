extends Node3D
## Vidrieras con fondo de verdad: arma por dentro un local de cada rubro (los mismos planos y muebles de los locales que se visitan), lo mira de frente
## sin perspectiva y guarda color y profundidad. tools/vitrinas.py los junta en assets/textures/vitrinas.webp y vitrinas_z.webp.
## Uso: ESTILO=mixto godot --path . --resolution 1536x678 res://tools/vitrinas.tscn -- <carpeta> [desde] [hasta]
const RUBROS := ["konbini:convenience", "chuka:ramen", "kissa:cafe", "flores:flores", "manga:anime", "farmacia:pharmacy", "basico:clothes", "izakaya:izakaya",
	"panaderia:cafe", "salon:barber", "cinta:sushi", "figuras:anime", "libros:discos", "zapatillas:clothes", "wagashi:cafe", "recuerdos:zakka",
	"soba:fastfood", "gacha:gacha", "mascotas:petshop", "camara:electronics", "matcha:cafe", "tempura:fastfood", "inmobiliaria:realty", "garras:arcade",
	"sake:cienyen", "manos:zakka", "curry:fastfood", "kimono:clothes", "taberna:izakaya", "helados:cafe", "depachika:supermarket", "okonomi:restaurant"]
const W := 6.8
const ALTO := 3.0
const FONDO := 5.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	SaveSystem.data.settings.quality = 2
	GraphicsSettings.adaptive = false
	GraphicsSettings.apply()
	CityPlan.ensure()
	ShibuyaPlan.ensure()
	var cielo := WorldSky.new()
	add_child(cielo)
	cielo.snap(12.5, "clear")
	cielo.indoor = true
	cielo.indoor_light = 1.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ALTO
	cam.near = 0.01
	cam.far = FONDO + 0.5
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.15 + ALTO * 0.5, 0.22), Vector3(0, 0.15 + ALTO * 0.5, 3.0))
	var liso := Environment.new()      # para la profundidad: sin curva de color ni brillo
	liso.background_mode = Environment.BG_COLOR
	liso.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	(q.mesh as QuadMesh).size = Vector2(20, 20)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type spatial; render_mode unshaded, depth_test_disabled, fog_disabled, shadows_disabled; uniform sampler2D prof : hint_depth_texture, filter_nearest; void fragment() { float d = texture(prof, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); ALBEDO = vec3(clamp(-v.z / v.w / 5.5, 0.0, 1.0)); ALPHA = 1.0; }"
	sm.render_priority = 127
	q.material_override = sm
	q.position = Vector3(0, 0, -0.05)
	q.visible = false
	cam.add_child(q)
	for i in range(int(a[1]) if a.size() > 1 else 0, int(a[2]) if a.size() > 2 else RUBROS.size()):
		var t := String(RUBROS[i]).split(":")
		var v := {"tema": t[0], "tipo": t[1], "nombre": "vitrina %d" % (i + 7), "jp": "", "color": "c8503a", "cel": 0, "x": 0.0, "y": 0.0, "z": 0.0, "ox": 0.0, "oz": -1.0, "w": W, "d": FONDO, "out": [0.0, -1.0], "zona": "shibuya"}
		var p := ShibShops.plan(v)
		var n := Interior.new()
		add_child(n)
		n.setup("vitrina", p, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)))
		n.furnish(Interior.to_records((p.base as Array).filter(func(f: Array) -> bool: return float(f[2]) > 0.1)))
		n.settle()
		var gente: Array = p.get("staff", []) + p.get("guests", [])
		for e: Array in gente:
			var es: bool = e in p.get("staff", [])
			var r := RandomNumberGenerator.new()
			r.seed = hash([i, e[0], e[1]])
			var h := Human.create(Look.random_look(r, e[3] if es else ""), true)
			n.add_child(h)
			h.position = Vector3(e[0], float(e[5]) if es and e.size() > 5 else float(e[4]) if not es and e.size() > 4 else 0.0, e[1])
			h.rotation_degrees.y = float(e[2]) + 180.0
			h.play(e[4] if es else e[3])
		n.animate(Vector3(0, 1.5, 1.0), 0.3)
		cam.environment = null
		q.visible = false
		for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v%02d.png" % [a[0], i])
		cam.environment = liso
		q.visible = true
		for k in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/z%02d.png" % [a[0], i])
		print("#", i, " ", t[0], " gente ", gente.size())
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
