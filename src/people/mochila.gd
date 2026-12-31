class_name Mochila
extends MeshInstance3D
## La mochila tiene su propio peso: cuelga de las correas, se despega apenas de la espalda al frenar y rebota con cada paso. Nunca se mete en el cuerpo.

const HOMBRO := 0.20           ## de donde cuelga, por encima del medio de la mochila
const LEJOS := 484.0           ## a mas de 22 m no se nota

var _base := Transform3D()
var _p := Vector3.INF
var _v := Vector3.ZERO
var _alto := 0.0               ## metros: sube y baja
var _va := 0.0
var _abre := 0.0               ## radianes: la parte de abajo se separa de la espalda
var _vb := 0.0


func colgar(x: Transform3D) -> void:
	transform = x
	_base = x


func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	var hueso := (get_parent() as Node3D).global_transform
	if c == null or dt <= 0.0 or not is_visible_in_tree() or c.global_position.distance_squared_to(hueso.origin) > LEJOS:
		if _p != Vector3.INF:
			_p = Vector3.INF
			transform = _base
		return
	if _p == Vector3.INF or _p.distance_to(hueso.origin) > 1.0:      # recien aparece, o lo cambiaron de lugar
		_p = hueso.origin
		_v = Vector3.ZERO
		_alto = 0.0
		_va = 0.0
		_abre = 0.0
		_vb = 0.0
		return
	var v := (hueso.origin - _p) / dt
	_p = hueso.origin
	var a := ((v - _v) / dt).limit_length(30.0)
	_v = v
	var atras := -(hueso * _base).basis.z.normalized()
	var h := minf(dt, 1.0 / 30.0)
	_va += (-_alto * 260.0 - _va * 14.0 - a.y * 0.55) * h
	_alto = clampf(_alto + _va * h, -0.018, 0.022)
	_vb += (-_abre * 190.0 - _vb * 11.0 - a.dot(atras) * 2.2 - a.y * 0.9) * h
	_abre += _vb * h
	if _abre < 0.0:      # la espalda la para
		_abre = 0.0
		_vb = absf(_vb) * 0.25
	_abre = minf(_abre, 0.16)
	var g := Transform3D(Basis(Vector3.RIGHT, _abre), Vector3.ZERO)
	var q := Vector3(0, HOMBRO, 0)
	g.origin = q - g.basis * q + Vector3(0, _alto, 0)
	transform = _base * g
