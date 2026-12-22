class_name PetModel
extends Node3D
## Mascota visible. Perros, gatos y conejos comparten nombres de hueso: un unico animador procedural mueve a todos.
## Aves y peces son modelos simples (jaula y pecera).

const BREEDS := {
	"dog": {"Beagle": {"model": "dog_beagle", "tex": true, "scale": 1.0}, "Pastor alemán": {"model": "dog_shepherd", "tex": true, "scale": 1.0}, "Beagle negro": {"model": "dog_beagle", "tex": true, "scale": 0.95, "tint": "6a5f5a"},
		"Lobo gris": {"model": "dog_shepherd", "tex": true, "scale": 1.08, "tint": "c8d2de"}, "Miniatura dorado": {"model": "dog_beagle", "tex": true, "scale": 0.68, "tint": "ffd9a0"}},
	"cat": {"Atigrado gris": {"model": "cat", "tint": "8a8780"}, "Naranja": {"model": "cat", "tint": "d9863a"}, "Negro": {"model": "cat", "tint": "2a2829"}, "Siamés": {"model": "cat", "tint": "e2d2b8"}, "Neón": {"model": "cat", "tint": "4ad0c8"}},
	"rabbit": {"Blanco": {"model": "rabbit", "tint": "e9e4dc"}, "Marrón": {"model": "rabbit", "tint": "8a6242"}, "Gris": {"model": "rabbit", "tint": "85868a"}},
	"bird": {"Canario": {"model": "bird", "tint": "ffd23a"}, "Periquito": {"model": "bird", "tint": "3fc46a"}, "Azul": {"model": "bird", "tint": "3a8aff"}},
	"fish": {"Dorado": {"model": "fish", "tint": "ff7a1c"}, "Betta": {"model": "fish", "tint": "7a2fff"}, "Koi": {"model": "fish", "tint": "ff4a3a"}},
}
const SPECIES := {"dog": "Perro", "cat": "Gato", "rabbit": "Conejo", "bird": "Ave", "fish": "Pez"}

var species := "dog"
var state := "idle"      ## idle walk sit lie sleep eat play
var speed := 0.0
var skel: Skeleton3D
var height := 0.5
var _mat: ShaderMaterial
var _t := 0.0
var _phase := 0.0
var _w: Dictionary = {}
var _rest: Dictionary = {}
var _pivot: Node3D
var _mover: Node3D
var _scale := 1.0


static func create(sp: String, breed: String) -> PetModel:
	var p := PetModel.new()
	p._build(sp, breed)
	return p


func _build(sp: String, breed: String) -> void:
	species = sp
	var info: Dictionary = BREEDS[sp].get(breed, BREEDS[sp].values()[0])
	_scale = info.get("scale", 1.0)
	_pivot = Node3D.new()
	_pivot.rotation.y = PI
	_pivot.scale = Vector3.ONE * _scale
	add_child(_pivot)
	var tint := Color(info.get("tint", "ffffff"))
	if sp in ["bird", "fish"]:
		var root := (load("res://assets/pets/small.glb") as PackedScene).instantiate()
		for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var nm := String(n.name)
			if nm == info.model or nm == ("cage" if sp == "bird" else "bowl"):
				var mi := MeshInstance3D.new()
				mi.mesh = n.mesh
				mi.layers = 2
				for s in mi.mesh.get_surface_count():
					mi.set_surface_override_material(s, WorldMaterials.for_slot(mi.mesh.surface_get_material(s), tint if nm == info.model else Color(0, 0, 0, 0)))
				if nm == info.model:
					_mover = mi
					mi.position.y = 0.95 if sp == "bird" else 0.11
				_pivot.add_child(mi)
		root.free()
		height = 0.95
		return
	var root := (load("res://assets/pets/%s.glb" % info.model) as PackedScene).instantiate()
	skel = root.find_children("*", "Skeleton3D", true, false)[0]
	skel.owner = null
	skel.get_parent().remove_child(skel)
	root.free()
	_pivot.add_child(skel)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/fur.gdshader")
	_mat.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	_mat.set_shader_parameter("tint", tint)
	if info.get("tex", false):
		_mat.set_shader_parameter("use_tex", true)
		_mat.set_shader_parameter("albedo_tex", load("res://assets/pets/%s.jpg" % info.model))
	for n in skel.get_children():
		if n is MeshInstance3D:
			n.material_override = _mat
			n.layers = 2
			n.extra_cull_margin = 0.4
	for i in skel.get_bone_count():
		_rest[skel.get_bone_name(i)] = i
	height = skel.get_bone_global_rest(_rest["Spine2"]).origin.y * _scale


func set_dirt(d: float) -> void:
	if _mat:
		_mat.set_shader_parameter("dirt", d)


## Gira un hueso alrededor de un eje del modelo (X = lateral), partiendo del reposo.
func _turn(bone: String, euler: Vector3) -> void:
	var i: int = _rest.get(bone, -1)
	if i < 0:
		return
	var gr := skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var lr := skel.get_bone_rest(i).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, lr * (gr.inverse() * Quaternion.from_euler(euler) * gr))


func _process(dt: float) -> void:
	_t += dt
	if skel == null:
		if _mover:
			if species == "fish":
				var a := _t * 0.7
				_mover.position = Vector3(cos(a) * 0.075, 0.115 + sin(_t * 1.3) * 0.025, sin(a) * 0.075)
				_mover.rotation = Vector3(0, -a, sin(_t * 9.0) * 0.12)
			else:
				_mover.position.y = 0.95 + absf(sin(_t * 5.0)) * 0.02 * float(fmod(_t, 4.0) < 0.8)
				_mover.rotation.y = 0.6 * sin(floorf(_t * 0.6) * 2.3)
		return
	for s: String in ["walk", "sit", "lie", "sleep", "eat", "play"]:
		_w[s] = move_toward(_w.get(s, 0.0), 1.0 if state == s else 0.0, dt * 3.2)
	var w: float = _w.walk
	var stride := maxf(height * 1.5, 0.18)
	_phase += dt * (speed / stride) * TAU * 0.5
	var run := clampf(speed / 4.0, 0.0, 1.0)
	var amp := (0.42 + 0.34 * run) * w
	var sit: float = _w.sit
	var lie: float = maxf(_w.lie, _w.sleep)
	var eat: float = _w.eat
	var play: float = _w.play
	var breathe := sin(_t * (2.2 if lie < 0.5 else 1.3)) * 0.02
	var hop := species == "rabbit"
	for k in 4:
		var front := k < 2
		var side := "L" if k % 2 == 0 else "R"
		var off := (0.0 if (k == 0 or k == 3) else PI) if not hop else (0.0 if front else PI * 0.8)
		var ph := _phase + off
		var sw := sin(ph) * amp
		var lift := maxf(cos(ph), 0.0) * amp
		if front:
			_turn(side + " UpperArm", Vector3(-sw - play * 0.9 - lie * 1.15 + sit * 0.55, 0, 0))
			_turn(side + " Forearm", Vector3(lift * 1.3 - lie * 0.35 - play * 0.25, 0, 0))
			_turn(side + " Hand", Vector3(lift * 0.8 + lie * 1.4 + play * 0.9, 0, 0))
		else:
			_turn(side + " Thigh", Vector3(-sw - sit * 0.75 - lie * 0.95, 0, 0))
			_turn(side + " Calf", Vector3(lift * 1.0 + sit * 0.95 + lie * 1.25, 0, 0))
			_turn(side + " Foot", Vector3(-lift * 0.7 - sit * 0.75 - lie * 0.55, 0, 0))
	var bob := absf(sin(_phase)) * 0.05 * w * (1.0 + 1.5 * run)
	_turn("Spine", Vector3(sit * -0.12 + sin(_phase * 2.0) * 0.06 * run * w, 0, 0))
	_turn("Spine1", Vector3(breathe, 0, 0))
	_turn("Neck", Vector3(eat * 0.75 + _w.sleep * 0.5 - sit * 0.1 + play * -0.3, 0.12 * sin(_t * 0.7) * (1.0 - eat), 0))
	_turn("Head", Vector3(eat * (0.35 + 0.08 * sin(_t * 11.0)) + _w.sleep * 0.25 - sit * 0.15, 0.28 * sin(_t * 0.43) * (1.0 - eat - _w.sleep), 0.1 * sin(_t * 0.31)))
	var wag: float = (0.55 if species == "dog" else 0.22) * (1.0 - _w.sleep) * (1.6 if play > 0.5 else 1.0)
	for t in 4:
		_turn("Tail" + ("" if t == 0 else str(t)), Vector3(0, sin(_t * (9.0 if species == "dog" else 2.4) - t * 0.6) * wag * 0.5, 0))
	# Cuerpo: baja al sentarse o echarse e inclina el lomo
	var h := height
	skel.position.y = bob * h - lie * h * 0.62 / _scale * 0.9 - sit * h * 0.10
	skel.rotation.x = -sit * 0.52 + play * 0.28
	skel.position.z = 0.0
	if sit > 0.01:
		skel.position.y -= sit * h * 0.16 / _scale
