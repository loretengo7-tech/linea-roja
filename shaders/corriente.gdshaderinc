// Cortes de luz de algunas tormentas (Life.corte, src/world/corriente.gd hace la misma cuenta): que sectores tienen electricidad. 1 = hay, 0 = a oscuras.
#ifndef CORRIENTE_INC
#define CORRIENTE_INC
global uniform vec2 sin_luz;      // x: parte del lugar que quedo sin luz, 0 a 1; y: semilla de esa tormenta
float sector(vec3 p) {
	vec2 q = p.xz * 0.017 + vec2(sin_luz.y, sin_luz.y * 1.7);
	float n = 0.5 + 0.25 * sin(q.x + 1.3 * sin(q.y * 0.7)) + 0.25 * sin(q.y * 1.2 + 1.1 * sin(q.x * 0.6 + 2.0));
	return n - sin_luz.x * 1.10;
}
float corriente(vec3 p) { return sin_luz.x < 0.005 ? 1.0 : smoothstep(-0.09, -0.05, sector(p)); }
// la luz que esos focos dejan en el piso y las paredes: se apaga antes de llegar al sector a oscuras
float resplandor(vec3 p) { return sin_luz.x < 0.005 ? 1.0 : smoothstep(-0.06, 0.12, sector(p)); }
#endif
