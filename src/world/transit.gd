class_name Transit
extends RefCounted
## Red de transporte publico: paradas de colectivo (una linea circular), monorriel, taxis, aeropuerto.

const LINE_FARE := 2.0
const TRAIN_FARE := 6.0
const TRAIN_MIN := 24.0
const TRAIN := Vector3(37.5, 0.15, -106.5)          ## anden del tren directo a Shibuya, junto a la parada de Nucleo
const HIGHWAY := Vector3(697.0, 0.0, 250.0)         ## subida a la autopista, en la avenida del este
## `yaw`: el frente abierto del refugio (+Z local) mira a la calzada. Van entre farol y farol (a 37,5 m de una esquina).
const STOPS := [
	{"id": "norte", "name": "Barrio Norte", "pos": Vector3(-162.5, 0, -410.4), "yaw": 0.0},
	{"id": "motor", "name": "Distrito Automotor", "pos": Vector3(-310.4, 0, -362.5), "yaw": PI / 2.0},
	{"id": "parque", "name": "Parque Central", "pos": Vector3(-289.6, 0, -62.5), "yaw": -PI / 2.0},
	{"id": "centro", "name": "Núcleo", "pos": Vector3(37.5, 0, -110.4), "yaw": 0.0},
	{"id": "neon", "name": "Distrito Neón", "pos": Vector3(210.4, 0, 37.5), "yaw": -PI / 2.0},
	{"id": "hospital", "name": "Hospital General", "pos": Vector3(137.5, 0, 189.6), "yaw": 0.0},
	{"id": "costa", "name": "Costanera", "pos": Vector3(-62.5, 0, 389.6), "yaw": 0.0},
	{"id": "marina", "name": "Marina y Puerto", "pos": Vector3(437.5, 0, 389.6), "yaw": 0.0},
	{"id": "este", "name": "Barrio Este", "pos": Vector3(589.6, 0, -62.5), "yaw": PI / 2.0},
	{"id": "aero", "name": "Aeropuerto", "pos": Vector3(289.6, 0, -262.5), "yaw": PI / 2.0},
]


static func bus_running(hour: float) -> bool:
	return hour >= 5.0 or hour < 1.0


static func next_bus(minutes: float) -> int:
	return int(12.0 - fmod(minutes, 12.0)) + 1
