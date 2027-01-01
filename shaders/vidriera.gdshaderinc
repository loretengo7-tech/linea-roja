// Interior de los locales a la calle: 32 locales armados de verdad con los planos y muebles de los que se visitan, mirados de frente (tools/vitrinas.gd).
// RGB = color; A = a que distancia del vidrio esta cada cosa (1 = 5,5 m). Con esa profundidad el rayo del ojo choca contra mostradores, gente y estantes:
// al caminar por la vereda cada cosa se corre segun lo lejos que esta, no es una foto pegada.
uniform sampler2D shop_tex : source_color, filter_linear_mipmap, repeat_disable;
const vec3 SALA = vec3(6.8, 3.0, 4.8);      // ancho, alto y fondo de cada local del atlas
vec2 vitrina_uv(vec2 uv, float k, float m) { return (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(vec2(uv.x, 1.0 - uv.y), vec2(m * 0.45, m), vec2(1.0 - m * 0.45, 1.0 - m))) * vec2(0.25, 0.125); }
float rubro(float kind) { return floor(clamp(kind, 0.0, 0.999) * 32.0); }
// Tono medio del local a una altura (0 a 1), para lo que no se ve de frente y para lejos
vec3 shop_mean(float kind, float v) { return textureLod(shop_tex, vitrina_uv(vec2(0.5, clamp(v, 0.15, 0.85)), rubro(kind), 0.0), 7.0).rgb; }
// Sin profundidad: u = 0..1 a lo ancho del local, y = metros sobre el piso, mpp = metros por pixel en pantalla
vec3 shop_wall(float u, float y, float kind, float mpp) {
	float lod = clamp(log2(max(mpp, 1e-4) * 113.0), 0.0, 5.0); return textureLod(shop_tex, vitrina_uv(vec2(u, y / SALA.y), rubro(kind), 0.5 * exp2(lod) / 336.0 + 0.003), lod).rgb;
}
float prof_de(vec2 q, float k) { return texelFetch(shop_tex, ivec2(vitrina_uv(q / SALA.xy, k, 0.004) * vec2(textureSize(shop_tex, 0))), 0).a * 5.5; }
// o = donde entra el rayo (metros, con x = 0..6,8 a lo ancho del local); d = hacia donde va (z para adentro); ex = paredes de costado; pasos = cuantas veces se busca
vec3 vitrina(vec3 o, vec3 d, vec2 ex, float kind, float mpp, int pasos) {
	float k = rubro(kind); float lod = clamp(log2(max(mpp, 1e-4) * 113.0), 0.0, 5.0); float m = 0.5 * exp2(lod) / 336.0 + 0.003;
	d /= max(d.z, 0.05);      // un metro para adentro por unidad
	vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
	float tx = ((d.x > 0.0 ? ex.y : ex.x) - o.x) * inv.x; float ty = ((d.y > 0.0 ? SALA.y : 0.0) - o.y) * inv.y; float fin = min(min(tx, ty), SALA.z);
	float a = 0.0; float b = fin; bool dio = false;
	if (mpp < 0.02) { pasos = clamp(int(length(d.xy) * fin / 0.20), pasos, 44); }      // de costado y de cerca: pasos mas cortos que lo que mide una persona, si no se la saltea a pedazos
	float paso = fin / float(pasos);
	for (int i = 1; i <= pasos; i++) {
		float t = paso * float(i); vec3 q = o + d * t; float z = prof_de(q.xy, k);
		if (t > z && t - z < max(0.36, paso * 1.1) && z < 4.65 && abs(q.x - SALA.x * 0.5) < 3.27) { b = t; dio = true; break; }      // lo que mide mas de eso de fondo se pasa por detras
		a = t;
	}
	vec3 h; vec3 c;
	if (dio) {
		for (int i = 0; i < 6; i++) { float t = 0.5 * (a + b); vec3 q = o + d * t; if (t > prof_de(q.xy, k)) { b = t; } else { a = t; } }
		h = o + d * b; vec4 v = textureLod(shop_tex, vitrina_uv(h.xy / SALA.xy, k, m), lod); c = v.rgb * mix(1.0, 0.55, smoothstep(0.10, 0.45, b - v.a * 5.5));      // el costado de un mueble queda en sombra
	} else {
		h = o + d * fin; vec3 me = shop_mean(kind, 0.55);
		if (fin >= SALA.z - 1e-3) {      // la pared del fondo; donde la captura la tenia tapada se completa con lo que hay al lado
			float z = prof_de(h.xy, k); vec4 v = textureLod(shop_tex, vitrina_uv(h.xy / SALA.xy, k, m), lod);
			if (z < 4.1) {      // se busca pared limpia a cada lado y se mezclan las dos, borrosas: si no, el hueco toma la silueta rota
				float iz = 9.0; float de = 9.0; for (int i = 1; i <= 8; i++) { float l = 0.24 * float(i); if (iz > 8.0 && h.x - l > 0.1 && prof_de(h.xy - vec2(l, 0.0), k) > 4.1) { iz = l + 0.20; } if (de > 8.0 && h.x + l < SALA.x - 0.1 && prof_de(h.xy + vec2(l, 0.0), k) > 4.1) { de = l + 0.20; } if (iz < 8.0 && de < 8.0) { break; } }
				float lb = max(lod, 3.0); vec3 ci = textureLod(shop_tex, vitrina_uv(vec2(clamp(h.x - iz, 0.15, 6.65), h.y) / SALA.xy, k, 0.02), lb).rgb; vec3 cd = textureLod(shop_tex, vitrina_uv(vec2(clamp(h.x + de, 0.15, 6.65), h.y) / SALA.xy, k, 0.02), lb).rgb;
				c = iz > 8.0 && de > 8.0 ? me * 0.75 : mix(ci, cd, iz > 8.0 ? 1.0 : (de > 8.0 ? 0.0 : iz / (iz + de)));
			} else { c = v.rgb; }
		}
		else if (tx < ty) { c = mix(me, vec3(dot(me, vec3(0.33))), 0.3) * (0.70 + 0.30 * h.y / SALA.y); }
		else {
			float cerca = 1.0 - smoothstep(0.02, 0.07, mpp);
			if (d.y > 0.0) { vec2 l = abs(fract(h.xz / vec2(1.7, 1.6)) - 0.5); c = me * 0.55 + vec3(0.16) + vec3(1.1) * step(l.x, 0.30) * step(l.y, 0.06) * cerca; }
			else {
				bool madera = mod(k, 3.0) > 1.5; vec2 l = madera ? vec2(h.x / 0.14, 0.5) : h.xz / 0.60; vec2 j = smoothstep(vec2(0.46), vec2(0.49), abs(fract(l) - 0.5)); c = (madera ? vec3(0.26, 0.16, 0.09) : mix(vec3(0.34), me, 0.5)) * (1.0 - 0.30 * max(j.x, madera ? 0.0 : j.y) * cerca);
				c += me * 0.22 * (1.0 - clamp(h.z / SALA.z, 0.0, 1.0));
			}
		}
	}
	return c * mix(1.06, 0.82, clamp(h.z / SALA.z, 0.0, 1.0));
}
