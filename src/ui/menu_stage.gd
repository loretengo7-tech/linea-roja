class_name MenuStage
extends Node3D
## El mundo del menu: la noche roja. Akari sola en un muelle, el torii en el mar y las luces flotando en el agua.
## Hay una luz en el agua por cada episodio terminado, asi que el menu cambia a medida que avanza la historia.

const LUCES := 32
## [a donde camina (o null), hacia donde mira el cuerpo, gesto, cara, segundos, hacia donde van los ojos: 0 a vos, 1 al mar, 2 de frente]
const ACTOS := [[null, 0.95, "", "sereno", 4.5, 1], [null, 0.80, "", "dulce", 3.6, 0], [null, 0.62, "mira_muneca", "melancolia", 5.6, 2], [null, 0.70, "aprieta_manos", "dulce", 4.6, 0],
	[Vector3(0.42, 0, -4.1), 2.45, "", "sereno", 3.0, 1], [null, 2.60, "mira_cielo", "sereno", 5.0, 2], [Vector3(0.80, 0, -2.75), 0.75, "", "dulce", 2.2, 0], [null, 0.55, "se_inclina", "feliz", 4.0, 0], [null, 0.62, "saluda_dos", "feliz", 3.0, 0], [null, 0.85, "manos_atras", "dulce", 5.0, 0]]
const CIELO := """shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D noche : source_color, filter_linear, repeat_enable;
uniform sampler2D tarde : source_color, filter_linear, repeat_enable;
uniform vec3 luna;
uniform float roja = 1.0;
vec3 azul(vec3 c, float r) { float l = dot(c, vec3(0.50, 0.35, 0.15)); return mix(vec3(0.50, 0.78, 1.40) * l * 1.25, c, r); }
void sky() {
	vec3 d = EYEDIR; float v = pow(asin(clamp(d.y, 0.0, 1.0)) / 1.5707963, 0.7407); float u = 0.5 - atan(d.x, -d.z) / 6.2831853;      // la costura del angulo queda atras de la camara
	vec3 n = textureLod(noche, vec2(u * 1.6 + TIME * 0.00016, 1.0 - max(v, 0.004)), 0.0).rgb; float l = dot(n, vec3(0.3, 0.5, 0.2));
	vec3 t = textureLod(tarde, vec2(0.18 - u + TIME * 0.0001, 1.0 - max(v * 0.92, 0.004)), 0.0).rgb; float lt = dot(t, vec3(0.3, 0.5, 0.2));
	vec3 base = mix(vec3(0.42, 0.075, 0.115), vec3(0.052, 0.018, 0.075), smoothstep(0.0, 0.42, d.y));
	vec3 c = base + vec3(0.62, 0.20, 0.27) * smoothstep(0.40, 0.95, lt) * (1.0 - smoothstep(0.12, 0.42, d.y)) * 0.55 + vec3(0.95, 0.62, 0.70) * smoothstep(0.34, 0.8, l) * 0.55;
	float k = max(dot(d, normalize(luna)), 0.0); c += vec3(0.80, 0.10, 0.10) * (pow(k, 60.0) * 0.42 + pow(k, 9.0) * 0.16);
	COLOR = azul(c, roja);
}"""
const LUNA := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D n : repeat_enable, filter_linear;
varying vec3 v;
uniform float roja = 1.0;
vec3 azul(vec3 c, float r) { float l = dot(c, vec3(0.50, 0.35, 0.15)); return mix(vec3(0.50, 0.78, 1.40) * l * 1.25, c, r); }
void vertex() { v = normalize(VERTEX); }
void fragment() {
	float a = texture(n, v.xy * 0.20 + 0.31).r; float b = texture(n, v.xy * 0.46 + 0.1).r; float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float h = smoothstep(0.47, 0.53, a) * 0.40 + smoothstep(0.56, 0.62, b) * 0.20;
	vec3 c = mix(vec3(1.0, 0.115, 0.095), vec3(0.72, 0.022, 0.055), h) * (0.80 + 0.34 * f);
	ALBEDO = mix(vec3(0.93, 0.95, 1.0) * mix(1.0, 0.80, h) * (0.88 + 0.16 * f), c, roja);
}"""
const MAR := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D n : repeat_enable, filter_linear_mipmap;
uniform vec3 luna;
varying vec3 w;
uniform float roja = 1.0;
vec3 azul(vec3 c, float r) { float l = dot(c, vec3(0.50, 0.35, 0.15)); return mix(vec3(0.50, 0.78, 1.40) * l * 1.25, c, r); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 e = w - CAMERA_POSITION_WORLD; float r = length(e.xz); vec3 d = e / max(length(e), 0.001);
	vec2 p = w.xz * vec2(0.020, 0.055); float a = texture(n, p + TIME * vec2(0.006, 0.011)).r; float b = texture(n, p * 2.3 - TIME * vec2(0.009, 0.007)).r; float o = a * 0.6 + b * 0.4;
	vec3 c = mix(vec3(0.040, 0.016, 0.060), vec3(0.30, 0.055, 0.095), smoothstep(6.0, 420.0, r));
	c += vec3(0.05, 0.018, 0.045) * smoothstep(0.52, 0.56, o);
	float ang = atan(d.x, -d.z) - atan(luna.x, -luna.z); float an = 0.115 + 0.10 * exp(-r * 0.02);      // camino de luz de la luna
	float cam = 1.0 - smoothstep(an * 0.55, an * 1.5, abs(ang) + (o - 0.5) * 0.35);
	c += vec3(1.0, 0.16, 0.12) * cam * (0.20 + 0.80 * smoothstep(0.50, 0.55, o)) * mix(0.55, 0.9, smoothstep(10.0, 260.0, r));
	ALBEDO = azul(c, roja);
}"""
const COSTA := """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
uniform vec3 col = vec3(0.13, 0.03, 0.09);
uniform float luces = 1.0;
uniform float roja = 1.0;
vec3 azul(vec3 c, float r) { float l = dot(c, vec3(0.50, 0.35, 0.15)); return mix(vec3(0.50, 0.78, 1.40) * l * 1.25, c, r); }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec3 c = mix(col * 1.5, col, UV.y); c = azul(c, roja); vec2 g = vec2(UV.x * 520.0, UV.y * 30.0); vec2 i = floor(g); float k = h(i); vec2 f = fract(g) - 0.5;
	float on = step(0.86 + 0.13 * smoothstep(0.05, 0.55, UV.y), k) * step(UV.y, 0.62) * luces; float tit = 0.75 + 0.25 * sin(TIME * (0.6 + k * 2.0) + k * 50.0);
	c += mix(vec3(1.0, 0.55, 0.22), vec3(1.0, 0.82, 0.55), h(i + 7.0)) * on * smoothstep(0.42, 0.10, length(f)) * tit;
	ALBEDO = c;
}"""
const FAROL := """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float flota = 1.0;
uniform float apaga = 0.0;      // se apagan de a uno
varying float y; varying float k; varying vec3 l; varying vec3 nl;
void vertex() { k = INSTANCE_CUSTOM.x; y = VERTEX.y; l = VERTEX; nl = NORMAL; vec3 o = vec3(sin(TIME * 0.05 + k * 40.0) * 0.5, sin(TIME * 0.9 + k * 30.0) * 0.018, cos(TIME * 0.04 + k * 23.0) * 0.4) * flota; VERTEX += o; }
void fragment() {
	float t = 0.93 + 0.07 * sin(TIME * (3.0 + k * 3.0) + k * 90.0); vec3 p = mix(vec3(1.0, 0.86, 0.56), vec3(0.98, 0.42, 0.13), smoothstep(0.02, 0.40, y)) * t;
	float u = abs(nl.x) > 0.5 ? l.z : l.x; float marco = max(step(0.152, abs(u)), step(0.395, y)); float cruz = step(abs(abs(u) - 0.052), 0.004) + step(abs(y - 0.215), 0.004);
	ALBEDO = y < 0.03 ? vec3(0.16, 0.06, 0.05) : abs(nl.y) > 0.5 ? vec3(1.0, 0.80, 0.50) : mix(p * (abs(nl.x) > 0.5 ? 0.90 : 1.0), vec3(0.40, 0.11, 0.06), clamp(marco + cruz * 0.45, 0.0, 1.0));
	ALBEDO *= mix(vec3(0.16, 0.10, 0.17), vec3(1.0), smoothstep(apaga - 0.06, apaga, k + 0.0001));
}"""
const HALO := """shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
uniform vec2 tam = vec2(1.6, 1.6);
uniform float alto = 0.2;
uniform float reflejo = 0.0;
uniform float apaga = 0.0;
uniform float corte = 2.0;
uniform float flota = 1.0;
uniform vec3 color = vec3(1.0, 0.45, 0.16);
varying float k;
void vertex() {
	k = INSTANCE_CUSTOM.x; vec3 o = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 0.05 + k * 40.0) * 0.5, sin(TIME * 0.9 + k * 30.0) * 0.018 * (1.0 - reflejo), cos(TIME * 0.04 + k * 23.0) * 0.4) * flota + vec3(0.0, alto, 0.0);
	vec4 c = VIEW_MATRIX * vec4(o, 1.0); c.xy += VERTEX.xy * tam; POSITION = PROJECTION_MATRIX * c;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float t = 0.9 + 0.1 * sin(TIME * (3.0 + k * 3.0) + k * 90.0);
	if (reflejo > 0.5) { q.x += sin(UV.y * 26.0 - TIME * 2.6 + k * 20.0) * 0.22 * UV.y; ALBEDO = color * smoothstep(0.55, 0.0, abs(q.x)) * (1.0 - UV.y) * (0.55 + 0.45 * step(0.35, fract(UV.y * 7.0 - TIME * 0.5 + k))) * 0.62 * t; }
	else { float d = max(1.0 - length(q), 0.0) * smoothstep(corte, corte - 0.55, q.y); ALBEDO = color * (d * d * 0.42 + pow(d, 6.0) * 0.5) * t; }
	ALBEDO *= smoothstep(apaga - 0.06, apaga, k + 0.0001);
}"""

var cam: Camera3D
var akari: Human
var luces := 6                  ## cuantas flotan
var parado := false             ## quieta, para las fotos
const EJE := 0.86      ## desde donde se mira: la luna, el torii y Akari en una sola linea
var _luna := Vector3(0.115, 0.138, -1.0)
var _mano: Node3D
var _t := 0.0
var _acto := -1
var _hasta := 0.0
var _mira := Vector2.ZERO
var _antes := []
var _va: Variant = null
var _giro := 0.0
var _gira := 0.0
var _paso := 0.0
var _mats: Array[ShaderMaterial] = []      ## los que cambian con la luna y los que se apagan (src/ui/apertura.gd)


## 1 = la noche roja; 0 = la noche de siempre, con la luna blanca.
var _contra: DirectionalLight3D      ## la luz de la luna: blanca hasta que se pone roja
func roja(k: float) -> void:
	if _contra: _contra.light_color = Color(0.70, 0.79, 1.0).lerp(Color(1.0, 0.30, 0.26), k)
	for m in _mats: m.set_shader_parameter("roja", k)


## Cuantas luces del agua ya se apagaron, de 0 a 1.
func apagar(k: float) -> void:
	for m in _mats: m.set_shader_parameter("apaga", k)


func _ready() -> void:
	var sky := Sky.new()
	var sm := _tinte(CIELO)
	sm.set_shader_parameter("noche", load("res://assets/estilo/cielo_noche.webp"))
	sm.set_shader_parameter("tarde", load("res://assets/estilo/cielo_tarde.webp"))
	sm.set_shader_parameter("luna", _luna)
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.42, 0.78)
	env.ambient_light_energy = 0.70
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = GraphicsSettings.bloom_enabled()
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# la luna por detras y un poco de farol por delante
	for l: Array in [[Vector3(0.62, 0.42, -1.0), Color(1.0, 0.30, 0.26), 1.5], [Vector3(-1.0, 0.55, 0.42), Color(1.0, 0.90, 0.80), 1.25]]:
		var dl := DirectionalLight3D.new()
		dl.light_color = l[1]
		dl.light_energy = l[2]
		add_child(dl)
		if _contra == null: _contra = dl
		dl.look_at_from_position(l[0] * 10.0, Vector3.ZERO)
	cam = Camera3D.new()
	cam.fov = 32.0
	cam.far = 1500.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	_ruido_()
	_lejos()
	_muelle()
	_flotan()
	_petalos()
	_akari()
	_camara(0.0)


## En el menu hay un solo personaje: alcanza para dibujar a resolucion completa y con los bordes bien suavizados.
func _enter_tree() -> void:
	var v := get_viewport()
	_antes = [v.scaling_3d_scale, v.msaa_3d, v.scaling_3d_mode, v.screen_space_aa]
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_4X
	if cam:
		cam.current = true


func _exit_tree() -> void:
	var v := get_viewport()
	v.scaling_3d_scale = _antes[0]
	v.msaa_3d = _antes[1]
	v.scaling_3d_mode = _antes[2]
	v.screen_space_aa = _antes[3]


func _tinte(code: String) -> ShaderMaterial:
	var m := _mat(code)
	_mats.append(m)
	return m


static func _mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


static var _nt: ImageTexture
func _ruido_() -> void:
	if _nt:
		return
	var n := FastNoiseLite.new()
	n.frequency = 0.022
	n.fractal_octaves = 4
	var im := n.get_seamless_image(256, 256)
	im.generate_mipmaps()
	_nt = ImageTexture.create_from_image(im)


func _pon(m: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func _lejos() -> void:
	var s := SphereMesh.new()
	s.radius = 138.0
	s.height = 276.0
	s.radial_segments = 72
	s.rings = 36
	var lm := _tinte(LUNA)
	lm.set_shader_parameter("n", _nt)
	_pon(s, lm, _luna.normalized() * 1100.0)
	var p := PlaneMesh.new()
	p.size = Vector2(2600, 1300)
	var mm := _tinte(MAR)
	mm.set_shader_parameter("n", _nt)
	mm.set_shader_parameter("luna", _luna)
	_pon(p, mm, Vector3(0, -0.55, -640))
	# dos filas de cerros con pueblos encendidos
	var n := FastNoiseLite.new()
	n.fractal_octaves = 5
	for q: Array in [[1000.0, 58.0, 0.0034, 3, Color(0.215, 0.045, 0.100), 0.35], [820.0, 30.0, 0.0052, 9, Color(0.105, 0.026, 0.075), 1.0]]:
		n.seed = q[3]
		n.frequency = q[2]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 161:
			var x: float = lerpf(-900.0, 900.0, i / 160.0)
			var h: float = maxf(2.0, q[1] * (0.42 + n.get_noise_1d(x) * 1.5) * (0.55 + 0.65 * smoothstep(60.0, 420.0, absf(x - 150.0))))
			if q[3] == 3:      # el Fuji, a la izquierda
				h = maxf(h, 118.0 * exp(-absf(x + 225.0) / 118.0) - 6.0 + 3.0 * n.get_noise_1d(x * 6.0))
			h = lerpf(1.0, h, smoothstep(900.0, 640.0, absf(x)))      # la punta baja hasta el agua, no termina en un corte
			for v in 2:
				st.set_uv(Vector2(i / 160.0, v * h / 60.0))
				st.add_vertex(Vector3(x, -1.0 + v * h, -q[0]))
		var cm := _tinte(COSTA)
		cm.set_shader_parameter("col", Vector3(q[4].r, q[4].g, q[4].b))
		cm.set_shader_parameter("luces", q[5])
		_pon(st.commit(), cm)
	# el gran torii, de frente y justo en la linea de la luna: la enmarca entre las dos patas
	_torii(Vector3(EJE + _luna.x * 260.0, -0.6, -260.0), -atan(_luna.x), 6.9)


static func _plano(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _tubo(a: Vector3, b: Vector3, r0: float, r1: float, m: Material, n := 12) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = a.distance_to(b)
	c.radial_segments = n
	c.rings = 1
	var i := _pon(c, m, (a + b) * 0.5)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	i.basis = Basis(x, y, x.cross(y))


func _caja(at: Vector3, s: Vector3, m: Material, rz := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = s
	_pon(b, m, at).rotation.z = rz


## El gran torii, con las cuatro patas de apoyo y el techo que se curva en las puntas.
func _torii(o: Vector3, giro: float, esc := 1.0) -> void:
	var r := _plano(Color(0.40, 0.030, 0.050))
	var n := _plano(Color(0.13, 0.020, 0.045))
	var g := Node3D.new()
	add_child(g)
	var antes := get_child_count()
	for s: float in [-1.0, 1.0]:
		_tubo(Vector3(5.9 * s, -3, 0), Vector3(5.2 * s, 12.8, 0), 0.95, 0.72, r, 14)
		for f: float in [-1.0, 1.0]:
			_tubo(Vector3(5.8 * s, -3, 3.6 * f), Vector3(5.6 * s, 7.4, 3.3 * f), 0.42, 0.36, r, 10)
		for q: float in [2.6, 6.2]:
			_caja(Vector3(5.65 * s, q, 0), Vector3(0.36, 0.5, 8.0), r)
	_caja(Vector3(0, 9.8, 0), Vector3(14.4, 0.95, 0.7), r)
	_caja(Vector3(0, 11.4, 0), Vector3(1.5, 2.3, 0.6), n)
	var f := func(x: float) -> float: return 13.1 + 1.0 * pow(absf(x) / 9.6, 2.2)
	for i in 12:
		var x0 := -9.6 + i * 1.6
		var a := atan2(f.call(x0 + 1.6) - f.call(x0), 1.6)
		var y: float = (f.call(x0) + f.call(x0 + 1.6)) * 0.5
		_caja(Vector3(x0 + 0.8, y, 0), Vector3(1.72, 0.95, 0.9), r, a)
		_caja(Vector3(x0 + 0.8, y + 0.72, 0), Vector3(1.72, 0.55, 1.7), n, a)
	while get_child_count() > antes:
		get_child(antes).reparent(g, false)
	g.position = o
	g.rotation.y = giro
	g.scale = Vector3.ONE * esc


func _muelle() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.17, 0.20)
	m.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new()
	b.size = Vector3(3.1, 0.07, 0.205)
	mm.mesh = b
	mm.instance_count = 34
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 34:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.008, 0.008)), Vector3(1.35 + rng.randf_range(-0.05, 0.05), -0.035 + rng.randf_range(-0.006, 0.006), 0.4 - i * 0.218)))
		var k := rng.randf_range(0.78, 1.12)
		mm.set_instance_color(i, Color(k, k * 0.98, k))
	m.vertex_color_use_as_albedo = true
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	add_child(mi)
	var palo := StandardMaterial3D.new()
	palo.albedo_color = Color(0.22, 0.12, 0.15)
	for z: float in [-5.0, -6.9]:
		for x: float in [-0.12, 2.82]:
			_tubo(Vector3(x, -1.4, z), Vector3(x, 0.42, z), 0.085, 0.080, palo, 10)
	# farol de piedra
	var pie := StandardMaterial3D.new()
	pie.albedo_color = Color(0.42, 0.36, 0.42)
	var lugar := Vector3(2.68, 0.0, -5.85)      # a un costado, sin tapar el torii
	var o := Vector3.ZERO
	var g := Node3D.new()
	add_child(g)
	var antes := get_child_count()
	_caja(o + Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.62), pie)
	_tubo(o + Vector3(0, 0.2, 0), o + Vector3(0, 0.98, 0), 0.15, 0.12, pie, 10)
	_caja(o + Vector3(0, 1.05, 0), Vector3(0.52, 0.14, 0.52), pie)
	_caja(o + Vector3(0, 1.29, 0), Vector3(0.33, 0.34, 0.33), _plano(Color(1.0, 0.80, 0.48)))
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			_caja(o + Vector3(0.165 * s, 1.29, 0.165 * f), Vector3(0.05, 0.36, 0.05), pie)
	_tubo(o + Vector3(0, 1.46, 0), o + Vector3(0, 1.74, 0), 0.50, 0.10, pie, 6)
	_tubo(o + Vector3(0, 1.74, 0), o + Vector3(0, 1.88, 0), 0.06, 0.03, pie, 8)
	while get_child_count() > antes:
		get_child(antes).reparent(g, false)
	g.position = lugar
	g.scale = Vector3.ONE * 0.80
	o = lugar
	_halos([Transform3D(Basis.IDENTITY, o + Vector3(0, 0.83, 0.2))], Vector2(1.5, 1.5), 0.2, 0.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.32)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = o + Vector3(-0.3, 1.15, 0.7)
	add_child(l)


func _halos(xf: Array, tam: Vector2, alto: float, reflejo: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0, -0.5 if reflejo > 0.5 else 0.0, 0)
	mm.mesh = q
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.6180339, 1.0), 0, 0))
	var mt := _tinte(HALO)
	mt.set_shader_parameter("tam", tam)
	mt.set_shader_parameter("alto", alto)
	mt.set_shader_parameter("reflejo", reflejo)
	mt.set_shader_parameter("flota", 0.0 if xf.size() == 1 else 1.0)      # el de piedra no se mueve
	mt.set_shader_parameter("corte", 2.0 if xf.size() == 1 else 2.0 * alto / tam.y)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mt
	mi.custom_aabb = AABB(Vector3(-200, -10, -300), Vector3(400, 40, 320))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Las luces: faroles de papel en el agua, uno por episodio, siempre alguno.
func _flotan() -> void:
	var xf: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in luces:
		var z := -7.0 - pow((i + 0.5) / LUCES, 1.35) * 62.0
		var lado := rng.randf_range(-0.52, 0.10) if i % 4 else rng.randf_range(0.36, 0.52)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)), Vector3(lado * -z, -0.55, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var b := BoxMesh.new()
	b.size = Vector3(0.34, 0.42, 0.34)
	var st := SurfaceTool.new()
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.21, 0)))
	var am := ArrayMesh.new()
	var ar := st.commit_to_arrays()
	var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]      # la caja trae las seis caras en una sola hoja
	for i in uv.size():
		uv[i] = Vector2(fposmod(uv[i].x * 3.0, 1.0001), fposmod(uv[i].y * 2.0, 1.0001))
	ar[Mesh.ARRAY_TEX_UV] = uv
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	mm.mesh = am
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.6180339, 1.0), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _tinte(FAROL)
	add_child(mi)
	_halos(xf, Vector2(2.3, 2.3), 0.22, 0.0)
	_halos(xf, Vector2(0.62, 1.7), 0.02, 1.0)


func _petalos() -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.046, 0.034)
	p.mesh = q
	p.material_override = _mat("""shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() { vec2 q = UV * 2.0 - 1.0; float a = 1.0 - length(vec2(q.x, q.y * (1.35 + 0.5 * q.x))); float m = step(0.0, a) * step(q.x, 0.86 - 0.5 * step(abs(q.y), 0.12)); if (m < 0.5) discard; ALBEDO = mix(vec3(1.0, 0.70, 0.74), vec3(0.95, 0.36, 0.46), q.x * 0.5 + 0.5); }""")
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(6.0, 2.0, 3.6)
	p.position = Vector3(2.6, 1.7, -6.4)
	p.direction = Vector3(-1.0, -0.16, 0.12)
	p.spread = 14.0
	p.gravity = Vector3(-0.03, -0.03, 0.0)
	p.initial_velocity_min = 0.28
	p.initial_velocity_max = 0.62
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -70.0
	p.angular_velocity_max = 90.0
	add_child(p)


func _akari() -> void:
	akari = Human.create(StoryRun.look_of("akari").duplicate(true), true)
	add_child(akari)
	akari.position = Vector3(0.80, 0.0, -2.75)
	akari.rotation.y = PI - 0.95
	_giro = akari.rotation.y
	Rostro.en(akari).poner("sereno", 1.0, 0.01)
	Cuerpo.en(akari).fuerza = 1.0
	var v := Vuelo.en(akari)
	v.fuerza = 1.6
	v.viento = Vector3(-2.1, 0.12, 0.5)      # del mar, como los petalos
	for a: Array in ACTOS:
		if a[2] != "":
			akari.knows(a[2])
	akari.play("idle", 1.0, 0.0)
	_mano = akari.skeleton.find_child("Hilo", true, false)      # la pulsera
	if _mano == null: _mano = akari.attach("Bip01 L Hand")


## Donde esta la muneca en la pantalla: de ahi sale el hilo que ata el menu.
func muneca() -> Vector2:
	return cam.unproject_position(_mano.global_position) if _mano and _mano.is_inside_tree() else Vector2.ZERO


func _camara(dt: float) -> void:
	var g := Vector2.ZERO
	var s := get_viewport().get_visible_rect().size
	if DisplayServer.is_touchscreen_available():
		var v := Input.get_gravity()      # inclinar el telefono mueve apenas el cuadro
		g = Vector2(clampf(v.x / 9.8, -0.5, 0.5), 0.0) if v != Vector3.ZERO else g
	else:
		g = (get_viewport().get_mouse_position() / s - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_mira = _mira.lerp(g, 1.0 - exp(-dt * 2.0))
	cam.position = Vector3(_mira.x * 0.16 + sin(_t * 0.17) * 0.035, 1.18 - _mira.y * 0.07 + sin(_t * 0.23) * 0.012, 0.0)
	cam.look_at(Vector3(_mira.x * 0.05, 1.14, -3.6))


func _process(dt: float) -> void:
	_t += dt
	_camara(dt)
	if akari == null:
		return
	_camina(dt)
	if parado or _t < _hasta:
		return
	_acto = (_acto + 1) % ACTOS.size()
	_empieza(ACTOS[_acto])


func _empieza(a: Array) -> void:
	_va = a[0]
	_giro = PI - float(a[1])
	_hasta = _t + (1e9 if _va != null else float(a[4]))
	var r := Rostro.en(akari)
	r.poner(a[3], 0.9, 0.8)
	r.mira = [cam, Vector3(-9.0, 3.5, -60.0), null][a[5]]
	Cuerpo.en(akari).poner(a[3])
	if _va == null:
		akari.play(a[2] if a[2] != "" else "idle", 1.0, 0.6)


## Camina despacio hasta el lugar del acto y recien ahi hace el gesto; el cuerpo gira siempre de a poco.
func _camina(dt: float) -> void:
	var meta := _giro
	if _va != null:
		var d: Vector3 = _va - akari.position
		_paso = lerpf(_paso, clampf(d.length() * 1.6, 0.34, 0.74), 1.0 - exp(-dt * 3.0))
		if d.length() < 0.05:
			_va = null
			var a: Array = ACTOS[_acto]
			_hasta = _t + float(a[4])
			akari.play(a[2] if a[2] != "" else "idle", 1.0, 0.6)
		else:
			meta = atan2(-d.x, -d.z)
			var frente := -akari.global_basis.z
			akari.position += frente * _paso * dt * maxf(0.0, frente.dot(d.normalized()))
			akari.locomote(_paso)
	else:
		_paso = 0.0
	var falta := angle_difference(akari.rotation.y, meta)
	_gira = lerpf(_gira, clampf(falta * 2.4, -1.7, 1.7), 1.0 - exp(-dt * 6.0))
	akari.rotation.y += _gira * dt
