extends Node
## Las fiestas de la escuela por calendario: godot --headless --path . --fixed-fps 60 res://tests/fiesta_test.tscn

var w: OpenWorld
var bad := 0
var ok_n := 0


func t(what: String, ok: bool) -> void:
	print(("bien  " if ok else "FALLA ") + what)
	bad += int(not ok)
	ok_n += int(ok)


func _sec(s: float) -> void:
	for i in int(s * 60.0): await get_tree().process_frame


static func dia(mes: int, d: int) -> int:
	for i in 360:
		var f := Life.date(i)
		if int(f.month) == mes and int(f.day) == d: return i
	return -1


func _ready() -> void:
	SaveSystem.path = "user://test_fiesta_%d.json" % OS.get_process_id()
	Life.dir = "user://fiesta_%d_" % OS.get_process_id()
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Look.default_look()}, "vida")
	Life.bank.earn(5000.0, "prueba")
	w = load("res://scenes/open_world.tscn").instantiate()
	add_child(w)
	if not w.is_ready_to_show: await w.ready_to_show
	Life.campus.enroll()
	t("un dia cualquiera no hay fiesta", LifeCampus.fiesta(dia(4, 14)).is_empty())
	for q: Array in [[3, 8, "ingreso", "foto"], [9, 12, "deportes", "correr"], [10, 3, "cultura", "yatai"]]:
		Life.s.minutes = dia(q[0], q[1]) * 1440.0 + 9.5 * 60.0
		w.teleport(w.campus._lado(4.0, 6.0) + Vector3.UP * 0.3)
		await _sec(5.0)
		var c := w.campus
		t("%s: se arma en la puerta" % q[2], c.fiesta != null and c.fiesta.cual == q[2])
		t("%s: fase y sin clases" % q[2], c.phase == "fiesta" and not Life.campus.school_day() and Life.campus.now().i == -1)
		var afuera := c.kids.filter(func(k: CampusWorld.Kid) -> bool: return k.h.visible)
		t("%s: hay chicos afuera (%d)" % [q[2], afuera.size()], afuera.size() >= 4)
		if c.fiesta == null: continue
		var at: Vector3 = c._lado(0.0, 1.6) if q[3] == "foto" else c.fiesta.pista[0] if q[3] == "correr" else c.fiesta.puestos[0]
		w.walker.place(at + Vector3.UP * 0.2, 0.0)
		await _sec(1.0)
		var o := []
		c.prompts(o, w.walker.global_position)
		var mio := o.filter(func(e: Dictionary) -> bool: return e.data.do == q[3])
		t("%s: se puede %s" % [q[2], q[3]], mio.size() == 1)
		if q[3] == "foto":
			c.use(mio[0].data)
			o = []
			c.prompts(o, w.walker.global_position)
			t("ingreso: una sola foto por dia", o.filter(func(e: Dictionary) -> bool: return e.data.do == "foto").is_empty())
		if q[3] == "yatai" and mio.size():
			var plata: float = Life.bank.total()
			c.use(mio[0].data)
			t("cultura: se paga la comida", Life.bank.total() < plata)
		if q[3] == "correr":
			var k: CampusWorld.Kid = c.kids[0]
			var va := 0.0
			var p := k.pos
			for i in 900:
				await get_tree().process_frame
				va = maxf(va, k.pos.distance_to(p))
			t("deportes: los corredores corren (%.1f m)" % va, va > 8.0)
	Life.s.minutes = dia(4, 14) * 1440.0 + 9.5 * 60.0
	await _sec(3.0)
	t("al otro dia no queda nada", w.campus.fiesta == null)
	print("RESULTADO fiesta: %d bien, %d mal" % [ok_n, bad])
	get_tree().quit(bad)
