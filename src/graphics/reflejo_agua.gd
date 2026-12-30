class_name ReflejoAgua
extends Node3D
## Reflejo plano: una segunda camara, espejada en el agua mas cercana, dibuja la orilla, los arboles y el cielo para water.gdshader.
## Dibuja el mundo dos veces: solo en Ultra, con «Espejos que reflejan» y con agua adelante.

const CAPA := 1 << 17                 ## la del agua: la camara reflejada esta debajo y no tiene que verla
const DEF := 0.5                      ## definicion respecto de la pantalla

var env: Environment                  ## el del mundo
var agua: ShaderMaterial
var nivel := NAN                      ## altura del agua que se refleja; NAN = nada
var _vp: SubViewport
var _cam: Camera3D
var _t := 0.0
var _k := 0.0


func _init() -> void:
	name = "ReflejoAgua"
	process_priority = 40


func _exit_tree() -> void:
	_off()


static func toca() -> bool:
	return GraphicsSettings.look >= 3 and GraphicsSettings.level >= 3 and not Estilo.mundo and GraphicsSettings.mirrors()


## Altura del agua que se ve adelante, o NAN.
static func buscar(xf: Transform3D) -> float:
	var f := Vector2(-xf.basis.z.x, -xf.basis.z.z).normalized()
	for d: float in [4.0, 12.0, 28.0, 60.0, 120.0]:
		for a: float in [0.0, -0.45, 0.45]:
			var p := Vector2(xf.origin.x, xf.origin.z) + f.rotated(a) * d
			if Pais.hay_agua(p.x, p.y):
				var y := Pais.nivel(p.x, p.y)
				if xf.origin.y > y + 0.15 and xf.origin.y < y + 90.0:
					return y
	return NAN


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or env == null or agua == null or not toca():
		_off()
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		var n := buscar(cam.global_transform)
		for e: Node3D in get_tree().get_nodes_in_group("espejo_agua"):      # estanques de los sitios
			var d := e.global_position - cam.global_position
			if d.length() < 45.0 and d.y < -0.15 and d.dot(-cam.global_basis.z) > 0.0:
				n = e.global_position.y
		if is_nan(n):
			_off()
			return
		if n != nivel:
			nivel = n
			_k = 0.0
		_abrir()
		_luz()
	if _vp == null:
		return
	apuntar(cam)
	_k = minf(_k + dt * 2.0, 1.0)
	agua.set_shader_parameter("plano_k", _k)


func apuntar(cam: Camera3D) -> void:
	var s := Vector2i((Vector2(get_window().size) * DEF).max(Vector2(64, 64)))
	if _vp.size != s:
		_vp.size = s
	var x := cam.get_camera_transform()
	var e := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	_cam.global_transform = Transform3D(Basis(e.call(x.basis.x), -e.call(x.basis.y), e.call(x.basis.z)), Vector3(x.origin.x, 2.0 * nivel - x.origin.y, x.origin.z))
	_cam.fov = cam.fov
	_cam.near = cam.near
	_cam.far = minf(cam.far, 5000.0)


func _abrir() -> void:
	if _vp:
		return
	_vp = SubViewport.new()
	_vp.use_hdr_2d = true
	_vp.positional_shadow_atlas_size = 0
	_vp.mesh_lod_threshold = 4.0
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam = Camera3D.new()
	_cam.cull_mask = 0xFFFFF & ~CAPA & ~4      # sin agua, lluvia ni nieve
	_vp.add_child(_cam)
	add_child(_vp)
	agua.set_shader_parameter("plano", _vp.get_texture())


## El cielo y la niebla del momento, sin la correccion de color: esa la hace la pantalla una sola vez.
func _luz() -> void:
	var v := env.duplicate() as Environment
	v.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	v.tonemap_exposure = 1.0
	v.adjustment_enabled = false
	v.glow_enabled = false
	_cam.environment = v
	agua.set_shader_parameter("plano_y", nivel)
	RenderingServer.global_shader_parameter_set("espejo_y", nivel)


func _off() -> void:
	if _vp == null:
		return
	_vp.queue_free()
	_vp = null
	_cam = null
	nivel = NAN
	_t = 0.25
	RenderingServer.global_shader_parameter_set("espejo_y", -100000.0)
	agua.set_shader_parameter("plano_k", 0.0)
	agua.set_shader_parameter("plano", null)
