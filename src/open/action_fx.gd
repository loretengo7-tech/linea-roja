class_name ActionFx
extends Node3D
## Efectos cortos de choques, armas y poderes: chispas, humo, destellos, trazos y ondas. Todo sale de grupos fijos que se turnan,
## armados durante la carga: en medio de la accion no se crea nada.

var _spark: Array[CPUParticles3D] = []
var _smoke: Array[CPUParticles3D] = []
var _star: Array[CPUParticles3D] = []
var _beams: Array = []           ## [MeshInstance3D, material, tiempo, duracion]
var _rings: Array = []
var _is := 0
var _im := 0
var _ie := 0
var _ib := 0
var _ir := 0
var _arcs: Array = []
var _ia := 0
var _orbs: Array = []            ## bolas de energia y escudos
var _flash: OmniLight3D
var _flash_t := 0.0


static func _mat(tex: Texture2D, add: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	return m


func _burst(tex: Texture2D, add: bool, amount: int, size: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _mat(tex, add)
	p.mesh = q
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.96
	p.amount = amount
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 85.0
	p.angle_max = 360.0
	p.layers = 4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.1, 0.55, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.4), Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	add_child(p)
	return p


func _ready() -> void:
	var low: bool = GraphicsSettings.level == 0
	for i in 5:
		var p := _burst(preload("res://assets/textures/glow.png"), true, 8 if low else 14, 0.10, 0.42)
		p.gravity = Vector3(0, -9, 0)
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 6.5
		_spark.append(p)
	for i in 5:
		var p := _burst(preload("res://assets/textures/smoke.png"), false, 6 if low else 10, 0.8, 1.3)
		p.gravity = Vector3(0, 0.9, 0)
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.4
		p.spread = 60.0
		var c := Curve.new()
		c.add_point(Vector2(0, 0.35))
		c.add_point(Vector2(1, 1.3))
		p.scale_amount_curve = c
		_smoke.append(p)
	for i in 6:
		var p := _burst(preload("res://assets/textures/brillo.webp"), true, 10 if low else 18, 0.22, 0.7)
		p.gravity = Vector3(0, 0.6, 0)
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 4.0
		p.spread = 180.0
		_star.append(p)
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 8
	tube.rings = 0
	tube.cap_top = false
	tube.cap_bottom = false
	for i in 10:
		_beams.append(_shape(tube))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 5
	for i in 6:
		_rings.append(_shape(ring))
	var cut := _crescent()
	for i in 4:
		var a := _shape(cut)
		a[1].vertex_color_use_as_albedo = true
		_arcs.append(a)
	for i in 6:
		_orbs.append(_orb())
	_flash = OmniLight3D.new()
	_flash.omni_range = 9.0
	_flash.light_energy = 0.0
	_flash.visible = false
	add_child(_flash)


func _shape(mesh: Mesh) -> Array:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.layers = 4
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	return [mi, m, 0.0, 1.0, {}]


## Medialuna acostada que mira a -Z, de radio 1: el rastro de un tajo.
static func _crescent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 20
	for i in N:
		for q: Array in [[i, 0], [i + 1, 0], [i, 1], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var k := float(q[0]) / N
			var a := lerpf(-1.35, 1.35, k)
			var w := sin(k * PI) * 0.34 * smoothstep(0.0, 0.6, k + 0.15)
			var r := 1.0 - w * float(q[1])
			st.set_color(Color(1, 1, 1, (1.0 if q[1] == 0 else 0.0) * smoothstep(0.0, 0.5, k)))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(sin(a) * r, 0, -cos(a) * r))
	return st.commit()


func _orb() -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 12
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/orb.gdshader")
	var o := MeshInstance3D.new()
	o.mesh = s
	o.material_override = m
	o.layers = 4
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	o.visible = false
	add_child(o)
	return o


## Presta una esfera de energia (`core` 1 maciza, 0 solo el borde). Se devuelve escondiendola.
func orb(c: Color, core: float) -> MeshInstance3D:
	for o: MeshInstance3D in _orbs:
		if not o.visible:
			o.material_override.set_shader_parameter("color", c)
			o.material_override.set_shader_parameter("core", core)
			o.visible = true
			return o
	return null


## Rastro de un tajo: `fw` hacia donde va, `tilt` inclinacion.
func arc(at: Vector3, fw: Vector3, r: float, c := Color(0.85, 0.95, 1.0), life := 0.16, tilt := 0.0) -> void:
	var e: Array = _arcs[_ia]
	_ia = (_ia + 1) % _arcs.size()
	var z := -fw.normalized()
	var x := Vector3.UP.cross(z).normalized()
	e[0].global_transform = Transform3D(Basis(x, z.cross(x), z) * Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(r * signf(tilt + 0.001), 1, r)), at)
	e[1].albedo_color = c
	e[0].visible = true
	e[2] = life
	e[3] = life
	e[4] = {"c": c}


func sparks(at: Vector3, k := 1.0, c := Color(1.0, 0.72, 0.30)) -> void:
	var p := _spark[_is]
	_is = (_is + 1) % _spark.size()
	p.global_position = at
	p.color = c * 1.6
	p.scale_amount_min = 0.6 * k
	p.scale_amount_max = 1.3 * k
	p.restart()


func smoke(at: Vector3, k := 1.0, c := Color(0.42, 0.42, 0.45, 0.75)) -> void:
	var p := _smoke[_im]
	_im = (_im + 1) % _smoke.size()
	p.global_position = at
	p.color = c
	p.scale_amount_min = 0.7 * k
	p.scale_amount_max = 1.5 * k
	p.restart()


func stars(at: Vector3, k := 1.0, c := Color(0.75, 0.9, 1.0)) -> void:
	var p := _star[_ie]
	_ie = (_ie + 1) % _star.size()
	p.global_position = at
	p.color = c * 1.4
	p.scale_amount_min = 0.5 * k
	p.scale_amount_max = 1.5 * k
	p.restart()


## Trazo recto entre dos puntos que se afina hasta apagarse.
func beam(a: Vector3, b: Vector3, width := 0.03, c := Color(1.0, 0.9, 0.6), life := 0.09) -> void:
	var e: Array = _beams[_ib]
	_ib = (_ib + 1) % _beams.size()
	var d := b - a
	if d.length() < 0.05:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	e[0].global_transform = Transform3D(Basis(x * width, d, x.cross(y) * width), (a + b) * 0.5)
	e[1].albedo_color = c
	e[0].visible = true
	e[2] = life
	e[3] = life
	e[4] = {"c": c}


## Onda que se abre: `up` es el eje (parada para un impacto, acostada para el piso).
func ring(at: Vector3, r: float, c := Color(0.7, 0.9, 1.0), life := 0.45, up := Vector3.UP) -> void:
	var e: Array = _rings[_ir]
	_ir = (_ir + 1) % _rings.size()
	var q := Quaternion(Vector3.UP, up.normalized()) if absf(up.normalized().dot(Vector3.UP)) < 0.999 else Quaternion()
	e[0].global_transform = Transform3D(Basis(q).scaled(Vector3.ONE * 0.05), at)
	e[1].albedo_color = c
	e[0].visible = true
	e[2] = life
	e[3] = life
	e[4] = {"c": c, "r": r, "q": q}


func flash(at: Vector3, c := Color(1.0, 0.85, 0.6), power := 3.0) -> void:
	_flash.global_position = at
	_flash.light_color = c
	_flash.light_energy = power * (0.2 if SaveSystem.setting("menos_destellos") else 1.0)
	_flash.visible = true
	_flash_t = 0.12


func _process(dt: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= dt
		_flash.light_energy = maxf(0.0, _flash.light_energy - dt * 30.0)
		if _flash_t <= 0.0:
			_flash.visible = false
	for e: Array in _beams + _arcs:
		if e[0].visible:
			e[2] -= dt
			var k := clampf(e[2] / e[3], 0.0, 1.0)
			e[1].albedo_color = Color(e[4].c, k)
			e[0].visible = k > 0.0
	for e: Array in _rings:
		if e[0].visible:
			e[2] -= dt
			var k := clampf(e[2] / e[3], 0.0, 1.0)
			var r: float = lerpf(e[4].r, 0.05, k * k)
			e[0].basis = Basis(e[4].q).scaled(Vector3(r, maxf(r * 0.35, 0.02), r))
			e[1].albedo_color = Color(e[4].c, k * 0.9)
			e[0].visible = k > 0.0
