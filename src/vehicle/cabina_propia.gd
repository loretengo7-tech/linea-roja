@tool
class_name CabinaPropia
## Medidas de la cabina de los autos cuyo modelo ya trae su interior: ojos, volante, relojes, pantalla del mapa y espejos.
## Todo en metros, en el espacio del auto (-z adelante, conductor a la izquierda). Salen de medir cada modelo con rayos, no a ojo.
##   volante: centro, inclinacion en grados, radio que abarca y cuanto hacia atras (tools/volante_aparte.gd lo separa al importar)
##   aro: por donde lo agarran las manos (9 y 3): radio al medio, cuanto mas cerca de quien maneja y medio grosor (ancho, fondo)
##   asiento: alto del almohadon de atras para adelante (z, y), alto del piso y hasta donde llegan los pies
##   relojes y mapa: centro, tamaño e inclinacion; `giro` los vuelve hacia quien maneja; `marco` arma la pantalla donde el modelo no trae ninguna
##   espejo y lados: centro, tamaño, inclinacion y giro; `lados` es el izquierdo, el derecho sale espejado
const DE := {
	"veneno": {
		"asiento": {"perfil": [Vector2(0.12, 0.43), Vector2(0.07, 0.34), Vector2(0.02, 0.25), Vector2(-0.03, 0.21), Vector2(-0.08, 0.24), Vector2(-0.18, 0.27), Vector2(-0.28, 0.32), Vector2(-0.38, 0.37), Vector2(-0.48, 0.36), Vector2(-0.5, 0.19)], "piso": 0.19, "pedal": -0.8},
		"ojo": Vector3(-0.373, 0.965, 0.02), "aro": [0.162, 0.001, Vector2(0.015, 0.024)], "volante": [Vector3(-0.373, 0.753, -0.396), 15.1, 0.20, 0.085],
		"relojes": [Vector3(-0.373, 0.796, -0.634), Vector2(0.25, 0.101), 5.0], "mapa": [Vector3(0.03, 0.838, -0.70), Vector2(0.16, 0.086), 8.0], "giro": -0.20, "marco": true,
		"espejo": [Vector3(-0.003, 1.004, -0.498), Vector2(0.196, 0.052), -12.0, 0.0], "lados": [Vector3(1.020, 0.876, -0.608), Vector2(0.190, 0.060), -11.0, 0.33]},
	"laferrari": {
		"asiento": {"perfil": [Vector2(0.13, 0.33), Vector2(0.08, 0.2), Vector2(-0.02, 0.18), Vector2(-0.12, 0.2), Vector2(-0.22, 0.25), Vector2(-0.32, 0.27), Vector2(-0.38, 0.27), Vector2(-0.42, 0.24), Vector2(-0.47, 0.2), Vector2(-0.52, 0.17), Vector2(-0.57, 0.14)], "piso": 0.12, "pedal": -0.8},
		"ojo": Vector3(-0.321, 0.94, 0.03), "aro": [0.150, 0.008, Vector2(0.023, 0.026)], "volante": [Vector3(-0.321, 0.706, -0.367), 14.2, 0.20, 0.085],
		"relojes": [Vector3(-0.321, 0.738, -0.600), Vector2(0.190, 0.077), 6.0], "mapa": [Vector3(0.04, 0.772, -0.74), Vector2(0.16, 0.086), 8.0], "giro": -0.20, "marco": true,
		"espejo": [Vector3(0.006, 0.979, -0.338), Vector2(0.212, 0.036), 0.0, 0.0], "lados": [Vector3(0.962, 0.911, -0.460), Vector2(0.150, 0.108), -5.0, 0.44]},
	"amg_gt3": {
		"asiento": {"perfil": [Vector2(0.76, 0.44), Vector2(0.71, 0.36), Vector2(0.66, 0.27), Vector2(0.61, 0.22), Vector2(0.51, 0.18), Vector2(0.41, 0.18), Vector2(0.36, 0.19), Vector2(0.26, 0.24), Vector2(0.16, 0.32), Vector2(0.11, 0.32), Vector2(0.06, 0.28), Vector2(0.01, 0.21), Vector2(-0.04, 0.18), Vector2(-0.09, 0.11)], "piso": 0.11, "pedal": -0.2},
		"ojo": Vector3(-0.407, 0.99, 0.66), "aro": [0.1505, 0.001, Vector2(0.0165, 0.020)], "volante": [Vector3(-0.407, 0.727, 0.207), -2.5, 0.19, 0.05],
		"relojes": [Vector3(-0.407, 0.788, -0.092), Vector2(0.176, 0.071), 5.0], "mapa": [Vector3(-0.100, 0.822, -0.020), Vector2(0.150, 0.100), 0.0], "giro": -0.24,
		"espejo": [Vector3(-0.001, 1.082, -0.002), Vector2(0.205, 0.078), 0.0, 0.0], "lados": [Vector3(0.951, 0.929, 0.052), Vector2(0.180, 0.100), 0.0, 0.42]},
	"bmw_m4": {
		"asiento": {"perfil": [Vector2(0.22, 0.59), Vector2(0.17, 0.45), Vector2(0.12, 0.43), Vector2(-0.03, 0.43), Vector2(-0.18, 0.43), Vector2(-0.34, 0.45), Vector2(-0.36, 0.27)], "piso": 0.27, "pedal": -0.75},
		"ojo": Vector3(-0.394, 1.16, 0.12), "aro": [0.1815, -0.001, Vector2(0.0175, 0.0245)], "volante": [Vector3(-0.394, 0.910, -0.352), 16.7, 0.215, 0.06],
		"relojes": [Vector3(-0.394, 0.912, -0.744), Vector2(0.255, 0.103), 4.5], "mapa": [Vector3(0.036, 0.922, -0.609), Vector2(0.262, 0.096), 23.0], "giro": 0.0,
		"espejo": [Vector3(-0.024, 1.227, -0.299), Vector2(0.246, 0.055), 0.0, 0.0], "lados": [Vector3(0.940, 1.031, -0.442), Vector2(0.170, 0.108), 0.0, 0.46]},
	"lexus_lc500": {
		"asiento": {"perfil": [Vector2(0.26, 0.44), Vector2(0.16, 0.32), Vector2(0.06, 0.33), Vector2(-0.04, 0.355), Vector2(-0.2, 0.355), Vector2(-0.22, 0.16)], "piso": 0.16, "pedal": -0.72},
		"ojo": Vector3(-0.319, 0.99, 0.16), "aro": [0.172, 0.028, Vector2(0.0205, 0.021)], "volante": [Vector3(-0.319, 0.693, -0.358), 15.4, 0.205, 0.085],
		"relojes": [Vector3(-0.319, 0.774, -0.520), Vector2(0.230, 0.093), 4.5], "mapa": [Vector3(0.02, 0.752, -0.630), Vector2(0.240, 0.082), 5.0], "giro": 0.0,
		"espejo": [Vector3(-0.005, 1.021, -0.108), Vector2(0.186, 0.058), 0.0, 0.0], "lados": [Vector3(0.848, 0.857, -0.482), Vector2(0.130, 0.056), 5.0, 0.32]}}


## Desde donde se mira en la vista interior.
static func ojo(c: VehicleConfig) -> Vector3:
	return DE[c.id].ojo if DE.has(c.id) else c.cockpit_camera


## La butaca de quien maneja. En los autos cuya cabina arma Puesto sale de la misma cuenta que la dibuja.
static func asiento(c: VehicleConfig) -> Dictionary:
	if DE.has(c.id): return DE[c.id].asiento
	var e := c.cockpit_camera
	var y := e.y - 0.70
	return {"perfil": [Vector2(e.z + 0.18, y + 0.14), Vector2(e.z + 0.10, y + 0.01), Vector2(e.z, y), Vector2(e.z - 0.12, y + 0.015), Vector2(e.z - 0.22, y + 0.02), Vector2(e.z - 0.27, y - 0.03), Vector2(e.z - 0.29, y - 0.09)],
		"piso": maxf(e.y - 1.06, minf(0.12, y - 0.10)), "pedal": e.z - 0.80}


static func eje(grados: float) -> Vector3:
	return Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(grados))
