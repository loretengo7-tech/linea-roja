class_name Dedos
extends SkeletonModifier3D
## Dedos vivos: con las manos libres, cada falange sigue un movimiento de Handcraft (tools/estilo/manos.py) en vez de quedar tiesa.
## Con algo en la mano, armas, volante o cualquier animacion que no este en la lista, no toca nada.

const RUTA := "res://assets/anime/manos.json"
const DE := {"idle": "Rest", "idle2": "Rest", "wait": "Fidget", "stroll": "Rest", "walk": "Rest", "walk_slow": "Rest", "walk_fast": "Rest", "u_walk_f": "Rest", "listen": "Rest", "talk": "Rest", "talk2": "Gather", "tale": "Gather", "shrug": "Halt", "wave": "Wave", "yawn": "Rest", "dance": "Ripple", "dance2": "Fan", "dance3": "Ripple"}

static var _datos := {}

var human: Human
var gesto := {"L": "", "R": ""}      ## toma pedida a mano para ese lado (por ejemplo "Two"); vacio = la que toque
var _m := {}
var _t := 0.0


static func en(h: Human) -> Dedos:
	if _datos.is_empty():
		_datos = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	var d := Dedos.new()
	d.human = h
	d._t = randf() * 9.0
	var sk := h.skeleton
	for l: String in ["L", "R"]:
		var m := sk.find_bone("Bip01 %s Hand" % l)
		var g := []
		for n in 5:
			g.append([sk.find_bone("Bip01 %s Finger%d" % [l, n]), sk.find_bone("Bip01 %s Finger%d1" % [l, n])])
			if m < 0 or g[n][0] < 0 or g[n][1] < 0:
				d.free()
				return null
		var inv := sk.get_bone_global_rest(m).affine_inverse()
		var o := func(b: int) -> Vector3: return inv * sk.get_bone_global_rest(b).origin
		var f: Vector3 = (o.call(g[2][0]) as Vector3).normalized()
		var s: Vector3 = (o.call(g[1][0]) as Vector3) - (o.call(g[4][0]) as Vector3)
		s = (s - f * s.dot(f)).normalized()
		d._m[l] = {"mano": m, "d": g, "ejes": Basis(f, s, s.cross(f) * (1.0 if l == "R" else -1.0)), "peso": 0.0, "toma": "", "va": []}
	sk.add_child(d)
	return d


func _toma(l: String) -> String:
	if gesto[l] != "":
		return gesto[l]
	if human.prop_id != "" or human.hold != null or human.carry or human.hand == l:
		return ""
	return DE.get(human.current, "")


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(human):
		return
	_t += dt
	for l: String in _m:
		var x: Dictionary = _m[l]
		var t := _toma(l)
		if t != "":
			x.toma = t
		x.peso = move_toward(x.peso, 1.0 if t != "" else 0.0, dt * 4.0)
		if x.peso <= 0.001 or x.toma == "":
			x.va = []
			continue
		var a: Dictionary = _datos.tomas[x.toma]
		var q := fmod((_t + (0.0 if l == "R" else 2.3)) * float(_datos.fps), float(a.n))      # las dos manos no van a la vez
		var i := int(q) * 30
		var j := (int(q) + 1) % int(a.n) * 30
		var c := q - floorf(q)
		var nuevo: bool = x.va.is_empty()
		var hand := sk.get_bone_global_pose(x.mano).basis.get_rotation_quaternion()
		for n in 5:
			var arriba := hand
			var recto := Vector3.ZERO
			for z in 2:
				var k := (n * 2 + z) * 3
				var p := Vector3(a.d[i + k], a.d[i + k + 1], a.d[i + k + 2]).lerp(Vector3(a.d[j + k], a.d[j + k + 1], a.d[j + k + 2]), c)
				if nuevo:
					x.va.append(p)
				p = (x.va[n * 2 + z] as Vector3).lerp(p, 1.0 - exp(-dt * 9.0))      # sin saltos al cambiar de gesto
				x.va[n * 2 + z] = p
				var b: int = x.d[n][z]
				var rep := sk.get_bone_rest(b).basis.get_rotation_quaternion()
				if z == 0:
					recto = sk.get_bone_rest(x.d[n][1]).origin.normalized()
				else:
					recto = rep.inverse() * recto      # la segunda falange sigue la linea de la primera
				var base := arriba * rep
				var giro := Quaternion((base * recto).normalized(), (hand * ((x.ejes as Basis) * p)).normalized())
				var loc := arriba.inverse() * giro * base
				loc = sk.get_bone_pose_rotation(b).slerp(loc.normalized(), x.peso)
				sk.set_bone_pose_rotation(b, loc)
				arriba = (arriba * loc).normalized()
