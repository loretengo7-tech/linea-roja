class_name HandProp
extends MeshInstance3D
## Objeto que se sostiene durante una accion: sigue las manos del esqueleto.
##   up:    vertical en la palma derecha (vaso, microfono, paraguas)
##   along: a lo largo de los dedos (pincel, cuchillo, cepillo)
##   two:   entre las dos manos, con el eje X de la derecha a la izquierda (barra, guitarra, bandeja, libro)
##   pole:  vara que pasa por las dos manos (escoba, pala, cana)
##   pair:  uno en cada mano (mancuernas, palillos)
##   arms:  acostado sobre el antebrazo izquierdo (bebe)

const KIND := {"glass": "up", "mug": "up", "wine": "up", "beer": "up", "mic": "up", "umbrella": "up", "spray": "up", "phone": "up", "flowers": "up", "bottle": "along", "brush": "along", "tooth": "along", "comb": "up", "knife": "along", "spoon": "along", "fork": "along", "spatula": "along", "hammer": "up", "wrench": "up", "dart": "along", "paddle": "up", "cue": "cue",
	"pen": "along", "sponge": "up", "towel": "up", "can": "up", "jug": "up", "remote": "along", "barbell": "two", "guitar": "two", "gamepad": "two", "book": "two", "camera": "two", "box": "two", "bag": "two", "pizza": "two", "plate": "two", "tray": "two", "shirt": "two", "board": "two", "basket": "two", "broom": "pole", "shovel": "pole", "rod": "rod", "dumbbells": "pair", "sticks": "pair", "baby": "arms", "gift": "two", "bowl": "two", "soap": "up", "extinguisher": "two", "cone": "up", "toy": "two"}
const WIDE := ["parcel", "pizza_box", "tray", "meal", "plate", "crate", "bigbox"]
static var _made := {}
var kind := ""
var id := ""
var human: Human
var _pair: MeshInstance3D


## "item:<malla>" sirve para cualquier objeto del inventario.
static func has(n: String) -> bool: return KIND.has(n) or n.begins_with("baby:") or n.begins_with("hs:") and Utileria.COSAS.has(n.substr(3)) or n.begins_with("item:") and Models.has_item(n.substr(5))


static func on(h: Human, n: String) -> HandProp:
	var p := HandProp.new()
	p.id = n
	p.human = h
	p.kind = "arms" if n.begins_with("baby") else Utileria.agarre(n.substr(3)) if n.begins_with("hs:") else KIND.get(n, "") if KIND.has(n) else _agarre(n)
	p.mesh = mesh_of(n)
	p.layers = 2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n.begins_with("item:") and Models.pack("items").has(n.substr(5)):
		for i in p.mesh.get_surface_count():
			p.set_surface_override_material(i, WorldMaterials.for_slot(p.mesh.surface_get_material(i)))
	elif p.kind == "arms":
		var v := (n + ":1:1:0").split(":")
		p.add_child(baby_head(int(v[1]), int(v[2]), int(v[3])))
	var root := h.skeleton.get_parent()
	root.add_child(p)
	if p.kind == "pair":
		p._pair = MeshInstance3D.new()
		p._pair.mesh = p.mesh
		p._pair.layers = 2
		root.add_child(p._pair)
	p.process_priority = 10
	p._process(0.0)
	return p


## Cabeza del bebe envuelto, mirando a quien lo carga.
static func baby_head(skin: int, hair: int, eyes: int) -> KidHead:
	var k := KidHead.make({"skin": skin, "hair": hair, "eyes": eyes, "hair_style": 1}, 0.50)
	k.transform = Transform3D(Basis(Vector3(0, -0.94, 0.34), Vector3.RIGHT, Vector3(0, 0.34, 0.94)).orthonormalized().scaled(Vector3.ONE * 0.50), Vector3(0.175, 0.045, 0.0))
	return k


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and is_instance_valid(_pair) and not _pair.is_queued_for_deletion():
		_pair.queue_free()


func _hand(s: String) -> Array:
	var k := human.skeleton
	var a := k.get_bone_global_pose(k.find_bone("Bip01 %s Hand" % s))
	var b := k.get_bone_global_pose(k.find_bone("Bip01 %s Finger2" % s))
	var x := k.transform
	var p := x * a.origin
	var d := (x * b.origin - p).normalized()
	return [p + d * 0.075, d]


static func _basis(y: Vector3, z: Vector3) -> Basis:
	y = y.normalized()
	var x := y.cross(z)
	if x.length() < 0.05:
		x = y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0))
	x = x.normalized()
	return Basis(x, y, x.cross(y))


func _process(_dt: float) -> void:
	if human == null or human.skeleton == null:
		return
	var r := _hand("R")
	var d: Vector3 = r[1]
	match kind:
		"up":
			transform = Transform3D(_basis(_upright(d), d), r[0])
		"along":
			transform = Transform3D(_basis(d, Vector3.UP), r[0])
		"pair":
			transform = Transform3D(_basis(Vector3.RIGHT if id == "dumbbells" else d, d if id == "dumbbells" else Vector3.UP), r[0])
			if is_instance_valid(_pair):
				var l := _hand("L")
				_pair.transform = Transform3D(_basis(Vector3.RIGHT if id == "dumbbells" else l[1], l[1] if id == "dumbbells" else Vector3.UP), l[0])
		"arms":
			var l := _hand("L")
			var m: Vector3 = (l[0] + r[0]) * 0.5
			transform = Transform3D(Basis.IDENTITY, m + Vector3(0.05, 0.06, -0.02))
		_:
			var l := _hand("L")
			var ax: Vector3 = l[0] - r[0]
			if ax.length() < 0.02:
				ax = Vector3.RIGHT
			ax = ax.normalized()
			match kind:
				"two":
					var m: Vector3 = (l[0] + r[0]) * 0.5
					var y := _upright(ax)
					if id in ["box", "bag", "pizza", "plate", "tray", "basket", "gift", "bowl", "book", "toy"] or id.begins_with("item:") or id.begins_with("hs:"):      # siempre derechos
						ax = Vector3(ax.x, 0, ax.z).normalized()
						y = Vector3.UP
					transform = Transform3D(Basis(ax, y, ax.cross(y)), m)
				"pole":      # de la mano de arriba a la de abajo
					transform = Transform3D(_basis(ax if ax.y > 0.0 else -ax, Vector3(0, 0, 1)), r[0] if ax.y > 0.0 else l[0])
				"rod":
					transform = Transform3D(_basis(Vector3(0.05, 0.55, 1).normalized(), Vector3.UP), r[0])
				"cue":
					transform = Transform3D(_basis(ax, Vector3.UP), r[0])


static func _upright(d: Vector3) -> Vector3:
	var u := Vector3.UP - d * d.y
	return u.normalized() if u.length() > 0.25 else (Vector3(0, 0, 1) - d * d.z).normalized()


# ------------------------------------------------------------- mallas

## Piezas: [forma, medidas, posicion, giro en grados, color, aspecto]. Formas: b caja, c cilindro (radio arriba, abajo, alto), s esfera (radio, alto), t toro.
static func _parts(n: String) -> Array:
	match n:
		"glass": return [["c", Vector3(0.036, 0.029, 0.12), Vector3(0, 0.02, 0), Vector3.ZERO, "bfe3ee"], ["c", Vector3(0.033, 0.028, 0.085), Vector3(0, 0.012, 0), Vector3.ZERO, "6fb6d8"]]
		"mug": return [["c", Vector3(0.04, 0.038, 0.095), Vector3(0, 0.015, 0), Vector3.ZERO, "e9e4da"], ["c", Vector3(0.034, 0.034, 0.004), Vector3(0, 0.062, 0), Vector3.ZERO, "3a2114"], ["t", Vector3(0.022, 0.034, 0), Vector3(0.05, 0.015, 0), Vector3(90, 0, 0), "e9e4da"]]
		"wine": return [["s", Vector3(0.036, 0.08, 0), Vector3(0, 0.07, 0), Vector3.ZERO, "7a1024"], ["c", Vector3(0.004, 0.004, 0.08), Vector3(0, 0, 0), Vector3.ZERO, "dfe9ee"], ["c", Vector3(0.03, 0.032, 0.004), Vector3(0, -0.04, 0), Vector3.ZERO, "dfe9ee"]]
		"beer": return [["c", Vector3(0.03, 0.03, 0.15), Vector3(0, 0.01, 0), Vector3.ZERO, "7a4313"], ["c", Vector3(0.012, 0.028, 0.06), Vector3(0, 0.115, 0), Vector3.ZERO, "7a4313"], ["c", Vector3(0.0305, 0.0305, 0.06), Vector3(0, 0.01, 0), Vector3.ZERO, "e7d9a8"]]
		"mic": return [["c", Vector3(0.017, 0.011, 0.16), Vector3(0, -0.02, 0), Vector3.ZERO, "1c1d20"], ["s", Vector3(0.028, 0.056, 0), Vector3(0, 0.075, 0), Vector3.ZERO, "8d9096"]]
		"umbrella": return [["c", Vector3(0.008, 0.008, 1.0), Vector3(0, 0.40, 0), Vector3.ZERO, "2b2d31"], ["c", Vector3(0.02, 0.62, 0.24), Vector3(0, 0.86, 0), Vector3.ZERO, "c22a1d"], ["c", Vector3(0.012, 0.012, 0.1), Vector3(0, -0.07, 0), Vector3.ZERO, "3a2114"]]
		"spray": return [["c", Vector3(0.03, 0.03, 0.17), Vector3(0, 0, 0), Vector3.ZERO, "d8dade"], ["c", Vector3(0.012, 0.024, 0.04), Vector3(0, 0.1, 0), Vector3.ZERO, "c22a1d"]]
		"phone": return [["b", Vector3(0.072, 0.15, 0.009), Vector3(0, 0.05, 0), Vector3.ZERO, "101114"], ["b", Vector3(0.066, 0.142, 0.002), Vector3(0, 0.05, -0.0055), Vector3.ZERO, "4d8fd1"]]
		"flowers":
			var o := [["c", Vector3(0.055, 0.018, 0.22), Vector3(0, 0.02, 0), Vector3.ZERO, "e9dcc6"]]
			for i in 9:
				var a := i * 2.4
				o.append(["s", Vector3(0.03, 0.05, 0), Vector3(cos(a) * 0.018 * sqrt(i), 0.15 + 0.014 * (i % 3), sin(a) * 0.018 * sqrt(i)), Vector3.ZERO, ["c8283c", "e8a0b4", "f2e3d0"][i % 3]])
			return o
		"bottle": return [["c", Vector3(0.025, 0.025, 0.09), Vector3(0, 0.03, 0), Vector3.ZERO, "eef2f4"], ["c", Vector3(0.012, 0.024, 0.03), Vector3(0, 0.09, 0), Vector3.ZERO, "e8a35c"]]
		"brush": return [["c", Vector3(0.005, 0.004, 0.19), Vector3(0, 0.06, 0), Vector3.ZERO, "a87843"], ["c", Vector3(0.002, 0.007, 0.035), Vector3(0, 0.17, 0), Vector3.ZERO, "2468c0"]]
		"tooth": return [["b", Vector3(0.011, 0.17, 0.008), Vector3(0, 0.02, 0), Vector3.ZERO, "37a7d8"], ["b", Vector3(0.011, 0.028, 0.013), Vector3(0, 0.09, 0.01), Vector3.ZERO, "f4f6f7"]]
		"comb": return [["b", Vector3(0.028, 0.2, 0.012), Vector3(0, 0.03, 0), Vector3.ZERO, "2b2d31"], ["b", Vector3(0.05, 0.1, 0.03), Vector3(0, 0.1, 0.01), Vector3.ZERO, "5a3a28"]]
		"knife": return [["b", Vector3(0.018, 0.11, 0.026), Vector3(0, -0.01, 0), Vector3.ZERO, "1c1d20"], ["b", Vector3(0.003, 0.19, 0.04), Vector3(0, 0.14, 0), Vector3.ZERO, "c9ced3"]]
		"spoon": return [["c", Vector3(0.007, 0.007, 0.26), Vector3(0, 0.08, 0), Vector3.ZERO, "a87843"], ["s", Vector3(0.03, 0.03, 0), Vector3(0, 0.22, 0), Vector3.ZERO, "a87843"]]
		"fork": return [["b", Vector3(0.008, 0.16, 0.003), Vector3(0, 0.03, 0), Vector3.ZERO, "c9ced3"], ["b", Vector3(0.022, 0.04, 0.003), Vector3(0, 0.12, 0), Vector3.ZERO, "c9ced3"]]
		"spatula": return [["b", Vector3(0.014, 0.28, 0.008), Vector3(0, 0.08, 0), Vector3.ZERO, "1c1d20"], ["b", Vector3(0.08, 0.1, 0.005), Vector3(0, 0.26, 0), Vector3.ZERO, "c9ced3"]]
		"hammer": return [["c", Vector3(0.013, 0.015, 0.28), Vector3(0, 0.04, 0), Vector3.ZERO, "a87843"], ["b", Vector3(0.035, 0.035, 0.12), Vector3(0, 0.18, 0), Vector3.ZERO, "555a61"]]
		"wrench": return [["b", Vector3(0.022, 0.24, 0.008), Vector3(0, 0.03, 0), Vector3.ZERO, "b8bdc4"], ["t", Vector3(0.012, 0.03, 0), Vector3(0, 0.16, 0), Vector3(90, 0, 0), "b8bdc4"]]
		"dart": return [["c", Vector3(0.002, 0.005, 0.12), Vector3(0, 0.05, 0), Vector3.ZERO, "c9ced3"], ["b", Vector3(0.03, 0.03, 0.002), Vector3(0, -0.02, 0), Vector3.ZERO, "c22a1d"], ["b", Vector3(0.002, 0.03, 0.03), Vector3(0, -0.02, 0), Vector3.ZERO, "c22a1d"]]
		"paddle": return [["c", Vector3(0.078, 0.078, 0.012), Vector3(0, 0.13, 0), Vector3(90, 0, 0), "b8281c"], ["b", Vector3(0.028, 0.11, 0.018), Vector3(0, 0.02, 0), Vector3.ZERO, "a87843"]]
		"cue": return [["c", Vector3(0.006, 0.015, 1.45), Vector3(0, 0.46, 0), Vector3.ZERO, "b98a52"], ["c", Vector3(0.0155, 0.016, 0.4), Vector3(0, -0.08, 0), Vector3.ZERO, "2a1510"]]
		"pen": return [["c", Vector3(0.005, 0.002, 0.13), Vector3(0, 0.02, 0), Vector3.ZERO, "1f4f8f"]]
		"sponge": return [["b", Vector3(0.1, 0.03, 0.07), Vector3(0, -0.02, 0.0), Vector3.ZERO, "e8c23a"], ["b", Vector3(0.1, 0.012, 0.07), Vector3(0, -0.04, 0.0), Vector3.ZERO, "3f8a4a"]]
		"soap": return [["b", Vector3(0.08, 0.025, 0.05), Vector3(0, 0, 0), Vector3.ZERO, "f0d8e0"]]
		"towel": return [["b", Vector3(0.03, 0.34, 0.2), Vector3(0, -0.12, 0), Vector3.ZERO, "e9e4da"]]
		"can": return [["c", Vector3(0.09, 0.1, 0.17), Vector3(0, -0.10, 0.06), Vector3.ZERO, "3f8a62"], ["c", Vector3(0.012, 0.016, 0.28), Vector3(0, -0.06, 0.24), Vector3(58, 0, 0), "3f8a62"], ["t", Vector3(0.05, 0.066, 0), Vector3(0, 0.01, 0.04), Vector3(0, 0, 90), "3f8a62"]]
		"jug": return [["c", Vector3(0.05, 0.07, 0.2), Vector3(0, -0.02, 0.05), Vector3.ZERO, "bfe3ee"], ["t", Vector3(0.03, 0.044, 0), Vector3(0, 0.0, -0.02), Vector3(0, 0, 90), "bfe3ee"]]
		"remote": return [["b", Vector3(0.045, 0.17, 0.018), Vector3(0, 0.04, 0), Vector3.ZERO, "1c1d20"]]
		"barbell": return [["c", Vector3(0.014, 0.014, 1.7), Vector3.ZERO, Vector3(0, 0, 90), "c9ced3"], ["c", Vector3(0.2, 0.2, 0.05), Vector3(0.66, 0, 0), Vector3(0, 0, 90), "24262a"], ["c", Vector3(0.2, 0.2, 0.05), Vector3(-0.66, 0, 0), Vector3(0, 0, 90), "24262a"], ["c", Vector3(0.14, 0.14, 0.04), Vector3(0.71, 0, 0), Vector3(0, 0, 90), "b8281c"], ["c", Vector3(0.14, 0.14, 0.04), Vector3(-0.71, 0, 0), Vector3(0, 0, 90), "b8281c"]]
		"dumbbells": return [["c", Vector3(0.013, 0.013, 0.24), Vector3.ZERO, Vector3.ZERO, "c9ced3"], ["c", Vector3(0.05, 0.05, 0.07), Vector3(0, 0.1, 0), Vector3.ZERO, "24262a"], ["c", Vector3(0.05, 0.05, 0.07), Vector3(0, -0.1, 0), Vector3.ZERO, "24262a"]]
		"sticks": return [["c", Vector3(0.005, 0.008, 0.38), Vector3(0, 0.12, 0), Vector3.ZERO, "d9b27c"]]
		"guitar": return [["c", Vector3(0.19, 0.19, 0.09), Vector3(-0.36, -0.02, 0.0), Vector3(90, 0, 0), "b8713a"], ["c", Vector3(0.14, 0.14, 0.088), Vector3(-0.14, -0.02, 0.0), Vector3(90, 0, 0), "b8713a"], ["c", Vector3(0.045, 0.045, 0.092), Vector3(-0.20, -0.02, 0.001), Vector3(90, 0, 0), "20120a"], ["b", Vector3(0.62, 0.05, 0.028), Vector3(0.24, -0.02, 0.03), Vector3.ZERO, "3a2216"], ["b", Vector3(0.15, 0.075, 0.02), Vector3(0.60, -0.02, 0.022), Vector3.ZERO, "3a2216"], ["b", Vector3(0.02, 0.13, 0.014), Vector3(-0.38, -0.02, 0.05), Vector3.ZERO, "3a2216"]]
		"gamepad": return [["b", Vector3(0.12, 0.028, 0.07), Vector3(0, 0.01, 0.03), Vector3.ZERO, "f0f1f3"], ["s", Vector3(0.026, 0.07, 0), Vector3(0.062, 0.0, 0.01), Vector3(60, 0, 0), "f0f1f3"], ["s", Vector3(0.026, 0.07, 0), Vector3(-0.062, 0.0, 0.01), Vector3(60, 0, 0), "f0f1f3"], ["c", Vector3(0.011, 0.011, 0.02), Vector3(0.028, 0.03, 0.02), Vector3.ZERO, "1c1d20"], ["c", Vector3(0.011, 0.011, 0.02), Vector3(-0.028, 0.03, 0.02), Vector3.ZERO, "1c1d20"]]
		"book": return [["b", Vector3(0.15, 0.012, 0.21), Vector3(0.076, 0.07, 0.03), Vector3(-52, 0, 9), "efe8d8"], ["b", Vector3(0.15, 0.012, 0.21), Vector3(-0.076, 0.07, 0.03), Vector3(-52, 0, -9), "efe8d8"], ["b", Vector3(0.31, 0.006, 0.22), Vector3(0, 0.058, 0.036), Vector3(-52, 0, 0), "8c2f22"]]
		"camera": return [["b", Vector3(0.14, 0.09, 0.06), Vector3(0, 0.02, 0), Vector3.ZERO, "1c1d20"], ["c", Vector3(0.036, 0.04, 0.1), Vector3(0, 0.015, 0.07), Vector3(90, 0, 0), "2b2d31"], ["b", Vector3(0.05, 0.03, 0.04), Vector3(0, 0.075, 0), Vector3.ZERO, "1c1d20"]]
		"box": return [["b", Vector3(0.36, 0.26, 0.3), Vector3(0, 0.10, 0.08), Vector3.ZERO, "b98a57"], ["b", Vector3(0.06, 0.262, 0.302), Vector3(0, 0.10, 0.08), Vector3.ZERO, "d9c199"]]
		"bag": return [["b", Vector3(0.28, 0.34, 0.18), Vector3(0, 0.12, 0.05), Vector3.ZERO, "c9a06a"], ["b", Vector3(0.12, 0.12, 0.182), Vector3(0, 0.13, 0.05), Vector3.ZERO, "c22a1d"], ["b", Vector3(0.12, 0.02, 0.02), Vector3(0, 0.31, 0.05), Vector3.ZERO, "8a6a3f"]]
		"pizza": return [["b", Vector3(0.38, 0.05, 0.38), Vector3(0, 0.03, 0.10), Vector3.ZERO, "d8c3a0"], ["b", Vector3(0.2, 0.052, 0.2), Vector3(0, 0.03, 0.10), Vector3.ZERO, "c22a1d"]]
		"plate": return [["c", Vector3(0.12, 0.08, 0.02), Vector3(0, 0.02, 0.03), Vector3.ZERO, "f2f0ea"], ["s", Vector3(0.07, 0.05, 0), Vector3(0, 0.04, 0.03), Vector3.ZERO, "c4803a"], ["s", Vector3(0.03, 0.03, 0), Vector3(0.05, 0.04, 0.06), Vector3.ZERO, "4f8a3a"]]
		"bowl": return [["c", Vector3(0.09, 0.05, 0.07), Vector3(0, 0.02, 0.03), Vector3.ZERO, "c22a1d"], ["c", Vector3(0.082, 0.082, 0.004), Vector3(0, 0.054, 0.03), Vector3.ZERO, "d8a35c"]]
		"tray": return [["b", Vector3(0.42, 0.015, 0.3), Vector3(0, 0.01, 0.08), Vector3.ZERO, "2b2d31"], ["c", Vector3(0.036, 0.03, 0.11), Vector3(0.1, 0.07, 0.1), Vector3.ZERO, "e8a35c"], ["c", Vector3(0.036, 0.03, 0.11), Vector3(-0.08, 0.07, 0.04), Vector3.ZERO, "bfe3ee"], ["c", Vector3(0.08, 0.06, 0.02), Vector3(-0.08, 0.03, 0.14), Vector3.ZERO, "f2f0ea"]]
		"shirt": return [["b", Vector3(0.36, 0.03, 0.3), Vector3(0, 0.0, 0.05), Vector3.ZERO, "4d7ea8"]]
		"board": return [["b", Vector3(0.22, 0.012, 0.3), Vector3(0, 0.04, 0.05), Vector3(-40, 0, 0), "7a4f2c"], ["b", Vector3(0.2, 0.004, 0.27), Vector3(0, 0.048, 0.048), Vector3(-40, 0, 0), "f4f2ec"]]
		"basket": return [["b", Vector3(0.42, 0.24, 0.3), Vector3(0, 0.02, 0.08), Vector3.ZERO, "c9b48c"], ["b", Vector3(0.36, 0.06, 0.24), Vector3(0, 0.15, 0.08), Vector3.ZERO, "e9e4da"]]
		"gift": return [["b", Vector3(0.24, 0.2, 0.24), Vector3(0, 0.09, 0.06), Vector3.ZERO, "c8283c"], ["b", Vector3(0.05, 0.202, 0.242), Vector3(0, 0.09, 0.06), Vector3.ZERO, "f2d27a"], ["b", Vector3(0.242, 0.202, 0.05), Vector3(0, 0.09, 0.06), Vector3.ZERO, "f2d27a"]]
		"toy": return [["s", Vector3(0.07, 0.15, 0), Vector3(0, 0.05, 0.04), Vector3.ZERO, "a8763f"], ["s", Vector3(0.055, 0.11, 0), Vector3(0, 0.16, 0.05), Vector3.ZERO, "a8763f"], ["s", Vector3(0.02, 0.04, 0), Vector3(0.042, 0.21, 0.05), Vector3.ZERO, "a8763f"], ["s", Vector3(0.02, 0.04, 0), Vector3(-0.042, 0.21, 0.05), Vector3.ZERO, "a8763f"]]
		"broom": return [["c", Vector3(0.012, 0.012, 1.45), Vector3(0, -0.42, 0), Vector3.ZERO, "c79a5e"], ["b", Vector3(0.3, 0.06, 0.05), Vector3(0, -1.10, 0), Vector3.ZERO, "b8281c"], ["b", Vector3(0.3, 0.12, 0.045), Vector3(0, -1.19, 0), Vector3.ZERO, "e8d6a0"]]
		"shovel": return [["c", Vector3(0.014, 0.014, 1.1), Vector3(0, -0.35, 0), Vector3.ZERO, "a87843"], ["b", Vector3(0.2, 0.28, 0.02), Vector3(0, -1.0, 0), Vector3.ZERO, "6d737b"]]
		"rod": return [["c", Vector3(0.003, 0.012, 2.1), Vector3(0, 0.85, 0), Vector3.ZERO, "1c1d20"], ["c", Vector3(0.02, 0.02, 0.24), Vector3(0, -0.05, 0), Vector3.ZERO, "a87843"], ["c", Vector3(0.028, 0.028, 0.04), Vector3(0.0, 0.1, -0.04), Vector3(0, 0, 90), "c22a1d"]]
		"baby": return [["s", Vector3(0.10, 0.40, 0), Vector3(-0.03, 0.0, 0.0), Vector3(0, 0, 90), "f0e4ea"], ["s", Vector3(0.085, 0.2, 0), Vector3(-0.10, 0.03, 0.035), Vector3(0, 0, 90), "d9c3e0"], ["s", Vector3(0.082, 0.150, 0), Vector3(0.190, 0.028, -0.026), Vector3.ZERO, "f0e4ea"]]
		"extinguisher": return [["c", Vector3(0.07, 0.07, 0.4), Vector3(0, -0.05, 0.04), Vector3.ZERO, "c22a1d"], ["b", Vector3(0.05, 0.08, 0.05), Vector3(0, 0.19, 0.04), Vector3.ZERO, "1c1d20"]]
		"cone": return [["c", Vector3(0.05, 0.008, 0.12), Vector3(0, 0.0, 0), Vector3.ZERO, "d9a45c"], ["s", Vector3(0.052, 0.09, 0), Vector3(0, 0.08, 0), Vector3.ZERO, "f3d9e0"]]
	return [["b", Vector3.ONE * 0.05, Vector3.ZERO, Vector3.ZERO, "ffffff"]]


static func mesh_of(n: String) -> Mesh:
	if n.begins_with("hs:"):
		return Utileria.malla(n.substr(3))
	n = "baby" if n.begins_with("baby") else n
	if not _made.has(n):
		_made[n] = _de_item(n.substr(5)) if n.begins_with("item:") else build(_parts(n))
	return _made[n]


## Los objetos propios ya traen el agarre en el origen; platos y productos vienen apoyados en el piso y aca se centran en la mano.
static func _de_item(id_: String) -> Mesh:
	var m := Models.item(id_)
	if Models.pack("items").has(id_):
		return m
	var b := m.get_aabb()
	var o := ArrayMesh.new()
	var st := SurfaceTool.new()
	for i in m.get_surface_count():
		st.clear()
		st.append_from(m, i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * minf(1.0, 0.42 / maxf(b.size.x, b.size.y))), Vector3(0, -b.size.y * (0.5 if _parado(b) else 0.12), 0) - Vector3(b.get_center().x, b.position.y, b.get_center().z)))
		st.commit(o)
		o.surface_set_material(i, m.surface_get_material(i))
	return o


static func _parado(b: AABB) -> bool: return b.size.x < 0.13 and b.size.y > b.size.x * 0.7


## Una pieza que no esta en el paquete de objetos va parada en la palma si es angosta, y si no entre las dos manos.
static func _agarre(n: String) -> String:
	var id_ := n.substr(5)
	if id_ in WIDE:
		return "two"
	return "up" if not n.begins_with("item:") or Models.pack("items").has(id_) or _parado(Models.item(id_).get_aabb()) else "two"


## Une las piezas en una sola malla con color por vertice.
static func build(parts: Array, rough := 0.5) -> ArrayMesh:
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	for p: Array in parts:
		var m: PrimitiveMesh
		var s: Vector3 = p[1]
		match p[0]:
			"b":
				m = BoxMesh.new()
				m.size = s
			"c":
				m = CylinderMesh.new()
				m.top_radius = s.x
				m.bottom_radius = s.y
				m.height = s.z
				m.radial_segments = 14
				m.rings = 0
			"s":
				m = SphereMesh.new()
				m.radius = s.x
				m.height = s.y
				m.radial_segments = 12
				m.rings = 6
			"t":
				m = TorusMesh.new()
				m.inner_radius = s.x
				m.outer_radius = s.y
				m.rings = 14
				m.ring_segments = 8
		var a := m.get_mesh_arrays()
		var r: Vector3 = p[3]
		var x := Transform3D(Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))), p[2])
		var b0 := v.size()
		var c := Color(p[4]).srgb_to_linear()
		for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
			v.append(x * q)
			co.append(c)
		for q: Vector3 in a[Mesh.ARRAY_NORMAL]:
			no.append(x.basis * q)
		for q: int in a[Mesh.ARRAY_INDEX]:
			ix.append(b0 + q)
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = no
	o[Mesh.ARRAY_COLOR] = co
	o[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = rough
	am.surface_set_material(0, mt)
	return am
