// Calles anegadas por un tifon (Life.riada; src/world/riada.gd hace la misma cuenta): agua marron en los tramos llanos, con orilla irregular.
#ifndef RIADA_INC
#define RIADA_INC
global uniform float riada;      // 0 nada, 1 lo peor
float anegado(vec2 p, float ny) {
	if (riada < 0.01) { return 0.0; }
	vec2 q = p * 0.021 + vec2(3.7, 1.9);
	float n = 0.5 + 0.27 * sin(q.x + 1.4 * sin(q.y * 0.8)) + 0.23 * sin(q.y * 1.3 + 1.2 * sin(q.x * 0.7 + 1.0));
	return smoothstep(0.0, 0.14, n - (1.06 - 0.56 * riada)) * smoothstep(0.9975, 0.9993, ny);
}
#endif
