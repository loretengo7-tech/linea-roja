class_name Hundido
extends RefCounted
## Sofas, colchones y almohadones: ceden donde uno se sienta o se acuesta, y al levantarse vuelven con un rebote corto.
## Un solo punto por vez, el de quien juega. shaders/hunde.gdshaderinc dobla la tela.

const GESTOS := {"sit_relax": 0.085, "sleep": 0.060, "lounge": 0.070, "lie": 0.060}
var cuanto := 0.0
var _v := 0.0
var _p := Vector3.ZERO
var _puesto := Vector4.ZERO


func tick(dt: float, w: Walker) -> void:
	var meta := 0.0
	if w.mode == Walker.Mode.POSE and w.human and w.human.is_visible_in_tree():
		meta = float(GESTOS.get(w.human.current, 0.0))
		if meta > 0.0:
			var i := w.human.skeleton.find_bone("Bip01 Pelvis")
			if i >= 0: _p = w.human.skeleton.global_transform * w.human.skeleton.get_bone_global_pose(i).origin
	if meta == 0.0 and absf(cuanto) < 0.0005 and absf(_v) < 0.002:
		cuanto = 0.0
		_v = 0.0
	else:      # resorte: baja de golpe con el peso, y sube con un vaiven
		dt = minf(dt, 0.033)
		_v += ((meta - cuanto) * 190.0 - _v * 13.0) * dt
		cuanto += _v * dt
	var q := Vector4(_p.x, _p.y, _p.z, cuanto) if cuanto != 0.0 else Vector4.ZERO
	if meta > 0.0: w.human.position.y = -cuanto * 0.45      # quien se sienta baja con el almohadon
	if q.distance_squared_to(_puesto) < 1e-8: return
	_puesto = q
	RenderingServer.global_shader_parameter_set("hunde", q)
