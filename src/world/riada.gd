class_name Riada
extends RefCounted
## Calles anegadas por un tifon: cuanta agua hay en cada lugar (la misma cuenta que shaders/riada.gdshaderinc). Quien decide es Life.riada.

static var nivel := 0.0
static var fijo := false            ## pruebas: nadie lo cambia


static func poner(n: float) -> void:
	if is_equal_approx(n, nivel): return
	nivel = n
	RenderingServer.global_shader_parameter_set("riada", n)


## 0 seco a 1 anegado. `ny`: cuanto mira al cielo el piso; en una cuesta el agua corre y no se junta.
static func hondo(p: Vector3, ny := 1.0) -> float:
	if nivel < 0.01: return 0.0
	var q := Vector2(p.x, p.z) * 0.021 + Vector2(3.7, 1.9)
	var n := 0.5 + 0.27 * sin(q.x + 1.4 * sin(q.y * 0.8)) + 0.23 * sin(q.y * 1.3 + 1.2 * sin(q.x * 0.7 + 1.0))
	return smoothstep(0.0, 0.14, n - (1.06 - 0.56 * nivel)) * smoothstep(0.9975, 0.9993, ny)
