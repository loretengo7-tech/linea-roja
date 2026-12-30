shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pais_ruta.gdshader
#define ANIME
// Rutas del pais: UV en metros (x = al costado del eje, y = a lo largo). COLOR.r = 1 en el hormigon de los puentes,
// .g = cuanta raya lleva (0 en los cruces), .b = 1 en la vereda y 0,3 en el pasto del cantero, .a = cuanto se parece a la calle del lugar del que sale. UV2 = medio ancho y ancho que tenia en el lugar.
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float snow = 0.0;
uniform vec4 tinte = vec4(0.0);      // Shibuya: x, z, x, z
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float raya(float x, float at, float hw) { float w = fwidth(x) + 0.004; return smoothstep(hw + w, hw - w, abs(x - at)); }
float seg7(vec2 q, vec2 a, vec2 b, float w) { vec2 p = q - a; vec2 d = b - a; return smoothstep(0.17 + w, 0.17 - w, length(p - d * clamp(dot(p, d) / dot(d, d), 0.0, 1.0))); }
float cifra(vec2 q, float n, float w) {      // cifras 0, 4 y 5 de trazo redondo, en una caja de 1 x 2
	if (n < 0.5) { return max(max(seg7(q, vec2(-0.4, -0.7), vec2(-0.4, 0.7), w), seg7(q, vec2(0.4, -0.7), vec2(0.4, 0.7), w)), max(seg7(q, vec2(-0.3, 0.88), vec2(0.3, 0.88), w), seg7(q, vec2(-0.3, -0.88), vec2(0.3, -0.88), w))); }
	if (n < 4.5) { return max(max(seg7(q, vec2(0.25, -0.88), vec2(0.25, 0.88), w), seg7(q, vec2(0.25, 0.88), vec2(-0.45, -0.3), w)), seg7(q, vec2(-0.45, -0.3), vec2(0.5, -0.3), w)); }
	return max(max(max(seg7(q, vec2(0.4, 0.88), vec2(-0.35, 0.88), w), seg7(q, vec2(-0.35, 0.88), vec2(-0.4, 0.1), w)), max(seg7(q, vec2(-0.4, 0.15), vec2(0.35, 0.1), w), seg7(q, vec2(0.4, 0.0), vec2(0.4, -0.75), w))), seg7(q, vec2(0.3, -0.88), vec2(-0.45, -0.88), w));
}
vec3 loseta(vec2 p, float tono) {      // la misma vereda de los lugares
	vec2 s = vec2(0.60, 0.30); vec2 t = p / s; t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 w = fwidth(p) / s; float jn = max(1.0 - smoothstep(0.0, 0.012 / s.x + w.x, min(f.x, 1.0 - f.x)), 1.0 - smoothstep(0.0, 0.012 / s.y + w.y, min(f.y, 1.0 - f.y)));
	float fade = 1.0 - clamp(max(w.x, w.y) * 1.5, 0.0, 1.0); float h1 = chash(floor(t)); float h2 = chash(floor(t) + 17.3); vec3 c = mix(vec3(0.17, 0.167, 0.16), vec3(0.245, 0.235, 0.22), mix(0.5, h1, fade));
#ifdef ANIME
	c *= mix(vec3(1.0), mix(vec3(1.18, 0.98, 0.84), vec3(0.84, 0.95, 1.20), h2) * (0.90 + 0.20 * h1), fade) * 1.25;
#endif
	return c * (1.0 - 0.48 * jn * fade) * (0.62 + 0.6 * tono);
}
void fragment() {
	vec2 p = wp.xz; vec3 m = texture(noise_tex, p * 0.013).rgb; vec3 m2 = texture(noise_tex, p * 0.09).rgb;
#ifdef ANIME
	float pt = texture(pint_piso, p * 0.13).r; vec3 a = pintar(vec3(0.150, 0.152, 0.180), pt, 0.75); vec3 h = pintar(vec3(0.52, 0.51, 0.50), pt, 0.6);
#else
	vec3 a = texture(asphalt_tex, p * 0.31).rgb * 0.40 * (0.5 + 0.8 * m.r); vec3 h = vec3(0.42, 0.41, 0.40) * (0.8 + 0.4 * m2.r);
#endif
	float x = UV.x; float y = UV.y; float med0 = UV2.x; float ciu = COLOR.a; float lisa = COLOR.g; float far = distance(wp, CAMERA_POSITION_WORLD); float cerca = 1.0 - smoothstep(35.0, 120.0, far);
	// Cada trecho de 180 m tiene su raya del medio: blanca cortada en lo llano, amarilla continua donde no se pasa.
	float tr = floor(y / 180.0); float ama = step(0.62, chash(vec2(tr, 3.0)));
	float bor = raya(abs(x), med0 - 0.55 + 0.10 * ciu, 0.070) * step(6.6, max(UV2.y, 9.0 * step(ciu, 0.02))); float med = raya(x, 0.0, 0.075) * mix(step(fract(y / 10.0), 0.5), 1.0, ama);
	// Al salir de un lugar lleva las rayas de su calle, que se van borrando hasta quedar en las de la ruta.
	float mv = UV2.y * 0.5; float nl = max(1.0, min(3.0, floor((mv - 0.3) / 3.1))); float lw = min(3.4, (mv - 0.4) / nl); float ciud = smoothstep(0.25, 0.75, ciu);
	float ac = step(11.5, UV2.y) * step(UV2.y, 20.0); med = mix(med, raya(x, 0.0, 0.075) * step(9.0, UV2.y), ciud); ama = mix(ama, ac, ciud);
	float div = 0.0; for (float k = 1.0; k < nl; k += 1.0) { div += raya(abs(x), k * lw, 0.065); } div *= step(fract(y / 10.0), 0.5) * smoothstep(0.35, 0.6, ciu) * step(abs(x), med0 - 2.4);
#ifdef ANIME
	// Asfalto pintado: huellas claras, parches rectos de otro tono, grietas de tinta y pinceladas a lo largo.
	float pz = texture(noise_tex, vec2(x * 0.09, y * 0.006)).g; a = mix(a, a * vec3(1.16, 1.14, 1.20), smoothstep(0.44, 0.60, pz) * lisa * (1.0 - ciu));
	a *= 1.0 + 0.13 * (raya(abs(x), 1.2, 0.30) + raya(abs(x), 2.9, 0.30)) * lisa * (1.0 - ciu) * (0.5 + 0.5 * m2.g);
	vec2 pc = vec2(floor((x + 4.6) / 2.3), floor(y / 7.0)); float hay = step(0.90, chash(pc + 11.0)) * step(0.99, lisa) * step(ciu, 0.01); vec2 pf = vec2(fract((x + 4.6) / 2.3) * 2.3, fract(y / 7.0) * 7.0); vec2 pb = vec2(1.15, 3.5) - abs(pf - vec2(1.15, 3.5));
	float bp = min(pb.x - 0.12, pb.y - 0.5 - 1.6 * chash(pc)); float wb = fwidth(x) + 0.01; a = mix(a, a * vec3(0.76, 0.77, 0.84), hay * smoothstep(-wb, wb, bp)); a = mix(a, a * 0.55, hay * cerca * smoothstep(0.05 + wb, 0.02, abs(bp)));
	float gz = abs(texture(noise_tex, vec2(x, y) * 0.047 + 0.3).r - 0.5); a = mix(a, a * 0.55, cerca * smoothstep(0.010, 0.003, gz) * smoothstep(0.55, 0.70, m.b));
	vec3 pin = mix(vec3(0.86, 0.85, 0.83), vec3(0.93, 0.64, 0.10), ama);
#else
	a *= 1.0 - 0.10 * (raya(abs(x), 1.2, 0.35) + raya(abs(x), 2.8, 0.35));      // huellas
	vec3 pin = mix(vec3(0.74, 0.73, 0.70), vec3(0.72, 0.46, 0.08), ama);
#endif
	// el asfalto del lugar es mas oscuro: se funde de uno a otro
#ifdef ANIME
	a = mix(a, pintar(vec3(0.170, 0.172, 0.205), pt, 0.75) * vec3(0.46, 0.47, 0.50) * (0.55 + 0.6 * mix(m.r, 0.5, 0.75)) * 0.85, ciu);
#else
	vec3 ma = texture(noise_tex, p * 0.017).rgb; float tin = step(tinte.x, p.x) * step(p.x, tinte.z) * step(tinte.y, p.y) * step(p.y, tinte.w);
	vec3 ab = mix(vec3(0.112, 0.110, 0.106), mix(texture(asphalt_tex, p * 0.31).rgb, texture(asphalt_tex, p.yx * 0.083 + 0.37).rgb, 0.42), 0.66) * vec3(0.46, 0.47, 0.50) * (0.55 + 0.6 * ma.r);      // la misma cuenta de shib_ground
	ab *= mix(1.0, 0.80, smoothstep(0.62, 0.64, texture(noise_tex, floor(p / vec2(4.1, 6.0)) * 0.137).g)) * mix(vec3(1.0), vec3(1.04, 1.28, 1.62), tin) * 0.85;
	a = mix(a, ab, smoothstep(0.0, 0.8, ciu));
#endif
	float gast = 0.55 + 0.45 * smoothstep(0.30, 0.45, m2.r);
	a = mix(a, vec3(0.80, 0.79, 0.77), max(bor, div) * gast * lisa); a = mix(a, pin, med * gast * lisa);
	// Velocidad pintada en la calzada ("40" en la montaña, "50" en lo llano), una vez por trecho y por mano, para leerla manejando.
	float sen = x < 0.0 ? 1.0 : -1.0; vec2 l = vec2((x * sen + 2.05) / 0.62, ((mod(y, 180.0) - 60.0) * sen) / 2.1);      // l en alturas de cifra: ancho 1, alto 2
	if (abs(l.y) < 1.2 && abs(l.x) < 2.0 && lisa > 0.99 && ciu < 0.01) { float n = l.x < 0.0 ? mix(5.0, 4.0, ama) : 0.0; vec2 q = vec2(l.x < 0.0 ? l.x + 0.75 : l.x - 0.75, l.y); a = mix(a, vec3(0.93, 0.64, 0.10), cifra(q, n, fwidth(l.x) + 0.02) * gast); }
	// El pasto entra a la banquina en manchas
	float cor = abs(x) - med0 + 4.6 - 0.6 * (1.0 - lisa) - 0.6 * ciu + (m2.b - 0.5) * 0.55 + (m.r - 0.5) * 0.5; a = mix(a, mix(vec3(0.36, 0.33, 0.29), vec3(0.105), smoothstep(0.0, 0.4, ciu)) * (0.7 + 0.6 * m2.g), smoothstep(4.24, 4.50, cor));
#ifdef ANIME
	a = mix(a, pintar(vec3(0.17, 0.34, 0.08), pt, 0.9), smoothstep(4.46, 4.62, cor) * step(ciu, 0.05) * step(0.42, m2.r) * (1.0 - smoothstep(0.2, 0.6, snow)) * step(COLOR.r, 0.5));
#endif
	vec3 c = mix(a, h, step(0.5, COLOR.r)); if (COLOR.b > 0.5) { c = loseta(p, mix(m.r, 0.5, 0.75)) * 0.62; }
	else if (COLOR.b > 0.2) { c = mix(vec3(0.052, 0.080, 0.012), vec3(0.100, 0.135, 0.020), smoothstep(0.35, 0.65, m2.g)) * (0.75 + 0.5 * m.r); }
	float ch = smoothstep(0.46, 0.62, m.g) * wetness; c *= mix(1.0, 0.55, wetness);
	ALBEDO = c; ROUGHNESS = mix(0.88, 0.12, ch); SPECULAR = mix(0.25, 0.5, wetness); EMISSION = c * vec3(0.05, 0.06, 0.12) * night;
}
