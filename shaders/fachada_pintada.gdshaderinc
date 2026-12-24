// Fachada pintada a mano para el estilo anime. La comparten las torres de la ciudad y los edificios de los barrios de Tokio.
vec3 cuarto_pintado(vec2 w, vec3 acento, float h, float h2, vec2 id) {      // ventana dibujada: degrade, cortinas y silueta de muebles
	float an = 0.10 + 0.16 * h2; float cort = clamp(step(w.x, an + 0.03 * sin(w.y * 5.0 + h * 9.0)) + step(1.0 - an - 0.03 * sin(w.y * 4.0 + h2 * 9.0), w.x), 0.0, 1.0);
	vec3 tela = mix(vec3(0.95, 0.80, 0.62), acento * 0.6 + 0.35, step(0.6, h2));
	vec3 r = mix(vec3(0.50, 0.40, 0.36), vec3(1.0, 0.94, 0.80), smoothstep(0.05, 0.95, w.y));
	r = mix(r, tela * (0.62 + 0.38 * step(0.5, fract(w.x * 14.0))) * (0.7 + 0.4 * w.y), cort);
	return mix(r, vec3(0.34, 0.24, 0.30), 0.8 * step(w.y, 0.20 + 0.16 * h3(vec3(floor(w.x * 4.0), id.yx))));
}
// Los grises del edificio real pasan a colores de fondo de anime: crema, durazno, celeste, menta, ladrillo
vec3 tono_pared(vec3 w, vec4 sd) {
	float l = dot(w, vec3(0.3, 0.55, 0.15)); float k = fract(sd.x * 7.7 + sd.w * 3.3);
	vec3 t = k < 0.26 ? vec3(1.16, 1.02, 0.80) : (k < 0.44 ? vec3(1.24, 0.94, 0.78) : (k < 0.62 ? vec3(0.84, 1.02, 1.18) : (k < 0.74 ? vec3(0.88, 1.08, 0.96) : (k < 0.90 ? vec3(1.02, 1.00, 1.00) : vec3(1.30, 0.80, 0.70)))));
	return vivo(w, 1.5) * t * (1.12 + 0.35 * smoothstep(0.10, 0.35, l)) + vec3(0.020, 0.022, 0.032);
}
void pintar_fachada(inout vec3 wall, inout vec3 glass, vec2 p, vec2 f, vec2 cs, vec2 lo, vec2 hi, vec2 tam, float blank, float h2, vec4 sd, float tile) {
	wall = tono_pared(wall, sd);
	float dt = 1.0 - smoothstep(0.02, 0.10, max(fwidth(p.x), fwidth(p.y)));
	vec4 a = texture(pint_pared, p * 0.085 + sd.xz); float v = a.r;
#ifdef LITE      // una sola lectura por pixel
	float b = v; if (tile > 0.5) { v = mix(v, a.g, 0.45 * dt); }
#else
	float b = texture(pint_pared, p.yx * 0.21 + sd.zx).r;
	if (tile > 0.5) { v = mix(v, texture(pint_pared, p * 0.40).g, 0.45 * dt); }
#endif
	wall = pintar(wall, v, 0.55); wall *= 1.0 + (b - 0.5) * 0.20 * dt;
	wall *= 0.86 + 0.24 * f.y;
	vec2 m = f * cs; vec2 lm = lo * cs; vec2 hm = hi * cs; float ab = 1.0 - blank;
	float ix = step(lo.x - 0.02, f.x) * step(f.x, hi.x + 0.02);
	float sill = smoothstep(0.10, 0.07, abs(m.y - lm.y + 0.10)) * ix * ab; float under = smoothstep(0.42, 0.0, lm.y - 0.17 - m.y) * step(m.y, lm.y - 0.17) * ix * ab;
	float jamb = smoothstep(0.07, 0.04, min(abs(m.x - lm.x + 0.05), abs(m.x - hm.x - 0.05))) * step(lm.y, m.y) * step(m.y, hm.y) * ab;
	float gasto = 0.55 + 0.75 * smoothstep(0.35, 0.65, b); vec3 canto = wall * 1.45 + vec3(0.060, 0.056, 0.052);
	wall = mix(wall, wall * vec3(0.50, 0.48, 0.68), under * 0.75 * dt);
	wall = mix(wall, canto, clamp((sill + jamb * 0.7) * gasto, 0.0, 1.0) * dt);
	wall = mix(wall, wall * vec3(0.55, 0.53, 0.72), smoothstep(0.10, 0.06, abs(m.y - 0.07)) * dt * 0.8); wall = mix(wall, canto, smoothstep(0.05, 0.02, abs(m.y - 0.20)) * dt * gasto * 0.8);
	wall = mix(wall, canto, smoothstep(0.16, 0.10, min(p.x, tam.x - p.x) + b * 0.06) * 0.85);
	vec2 w = (f - lo) / (hi - lo); float dg = fract((w.x * (hi.x - lo.x) * cs.x + w.y * 1.1) * 0.42 + h2);
	float br = smoothstep(0.02, 0.05, dg) * smoothstep(0.24, 0.21, dg) + 0.6 * smoothstep(0.28, 0.30, dg) * smoothstep(0.34, 0.32, dg);
	br *= step(0.45, fract(h2 * 5.3)) * dt; float v2 = 0.72 + 0.56 * fract(h2 * 3.1);      // cada paño refleja un cielo apenas distinto
	glass = mix(mix(vec3(0.050, 0.115, 0.200), vec3(0.150, 0.330, 0.500), w.y) * v2, mix(vec3(0.020, 0.022, 0.060), vec3(0.055, 0.050, 0.150), w.y), night) + br * mix(vec3(0.10, 0.13, 0.15), vec3(0.018, 0.020, 0.045), night);
	glass *= mix(0.55, 1.0, smoothstep(1.0, 0.80, w.y));
}
