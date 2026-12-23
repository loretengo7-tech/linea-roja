class_name TrackMaterials
extends RefCounted
## Crea y guarda los materiales compartidos por los circuitos (assets/materials). Compartirlos permite el batching.

const TEX := "res://assets/textures/"
const DIR := "res://assets/materials/"

const GROUND := {
	"coastal": ["meadow", Color(0.66, 0.74, 0.86), "gravel", Color(1.05, 0.98, 0.88), Color(1.0, 0.93, 0.84), 0.12],
	"mountain": ["forest", Color(0.62, 0.55, 0.42), "grass", Color(0.62, 0.74, 0.66), Color(0.78, 0.78, 0.78), 0.0],
	"desert": ["sand", Color(1.55, 1.12, 0.78), "gravel", Color(1.35, 0.95, 0.70), Color(1.25, 0.72, 0.48), 0.8],
	"raceway": ["grass", Color(0.60, 0.72, 0.62), "meadow", Color(0.58, 0.68, 0.72), Color(0.9, 0.88, 0.84), 0.0],
	"city": ["gravel", Color(0.4, 0.4, 0.4), "gravel", Color(0.35, 0.35, 0.36), Color(0.5, 0.5, 0.5), 0.0],
}


static func _tex(n: String) -> Texture2D:
	return load(TEX + n + ".png")


static func _shader(name: String, shader: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return _save(name, m)


static func _save(name: String, m: Material) -> Material:
	var p := DIR + name + ".tres"
	ResourceSaver.save(m, p)
	m.take_over_path(p)
	return m


static func _std(name: String, fn: Callable) -> Material:
	var m := StandardMaterial3D.new()
	fn.call(m)
	return _save(name, m)


static func make(theme: String, j: Dictionary) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d := {}
	var tint: Color = {"coastal": Color(1.25, 1.24, 1.22), "mountain": Color(1.12, 1.13, 1.15), "desert": Color(1.45, 1.34, 1.22), "raceway": Color(1.15, 1.16, 1.18), "city": Color(0.95, 0.96, 1.0)}[theme]
	d.road = _shader("road_" + j.id, "road", {"albedo_tex": _tex("asphalt_albedo"), "nh_tex": _tex("asphalt_nh"), "noise_tex": _tex("noise"), "tint": tint, "line_style": int(j.style), "lamp_spacing": float(j.lamp)})
	d.road.render_priority = -20
	_save("road_" + j.id, d.road)
	var g: Array = GROUND[theme]
	d.ground = _shader("ground_" + theme, "ground", {"a_tex": _tex(g[0] + "_albedo"), "a_nr": _tex(g[0] + "_nr"), "b_tex": _tex(g[2] + "_albedo"), "rock_tex": _tex("rock_albedo"), "rock_nr": _tex("rock_nr"), "noise_tex": _tex("noise"), "a_tint": g[1], "b_tint": g[3], "rock_tint": g[4], "strata": g[5]})
	d.curb = _shader("curb", "curb", {"albedo_tex": _tex("asphalt_albedo"), "noise_tex": _tex("noise")})
	var con := {"albedo_tex": _tex("concrete_albedo"), "nr_tex": _tex("concrete_nr")}
	var lit := con.merged({"lamp_spacing": float(j.lamp)})
	d.concrete = _shader("concrete_city" if theme == "city" else "concrete", "concrete", lit)
	d.sidewalk = _shader("sidewalk", "concrete", lit.merged({"tint": Color(0.8, 0.8, 0.82), "scale": 0.5}))
	d.tunnel = _shader("tunnel", "tunnel", con)
	d.facade = _shader("facade", "facade", {"concrete_tex": _tex("concrete_albedo"), "noise_tex": _tex("noise"), "shop_tex": load("res://assets/textures/vidrieras.webp"), "ads_tex": _tex("ads")})
	d.water = _shader("water", "water", {"n_tex": _tex("water_normal"), "noise_tex": _tex("noise")})
	d.crowd = _shader("crowd", "crowd", {})
	d.rail = _std("rail", func(m: StandardMaterial3D) -> void:
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.72, 0.74, 0.76)
		m.metallic = 0.75
		m.roughness = 0.42
		m.cull_mode = BaseMaterial3D.CULL_DISABLED)
	d.strip = _std("tunnel_strip", func(m: StandardMaterial3D) -> void:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.86, 0.66) * 5.0)
	d.lamp_head = _std("lamp_head", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.8, 0.8, 0.8)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.76, 0.5)
		m.emission_energy_multiplier = 0.0)
	d.boards = _std("boards", func(m: StandardMaterial3D) -> void:
		m.albedo_texture = _tex("boards")
		m.roughness = 0.55
		m.emission_enabled = true
		m.emission_texture = _tex("boards")
		m.emission_energy_multiplier = 0.0)
	d.signs = _std("signs", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.1, 0.1, 0.1)
		m.albedo_texture = _tex("signs")
		m.roughness = 0.3
		m.emission_enabled = true
		m.emission_texture = _tex("signs")
		m.emission_energy_multiplier = 3.2)
	d.paint = _std("track_paint", func(m: StandardMaterial3D) -> void:
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.6
		m.render_priority = -10
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA)
	d.tyre = _std("tyre_wall", func(m: StandardMaterial3D) -> void:
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.85)
	d.post = _std("post", func(m: StandardMaterial3D) -> void:
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.55)
	d.glass = _std("pit_glass", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.02, 0.03, 0.035)
		m.roughness = 0.06
		m.metallic_specular = 0.9
		m.metallic = 0.3)
	d.rock = _std("rock_" + theme, func(m: StandardMaterial3D) -> void:
		m.albedo_texture = _tex("rock_albedo")
		m.albedo_color = Color(g[4]) * 0.95
		m.normal_enabled = true
		m.normal_texture = _tex("rock_nr")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.45
		m.roughness = 0.92)
	d.bark = _std("bark", func(m: StandardMaterial3D) -> void:
		m.albedo_texture = _tex("bark_albedo")
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.95)
	for k: String in ["pine", "broad", "palm", "grass", "dry"]:
		var tn: Color = {"pine": Color(1.0, 1.0, 1.0), "broad": Color(1.1, 1.05, 0.9), "palm": Color(1.15, 1.1, 0.85), "grass": Color(1.0, 1.0, 0.9), "dry": Color(1.1, 1.0, 0.85)}[k]
		d["leaf_" + k] = _shader("leaf_" + k, "foliage", {"tex": _tex("leaf_" + k), "tint": tn, "sway": 0.25 if k in ["grass", "dry"] else 0.12})
	for k: String in ["pine_a", "pine_b", "broad_a", "broad_b", "palm_a", "bush_a"]:
		d["imp_" + k] = _shader("imp_" + k, "foliage", {"tex": _tex("imp_" + k), "tint": Color(1.12, 1.1, 1.0), "sway": 0.0, "cut": 0.45})
	return d
