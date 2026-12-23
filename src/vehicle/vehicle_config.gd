class_name VehicleConfig
extends Resource
## Ficha completa de un auto. Un auto nuevo = una carpeta en res://vehicles/<id>/ con vehicle.tres y model.glb.

enum Drive { RWD, AWD, FWD }

@export_group("Identidad")
@export var id: String = ""
@export var display_name: String = ""
@export var brand: String = ""
@export var year: int = 2020
## race = disponible en el modo carreras; civil / work = solo en el mundo abierto.
@export_enum("race", "civil", "work") var category: String = "race"
@export_multiline var description: String = ""

@export_group("Modelo")
@export_file("*.glb", "*.gltf", "*.fbx", "*.tscn") var model_path: String = ""
## Livrea con textura: si es true el color elegido tiñe solo las zonas de color base de la livrea.
@export var has_livery: bool = false
@export var livery_key_color: Color = Color(0.02, 0.03, 0.12)
@export var default_paint: Color = Color(0.6, 0.02, 0.02)
@export_range(0, 1) var default_metallic: float = 0.6
@export_range(0, 1) var default_gloss: float = 0.9
@export var default_rim: Color = Color(0.25, 0.25, 0.26)

@export_group("Geometría")
## Mitad de la distancia entre ruedas, delante / detras (m).
@export var half_track_f: float = 0.8
@export var half_track_r: float = 0.8
## Posicion Z de cada eje (frente = -Z).
@export var axle_f: float = -1.4
@export var axle_r: float = 1.35
@export var radius_f: float = 0.34
@export var radius_r: float = 0.35
## Moto: la fisica usa cuatro apoyos juntos y el modelo se inclina.
@export var two_wheels: bool = false
@export var camber_f: float = 0.0
@export var camber_r: float = 0.0
## Ancho, alto y largo de la carroceria (m).
@export var size: Vector3 = Vector3(1.95, 1.25, 4.7)

@export_group("Masa")
@export var mass: float = 1600.0
## Altura del centro de gravedad y reparto de peso delantero (0-1).
@export var cg_height: float = 0.42
@export_range(0.3, 0.7) var weight_front: float = 0.48

@export_group("Motor")
@export var power_kw: float = 380.0
@export var power_rpm: float = 6500.0
@export var torque_nm: float = 600.0
@export var torque_rpm: float = 3500.0
@export var idle_rpm: float = 900.0
@export var redline: float = 7200.0
@export var gears: PackedFloat32Array = [3.8, 2.4, 1.7, 1.3, 1.02, 0.82, 0.68]
@export var final_drive: float = 3.2
@export var reverse_gear: float = 3.4
@export var shift_time: float = 0.12
@export var top_speed_kmh: float = 290.0
## Dato oficial, solo para la ficha del garaje.
@export var zero_to_100: float = 3.9

@export_group("Chasis")
@export var drive: Drive = Drive.RWD
@export_range(0, 1) var awd_front_share: float = 0.35
@export var grip: float = 1.12
@export var brake_decel: float = 11.5
@export_range(0.4, 0.8) var brake_bias: float = 0.6
@export var spring_hz: float = 2.2
@export var damping: float = 0.55
@export var suspension_travel: float = 0.16
@export var anti_roll: float = 0.5
@export var max_steer_deg: float = 34.0
@export var downforce: float = 1.2

@export_group("Audio")
## Prefijo de los bucles assets/audio/engine_<voz>_<rpm>_<on|off>.wav
@export var engine_voice: String = "v8"
@export var engine_pitch: float = 1.0
@export var exhaust_volume_db: float = 0.0

@export_group("Cámaras")
@export var hood_camera: Vector3 = Vector3(0, 1.02, -0.65)
@export var bumper_camera: Vector3 = Vector3(0, 0.52, -2.35)
@export var cockpit_camera: Vector3 = Vector3(-0.36, 1.02, 0.28)
@export var has_interior: bool = true

@export_group("Luces")
@export var headlights: Vector3 = Vector3(0.7, 0.65, -2.1)
@export var exhausts: PackedVector3Array = [Vector3(-0.55, 0.32, 2.3), Vector3(0.55, 0.32, 2.3)]


func wheelbase() -> float:
	return axle_r - axle_f


func drive_name() -> String:
	return ["Trasera", "Integral", "Delantera"][drive]


func horsepower() -> int:
	return int(round(power_kw * 1.35962))


## Barras 0-1 de la ficha del garaje, calculadas de los datos fisicos reales.
func ratings() -> Dictionary:
	return {
		"Velocidad": clampf(inverse_lerp(230.0, 360.0, top_speed_kmh), 0.05, 1.0),
		"Aceleración": clampf(inverse_lerp(5.5, 2.4, zero_to_100), 0.05, 1.0),
		"Frenado": clampf(inverse_lerp(9.0, 15.0, brake_decel), 0.05, 1.0),
		"Agarre": clampf(inverse_lerp(0.95, 1.5, grip + downforce * 0.06), 0.05, 1.0),
	}


## Marca y modelo, sin repetir la marca si ya esta en el nombre.
func full_name() -> String: return display_name if display_name.begins_with(brand) else brand + " " + display_name
