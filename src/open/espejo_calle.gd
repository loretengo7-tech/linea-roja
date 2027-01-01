class_name EspejoCalle
extends Node3D
## Los espejos redondos de las esquinas muestran la calle de verdad: el mas cercano que se esta mirando, uno solo por vez y con la opcion
## "Espejos que reflejan". Son convexos: se ve mucha calle, mas chica. De lejos, o con la opcion apagada, queda el reflejo pintado.

const LEJOS := 13.0
const DISCO := Vector3(0, 2.72, 0.24)                    ## centro del espejo en la pieza (tools/barrio_piezas.py)
const RADIO := 0.354
const CAMPO := 92.0
const CAPA := 1 << 16            ## la del vidrio: la camara de adentro no lo ve
static var _malla: ArrayMesh

var ahora := Transform3D()       ## poste del espejo prendido
var prendido := false
var _vp: SubViewport
var _cam: Camera3D
var _vidrio: MeshInstance3D
var _m := ShaderMaterial.new()
var _t := 0.0
var _n := 0
var _on := 0.0
var _dibujado := -1          ## cuadro en que se pidio la primera imagen de este espejo


func _ready() -> void:
	name = "EspejoCalle"
	process_priority = 31        # despues de la camara
	_m.shader = preload("res://shaders/espejo_calle.gdshader")
	_vidrio = MeshInstance3D.new()
	_vidrio.mesh = disco()
	_vidrio.material_override = _m
	_vidrio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vidrio.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_vidrio.visible = false
	_vidrio.layers = CAPA
	add_child(_vidrio)


static func normal() -> Vector3: return Vector3(0, -0.16, 1.0).normalized()


static func disco() -> ArrayMesh:
	if _malla: return _malla
	var e := normal()
	var w := e.cross(Vector3.RIGHT)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for a: float in [-1.0, TAU * (i + 1) / 28.0, TAU * i / 28.0]:
			var q := Vector2.ZERO if a < 0.0 else Vector2(cos(a), sin(a))
			st.set_normal(e)
			st.set_uv(q)
			st.add_vertex(DISCO + e * 0.0225 + (Vector3.RIGHT * q.x + w * q.y) * RADIO)
	_malla = st.commit()
	return _malla


func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		_elegir()
	if not prendido: return
	_n += 1
	if _dibujado >= 0 and Engine.get_frames_drawn() > _dibujado + 1:      # recien con una imagen hecha: antes la textura trae basura de la placa, o la del espejo anterior
		_on = minf(_on + dt * 4.0, 1.0)
		_m.set_shader_parameter("on", _on)
	if _n % int([6, 4, 3, 2][clampi(GraphicsSettings.level, 0, 3)]) == 0:
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		_apuntar(cam.get_camera_transform().origin)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		if _dibujado < 0: _dibujado = Engine.get_frames_drawn()


func _elegir() -> void:
	var cam := get_viewport().get_camera_3d()
	var mejor := LEJOS
	var x := Transform3D()
	if cam and GraphicsSettings.mirrors() and not get_viewport().disable_3d:
		var ojo := cam.global_position
		for s: Node in get_tree().get_nodes_in_group("calles_con_espejo"):
			if not (s as Node3D).is_visible_in_tree(): continue
			var g := (s as Node3D).global_transform
			for l: Transform3D in (s as ShibStreet).espejos:
				var c: Vector3 = g * (l * DISCO)
				var d := c.distance_to(ojo)
				if d < mejor and (ojo - c).dot((g.basis * l.basis) * normal()) > 0.25 * d and cam.is_position_in_frustum(c):
					mejor = d
					x = g * l
	if mejor >= LEJOS:
		_apagar()
		return
	if not prendido or not x.origin.is_equal_approx(ahora.origin):
		_on = 0.0
		_n = 3
		_dibujado = -1
		ahora = x
		_vidrio.global_transform = x
		_vidrio.visible = true
		_m.set_shader_parameter("on", 0.0)
	prendido = true
	_abrir()


func _apagar() -> void:
	prendido = false
	_vidrio.visible = false
	if _vp:
		_m.set_shader_parameter("vista", null)
		_vp.queue_free()
		_vp = null
		_cam = null


func _abrir() -> void:
	if _vp: return
	_vp = SubViewport.new()
	_vp.size = Vector2i.ONE * int([160, 224, 320, 448][clampi(GraphicsSettings.level, 0, 3)])
	_vp.msaa_3d = get_viewport().msaa_3d      # el mismo formato que la pantalla: con otro, la primera vez hay que preparar de nuevo todos los materiales y da un tiron
	_vp.use_hdr_2d = get_viewport().use_hdr_2d
	_vp.screen_space_aa = get_viewport().screen_space_aa
	_vp.positional_shadow_atlas_size = 0
	_vp.mesh_lod_threshold = 4.0
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.cull_mask = 0xFFFFF & ~4 & ~Mirrors.BODY & ~CAPA      # sin lluvia ni nieve
	_cam.fov = CAMPO
	_cam.near = 0.08
	_cam.far = 110.0 if GraphicsSettings.level <= 1 else 260.0
	_vp.add_child(_cam)
	var e := get_world_3d().environment
	var v: Environment = e.duplicate() if e else Environment.new()
	v.glow_enabled = false
	v.adjustment_enabled = false
	v.volumetric_fog_enabled = false
	v.ssao_enabled = false
	v.ssr_enabled = false
	v.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	v.tonemap_exposure = 1.0
	_cam.environment = v
	_m.set_shader_parameter("vista", _vp.get_texture())


## La camara va en el vidrio y mira hacia donde rebota la mirada, tirando al frente del espejo: asi se ve en uno convexo.
func _apuntar(ojo: Vector3) -> void:
	var c := ahora * DISCO
	var n := (ahora.basis * normal()).normalized()
	var va := (c - ojo).normalized()
	var mira := (va.bounce(n) * 0.35 + n * 0.65).normalized()
	_cam.global_transform = Transform3D(Basis.looking_at(mira, Vector3.UP), c + n * 0.10)
