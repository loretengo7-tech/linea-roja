class_name Corriente
extends RefCounted
## Cortes de luz: cuanto del lugar quedo a oscuras y que sectores (la misma cuenta que shaders/corriente.gdshaderinc). Quien decide es Life.corte.

static var cuanto := 0.0
static var semilla := 0.0
static var fijo := false            ## pruebas: nadie lo cambia


static func poner(c: Vector2) -> void:
	if is_equal_approx(c.x, cuanto) and is_equal_approx(c.y, semilla): return
	cuanto = c.x
	semilla = c.y
	RenderingServer.global_shader_parameter_set("sin_luz", c)


## 1 si en ese lugar hay electricidad, 0 si no.
static func en(p: Vector3) -> float:
	if cuanto < 0.005: return 1.0
	var q := Vector2(p.x, p.z) * 0.017 + Vector2(semilla, semilla * 1.7)
	var n := 0.5 + 0.25 * sin(q.x + 1.3 * sin(q.y * 0.7)) + 0.25 * sin(q.y * 1.2 + 1.1 * sin(q.x * 0.6 + 2.0))
	return smoothstep(cuanto * 1.10 - 0.09, cuanto * 1.10 - 0.05, n)
