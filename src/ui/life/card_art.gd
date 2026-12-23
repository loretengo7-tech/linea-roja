class_name CardArt
## Dibuja una carta de la coleccion: marco segun la rareza y una figura hecha con formas, distinta para cada una.

const FRAME := [Color("8a94a0"), Color("4aa8ff"), Color("c060ff"), Color("ffb02a")]


static func paint(c: Control, i: int, d: Array, have: bool, n: int) -> void:
	var s := c.size
	var r: int = d[1]
	var col := Color(d[2]) if have else Color(0.22, 0.24, 0.28)
	c.draw_rect(Rect2(Vector2.ZERO, s), FRAME[r] if have else Color(0.3, 0.32, 0.36))
	c.draw_rect(Rect2(Vector2(4, 4), s - Vector2(8, 8)), Color(0.05, 0.05, 0.08))
	var a := Rect2(9, 9, s.x - 18, s.y - 56)
	for k in 14:
		c.draw_rect(Rect2(a.position + Vector2(0, a.size.y * k / 14.0), Vector2(a.size.x, a.size.y / 14.0 + 1.0)), col.darkened(0.75 - 0.045 * k))
	var m := a.get_center()
	if have:
		var g := RandomNumberGenerator.new()
		g.seed = 911 + i * 37
		for k in 10 + r * 6:      # rayos y destellos: mas cuanto mas rara
			var w := g.randf() * TAU
			c.draw_line(m + Vector2.from_angle(w) * 20.0, m + Vector2.from_angle(w) * g.randf_range(30.0, 46.0), Color(col.lightened(0.5), 0.25 + 0.12 * r), 1.5, true)
		var sides := 3 + i % 6
		var pts := PackedVector2Array()
		for k in sides * 2:
			pts.append(m + Vector2.from_angle(TAU * k / (sides * 2.0) - PI * 0.5) * (33.0 if k % 2 == 0 else 33.0 * g.randf_range(0.5, 0.82)))
		c.draw_colored_polygon(pts, col)
		c.draw_polyline(pts + PackedVector2Array([pts[0]]), col.lightened(0.45), 2.0, true)
		for q: float in [-1.0, 1.0]:      # carita: cada una con su gesto
			c.draw_circle(m + Vector2(q * 9.0, -3.0), 4.6, Color.WHITE)
			c.draw_circle(m + Vector2(q * 9.0 + g.randf_range(-1.2, 1.2), -2.4), 2.5, Color(0.06, 0.05, 0.1))
		c.draw_arc(m + Vector2(0, 5.0), 4.0 + i % 3, 0.2, PI - 0.2, 10, Color(0.06, 0.05, 0.1), 1.8, true)
	else:
		c.draw_string(UITheme.font("num"), m + Vector2(-20, 14), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 40, Color(1, 1, 1, 0.3))
	var f := UITheme.font("num")
	c.draw_multiline_string(f, Vector2(8, s.y - 32), d[0] if have else "Sin descubrir", HORIZONTAL_ALIGNMENT_CENTER, s.x - 16, 14, 2, Color.WHITE if have else Color(1, 1, 1, 0.4))
	if n > 1:
		c.draw_string(f, Vector2(s.x - 34, 26), "×%d" % n, HORIZONTAL_ALIGNMENT_RIGHT, 24, 17, Color.WHITE)
