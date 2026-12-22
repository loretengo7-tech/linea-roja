class_name Ghost
extends Node3D
## Fantasma de la mejor vuelta (contrarreloj). Se guarda en user://ghosts por circuito.

var data := PackedFloat32Array()
var visual: VehicleVisual
var _spin := 0.0


static func path(track: String) -> String:
	return "user://ghosts/%s.bin" % track


static func save(track: String, car: String, samples: PackedFloat32Array, time: float) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://ghosts"))
	var f := FileAccess.open_compressed(path(track), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_var({"car": car, "time": time, "data": samples})


## Tiempo del fantasma guardado, o 0 si no hay.
static func time_of(track: String) -> float:
	if not FileAccess.file_exists(path(track)):
		return 0.0
	var f := FileAccess.open_compressed(path(track), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Variant = f.get_var() if f else null
	return float(d.get("time", 0.0)) if d is Dictionary else 0.0


func load_for(track: String) -> bool:
	if not FileAccess.file_exists(path(track)):
		return false
	var f := FileAccess.open_compressed(path(track), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	var d: Variant = f.get_var()
	if not d is Dictionary or not VehicleRegistry.has(d.get("car", "")):
		return false
	data = d.data
	if visual:
		visual.queue_free()
	visual = VehicleVisual.new()
	add_child(visual)
	visual.setup(VehicleRegistry.config(d.car))
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.65, 0.85, 1.0, 0.16)
	m.rim_enabled = false
	for g: GeometryInstance3D in visual.find_children("*", "GeometryInstance3D", true, false):
		g.material_override = m
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return true


func pose(t: float, dt: float) -> void:
	if data.is_empty():
		return
	var s := RaceRecorder.sample(data, t)
	visual.global_transform = s.xf
	_spin += s.speed / visual.config.radius_r * dt
	for k in 4:
		visual.pose_wheel(k, 0.0, s.steer if k < 2 else 0.0, _spin)
	visual.visible = t < data.size() / float(RaceRecorder.F) / RaceRecorder.RATE
