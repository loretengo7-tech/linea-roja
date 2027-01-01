extends Node
## Ropa y peinado de la gente de la historia: se eligen, se guardan, vuelven a lo suyo y cada combinacion se arma con su propia cabeza.
## godot --headless --path . res://tests/ropero_test.tscn

var n := 0
var mal := 0


func t(que: String, ok: bool) -> void:
	n += 1
	if not ok:
		mal += 1
		print("MAL  ", que)


func _ready() -> void:
	Estilo.set("anime", true)
	Life.new_game(0, {"name": "Ana", "surname": "Paz", "look": Gente.look("nagi_f")}, "vida")
	var s := Life.story
	for who: String in PagesPhone.ROPERO:
		var c := s.cast(who)
		var base := StoryRun.look_of(who)
		t(who + ": tiene cuerpo, cabeza y pelo", c.a_body != "" and c.a_cara != "" and c.a_hair != "")
		s.vestir(who, "f_buzo"); s.peinar(who, "bob", 6)
		var l := StoryRun.look_of(who)
		t(who + ": ropa, corte y color", l.a_body == "f_buzo" and l.a_hair == "bob" and int(l.hair) == 6 and l.a_cara == c.a_cara)
		var ida: Dictionary = JSON.parse_string(JSON.stringify(Life.s.story.ropa))
		t(who + ": se guarda", int(ida[who].hair) == 6 and ida[who].a_hair == "bob")
		s.vestir(who, c.a_body)
		t(who + ": la ropa vuelve y el corte queda", StoryRun.look_of(who).a_body == c.a_body and StoryRun.look_of(who).a_hair == "bob")
		s.peinar(who, c.a_hair, 6)
		t(who + ": todo lo suyo otra vez", s.ropa(who).is_empty() and str(StoryRun.look_of(who)) == str(base))
		var cuerpos: Array = [c.a_body] + Look.ANIME_F + Look.ROPA.keys().filter(func(k: String) -> bool: return Look.ROPA[k].sex == "f")
		var pelos: Array = [c.a_hair] + Look.ANIME_HAIR.filter(func(k: String) -> bool: return not k in Look.PELO_PROPIO)
		for i in maxi(cuerpos.size(), pelos.size()):
			var q: Dictionary = base.duplicate(true)
			q.a_body = cuerpos[i % cuerpos.size()]; q.a_hair = pelos[i % pelos.size()]
			var a := Look.anime(q)
			t("%s: %s con %s" % [who, q.a_body, q.a_hair], a.body == q.a_body and a.hair == q.a_hair and (a.cara == c.a_cara or (Look.ROPA[a.body].base if Look.ROPA.has(a.body) else a.body) == c.a_cara))
			var h := Human.create(q); add_child(h)
			t("%s: %s/%s tiene gestos" % [who, q.a_body, q.a_hair], Rostro.en(h) != null)
			await get_tree().process_frame
			h.queue_free()
	t("el cuerpo de Hoshi no se ofrece al crear a alguien", not "f_hoshi" in Look.ANIME_F and Look.ROPA.get("f_hoshi", {}).is_empty())
	t("Hoshi corre", RoadRace.LIST.estrellas[5][0][0] == "hoshi" and VehicleRegistry.config(RoadRace.LIST.estrellas[5][0][1]).two_wheels)
	t("Hoshi publica", Life.red.existe("hoshi"))
	print("RESULTADO ropero: %d bien, %d mal" % [n - mal, mal])
	get_tree().quit(mal)
