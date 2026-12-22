class_name TrackRegistry
## Circuitos instalados, en el orden de tracks/index.json.

static var _index: Array = []


static func _scan() -> void:
	if _index.is_empty():
		_index = load("res://tracks/index.json").data.tracks


static func ids() -> PackedStringArray:
	_scan()
	var r: PackedStringArray = []
	for t: Dictionary in _index:
		if not t.get("city", false):      # los de la ciudad se corren desde el mundo abierto
			r.append(t.id)
	return r


static func has(id: String) -> bool:
	return info(id).id == id


static func info(id: String) -> Dictionary:
	_scan()
	for t: Dictionary in _index:
		if t.id == id:
			return t
	return _index[0]


static func data(id: String) -> TrackData:
	return load("res://tracks/%s/data.res" % id)


static func scene_path(id: String) -> String:
	return "res://tracks/%s/track.scn" % id
