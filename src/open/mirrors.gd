class_name Mirrors
extends Node3D
## Espejos de verdad: el mas cercano que se esta mirando refleja la habitacion y a los personajes.
## Una sola camara, puesta donde esta el ojo reflejado y recortada justo al marco del vidrio: nunca hay mas de uno prendido.

const GLASS := ["mirror", "mirror_full", "sink_bath", "vanity", "vanity_oak", "vanity_double", "console_entry", "ph_espejo", "jp_espejo_salon", "jp_probador"]
const FAR := 7.5
const BODY := 1 << 19            ## capa del cuerpo propio en primera persona: solo lo ve el espejo
static var _cut := {}            ## mueble -> {mesh, c, n, up, w, h}

var world: Node3D
var now := {}                    ## espejo prendido: {id, xf}
var _vp: SubViewport
var _cam: Camera3D
var _glass: MeshInstance3D
var _m := ShaderMaterial.new()
var _env := Environment.new()
var _t := 0.0
var _n := 0
var _on := 0.0
var _mine := false


func setup(w: Node3D) -> void:
	world = w
	process_priority = 30        # despues de la camara
	_m.shader = preload("res://shaders/espejo.gdshader")
	_glass = MeshInstance3D.new()
	_glass.material_override = _m
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.visible = false
	add_child(_glass)


## Recorta el vidrio del modelo del mueble: el plano que mira al frente con mas superficie.
static func glass(id: String) -> Dictionary:
	if _cut.has(id):
		return _cut[id]
	var g := {}
	for s: Array in Models.furn_data(id):
		if s[0] != "chrome" and not id.begins_with("ph_"):
			continue
		var v: PackedVector3Array = s[1]
		var ix: PackedInt32Array = s[5]
		for t in range(0, ix.size(), 3):
			var tri := [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]]
			var c: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
			var ar := c.length() * 0.5
			var n := c.normalized()
			if ar < 0.0004 or n.z < 0.7:
				continue
			var k := "%s %.2f" % [n.snappedf(0.05), n.dot(tri[0])]
			if not g.has(k):
				g[k] = {"a": 0.0, "n": n, "d": n.dot(tri[0]), "t": []}
			g[k].a += ar
			g[k].t.append(tri)
	var best := {}
	for k: String in g:
		if g[k].a > 0.2 and (best.is_empty() or g[k].d > best.d):
			best = g[k]
	if best.is_empty():
		_cut[id] = {}
		return {}
	var n: Vector3 = best.n
	var up := (Vector3.UP - n * n.y).normalized()
	var r := up.cross(n)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for tri: Array in best.t:
		for p: Vector3 in tri:
			var q := Vector2(p.dot(r), p.dot(up))
			lo = lo.min(q)
			hi = hi.max(q)
	var size := hi - lo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in best.t:
		for p: Vector3 in tri:
			var q := (Vector2(p.dot(r), p.dot(up)) - lo) / size
			st.set_normal(n)
			st.set_uv(Vector2(1.0 - q.x, 1.0 - q.y))      # la camara reflejada ve el marco del otro lado: va dada vuelta
			st.add_vertex(p + n * 0.004)
	var mid := (lo + hi) * 0.5
	_cut[id] = {"mesh": st.commit(), "c": r * mid.x + up * mid.y + n * float(best.d), "n": n, "up": up, "w": size.x, "h": size.y}
	return _cut[id]


func _process(dt: float) -> void:
	if world == null or not GraphicsSettings.mirrors():
		_off()
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		_pick()
	if now.is_empty():
		_on = 0.0
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not _aim(cam.get_camera_transform().origin):
		return
	_on = minf(_on + dt * 5.0, 1.0)
	_m.set_shader_parameter("on", _on)
	_n += 1
	if _n % (1 if GraphicsSettings.level >= 2 else 2) == 0:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _off() -> void:
	if now.is_empty() and _vp == null:
		return
	now = {}
	_glass.visible = false
	_body(false)
	if _vp:
		_vp.queue_free()
		_vp = null


## El mas cercano de los que miran hacia la camara y entran en pantalla.
func _pick() -> void:
	var it: Interior = world.insides.current()
	var cam := get_viewport().get_camera_3d()
	var best := {}
	var top := FAR
	if it and cam and not it.editing:
		var e := cam.global_position
		for f: Dictionary in it.records:
			if not f.id in GLASS:
				continue
			var x := it.global_transform * Interior.xf_of(f)
			if x.origin.distance_squared_to(e) > 81.0:
				continue
			var g := glass(f.id)
			if g.is_empty():
				continue
			var c: Vector3 = x * (g.c as Vector3)
			var n: Vector3 = (x.basis * (g.n as Vector3)).normalized()
			var d := c.distance_to(e)
			if d < top and (e - c).dot(n) > 0.05 and (cam.is_position_in_frustum(c) or cam.is_position_in_frustum(c + Vector3.UP * 0.5 * float(g.h)) or cam.is_position_in_frustum(c - Vector3.UP * 0.5 * float(g.h))):
				top = d
				best = {"id": f.id, "xf": x, "key": "%s %s" % [f.id, x.origin]}
	if best.is_empty():
		_off()
		return
	if now.get("key", "") != best.key:
		_on = 0.0
	now = best
	_open()
	var g := glass(now.id)
	_glass.mesh = g.mesh
	_glass.global_transform = now.xf
	_glass.visible = true
	_body(world.walker.first_person)
	var h: int = [224, 320, 512, 768][clampi(GraphicsSettings.level, 0, 3)]
	var sc: Vector3 = (now.xf as Transform3D).basis.get_scale()
	var w := float(g.w) * sc.x
	var tall := float(g.h) * sc.y
	var s := Vector2i(roundi(h * w / tall), h) if tall > w else Vector2i(h, roundi(h * tall / w))
	if _vp.size != s:
		_vp.size = s


func _open() -> void:
	if _vp:
		return
	_vp = SubViewport.new()
	_vp.use_hdr_2d = true            # sin corregir: la correccion de color la hace la pantalla una sola vez
	_vp.positional_shadow_atlas_size = 0
	_vp.msaa_3d = Viewport.MSAA_2X if GraphicsSettings.level > 0 else Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.mesh_lod_threshold = 2.0
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.cull_mask = 0xFFFFF
	_vp.add_child(_cam)
	var e := get_world_3d().environment
	_env = e.duplicate() if e else Environment.new()
	_env.glow_enabled = false
	_env.adjustment_enabled = false
	_env.volumetric_fog_enabled = false
	_env.ssao_enabled = false
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.tonemap_exposure = 1.0
	_cam.environment = _env
	_m.set_shader_parameter("view", _vp.get_texture())


func _aim(eye: Vector3) -> bool:
	var g := glass(now.id)
	var x: Transform3D = now.xf
	var c: Vector3 = x * (g.c as Vector3)
	var n: Vector3 = (x.basis * (g.n as Vector3)).normalized()
	var up: Vector3 = (x.basis * (g.up as Vector3)).normalized()
	var sc := x.basis.get_scale()
	var d := (eye - c).dot(n)
	if d < 0.03:
		return false
	var at := eye - n * 2.0 * d
	var b := Basis(up.cross(-n), up, -n)      # mira hacia la habitacion
	_cam.global_transform = Transform3D(b, at)
	var o := c - at
	var near := d + 0.012
	var k := near / d
	_cam.set_frustum(float(g.h) * sc.y * k, Vector2(o.dot(b.x), o.dot(b.y)) * k, near, d + 26.0)
	return true


## En primera persona el cuerpo no se ve, pero en el espejo si.
func _body(on: bool) -> void:
	if on == _mine:
		return
	_mine = on
	var w: Walker = world.walker
	w.mirrored = on
	if on:
		for m: GeometryInstance3D in w.human.find_children("*", "GeometryInstance3D", true, false):
			m.set_meta("capa", m.layers)
			m.layers = BODY
	else:
		for m: GeometryInstance3D in w.human.find_children("*", "GeometryInstance3D", true, false):
			if m.has_meta("capa"):
				m.layers = m.get_meta("capa")
				m.remove_meta("capa")
