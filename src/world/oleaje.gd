class_name Oleaje
## La ola que sube por la arena y vuelve. La misma cuenta que water.gdshader (sube): asi las pisadas se borran justo cuando el agua las tapa.

static var t := 0.0
static var alto := 0.22                ## hasta donde sube, en metros sobre el nivel del mar; con temporal, mas


static func tick(dt: float, lluvia: float) -> void:
	t = fposmod(t + dt, 36000.0)
	alto = 0.22 * (1.0 + 0.8 * lluvia)
	RenderingServer.global_shader_parameter_set("oleada", Vector2(t, alto))


## Altura del agua sobre el nivel del mar en ese punto de la playa.
static func sube(x: float, z: float) -> float:
	var f := t / 7.5 + sin(x * 0.021) * 0.30 + sin(z * 0.017 + 1.0) * 0.36
	var s := f - floorf(f)
	var h := smoothstep(0.0, 0.34, s) if s < 0.34 else 1.0 - smoothstep(0.34, 1.0, s)
	return alto * h * (0.68 + 0.32 * sin(floorf(f) * 2.4))
