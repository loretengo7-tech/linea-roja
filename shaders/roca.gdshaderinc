// Roca con mapa de alturas: la claridad de la foto hace de altura. Tres caras (no se estira en las paredes), relieve en la normal y, de cerca,
// paralaje. Lo usan el acantilado de las cascadas (roca.gdshader) y las laderas peladas del pais (pais.gdshader).
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int relieve = 0;      // pasos del paralaje: 0 = solo la foto
vec3 roca_cara(vec2 uv, vec2 dx, vec2 dy, vec2 mira, float cerca, out vec2 pend) {
	vec3 k = vec3(0.3, 0.5, 0.2);
	if (relieve > 0 && cerca > 0.01) {      // avanza por la foto hasta hundirse en la altura
		vec2 paso = mira * 0.055 * cerca / float(relieve); float h = 1.0;
		for (int i = 0; i < relieve; i++) { if (dot(textureGrad(rock_tex, uv, dx, dy).rgb, k) * 1.9 >= h) { break; } uv -= paso; h -= 1.0 / float(relieve); }
	}
	vec3 c = textureGrad(rock_tex, uv, dx, dy).rgb; pend = vec2(0.0);
	if (relieve > 0) { float a = dot(c, k); float e = 0.006; pend = vec2(dot(textureGrad(rock_tex, uv + vec2(e, 0.0), dx, dy).rgb, k) - a, dot(textureGrad(rock_tex, uv + vec2(0.0, e), dx, dy).rgb, k) - a) * 5.0; }
	return c;
}
// p = lugar en el mundo, n = normal del mundo (sale con el relieve puesto), v = hacia la camara
vec3 roca(vec3 p, inout vec3 n, vec3 v, float esc, float dist) {
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z; vec3 q = p * esc; vec3 dx = dFdx(q); vec3 dy = dFdy(q); vec3 c = vec3(0.0); vec3 g = vec3(0.0); vec2 s; float ce = 1.0 - smoothstep(12.0, 38.0, dist);
	if (w.x > 0.06) { c += w.x * roca_cara(q.zy, dx.zy, dy.zy, v.zy / max(abs(v.x), 0.35), ce, s); g += w.x * vec3(0.0, s.y, s.x); }
	if (w.y > 0.06) { c += w.y * roca_cara(q.xz, dx.xz, dy.xz, v.xz / max(abs(v.y), 0.35), ce, s); g += w.y * vec3(s.x, 0.0, s.y); }
	if (w.z > 0.06) { c += w.z * roca_cara(q.xy, dx.xy, dy.xy, v.xy / max(abs(v.z), 0.35), ce, s); g += w.z * vec3(s.x, s.y, 0.0); }
	vec3 u = step(vec3(0.06), w) * w; c /= max(u.x + u.y + u.z, 0.01); n = normalize(n - (g - n * dot(g, n)) * (1.0 - smoothstep(60.0, 220.0, dist))); return c;
}
