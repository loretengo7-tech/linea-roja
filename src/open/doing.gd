class_name Doing
extends Node
## Usar las cosas con el cuerpo: que animacion, que objeto en la mano y donde se para o se sienta el personaje para cada mueble.
## Las cortas terminan solas; las largas (bailar, tocar, entrenar, mirar tele...) siguen hasta que te movés o tocás "Terminar".

## Campos: t texto · a animacion · p objeto · at front (de frente), on (encima), seat (asiento mas cercano), here (donde estas), path (recorrido)
##   gap distancia al frente · o lugar sobre el mueble · y giro en grados · s segundos (0 = hasta terminar) · m minutos de juego (cada 10 s si es larga)
##   fx necesidades (total, o cada 10 s si es larga) · xp habilidades · snd sonido · fxn particulas · say aviso al terminar · deed · gym
const D := {
	# gimnasio
	"run": {"t": "Correr en la cinta", "a": "run", "at": "on", "o": Vector3(0, 0.19, 0.12), "y": 180, "m": 6.0, "gym": 1.0},
	"bench": {"t": "Levantar pesas", "a": "bench_lift", "p": "barbell", "at": "on", "o": Vector3(0, 0.06, 0.02), "m": 6.0, "gym": 1.2},
	"curl": {"t": "Entrenar brazos", "a": "curl", "p": "dumbbells", "gap": 0.55, "y": 180, "m": 6.0, "gym": 1.0},
	"squat": {"t": "Hacer sentadillas", "a": "squat", "p": "barbell", "gap": 0.75, "y": 180, "m": 6.0, "gym": 1.2},
	"bike": {"t": "Pedalear", "a": "cycle", "at": "on", "o": Vector3(0, 0.02, -0.24), "m": 6.0, "gym": 1.0},
	"box": {"t": "Boxear", "a": "punch", "gap": 0.24, "m": 5.0, "gym": 1.1},
	"yoga": {"t": "Hacer yoga", "a": "yoga", "at": "on", "o": Vector3(0, 0.01, 0), "m": 6.0, "gym": 0.5, "fx": {"stress": -9.0}},
	"situp": {"t": "Hacer abdominales", "a": "situp", "at": "on", "o": Vector3(0, 0.01, 0), "m": 5.0, "gym": 1.0},
	"pushup": {"t": "Hacer flexiones", "a": "pushup", "at": "here", "m": 5.0, "gym": 1.0},
	"jacks": {"t": "Saltos de tijera", "a": "jacks", "at": "here", "m": 5.0, "gym": 0.9},
	# musica, arte y juegos
	"guitar": {"t": "Tocar la guitarra", "a": "guitar_up", "sit": "guitar", "p": "guitar", "at": "seat", "gap": 0.6, "y": 180, "m": 6.0, "fx": {"stress": -7.0}, "xp": {"style": 2.0}, "fxn": "note", "snd": "guitar", "say": ["Lindo tema", "Bajó el estrés y mejoró tu estilo."]},
	"drums": {"t": "Tocar la batería", "a": "drums", "p": "sticks", "at": "on", "o": Vector3(0, 0.08, -0.72), "m": 6.0, "fx": {"stress": -8.0, "energy": -1.5}, "xp": {"style": 2.0}, "fxn": "note", "snd": "drums"},
	"piano": {"t": "Tocar el piano", "a": "piano", "at": "on", "o": Vector3(0, 0.03, 0.92), "y": 180, "m": 6.0, "fx": {"stress": -7.0}, "xp": {"style": 2.5}, "fxn": "note", "snd": "piano"},
	"sing": {"t": "Cantar", "a": "sing", "p": "mic", "at": "here", "m": 6.0, "fx": {"stress": -8.0}, "xp": {"style": 2.0}, "fxn": "note", "snd": "piano"},
	"vinyl": {"t": "Poner un vinilo y bailar", "a": "groove", "gap": 0.8, "y": 180, "m": 6.0, "fx": {"stress": -9.0}, "fxn": "note", "snd": "guitar"},
	"paint": {"t": "Pintar un cuadro", "a": "paint", "p": "brush", "gap": 0.28, "m": 10.0, "fx": {"stress": -8.0}, "xp": {"style": 3.0}, "say": ["Quedó hermoso", "Mejoró tu estilo."]},
	"scope": {"t": "Mirar las estrellas", "a": "scope", "at": "on", "o": Vector3(0, 0.0, -0.78), "m": 8.0, "fx": {"stress": -8.0}},
	"darts": {"t": "Tirar dardos", "a": "darts", "p": "dart", "gap": 1.7, "loop": true, "m": 5.0, "fx": {"stress": -6.0}},
	"foos": {"t": "Jugar al metegol", "a": "foos", "gap": 0.32, "m": 5.0, "fx": {"stress": -8.0}},
	"paddle": {"t": "Jugar al ping-pong", "a": "paddle", "p": "paddle", "at": "on", "o": Vector3(-1.75, 0, 0.1), "y": -90, "m": 5.0, "fx": {"stress": -8.0, "energy": -1.0}, "xp": {"fitness": 2.0}},
	"cue": {"t": "Practicar pool", "a": "cue", "p": "cue", "gap": 0.42, "m": 5.0, "fx": {"stress": -7.0}},
	"console": {"t": "Jugar a la consola", "a": "gamepad_up", "sit": "gamepad", "p": "gamepad", "at": "seat", "gap": 1.2, "m": 6.0, "fx": {"stress": -8.0, "energy": -0.6}},
	"arcade": {"t": "Jugar", "a": "arcade", "gap": 0.30, "m": 0.0},
	"rod": {"t": "Pescar", "a": "fish", "p": "rod", "at": "here", "m": 0.0},
	# higiene
	"hands": {"t": "Lavarse las manos", "a": "wash", "gap": 0.24, "s": 3.0, "m": 2.0, "fx": {"hygiene": 9.0}, "snd": "shower"},
	"teeth": {"t": "Cepillarse los dientes", "a": "brush", "p": "tooth", "gap": 0.28, "s": 4.5, "m": 3.0, "fx": {"hygiene": 12.0, "comfort": 3.0}, "say": ["Sonrisa brillante", ""]},
	"comb": {"t": "Peinarse", "a": "comb", "p": "comb", "gap": 0.5, "s": 4.0, "m": 4.0, "fx": {"hygiene": 5.0, "comfort": 4.0}, "xp": {"style": 3.0}, "say": ["Impecable", ""]},
	"shower": {"t": "Ducharse", "a": "scrub", "at": "on", "o": Vector3(0, 0.05, 0.0), "s": 7.0, "fxn": "shower", "snd": "shower", "clean": 0.0, "say": ["Como nuevo", "Higiene completa."]},
	"bath": {"t": "Darse un baño", "a": "bathe", "at": "on", "o": Vector3(-0.05, 0.12, 0), "y": 90, "s": 9.0, "fxn": "steam", "snd": "shower", "clean": 14.0, "say": ["Qué relax", "Higiene completa y menos estrés."]},
	"toilet": {"t": "Usar el baño", "a": "sit", "at": "on", "o": Vector3(0, -0.02, 0.1), "s": 3.5, "m": 4.0, "fx": {"comfort": 12.0}, "end": "flush"},
	# casa y cocina
	"drink": {"t": "Tomar agua", "a": "sip", "p": "glass", "gap": 0.42, "s": 3.0, "m": 2.0, "fx": {"thirst": 22.0}, "snd": "drink"},
	"toast": {"t": "Servirse una copa", "a": "sip", "p": "wine", "gap": 0.4, "s": 3.2, "m": 4.0, "fx": {"thirst": 6.0, "stress": -8.0}, "snd": "drink"},
	"laundry": {"t": "Lavar la ropa", "a": "load", "p": "shirt", "gap": 0.42, "s": 4.0, "m": 30.0, "fx": {"hygiene": 14.0}, "say": ["Ropa limpia", ""]},
	"fold": {"t": "Doblar la ropa", "a": "fold", "p": "shirt", "gap": 0.4, "s": 4.0, "m": 8.0, "fx": {"comfort": 8.0}, "say": ["Todo ordenado", ""]},
	"dishes": {"t": "Lavar los platos", "a": "wash", "p": "sponge", "gap": 0.24, "s": 5.0, "m": 8.0, "fx": {"comfort": 7.0}, "snd": "shower", "say": ["Cocina reluciente", ""]},
	"sweep": {"t": "Barrer", "a": "sweep", "p": "broom", "at": "here", "m": 6.0, "fx": {"comfort": 6.0, "stress": -2.0}},
	"water": {"t": "Regar", "a": "water", "p": "can", "gap": 0.35, "s": 4.0, "m": 3.0, "fx": {"stress": -5.0, "comfort": 3.0}, "say": ["Creciendo fuerte", "Las plantas te lo agradecen."]},
	"garden": {"t": "Cuidar las flores", "a": "plant", "gap": 0.3, "s": 5.0, "m": 10.0, "fx": {"stress": -9.0}},
	# descanso
	"read": {"t": "Leer", "a": "read", "sit": "read_sit", "p": "book", "at": "seat", "gap": 0.45, "y": 180, "m": 9.0, "fx": {"stress": -4.0}, "xp": {"business": 2.5}},
	"tv": {"t": "Mirar TV", "a": "idle2", "sit": "watch", "sp": "remote", "at": "seat", "gap": 1.6, "m": 8.0, "fx": {"stress": -5.0, "comfort": 2.0}},
	"fish": {"t": "Mirar los peces", "a": "idle2", "gap": 0.5, "m": 6.0, "fx": {"stress": -8.0}},
	"warm": {"t": "Sentarse junto al fuego", "a": "warm", "gap": 0.75, "m": 6.0, "fx": {"stress": -7.0, "comfort": 3.0}},
	"sun": {"t": "Tomar sol", "a": "lounge", "at": "on", "o": Vector3(0, 0.30, 0.05), "m": 9.0, "fx": {"stress": -8.0, "energy": 1.0}},
	"soak": {"t": "Relajarse", "a": "sit_relax", "at": "on", "o": Vector3(0, -0.10, -0.52), "m": 7.0, "fx": {"stress": -10.0, "hygiene": 2.0}, "fxn": "steam"},
	"massage": {"t": "Hacerse un masaje", "a": "sit_relax", "at": "on", "o": Vector3(0, 0.05, 0.14), "m": 6.0, "fx": {"stress": -11.0, "energy": 1.0}},
	"hammock": {"t": "Hamacarse", "a": "sway", "at": "on", "o": Vector3(0.15, 0.50, 0), "y": 90, "m": 8.0, "fx": {"stress": -9.0, "energy": 1.0}},
	"swing": {"t": "Hamacarse", "a": "sit_relax", "at": "on", "o": Vector3(0, 0.08, 0.08), "m": 6.0, "fx": {"stress": -7.0}, "rock": 0.10},
	"rock": {"t": "Mecerse", "a": "sit", "at": "on", "o": Vector3(0, 0.06, 0.10), "m": 6.0, "fx": {"stress": -6.0}, "rock": 0.07},
	"bounce": {"t": "Saltar", "a": "bounce", "at": "on", "o": Vector3(0, 0.55, 0), "m": 4.0, "fx": {"stress": -9.0, "energy": -1.5}, "xp": {"fitness": 2.0}},
	"slide": {"t": "Tirarse por el tobogán", "a": "slide", "at": "path", "s": 2.6, "fx": {"stress": -6.0}},
	"tent": {"t": "Meterse en la carpa", "a": "floor", "at": "on", "o": Vector3(0, 0.0, 0), "m": 6.0, "fx": {"stress": -6.0}},
	"wish": {"t": "Pedir un deseo", "a": "pray", "gap": 0.6, "s": 4.0, "m": 2.0, "fx": {"stress": -6.0}, "say": ["Deseo pedido", "Que se cumpla."]},
	"coin": {"t": "Tirar una moneda", "a": "darts", "gap": 0.8, "s": 1.6, "fx": {"stress": -4.0}, "end": "splash", "say": ["Deseo pedido", "Que se cumpla."]},
}
## Que se puede hacer con cada mueble (ademas de Interior.USES).
const F := {
	"treadmill": ["run"], "weights": ["bench", "squat"], "bench_press": ["bench", "squat"], "dumbbells": ["curl"], "bike_static": ["bike"], "punching_bag": ["box"], "yoga_mat": ["yoga", "situp"],
	"guitar": ["guitar"], "drums": ["drums"], "piano": ["piano"], "speaker": ["sing"], "record_player": ["vinyl"], "easel": ["paint"], "telescope": ["scope"], "dartboard": ["darts"], "foosball": ["foos"], "pingpong": ["paddle"], "pool_table": ["cue"], "console": ["console"],
	"sink_bath": ["hands", "teeth"], "vanity_oak": ["hands", "teeth"], "vanity_double": ["hands", "teeth"], "mirror_full": ["comb"], "vanity": ["comb"], "shower": ["shower"], "shower_glass": ["shower"], "bathtub": ["bath"], "bathtub_free": ["bath"], "ofuro": ["bath"], "toilet": ["toilet"], "toilet_wall": ["toilet"],
	"kitchen_sink": ["drink", "dishes"], "sink_w": ["drink", "dishes"], "sink_n": ["drink", "dishes"], "sink_g": ["drink", "dishes"], "sink_b": ["drink", "dishes"], "bar_cart": ["toast"], "wine_rack": ["toast"], "washer": ["laundry"], "dryer_stack": ["laundry"], "laundry_basket": ["fold"],
	"plant_large": ["water"], "plant_small": ["water"], "plant_monstera": ["water"], "plant_snake": ["water"], "plant_ficus": ["water"], "bonsai": ["water"], "green_wall": ["water"], "planter_box": ["water", "garden"],
	"bookcase": ["read"], "bookcase_wide": ["read"], "shelf_ladder": ["read"], "books_stack": ["read"], "tv_small": ["tv"], "tv_large": ["tv"], "tv_wall": ["tv"], "tv_unit": ["tv"], "projector": ["tv"], "aquarium": ["fish"], "koi_pond": ["fish"], "fireplace": ["warm"], "stove_wood": ["warm"], "fire_pit": ["warm"],
	"ph_mecedora": ["rock"], "ph_biblioteca": ["read"], "ph_estanteria_1": ["read"], "ph_estante_simple": ["read"], "ph_exhibidor": ["read"], "ph_enciclopedia": ["read"], "jp_estante_manga": ["read"], "ph_estufa_ceramica": ["warm"], "ph_salamandra": ["warm"], "jp_irori": ["warm"], "ph_fogon": ["warm"], "ph_tele_retro": ["tv"], "ph_tele_chica": ["tv"],
	"ph_planta_1": ["water"], "ph_planta_2": ["water"], "ph_calatea": ["water"], "ph_helecho": ["water"], "ph_anturio": ["water"], "jp_ikebana": ["water"], "jp_karaoke": ["sing"], "jp_taiko": ["drums"], "ph_vitrina": ["toast"], "ph_carro_industrial": ["toast"], "ph_espejo": ["comb"], "ph_dardos": ["darts"],
	"sunbed": ["sun"], "jacuzzi": ["soak"], "massage_chair": ["massage"], "hammock": ["hammock"], "swing_bench": ["swing"], "rocking_chair": ["rock"], "trampoline": ["bounce"], "slide": ["slide"], "play_tent": ["tent"], "daruma": ["wish"], "fountain": ["coin"], "stone_lantern": ["wish"],
}
## Asientos: altura del almohadon, avance y lugares a lo ancho.
const SEATS := {
	"sofa_2": [0.44, 0.12, [-0.38, 0.38]], "sofa_3": [0.46, 0.12, [0.0, -0.66, 0.66]], "sofa_leather": [0.46, 0.12, [0.0, -0.66, 0.66]], "sofa_l": [0.46, 0.12, [0.0, -0.75]], "sofa_out": [0.34, 0.12, [0.0, -0.55, 0.55]], "sofa_boucle": [0.42, 0.14, [0.0, -0.7, 0.7]], "sofa_sage": [0.41, 0.12, [0.0, -0.6, 0.6]],
	"sofa_modular": [0.44, 0.08, [0.0, -0.75]], "loveseat_velvet": [0.42, 0.12, [-0.38, 0.38]], "sofa_chester": [0.48, 0.12, [0.0, -0.62, 0.62]], "armchair": [0.46, 0.16, [0.0]], "armchair_wing": [0.49, 0.12, [0.0]], "armchair_rattan": [0.46, 0.12, [0.0]], "armchair_egg": [0.53, 0.10, [0.0]], "pouf": [0.35, 0.05, [0.0]],
	"chair": [0.47, 0.08, [0.0]], "chair_modern": [0.50, 0.08, [0.0]], "chair_wishbone": [0.47, 0.08, [0.0]], "chair_velvet": [0.51, 0.08, [0.0]], "chair_gamer": [0.55, 0.10, [0.0]], "chair_task": [0.51, 0.08, [0.0]], "stool": [0.76, 0.02, [0.0]], "stool_back": [0.74, 0.05, [0.0]],
	"ph_sofa_clasico": [0.38, 0.03, [-0.36, 0.36]], "ph_sofa_cuero": [0.56, 0.19, [0.0, -0.66, 0.66]], "ph_sofa_tela": [0.41, 0.05, [0.0, -0.45, 0.45]], "ph_sofa_pintado": [0.49, -0.05, [0.0, -0.6, 0.6]], "ph_sofa_chino": [0.48, 0.0, [0.0, -0.7, 0.7]], "ph_divan": [0.52, -0.04, [0.0, -0.5, 0.5]],
	"ph_sillon_lounge": [0.46, 0.14, [0.0]], "ph_sillon_madera": [0.49, -0.02, [0.0]], "ph_sillon_moderno": [0.54, 0.12, [0.0]], "ph_sillon_pintado": [0.46, -0.02, [0.0]], "ph_sillon_chino": [0.48, -0.03, [0.0]], "ph_silla_verde": [0.46, 0.0, [0.0]], "ph_silla_campo": [0.46, -0.05, [0.0]], "ph_silla_comedor": [0.47, 0.08, [0.0]],
	"ph_silla_pintada": [0.44, 0.0, [0.0]], "ph_silla_plastica": [0.46, 0.02, [0.0]], "ph_silla_escolar": [0.50, 0.06, [0.0]], "ph_otomana": [0.60, 0.05, [0.0]], "ph_banqueta_metal": [0.70, 0.0, [0.0]], "ph_banqueta": [0.69, 0.03, [0.0]], "ph_taburete": [0.44, 0.02, [0.0]], "ph_taburete_bajo": [0.46, 0.0, [0.0]], "ph_banquito_pintado": [0.57, 0.0, [0.0]],
	"jp_silla_rosa": [0.54, 0.08, [0.0]], "jp_zabuton": [0.11, 0.0, [0.0]], "jp_zaisu": [0.13, 0.05, [0.0]],
	"bench_bed": [0.47, 0.02, [0.0, -0.4, 0.4]], "bench_farm": [0.47, 0.02, [0.0, -0.55, 0.55]],
}
const SOFT := ["sofa_2", "sofa_3", "sofa_leather", "sofa_l", "sofa_out", "sofa_boucle", "sofa_sage", "sofa_modular", "loveseat_velvet", "sofa_chester", "armchair", "armchair_wing", "armchair_rattan", "armchair_egg", "chair_gamer", "ph_sofa_clasico", "ph_sofa_cuero", "ph_sofa_tela", "ph_divan", "ph_sillon_lounge", "ph_sillon_madera", "ph_sillon_moderno", "ph_otomana"]
const SEAT_Y := 0.46             ## altura para la que estan hechas las poses de sentado
## Gestos y bailes del menu: [nombre, animacion, objeto]. Los bailes y las poses siguen hasta que te movés.
const MOVES := {
	"Bailes": [["Libre", "dance"], ["De fiesta", "dance2"], ["Con onda", "dance5"], ["Romántico", "dance3"], ["Payaso", "dance4"], ["Paso al costado", "step_dance"], ["Olas", "wave_dance"], ["Robot", "robot"], ["Giros", "spin"], ["Con palmas", "clap_dance"], ["Suave", "groove"]],
	"Saludos": [["Saludar", "wave"], ["Reverencia", "bow"], ["Saludo militar", "salute"], ["Señalar", "point"], ["Amor y paz", "vsign"], ["Corazón", "heart"], ["Aplaudir", "clap"]],
	"Emociones": [["Festejar", "cheer"], ["Victoria", "victory"], ["Reír", "laugh"], ["Llorar", "cry"], ["Vergüenza", "shy"], ["No sé", "shrug"], ["Pensar", "think"], ["Rezar", "pray"], ["Bostezar", "yawn"]],
	"Poses": [["Sentarse en el piso", "floor"], ["Acostarse", "lounge"], ["Estirarse", "stretch"], ["Entrar en calor", "warmup"], ["Contar algo", "tale"], ["Sacar fotos", "camera", "camera"], ["Cantar", "sing", "mic"], ["Yoga", "yoga"], ["Flexiones", "pushup"], ["Saltos", "jacks"], ["Barrer", "sweep", "broom"]],
}
const DANCES := ["dance", "dance2", "dance3", "dance4", "dance5", "step_dance", "wave_dance", "robot", "spin", "clap_dance", "groove"]
## Altura del colchon.
const BEDS := {"bed_single": 0.58, "bed_basic": 0.58, "bed_double": 0.58, "bed_luxury": 0.57, "bed_platform": 0.49, "bed_upholstered": 0.59, "bed_canopy": 0.59, "futon": 0.16, "bed_bunk": 0.54, "bed_kid": 0.45, "ph_cama_gotica": 0.47, "jp_cama_otaku": 0.56}

var world: OpenWorld
var key := ""
var d := {}
var _piece := {}
var _t := 0.0                    ## lo que falta (cortas)
var _age := 0.0
var _tick := 0.0
var _push := 0.0
var _back := Vector3.ZERO
var _spot := Vector3.ZERO
var _done := Callable()
var _run := 0                    ## numero de uso: corta lo que haya quedado de uno anterior
var _tw: Tween
var _fx: Node3D
var _puff := 0.0
var _beat := 0.0
var _sip := 0.0
var _keep: Array = []


func setup(w: OpenWorld) -> void: world = w
func on() -> bool: return key != ""
## Sigue hasta que uno la corta.
func open_ended() -> bool: return on() and float(d.get("s", 0.0)) <= 0.0


static func of(id: String) -> Array: return F.get(id, [])


## Interior donde esta el mueble (tambien desde el jardin).
func _home(q: Dictionary) -> Interior:
	var it: Interior = world.insides.get_live(q.home) if q.get("home", "") != "" else null
	return it if it else world.insides.current()


func use(k: String, q := {}, done := Callable()) -> void:
	if k == "toast" and Look.minor():
		Life.notify("Solo para mayores", "Mejor un jugo.", "warn")
		return
	begin(D[k], k, q, done)


## Empieza una accion. `q`: {piece, home}. Se puede pasar una receta propia (trabajos, bailes, familia).
func begin(recipe: Dictionary, k: String, q := {}, done := Callable()) -> void:
	var w := world.walker
	if w.mode == Walker.Mode.HIDDEN or w.mode == Walker.Mode.SWIM:
		return
	if on():
		stop()
	if w.busy():
		w.finish_act()
	if recipe.has("gym") and not world.actions.can_train():
		return
	_run += 1
	var run := _run
	key = k
	d = recipe
	_piece = q.get("piece", {})
	_done = done
	_t = float(d.get("s", 0.0))
	_age = 0.0
	_tick = 0.0
	_push = 0.0
	_puff = 0.6
	_beat = 0.0
	var was_sitting := w.mode == Walker.Mode.POSE
	_back = w.global_position if not was_sitting or not is_finite(_back.x) else _back
	var it := _home(q)
	var anim: String = d.a
	var hand: String = d.get("p", "")
	var go := [w.global_position, w.facing]
	if it and not _piece.is_empty():
		go = _place(it, _piece, w)
	if go.size() > 2:                     # consiguio asiento
		anim = d.get("sit", anim)
		hand = d.get("sp", hand)
	_spot = go[0]
	world.actions.busy = true
	w.speed = 0.0
	w.velocity = Vector3.ZERO
	var from := w.global_position
	var far := Vector2(from.x - _spot.x, from.z - _spot.z).length()
	w.pose("idle" if far < 0.15 else "walk", from, w.facing if far < 0.15 else atan2(from.x - _spot.x, from.z - _spot.z))
	if far > 0.05:
		_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_tw.tween_property(w, "global_position", _spot, clampf(far / 1.9, 0.12, 0.8)).set_trans(Tween.TRANS_SINE)
		await _tw.finished
	if run != _run or w.mode != Walker.Mode.POSE:
		return
	if d.get("at", "") == "path":
		_slide(it, run)
	if k in ["shower", "bath", "soak"]:
		var bare := Look.towel(Life.s.look)
		if bare.has("a_toalla"):
			_towel = true
			w.set_look(bare)
			_mosaic(w.human, "Bip01 Pelvis", Vector2(0.66, 0.96), Vector2(9, 13))
	w.pose(anim, _spot, go[1])
	w.human.prop(hand)
	if k == "tv" and it:
		world.tele.power(it.id, true)
		world.cam.behind()
	if k in ["shower", "bath", "soak", "toilet"]:
		world.cam.stage(_spot, float(go[1]), k != "shower")
	if open_ended():
		world.actions.busy = false
	if d.has("snd") and not d.has("fxn") or d.get("snd", "") == "shower":
		AudioManager.at(world, d.snd, _spot, -8.0)
	if d.get("fxn", "") in ["shower", "steam"]:
		_fx = Node3D.new()
		world.add_child(_fx)
		_fx.global_transform = Transform3D(Basis(Vector3.UP, float(go[1])), _spot)
		if d.fxn == "shower":
			_add(_spray("shower"), Vector3(0, 2.0, 0))
			_add(_foam(26, Vector3(0.20, 0.03, 0.16)), Vector3(0, 0.03, 0))
			var cap := _foam(9, Vector3(0.075, 0.03, 0.075), 0.55)      # espuma en la cabeza
			w.human.attach("Bip01 Head").add_child(cap)
			cap.position = Vector3(0, 0.19, 0.01)
			_cap = cap
		else:
			_add(_foam(70, Vector3(0.30, 0.02, 0.62)), Vector3(0, 0.50, 0.25))
		var fog := _spray("steam")
		fog.amount = 26
		fog.emission_box_extents = Vector3(0.45, 0.35, 0.45)
		fog.color = Color(1, 1, 1, 0.22)
		_add(fog, Vector3(0, 0.75, 0))
		_add(_spray("bubble"), Vector3(0, 0.6, 0))
		_add(_spray("spark"), Vector3(0, 1.1, 0))
	elif k == "toilet" and LifeDuo.adult(Life.s.look) and Look.hero(Life.s.look) == "":
		_mosaic(w.human, "Bip01 Pelvis", Vector2(0.60, 0.50), Vector2(8, 7))
	elif k == "toilet":      # cartelito de "ocupado" delante, como en los dibujos
		_fx = Node3D.new()
		world.add_child(_fx)
		_fx.global_transform = Transform3D(Basis(Vector3.UP, float(go[1])), _spot)
		var sg := Sprite3D.new()
		sg.texture = preload("res://assets/textures/cartel_bano.webp")
		sg.pixel_size = 0.60 / 256.0
		sg.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sg.layers = 2
		sg.no_depth_test = false
		_add(sg, Vector3(0, 0.62, -0.62))
	w.reset_physics_interpolation()


## Mosaico de censura comico delante del cuerpo.
var _veil: Node3D
func _mosaic(h: Human, bone: String, size: Vector2, cells: Vector2) -> void:
	if is_instance_valid(_veil):
		_veil.queue_free()
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.layers = 2
	q.extra_cull_margin = 1.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mosaico.gdshader")
	m.render_priority = 5
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("cells", cells)
	m.set_shader_parameter("skin", Look.ANIME_SKINS[clampi(int(Life.s.look.get("skin", 1)), 0, Look.ANIME_SKINS.size() - 1)])
	q.material_override = m
	_veil = h.attach(bone)
	_veil.add_child(q)


var _towel := false
var _cap: Node3D
func _add(n: Node3D, at: Vector3) -> void:
	_fx.add_child(n)
	n.position = at


## Saca vapor, espuma y toalla, y devuelve la ropa.
func _dry() -> void:
	if is_instance_valid(_fx):
		_fx.queue_free()
	_fx = null
	if is_instance_valid(_cap):
		_cap.queue_free()
	_cap = null
	if is_instance_valid(_veil):
		_veil.queue_free()
	_veil = null
	if _towel:
		_towel = false
		world.walker.set_look(Life.s.look)


## Donde y hacia donde. Un tercer elemento avisa que quedo sentado en un asiento cercano.
func _place(it: Interior, f: Dictionary, w: Walker) -> Array:
	var x := it.global_transform * Interior.xf_of(f)
	var yaw := x.basis.get_euler().y
	var a := Models.furn_box(f.id)
	var at: String = d.get("at", "front")
	var turn := deg_to_rad(float(d.get("y", 0.0)))
	match at:
		"on", "path":
			return [x * (d.get("o", Vector3.ZERO) as Vector3), yaw + PI + turn]
		"here":
			return [w.global_position, w.facing]
		"seat":
			var s := seat_near(it, x.origin, w.global_position)
			if not s.is_empty():
				return [s.pos, s.yaw, true]
	var gap: float = d.get("gap", 0.35)
	var local := x.affine_inverse() * w.global_position
	var side := clampf(local.x, minf(a.position.x + 0.3, a.get_center().x), maxf(a.end.x - 0.3, a.get_center().x)) if a.size.x > 1.4 else a.get_center().x
	for g: float in [gap, maxf(0.3, gap * 0.6), 0.45, 0.3]:
		var p := x * Vector3(side, 0, a.end.z + g)
		p.y = w.global_position.y
		if it.stand_ok(p) or it.grid == null or not it.covered(p):
			return [p, yaw + turn]
	return [w.global_position, atan2(w.global_position.x - x.origin.x, w.global_position.z - x.origin.z) + turn]


## Asiento libre mas cercano en el mismo ambiente. `from`: donde esta la tele, el libro...
func seat_near(it: Interior, from: Vector3, me: Vector3, reach := 5.5) -> Dictionary:
	var best := {}
	var bd := reach
	for f: Dictionary in it.records:
		if not SEATS.has(f.id):
			continue
		var x := it.global_transform * Interior.xf_of(f)
		if absf(x.origin.y - me.y) > 0.9 or x.origin.distance_to(from) > reach:
			continue
		if it.grid and it.grid.room_at(it.global_transform.affine_inverse() * (x.origin + Vector3.UP * 0.1)) != it.grid.room_at(it.global_transform.affine_inverse() * (me + Vector3.UP * 0.1)):
			continue
		var s := spot_on(it, f, me)
		if s.is_empty():
			continue
		var sc: float = s.pos.distance_to(me) + (0.0 if f.id in SOFT else 1.2)
		if sc < bd:
			bd = sc
			best = s
	return best


## Lugar libre de un asiento: {pos, yaw, anim}.
func spot_on(it: Interior, f: Dictionary, me: Vector3) -> Dictionary:
	var s: Array = SEATS.get(f.id, [SEAT_Y, 0.12, [0.0]])
	var x := it.global_transform * Interior.xf_of(f)
	var best := {}
	var bd := 1.0e9
	for sx: float in s[2]:
		var p := x * Vector3(sx, float(s[0]) - SEAT_Y, s[1])
		var taken := false
		for o: Dictionary in world.net.friends.values():
			taken = taken or o.to != Vector3.INF and Vector2(o.to.x - p.x, o.to.z - p.z).length() < 0.5
		if not taken and p.distance_to(me) < bd:
			bd = p.distance_to(me)
			best = {"pos": p, "yaw": x.basis.get_euler().y + PI, "anim": "sit_relax" if f.id in SOFT else "sit"}
	return best


## Gesto o baile del menu.
func move(anim: String, hand := "") -> void:
	var h := world.walker.human
	if not h.knows(anim):
		return
	var once: bool = h.anim.get_animation(anim).loop_mode == Animation.LOOP_NONE
	var r := {"a": anim, "p": hand, "at": "here", "s": minf(h.anim.get_animation(anim).length, 6.0) if once else 0.0}
	if anim in DANCES:
		r.merge({"m": 4.0, "fx": {"stress": -6.0, "energy": -0.8}, "xp": {"fitness": 0.8, "style": 0.8}, "fxn": "note", "snd": "" })
	elif anim in ["pushup", "jacks", "yoga"]:
		r.merge({"m": 5.0, "gym": 0.8})
	elif anim == "sing":
		r.merge({"fx": {"stress": -6.0}, "xp": {"style": 1.5}, "fxn": "note", "snd": "guitar"})
	elif not once:
		r["fx"] = {"stress": -2.0}
	else:
		r["fx"] = {"stress": -1.0}
	begin(r, anim)
	world.net.emoted(anim)


## Sentarse y quedarse.
func sit(f: Dictionary, q := {}) -> void:
	var it := _home(q)
	if it == null:
		return
	var w := world.walker
	var s := spot_on(it, f, w.global_position)
	if s.is_empty():
		Life.notify("Está ocupado", "", "warn")
		return
	begin({"a": s.anim, "at": "fix", "m": 0.0, "fx": {"stress": -1.0, "comfort": 2.0}, "seat": true}, "sit", {})
	_go_fix(s.pos, s.yaw, s.anim)


func _go_fix(p: Vector3, yaw: float, anim: String) -> void:
	_run += 1
	var run := _run
	var w := world.walker
	_spot = p
	_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tw.tween_property(w, "global_position", p, clampf(w.global_position.distance_to(p) / 2.2, 0.12, 0.5)).set_trans(Tween.TRANS_SINE)
	await _tw.finished
	if run == _run and w.mode == Walker.Mode.POSE:
		w.pose(anim, p, yaw)
		world.actions.busy = false


## Tobogan: sube, se sienta y baja.
func _slide(it: Interior, run: int) -> void:
	var x := it.global_transform * Interior.xf_of(_piece)
	var pts := [Vector3(0, 1.24, -0.45), Vector3(0, 1.20, -0.25), Vector3(0, 0.95, 0.15), Vector3(0, 0.50, 0.70), Vector3(0, 0.22, 1.05), Vector3(0, 0.12, 1.45)]
	var w := world.walker
	_spot = x * (pts[0] - Vector3(0, 0.44, 0))
	_back = x * Vector3(0, 0, 1.95)
	_back.y = x.origin.y + 0.05
	_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tw.tween_interval(0.7)
	for i in range(1, pts.size()):
		_tw.tween_property(w, "global_position", x * (pts[i] - Vector3(0, 0.44, 0)), 0.34 - i * 0.03)
	await _tw.finished
	if run == _run:
		AudioManager.at(world, "land", w.global_position, -8.0)


func stop(ok := false) -> void:
	if not on():
		return
	var was := d
	var k := key
	key = ""
	world.cam.unstage()
	_run += 1
	if _tw and _tw.is_valid():
		_tw.kill()
	_dry()
	world.actions.busy = false
	var w := world.walker
	w.human.prop("")
	w.human.rotation.x = 0.0
	if w.mode == Walker.Mode.POSE:
		var keep: bool = was.get("at", "front") in ["front", "here", "seat"] and not was.get("seat", false) and Vector2(_spot.x - _back.x, _spot.z - _back.z).length() < 6.0 and w.human.current != "gamepad" and absf(_spot.y - _back.y) < 0.02 and was.get("sit", "") != w.human.current
		w.stand(_spot if keep else _back)
	var cb := _done
	_done = Callable()
	if ok or open_ended_recipe(was) and _age > 2.0:
		_reward(was, k)
	d = {}
	if cb.is_valid():
		cb.call()


static func open_ended_recipe(r: Dictionary) -> bool: return float(r.get("s", 0.0)) <= 0.0


func _reward(r: Dictionary, k: String) -> void:
	if not open_ended_recipe(r):
		if float(r.get("m", 0.0)) > 0.0:
			Life.advance(r.m)
		for n: String in r.get("fx", {}):
			Life.needs.add(n, r.fx[n])
		for n: String in r.get("xp", {}):
			Life.gain(n, r.xp[n])
	if r.has("clean"):
		Life.needs.shower()
		Life.needs.add("stress", -float(r.clean))
	if r.has("end"):
		AudioManager.at(world, r.end, world.walker.global_position, -6.0)
	if r.has("gym"):
		Life.deed.emit("train", {})
		Life.notify("Buen entrenamiento", "Estado físico nivel %d." % Life.skill("fitness"), "good")
	if k == "tv" and world.tele.channel == "news":
		Life.notify("Canal 9 Neón", world.actions._news())
	elif r.has("say"):
		Life.notify(r.say[0], r.say[1], "good")
	Life.deed.emit("used", {"what": k})


func _process(dt: float) -> void:
	_sip = maxf(0.0, _sip - dt)
	if not on():
		return
	var w := world.walker
	if w.mode != Walker.Mode.POSE:        # lo movio otra cosa (viaje, desmayo, auto)
		key = ""
		_run += 1
		w.human.prop("")
		world.actions.busy = false
		_dry()
		d = {}
		_done = Callable()
		return
	_age += dt
	_puff -= dt
	_beat -= dt
	if d.get("fxn", "") == "note":
		if _puff <= 0.0:
			_puff = randf_range(0.7, 1.2)
			puff(w.human, "note")
		if _beat <= 0.0:
			_music(w.global_position)
	if _keep.size() > 0 and _sip <= 0.0:          # termino de tomar o comer sentado
		w.human.prop(_keep[1])
		w.human.play(_keep[0])
		_keep = []
	if d.has("rock"):
		w.human.rotation.x = float(d.rock) * sin(_age * 2.0)
	if d.get("screen", false) and world.ui.page == "" and world.ui._game == null and _age > 0.3:      # cerro la computadora
		stop()
		return
	if d.get("loop", false) and not w.human.anim.is_playing():
		w.human.anim.play(w.human.current)
	if open_ended():
		_push = _push + dt if w.move.length() > 0.5 and not w.locked else 0.0
		if _push > 0.18:
			stop()
			return
		_tick += dt
		if _tick >= 1.0:
			_tick -= 1.0
			_second()
	else:
		_t -= dt
		if _t <= 0.0:
			stop(true)


## Efecto de las acciones largas, repartido segundo a segundo.
func _second() -> void:
	if float(d.get("m", 0.0)) > 0.0:
		Life.advance(d.m * 0.1)
	for n: String in d.get("fx", {}):
		Life.needs.add(n, d.fx[n] * 0.1)
	for n: String in d.get("xp", {}):
		Life.gain(n, d.xp[n] * 0.1)
	if d.has("gym"):
		var g: float = d.gym
		Life.gain("fitness", 0.55 * g)
		Life.needs.add("energy", -0.35 * g)
		Life.needs.add("hygiene", -0.40 * g)
		Life.needs.add("stress", -0.35)
		if Life.needs.on() and Life.needs.v("energy") < 6.0:
			Life.notify("No das más", "Descansá un rato.", "warn")
			stop()


## Tomar o comer algo del inventario: parado, o sentado sin levantarse.
func consume(anim: String, mesh: String) -> void:
	var w := world.walker
	var hand := "item:" + mesh
	if w.mode == Walker.Mode.POSE and on():
		if _keep.is_empty():
			_keep = [w.human.current, w.human.prop_id]
		var lying: bool = w.human.current in ["lounge", "sway", "bathe", "sleep"]
		if not lying:
			w.human.play({"sip": "sip_sit", "eat": "eat_sit"}.get(anim, w.human.current) if w.human.current.begins_with("sit") or w.human.current in ["watch", "read_sit", "gamepad"] else anim)
		w.human.prop(hand)
		_sip = 3.4
	elif w.mode == Walker.Mode.FOOT:
		world.actions.perform(anim, 3.2, 0.0, Callable(), hand)


func _music(p: Vector3) -> void:
	match d.get("snd", ""):
		"drums":
			_beat = 0.40
			AudioManager.at(world, "step" if int(_age / 0.4) % 2 else "land", p, -6.0, randf_range(0.85, 1.1))
		"guitar", "piano":
			_beat = [0.25, 0.25, 0.5][randi() % 3] if d.snd == "piano" else [0.30, 0.30, 0.6][randi() % 3]
			var k: int = [0, 1, 2, 3, 4, 5][randi() % 6]
			AudioManager.at(world, "note_%d" % k, p, -9.0, 1.0 if d.snd == "piano" else 0.5)


# ------------------------------------------------------------- particulas

static var _puffs := {}

static func _puff_mesh(kind: String) -> Mesh:
	if not _puffs.has(kind):
		var c: String = {"note": "7fd4ff", "heart": "ff4a6a", "z": "cfd8ff", "paw": "ffd27a", "star": "ffe27a"}[kind]
		var p := []
		match kind:
			"heart": p = [["s", Vector3(0.030, 0.06, 0), Vector3(-0.021, 0.02, 0), Vector3.ZERO, c], ["s", Vector3(0.030, 0.06, 0), Vector3(0.021, 0.02, 0), Vector3.ZERO, c], ["c", Vector3(0.047, 0.002, 0.062), Vector3(0, -0.022, 0), Vector3.ZERO, c]]
			"z": p = [["b", Vector3(0.07, 0.014, 0.012), Vector3(0, 0.035, 0), Vector3.ZERO, c], ["b", Vector3(0.09, 0.014, 0.012), Vector3.ZERO, Vector3(0, 0, 45), c], ["b", Vector3(0.07, 0.014, 0.012), Vector3(0, -0.035, 0), Vector3.ZERO, c]]
			"star", "paw": p = [["s", Vector3(0.026, 0.052, 0), Vector3.ZERO, Vector3.ZERO, c]]
			_: p = [["s", Vector3(0.024, 0.036, 0), Vector3(-0.02, -0.04, 0), Vector3(0, 0, 20), c], ["b", Vector3(0.007, 0.10, 0.007), Vector3(0, 0.01, 0), Vector3.ZERO, c], ["b", Vector3(0.04, 0.016, 0.007), Vector3(0.018, 0.055, 0), Vector3(0, 0, -20), c]]
		var m := HandProp.build(p)
		var mt := m.surface_get_material(0) as StandardMaterial3D
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puffs[kind] = m
	return _puffs[kind]


## Nota, corazon o "z" que sube y se achica.
static func puff(h: Node3D, kind: String, height := 1.75) -> void:
	if not h.is_visible_in_tree():
		return
	var m := MeshInstance3D.new()
	m.mesh = _puff_mesh(kind)
	m.layers = 2
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 30.0
	h.get_parent().add_child(m)
	m.top_level = true
	var p := h.global_position + Vector3(randf_range(-0.28, 0.28), height + randf_range(-0.1, 0.1), randf_range(-0.28, 0.28))
	m.global_position = p
	m.scale = Vector3.ONE * 0.3
	m.rotation.y = h.global_rotation.y + randf_range(-0.6, 0.6)
	var tw := m.create_tween()
	tw.set_parallel()
	tw.tween_property(m, "global_position", p + Vector3(randf_range(-0.2, 0.2), 0.65, randf_range(-0.2, 0.2)), 1.5)
	tw.tween_property(m, "scale", Vector3.ONE, 0.3)
	tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.4).set_delay(1.1)
	tw.chain().tween_callback(m.queue_free)


## Ruido de fondo que ve el otro: segun la animacion del amigo.
static func mood(anim: String) -> String:
	match anim:
		"guitar", "guitar_up", "drums", "piano", "sing", "groove": return "note"
		"sleep": return "z"
		"kiss", "hug", "slow_a", "slow_b", "heart": return "heart"
	return ""


static func _spray(kind: String) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.vertex_color_use_as_albedo = true
	c.layers = 2
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == "shower":
		q.size = Vector2(0.008, 0.11)
		c.amount = 60
		c.lifetime = 0.42
		c.direction = Vector3.DOWN
		c.spread = 7.0
		c.initial_velocity_min = 3.6
		c.initial_velocity_max = 4.4
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 0.13
		c.color = Color(0.80, 0.92, 1.0, 0.55)
	elif kind == "bubble":
		q.size = Vector2(0.07, 0.07)
		c.amount = 14
		c.lifetime = 2.6
		c.direction = Vector3.UP
		c.spread = 40.0
		c.gravity = Vector3(0, 0.12, 0)
		c.initial_velocity_min = 0.1
		c.initial_velocity_max = 0.3
		c.scale_amount_min = 0.4
		c.scale_amount_max = 1.2
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		c.emission_box_extents = Vector3(0.45, 0.2, 0.45)
		mt.albedo_texture = preload("res://assets/textures/burbuja.webp")
	elif kind == "spark":
		q.size = Vector2(0.10, 0.10)
		c.amount = 7
		c.lifetime = 1.1
		c.spread = 180.0
		c.gravity = Vector3.ZERO
		c.initial_velocity_max = 0.05
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		c.emission_box_extents = Vector3(0.55, 0.6, 0.55)
		var cu := Curve.new()
		cu.add_point(Vector2(0, 0))
		cu.add_point(Vector2(0.4, 1))
		cu.add_point(Vector2(1, 0))
		c.scale_amount_curve = cu
		mt.albedo_texture = preload("res://assets/textures/brillo.webp")
	else:
		q.size = Vector2(0.34, 0.34)
		c.amount = 12
		c.lifetime = 2.2
		c.direction = Vector3.UP
		c.spread = 25.0
		c.gravity = Vector3(0, 0.1, 0)
		c.initial_velocity_min = 0.15
		c.initial_velocity_max = 0.35
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		c.emission_box_extents = Vector3(0.6, 0.05, 0.3)
		c.color = Color(1, 1, 1, 0.10)
		mt.albedo_texture = _soft()
	q.material = mt
	c.mesh = q
	return c


## Montoncito de espuma: bolas blancas en un radio.
static func _foam(n: int, r: Vector3, k := 1.0) -> MultiMeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.055 * k
	s.height = 0.095 * k
	s.radial_segments = 8
	s.rings = 4
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.97, 0.98, 1.0)
	mt.roughness = 0.9
	mt.emission_enabled = true
	mt.emission = Color(0.25, 0.27, 0.30)
	s.material = mt
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = s
	mm.instance_count = n
	for i in n:
		var a := i * 2.399
		var d_ := sqrt((i + 0.5) / n)
		var z := 0.6 + 0.8 * absf(sin(i * 7.3))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * z), Vector3(cos(a) * d_ * r.x, sin(i * 3.1) * r.y, sin(a) * d_ * r.z)))
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.layers = 2
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o


static var _soft_tex: GradientTexture2D
static func _soft() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.width = 64
		_soft_tex.height = 64
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
	return _soft_tex
