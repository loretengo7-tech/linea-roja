class_name Waypoint
extends Control
## Destino en pantalla: un rombo del color de lo que se sigue, con su nombre y los metros que faltan. Si queda fuera de la vista se
## apoya en el borde y una flecha dice para que lado girar.

const COLORS := {"user": "ff5a5f", "story": "ffd23a", "mission": "5fb6ff", "job": "7dffb0", "race": "ff9a3a"}
var world: OpenWorld
var _t := 0.0


static func color(kind: String) -> Color: return Color(COLORS.get(kind, "ffd23a"))


func setup(w: OpenWorld) -> void:
	world = w
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lo que se marca: [{pos, kind, name}]. El objetivo de la historia sigue a la vista aunque se elija otro destino.
func marks() -> Array:
	var o := []
	if not world.target.is_empty():
		o.append(world.target)
	if world.story and world.story.on and world.target.get("kind", "") != "story":
		for m: Array in world.story.marks():
			o.append({"name": m[0], "pos": m[1], "kind": "story"})
			break
	return o


func _process(dt: float) -> void:
	visible = world != null and world.ready_ok and world.story != null and world.ui.page == "" and world.insides.at == "" and not world.story.holds()
	if visible:
		_t += dt
		queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var font := UITheme.font("num")
	var f := world.focus()
	for m: Dictionary in marks():
		var p: Vector3 = m.pos
		var d := Vector2(p.x - f.x, p.z - f.z).length()
		if d < 5.0:
			continue
		p.y = world.piso_de(p) + 2.4 + minf(d * 0.012, 9.0)
		var c := color(m.kind)
		var box := Rect2(Vector2.ZERO, size).grow_individual(-250.0, -130.0, -250.0, -230.0)
		var q := cam.unproject_position(p) * (size / get_viewport_rect().size)
		var back := cam.is_position_behind(p)
		var mid := box.get_center()
		var out := back or not box.grow(60.0).has_point(q)
		if out:
			var v := q - mid
			if back:
				v = -v
				v.y = absf(v.y) + 40.0      # lo de atras se busca abajo, no en el cielo
			if v.length() < 1.0:
				v = Vector2.DOWN
			var k := minf(box.size.x * 0.5 / maxf(absf(v.x), 0.01), box.size.y * 0.5 / maxf(absf(v.y), 0.01))
			q = mid + v * k
			var a := v.normalized()
			var n := Vector2(-a.y, a.x)
			draw_colored_polygon(PackedVector2Array([q + a * 27.0, q + a * 16.0 + n * 9.0, q + a * 16.0 - n * 9.0]), c)
		var r := 11.0 + sin(_t * 3.4) * 1.1
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r - 3), q + Vector2(r + 3, 0), q + Vector2(0, r + 3), q + Vector2(-r - 3, 0)]), Color(0, 0, 0, 0.55))
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r), q + Vector2(r, 0), q + Vector2(0, r), q + Vector2(-r, 0)]), c)
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r * 0.42), q + Vector2(r * 0.42, 0), q + Vector2(0, r * 0.42), q + Vector2(-r * 0.42, 0)]), Color(1, 1, 1, 0.95))
		var s := "%.1f km" % (d / 1000.0) if d >= 1000.0 else "%d m" % int(d)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string_outline(font, q + Vector2(-w * 0.5, 36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 7, Color(0, 0, 0, 0.75))
		draw_string(font, q + Vector2(-w * 0.5, 36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
