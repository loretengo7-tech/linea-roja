class_name Radar
extends Control
## Radar de lluvia del telefono: el frente se acerca, pasa por encima y se va segun el mismo pronostico que mueve el cielo.
## Cada anillo son dos horas. Lo que va adelante es proyeccion, no una medicion.

const LADO := 300.0
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(0, LADO)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


## Franjas de lluvia dentro de las proximas `horas`: [[desde, hasta, clima]] en horas desde ahora.
static func franjas(horas := 12.0) -> Array:
	var o := []
	var m: float = Life.s.minutes
	var ts := Frentes.cortes(m, int(horas), Life.adelanto)
	for k in ts.size():
		var t := float(ts[k])
		var w: String = Life.weather() if k == 0 else Life.tiempo_en(t)
		if w not in ["drizzle", "rain", "storm"]:
			continue
		var fin := ((float(ts[k + 1]) if k + 1 < ts.size() else (floorf(t / 60.0) + 1.0) * 60.0) - m) / 60.0
		if not o.is_empty() and o[-1][2] == w and absf(o[-1][1] - (t - m) / 60.0) < 0.01:
			o[-1][1] = fin
		else:
			o.append([(t - m) / 60.0, fin, w])
	return o


func _draw() -> void:
	var c := Vector2(LADO * 0.5 + 8.0, LADO * 0.5)
	var r := LADO * 0.5 - 12.0
	draw_circle(c, r, Color(0.03, 0.09, 0.10))
	var px := r / 6.0                      # radio: seis horas
	# el frente entra por el oeste, como en Japon; las manchas siguen siempre en el mismo lugar del frente
	for f: Array in franjas():
		var col: Color = {"drizzle": Color(0.25, 0.75, 0.95, 0.30), "rain": Color(0.20, 0.85, 0.35, 0.36), "storm": Color(0.98, 0.75, 0.15, 0.40)}[f[2]]
		for j in clampi(int((f[1] - f[0]) * 8.0), 8, 70):
			var h := fposmod(sin((j + 1) * 12.9898) * 43758.5453, 1.0)
			var g := fposmod(sin((j + 1) * 78.233) * 12543.123, 1.0)
			var q := c + Vector2(-lerpf(f[0], f[1], h) * px, lerpf(-r, r, g))
			var t := 16.0 + 20.0 * fposmod(h * 7.0 + g, 1.0)
			var d := q.distance_to(c)
			if d + t * 0.6 < r: draw_circle(q, t * minf(1.0, (r - d) / t), col)
	for k in 3:
		draw_arc(c, r * (k + 1) / 3.0, 0.0, TAU, 64, Color(0.35, 0.95, 0.75, 0.35), 1.5, true)
	draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0.35, 0.95, 0.75, 0.2), 1.0)
	draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0.35, 0.95, 0.75, 0.2), 1.0)
	var a := fposmod(_t * 1.4, TAU)
	for k in 14:
		draw_line(c, c + Vector2.from_angle(a - k * 0.03) * r, Color(0.45, 1.0, 0.8, 0.30 * (1.0 - k / 14.0)), 3.0)
	draw_circle(c, 5.0, Color.WHITE)
	var x := c.x + r + 26.0
	var y := 60.0
	draw_string(UITheme.font("cond"), Vector2(x, y), "Radar de lluvia", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UITheme.TEXT)
	draw_string(UITheme.font("cond"), Vector2(x, y + 34), "Vos estás en el centro. Anillos de 2 horas.", HORIZONTAL_ALIGNMENT_LEFT, maxf(size.x - x, 60.0), 20, UITheme.MUTED)
	y += 76.0
	for e: Array in [["Llovizna", Color(0.25, 0.75, 0.95)], ["Lluvia", Color(0.20, 0.85, 0.35)], ["Tormenta", Color(0.98, 0.75, 0.15)]]:
		draw_circle(Vector2(x + 8, y - 7), 8.0, e[1])
		draw_string(UITheme.font("cond"), Vector2(x + 26, y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UITheme.TEXT)
		y += 30.0
