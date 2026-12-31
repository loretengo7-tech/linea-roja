// Tela y cuero que ceden bajo el peso (src/world/hundido.gd): xyz = la cadera de quien se sento, w = cuantos metros baja.
global uniform vec4 hunde;
// p y n en el mundo. Devuelve cuanto baja ese punto; g = hacia donde se inclina la superficie.
float cede(vec3 p, vec3 n, out vec2 g) {
	vec2 d = p.xz - hunde.xz; float r2 = dot(d, d) / 0.12;
	float k = exp(-r2) * hunde.w * smoothstep(-0.60, -0.40, p.y - hunde.y) * smoothstep(0.12, 0.02, p.y - hunde.y) * smoothstep(0.2, 0.7, n.y);
	g = d * k * 2.0 / 0.12;
	return k;
}
