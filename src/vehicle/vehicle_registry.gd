class_name VehicleRegistry
## Descubre los autos instalados: cada subcarpeta de res://vehicles con un vehicle.tres.

static var _cache: Dictionary = {}
static var _order: PackedStringArray = []
static var _all: PackedStringArray = []


static func _scan() -> void:
	if not _order.is_empty():
		return
	# ResourceLoader.list_directory funciona igual en el editor y dentro del .pck exportado.
	for entry in ResourceLoader.list_directory("res://vehicles"):
		if not entry.ends_with("/"):
			continue
		var p := "res://vehicles/%svehicle.tres" % entry
		if ResourceLoader.exists(p):
			var c: VehicleConfig = load(p)
			_cache[c.id] = c
			_all.append(c.id)
			if c.category == "race":
				_order.append(c.id)
	_order.sort()
	_all.sort()
	assert(not _order.is_empty(), "No hay autos en res://vehicles")


## Todos, incluidos los civiles y de trabajo del mundo abierto.
static func all_ids() -> PackedStringArray:
	_scan()
	return _all


## Autos de carrera: los que ofrece el garaje del modo carreras.
static func ids() -> PackedStringArray:
	_scan()
	return _order


static func has(id: String) -> bool:
	_scan()
	return _cache.has(id)


static func config(id: String) -> VehicleConfig:
	_scan()
	return _cache.get(id, _cache[_order[0]])
