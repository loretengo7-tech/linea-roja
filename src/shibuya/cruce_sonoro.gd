class_name CruceSonoro
extends Node3D
## Señal para ciegos de los cruces con semaforo, como en Japon: «kakkō» si se cruza hacia el este o el oeste y «piyo» si es hacia el norte o el sur.
## Las dos puntas se contestan, y asi se sabe hacia donde caminar. Solo mientras el hombrecito esta en verde, y de noche se apaga.

const CADA := 1.55
const OYE := 24.0
var graph: ShibGraph
var _v: Array[AudioStreamPlayer3D] = []
var _t := 0.0
var _lado := 0
var _mira := 0.0
var _c := -1


func _ready() -> void:
	name = "CruceSonoro"
	for i in 2:
		var a := AudioStreamPlayer3D.new()
		a.bus = "Outside"
		a.unit_size = 5.0
		a.max_distance = OYE + 16.0
		a.volume_db = -9.0
		add_child(a)
		_v.append(a)


static func voz(a: Vector2, b: Vector2) -> String:
	var d := (b - a).abs()
	return "cruce_kakko" if d.x > d.y else "cruce_piyo"


static func suena(hora: float) -> bool: return hora >= 7.0 and hora < 21.0


## La senda con semaforo mas cercana, o -1.
func cerca(l: Vector2) -> int:
	var mejor := OYE
	var r := -1
	for i in graph.ward.data.cross.size():
		var c: Array = graph.ward.data.cross[i]
		if not graph.lit.has(int(c[5])): continue
		var d := l.distance_to(Geometry2D.get_closest_point_to_segment(l, Vector2(c[0], c[1]), Vector2(c[2], c[3])))
		if d < mejor:
			mejor = d
			r = i
	return r


func tick(dt: float, t: float, oido: Vector3, hora: float) -> void:
	_t -= dt
	_mira -= dt
	if _mira <= 0.0:
		_mira = 0.5
		_c = cerca(graph.loc(oido)) if suena(hora) else -1
	if _c < 0 or _t > 0.0: return
	var c: Array = graph.ward.data.cross[_c]
	if graph.walk_left(int(c[5]), t) < 0.8: return
	_t = CADA
	_lado = 1 - _lado
	var a := Vector2(c[0], c[1])
	var b := Vector2(c[2], c[3])
	if Corriente.en(graph.ward.at(a.x, a.y)) < 0.5: return      # sin luz no hay semaforo
	var p := a if _lado == 0 else b
	_v[_lado].global_position = graph.ward.at(p.x, p.y, 2.6)
	_v[_lado].stream = AudioManager.sound(voz(a, b))
	_v[_lado].pitch_scale = 1.0 if _lado == 0 else 1.06
	_v[_lado].play()
