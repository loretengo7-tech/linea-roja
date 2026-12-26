class_name Sentado
extends RefCounted
## Los gestos de pie, pero sentado: arma una animacion con las piernas de la pose de sentado y los brazos y la cara del gesto.

const ABAJO := ["Pelvis", "Spine", "L Thigh", "L Calf", "L Foot", "L Toe0", "R Thigh", "R Calf", "R Foot", "R Toe0"]


## Nombre de la animacion combinada (la hace la primera vez). El nombre empieza con el de la pose: asi la ropa sabe que esta sentado.
static func gesto(h: Human, pose: String, g: String) -> String:
	if g == pose or g.begins_with(pose) or not h.knows(g) or not h.knows(pose):
		return pose
	var n := pose + "_con_" + g
	if h.anim.has_animation(n):
		return n
	var a: Animation = h.anim.get_animation(g).duplicate(true)
	var s := h.anim.get_animation(pose)
	for i in range(a.get_track_count() - 1, -1, -1):
		if _es(a, i):
			a.remove_track(i)
	for i in s.get_track_count():
		if _es(s, i):
			var k := a.add_track(s.track_get_type(i))
			a.track_set_path(k, s.track_get_path(i))
			if s.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				a.rotation_track_insert_key(k, 0.0, s.rotation_track_interpolate(i, 0.0))
			else:
				a.position_track_insert_key(k, 0.0, s.position_track_interpolate(i, 0.0))
	h.anim.get_animation_library(h.anim.get_animation_library_list()[0]).add_animation(n, a)
	return n


static func _es(a: Animation, i: int) -> bool:
	return a.track_get_type(i) in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D] and String(a.track_get_path(i).get_concatenated_subnames()).trim_prefix("Bip01 ") in ABAJO
