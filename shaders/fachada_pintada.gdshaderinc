// Fachada pintada a mano para el estilo anime. La comparten las torres de la ciudad y los edificios de los barrios de Tokio.
// Ventana dibujada: cada una con lo suyo. Cortina corrida, visillo, roller, persiana, shoji, o el cuarto a la vista con sus muebles y su lampara.
vec3 cuarto_pintado(vec2 w, vec3 acento, float h, float h2, vec2 id, vec2 tam, int tipo) {
	float q = fract(h * 7.13 + h2 * 3.77); float t = fract(h2 * 11.3 + h * 5.1); vec2 m = w * tam;
	vec3 tela = t < 0.20 ? vec3(0.95, 0.88, 0.74) : (t < 0.34 ? vec3(0.88, 0.62, 0.44) : (t < 0.48 ? vec3(0.55, 0.68, 0.80) : (t < 0.60 ? vec3(0.62, 0.74, 0.52) : (t < 0.72 ? vec3(0.90, 0.68, 0.70) : (t < 0.86 ? vec3(0.80, 0.80, 0.82) : acento * 0.6 + 0.35)))));
	float ton = fract(h * 23.0); vec3 par = ton < 0.4 ? vec3(0.92, 0.82, 0.66) : (ton < 0.7 ? vec3(0.74, 0.80, 0.84) : vec3(0.84, 0.76, 0.72));
	vec3 r = par * mix(0.55, 1.05, smoothstep(0.0, 0.95, w.y)); r *= 0.80 + 0.20 * smoothstep(0.0, 0.25, min(w.x, 1.0 - w.x));
	float an = h3(vec3(floor(m.x * 1.7 + h * 9.0), id.yx)); float mue = step(m.y, 0.25 + 0.65 * an * an + 0.35 * step(1.6, tam.y)) * step(0.3, an);      // muebles y macetas contra la pared
	r = mix(r, mix(vec3(0.42, 0.27, 0.20), vec3(0.30, 0.34, 0.42), step(0.6, fract(an * 7.0))) * (0.8 + 0.4 * an), mue * 0.92);
	r += vec3(0.30, 0.22, 0.10) * smoothstep(0.22, 0.0, length((w - vec2(0.3 + 0.4 * h2, 0.92)) * vec2(1.0, 1.4)));
	float pli = 0.84 + 0.16 * sin(m.x * 34.0 + h * 20.0);
	if (tipo == 3) { return mix(vec3(0.70, 0.80, 0.84), par, 0.35) * (0.75 + 0.35 * w.y) * (0.94 + 0.06 * sin(m.x * 90.0)); }      // vidrio esmerilado del baño
	if (q < 0.17) { return tela * pli * (0.70 + 0.35 * w.y); }                                             // cortina cerrada
	if (q < 0.30) { float b = step(0.12 + 0.55 * fract(h * 41.0), w.y); return mix(r, tela * (0.80 + 0.25 * w.y), b); }      // roller a media altura
	if (q < 0.41) { float l = smoothstep(0.15, 0.35, abs(fract(m.y * 11.0) - 0.5)); return mix(r * 0.55, vec3(0.86, 0.84, 0.78) * (0.72 + 0.30 * w.y), l); }      // persiana americana
	if (q < 0.52) { vec2 g = abs(fract(m / vec2(0.28, 0.24)) - 0.5); return mix(vec3(0.96, 0.92, 0.82) * (0.78 + 0.26 * w.y), vec3(0.34, 0.20, 0.12), smoothstep(0.44, 0.47, max(g.x, g.y))); }      // shoji
	if (q < 0.66) { return mix(r, vec3(0.93, 0.94, 0.92) * (0.80 + 0.22 * w.y) * (0.93 + 0.07 * pli), 0.72); }      // visillo
	float ab = (q < 0.84 ? 0.24 : 0.12) + 0.03 * sin(w.y * 5.0 + h * 9.0); return mix(r, tela * pli * (0.68 + 0.38 * w.y), step(min(w.x, q < 0.75 ? w.x : 1.0 - w.x), ab));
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

// Fachada real redibujada: el muro y el borde exacto del vidrio vienen del atlas; aca van la pincelada, el marco y los reflejos
void pintar_real(inout vec3 wall, inout vec3 glass, vec4 fo, vec2 p, vec2 f, float h2, vec4 sd) {
	float mp = max(fwidth(p.x), fwidth(p.y)); float dt = 1.0 - smoothstep(0.02, 0.10, mp);
	vec4 a = texture(pint_pared, p * 0.085 + sd.xz); float ce = smoothstep(0.30, 0.10, mp);
	// Un gris de foto queda triste al lado del cielo: los muros sin color toman un tono propio (crema, perla, durazno, lila)
	float k = fract(sd.x * 7.7 + sd.w * 3.3); float gris = 1.0 - smoothstep(0.04, 0.22, max(fo.r, max(fo.g, fo.b)) - min(fo.r, min(fo.g, fo.b)));
	vec3 to = k < 0.34 ? vec3(1.13, 1.01, 0.82) : (k < 0.56 ? vec3(1.17, 0.96, 0.84) : (k < 0.72 ? vec3(0.92, 1.01, 1.12) : (k < 0.86 ? vec3(1.02, 0.96, 1.08) : vec3(1.04, 1.02, 0.98))));
	fo.rgb *= mix(vec3(1.0), to, gris);
	wall = pintar(vivo(fo.rgb, 1.25) * 0.92 + vec3(0.012, 0.013, 0.020), a.r, 0.45);
	wall *= 1.0 + (a.g - 0.5) * 0.22 * dt;
	vec3 canto = wall * 1.35 + vec3(0.055); float w = 0.95 * mp + 0.01;
	wall = mix(wall, canto, smoothstep(0.30 - w, 0.30 + w, fo.a) * ce * 0.85);                             // marco claro, 15 cm
	wall = mix(wall, wall * vec3(0.42, 0.40, 0.56), smoothstep(0.45 - w, 0.45 + w, fo.a) * ce);           // y su linea de tinta contra el vidrio
	wall = mix(wall, wall * vec3(0.72, 0.70, 0.86), smoothstep(0.05, 0.03, abs(fract(p.y / 3.5) - 0.02) * 3.5) * dt * 0.6);      // junta de cada piso
	float dg = fract((p.x + p.y * 1.1) * 0.30 + h2); float br = smoothstep(0.02, 0.05, dg) * smoothstep(0.24, 0.21, dg) + 0.6 * smoothstep(0.28, 0.30, dg) * smoothstep(0.34, 0.32, dg);
	br *= step(0.45, fract(h2 * 5.3)) * dt; float v2 = 0.72 + 0.56 * fract(h2 * 3.1);
	glass = mix(mix(vec3(0.050, 0.115, 0.200), vec3(0.150, 0.330, 0.500), f.y) * v2, mix(vec3(0.020, 0.022, 0.060), vec3(0.055, 0.050, 0.150), f.y), night) + br * mix(vec3(0.10, 0.13, 0.15), vec3(0.018, 0.020, 0.045), night);
	glass *= mix(1.0, 0.55, smoothstep(0.62, 0.52, fo.a) * ce);                                            // sombra del marco sobre el vidrio
	vec2 mo = abs(fract(vec2(p.x / 1.5, p.y / 3.5)) - 0.5); glass = mix(glass, wall * 0.75, smoothstep(0.465, 0.475, mo.x) * dt * 0.8);      // parantes
}
