extends Node
## Que el cuerpo se mueva como el de una persona: en cada gesto y al pasar de uno a otro, ninguna mano adentro del cuerpo o de la cabeza
## y ningun hueso que pegue un salto. -- [gestos,separados] [detalle]
const HUESOS := ["Spine2", "Head", "L UpperArm", "L Forearm", "L Hand", "R UpperArm", "R Forearm", "R Hand"]
const DT := 1.0 / 60.0
var malas := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Life.new_game(3, {"name": "Alex", "surname": "Vega", "look": Look.default_look()}, "libre")
	var todos := {}
	for m: String in Escena.MANOS:
		for g: String in Escena.MANOS[m]:
			todos[g] = m
	for g: String in PoseDrama.P:
		if not todos.has(g):
			todos[g] = "sereno"
	todos.erase("")
	var L: Array = a[0].split(",") if a.size() and a[0] != "" else todos.keys()
	var filas := []
	var gente := []
	for sex: String in (OS.get_environment("GENTE") if OS.has_environment("GENTE") else "akari,ren").split(","):
		var look := StoryRun.look_of(sex)
		for g: String in L:
			var h := Human.create(look)
			add_child(h)
			h.anim.stop()
			Rostro.en(h)
			var c := Cuerpo.en(h)
			var pose := {}
			c.cuidado.modification_processed.connect(func() -> void:      # la pose de verdad, con el cuerpo y la mirada ya sumados
				for n: String in HUESOS + ["L Finger2", "R Finger2"]:
					pose[n] = h.skeleton.get_bone_global_pose(h.skeleton.find_bone("Bip01 " + n)))
			h.play("idle", 1.0, 0.0)
			var r := {"g": g, "s": sex, "salto": 0.0, "mano": 0.0, "torso": 9.0, "cabeza": 9.0, "en": "", "hueso": ""}
			filas.append(r)
			gente.append([h, c, g, pose, [], r])
	for i in 390:      # 30 cuadros quieto; entra, se queda y vuelve; con voz y con el animo mas movido que le toca
		for q: Array in gente:
			var h: Human = q[0]
			var c: Cuerpo = q[1]
			if i == 30:
				h.play(q[2], 1.0, 0.5)
				c.poner(todos.get(q[2], "llanto"))
			elif i == 290:
				h.play("idle", 1.0, 0.55)
			c.voz = 0.5 + 0.5 * sin(i * 0.19) if i > 30 and i < 230 else -1.0
			c.fuerza = 0.3 if q[2] in Escena.TOCA else 1.0
		await get_tree().process_frame
		if i > 20:
			for q: Array in gente:
				_mide(q[0], q[5], q[4], i, q[3], q[1].cuidado)
	for r: Dictionary in filas:
		var toca: bool = r.g in ["tapa_boca", "manos_boca", "mano_mejilla", "mano_nuca", "llora", "llora_rodillas", "seca_lagrima", "seca_frente", "tapa_sol", "estornuda"]
		var mal: bool = r.salto > 20.0 or r.mano > 3.6 or r.torso < -0.015 or r.cabeza < (0.075 if toca else 0.10)
		malas += int(mal)
		if mal or a.size() > 1:
			print("%s %-15s %s giro %.1f rad/s  mano %.1f m/s  al torso %.3f  a la cabeza %.3f  %s" % ["MAL" if mal else "ok ", r.g, r.s, r.salto, r.mano, r.torso, r.cabeza, r.hueso + " | " + r.en])
	print("gestos: %d, con problemas: %d" % [filas.size(), malas])
	get_tree().quit(1 if malas else 0)


func _mide(h: Human, r: Dictionary, antes: Array, i: int, _pose: Dictionary, cuidado: Cuerpo.Cuidado) -> void:
	var sk := h.skeleton
	var ahora := []
	for n: String in HUESOS:
		ahora.append(_pose[n])
	var pecho: Transform3D = ahora[0]
	var pr := sk.get_bone_global_rest(sk.find_bone("Bip01 Spine2"))
	var a_reposo := pr * pecho.affine_inverse()      # lleva todo al cuerpo derecho
	var cab: Transform3D = ahora[1]
	var cara := cab.origin + (cab.basis * sk.get_bone_global_rest(sk.find_bone("Bip01 Head")).basis.inverse()) * Vector3(0, 0.06, 0.02)
	for q: Array in [["L", 4], ["R", 7]]:
		var m: Transform3D = ahora[q[1]]
		var dedo := (_pose[q[0] + " Finger2"] as Transform3D).origin
		var palma := m.origin.lerp(dedo, 0.6)
		var p := a_reposo * palma - pr.origin
		var e := cuidado.contorno(p.y)      # el contorno medido de ese cuerpo, sin el margen que se deja el juego
		if e.x > 0.0:
			var d := (Vector2(p.x / e.x, (p.z - e.z) / e.y).length() - 1.0) * minf(e.x, e.y)
			if d < r.torso:
				r.torso = d
				r.en = "%s cuadro %d %s" % [q[0], i, p.snapped(Vector3.ONE * 0.01)]
		r.cabeza = minf(r.cabeza, palma.distance_to(cara))
	if not antes.is_empty():
		for k in HUESOS.size():
			var g: float = (antes[k].basis.get_rotation_quaternion() as Quaternion).angle_to(ahora[k].basis.get_rotation_quaternion()) / DT
			if g > r.salto:
				r.salto = g
				r.hueso = "%s@%d" % [HUESOS[k], i]
			if k in [4, 7]:
				r.mano = maxf(r.mano, antes[k].origin.distance_to(ahora[k].origin) / DT)
	if OS.has_environment("VER") and antes.size():
		print(i, " ", HUESOS[1], " ", snappedf((antes[1].basis.get_rotation_quaternion() as Quaternion).angle_to(ahora[1].basis.get_rotation_quaternion()) / DT, 0.1), " mirada ", h.rostro._giro, " cur ", h.current)
	antes.assign(ahora)
