extends Node3D
## La mochila rebota al caminar, se aquieta al parar y nunca se mete en la espalda.
## godot --headless --path . --fixed-fps 60 res://tests/mochila_test.tscn
var bien := 0
var mal := 0


func t(q: String, ok: bool) -> void:
	bien += int(ok)
	mal += int(not ok)
	print("  %s %s" % ["bien" if ok else "MAL ", q])


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.5, 6)
	var l := Look.default_look()
	l.acc = ["backpack"]
	var h := Human.create(l)
	add_child(h)
	var m: Mochila = h.find_children("*", "Mochila", true, false)[0]
	t("la mochila cuelga hacia atras %s" % m.mesh.get_aabb(), m.mesh.get_aabb().get_center().z < 0.0)
	var base := m.transform
	h.play("walk")
	for i in 30: await get_tree().process_frame
	var abre := 0.0
	var sube := Vector2(9, -9)
	var mete := 0.0
	for i in 240:
		h.position.z -= 1.4 / 60.0
		h.position.y = absf(sin(i * 0.105)) * 0.03
		cam.position.z = h.position.z + 6.0
		await get_tree().process_frame
		var g := base.affine_inverse() * m.transform
		var w := g.basis.get_euler().x
		abre = maxf(abre, w)
		mete = minf(mete, w)
		sube = Vector2(minf(sube.x, g.origin.y), maxf(sube.y, g.origin.y))
	t("rebota: se abre %.1f grados y sube y baja %.1f mm" % [rad_to_deg(abre), (sube.y - sube.x) * 1000.0], abre > 0.01 and abre < 0.17 and sube.y - sube.x > 0.004)
	t("nunca hacia adentro", mete > -0.001)
	h.play("idle")
	for i in 150: await get_tree().process_frame
	t("al parar se queda quieta", (base.affine_inverse() * m.transform).basis.get_euler().x < 0.02)
	print("RESULTADO mochila: %d bien, %d mal" % [bien, mal])
	get_tree().quit()
