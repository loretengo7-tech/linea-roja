class_name Transit
extends RefCounted
## Red de transporte publico: paradas de colectivo (una linea circular), monorriel, taxis, aeropuerto.

const LINE_FARE := 2.0
const STOPS := [
	{"id": "norte", "name": "Barrio Norte", "pos": Vector3(-150, 0, -410.4), "yaw": PI},
	{"id": "motor", "name": "Distrito Automotor", "pos": Vector3(-310.4, 0, -340), "yaw": -PI / 2.0},
	{"id": "parque", "name": "Parque Central", "pos": Vector3(-289.6, 0, -40), "yaw": PI / 2.0},
	{"id": "centro", "name": "Núcleo", "pos": Vector3(40, 0, -110.4), "yaw": PI},
	{"id": "neon", "name": "Distrito Neón", "pos": Vector3(210.4, 0, 60), "yaw": PI / 2.0},
	{"id": "hospital", "name": "Hospital General", "pos": Vector3(140, 0, 189.6), "yaw": 0.0},
	{"id": "costa", "name": "Costanera", "pos": Vector3(-60, 0, 389.6), "yaw": 0.0},
	{"id": "marina", "name": "Marina y Puerto", "pos": Vector3(450, 0, 389.6), "yaw": 0.0},
	{"id": "este", "name": "Barrio Este", "pos": Vector3(589.6, 0, -40), "yaw": -PI / 2.0},
	{"id": "aero", "name": "Aeropuerto", "pos": Vector3(289.6, 0, -290), "yaw": -PI / 2.0},
]


static func bus_running(hour: float) -> bool:
	return hour >= 5.0 or hour < 1.0


static func next_bus(minutes: float) -> int:
	return int(12.0 - fmod(minutes, 12.0)) + 1
