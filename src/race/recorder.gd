class_name RaceRecorder
extends Node
## Graba a 20 Hz lo necesario para la repeticion y el fantasma. Guarda muestras compactas, no entradas: reproducir es exacto.

const RATE := 20.0
const MAX_SECONDS := 420.0
const F := 13   ## pos(3) quat(4) giro velocidad rpm freno nitro humo

var cars: Array[Vehicle] = []
var tracks: Array[PackedFloat32Array] = []
var recording := false
var _acc := 0.0


func setup(v: Array[Vehicle]) -> void:
	cars = v
	process_physics_priority = 8
	clear()


func clear() -> void:
	tracks.clear()
	for c in cars:
		tracks.append(PackedFloat32Array())
	_acc = 0.0


func duration() -> float:
	return maxf(tracks[0].size() / float(F) - 1.0, 0.0) / RATE if not tracks.is_empty() else 0.0


func _physics_process(dt: float) -> void:
	if not recording:
		return
	_acc += dt
	if _acc < 1.0 / RATE - 0.001:
		return
	_acc = 0.0
	for i in cars.size():
		var c := cars[i]
		var a := tracks[i]
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		a.append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, c.steer_angle, c.speed, c.drive_train.rpm, 1.0 if c.brake_light else 0.0, 1.0 if c.nitro_active else 0.0, c.wheels[2].slip])
		if a.size() > int(MAX_SECONDS * RATE) * F:
			a = a.slice(F * int(RATE) * 10)
		tracks[i] = a


## Muestra interpolada. {xf, steer, speed, rpm, brake, nitro, slip}
static func sample(a: PackedFloat32Array, t: float) -> Dictionary:
	var n := a.size() / F
	if n == 0:
		return {}
	var x := clampf(t * RATE, 0.0, n - 1.001) if n > 1 else 0.0
	var i := int(x) * F
	var j := mini(int(x) + 1, n - 1) * F
	var u := x - floorf(x)
	var p := Vector3(a[i], a[i + 1], a[i + 2]).lerp(Vector3(a[j], a[j + 1], a[j + 2]), u)
	var q := Quaternion(a[i + 3], a[i + 4], a[i + 5], a[i + 6]).normalized().slerp(Quaternion(a[j + 3], a[j + 4], a[j + 5], a[j + 6]).normalized(), u)
	return {"xf": Transform3D(Basis(q), p), "steer": lerpf(a[i + 7], a[j + 7], u), "speed": lerpf(a[i + 8], a[j + 8], u), "rpm": lerpf(a[i + 9], a[j + 9], u), "brake": a[i + 10] > 0.5, "nitro": a[i + 11] > 0.5, "slip": a[i + 12]}
