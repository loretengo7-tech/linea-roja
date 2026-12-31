class_name Frentes
extends RefCounted
## El mal tiempo entra por el oeste y tarda horas en cruzar el pais: lo que a la mañana moja Fukuoka llega a Osaka al mediodia, a Tokio a la tarde y a
## Sapporo de noche. No hay un sorteo por ciudad: es el mismo pronostico de siempre (Life.forecast, que es el de Shibuya) leido antes o despues segun
## donde se este, asi el cielo, el telefono, la tele y los aeropuertos dicen lo mismo y nada de esto se guarda en la partida.

const VEL := 2050.0            ## unidades del pais por hora
const TOKIO := Vector2(2600, -8300)
## Los barrios de Tokio estan juntos en el mapa del juego, pero no en la ciudad: minutos contra Shibuya.
const CERCA := {"shibuya": 0.0, "tokio": -15.0, "akihabara": -25.0}
const BOLETIN := ["fukuoka", "hiroshima", "osaka", "nagoya", "shibuya", "sapporo"]

static var _pos: Dictionary = {}


static func _lee() -> void:
	if _pos.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pais/pais.json"))
		_pos = (d as Dictionary).get("pos", {}) if d is Dictionary else {}
		if _pos.is_empty(): _pos = {"shibuya": [TOKIO.x, TOKIO.y]}


## Minutos que hay que adelantar el pronostico de Shibuya para leer el de un punto: positivo al oeste (ahi llueve antes), negativo al norte.
static func en(x: float, z: float) -> float:
	return roundf(((TOKIO.x - x) + minf(z - TOKIO.y, 0.0) * 0.55) / VEL * 6.0) * 10.0


static func de(id: String) -> float:
	if CERCA.has(id): return CERCA[id]
	_lee()
	return en(_pos[id][0], _pos[id][1]) if _pos.has(id) else 0.0


## Horas en punto en que puede cambiar el tiempo dentro de `horas`, contando que en el lugar los tramos no caen en hora justa.
static func cortes(m: float, horas: int, adel: float) -> PackedFloat64Array:
	var o := PackedFloat64Array([m])
	var r := fposmod(-adel, 60.0)
	for k in horas + 1:
		for q: float in ([0.0, r] if r > 0.5 else [0.0]):
			var t := (floorf(m / 60.0) + k) * 60.0 + q
			if t > m and t <= m + horas * 60.0: o.append(t)
	return o


## Lo que hay ahora en cada ciudad del boletin: [[id, clima]].
static func boletin() -> Array:
	return BOLETIN.map(func(id: String) -> Array: return [id, Life.weather() if Life.shared_weather != "" else Life.tiempo_en(Life.s.minutes, de(id))])
