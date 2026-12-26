extends Node
## Cada renglon hablado de la historia tiene su voz (de quien juega, las dos) y se encuentra con la misma cuenta que hace el juego.
var faltan := []
var n := 0


func _ready() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/life/story.json"))
	for c: Dictionary in s.chapters:
		for st: Dictionary in c.steps:
			for sh: Array in st.get("shots", []):
				_mira("narra", sh[2])
			_lineas(st.get("lines", []))
			for sp: Array in st.get("spots", []):
				var r := String(sp[1]).split(": ", true, 1)
				if r.size() > 1 and (r[0] in ["yo", "akari"] or s.cast.has(r[0])):
					_mira(r[0], r[1])
				else:
					_mira("narra", sp[1])
		_lineas(c.get("next", []))
	for z: String in s.charla:
		for l: Variant in s.charla[z]:
			_mira("akari", l)
	var d := AudioManager.voz(StoryRun.clave_voz("akari", s.charla["d:neon"][0]))
	var mudos := 0      # sin pista de labios (tools/voces/labios.py) la boca no seguiria la voz
	var largos := 0
	for f: String in ResourceLoader.list_directory("res://assets/voces/"):
		if f.ends_with(".ogg"):
			var p := Rostro.pista(f.get_basename())
			if p.is_empty() or p[0].size() < 4:
				mudos += 1
			elif p[0][-1] > (load("res://assets/voces/" + f) as AudioStream).get_length() + 0.7:
				largos += 1
	print("labios: %d grabaciones sin pista, %d con la pista mas larga que el sonido" % [mudos, largos])
	print("voces: %d renglones, faltan %d; una dura %.1f s" % [n, faltan.size(), d])
	for f: String in faltan.slice(0, 20):
		print("FALTA ", f)
	get_tree().quit(0 if faltan.is_empty() and mudos + largos == 0 and d > 1.0 and n > 1200 else 1)


func _lineas(l: Array) -> void:
	for e: Variant in l:
		if e is Dictionary:
			if e.has("l"):
				_mira(e.l[0], e.l[1])
			for o: Array in e.get("op", []):
				if not String(o[0]).begins_with("("):
					_mira("yo", o[0])
				_lineas(o[1])
		else:
			_mira(e[0], e[1])


func _mira(who: String, t: String) -> void:
	if who == "yoru" or RegEx.create_from_string("[A-Za-zÁÉÍÓÚáéíóúñ]").search(t) == null:
		return
	n += 1
	for sex: String in (["m", "f"] if who == "yo" else ["m"]):
		if not ResourceLoader.exists("res://assets/voces/%s.ogg" % StoryRun.clave_voz(who, t, sex)):
			faltan.append("%s (%s): %s" % [who, sex, t])
