shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/traffic_signal.gdshader
#define ANIME
// Semaforo completo (poste, brazo, cabezales, peatonal y cuenta regresiva) en una sola malla.
// COLOR.r * 16 = pieza: 0 poste, 1 caja negra, 2-4 lente roja/ambar/verde, 5-6 peaton espera/cruza, 7-8 idem para la otra senda, 9 digitos, 10 tira LED del brazo.
// La fase sale de la posicion del cruce y del rumbo del poste con la misma formula que StreetGraph.light, asi la luz y los autos nunca se contradicen.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
uniform float clock = 0.0;
varying flat float part; varying flat vec2 ph; varying vec3 wp;
void vertex() {
	part = floor(COLOR.r * 16.0 + 0.5);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 nd = floor((o.xz - CITY0) / CPITCH + 0.5);
	float off = mod(nd.x * 7.0 + nd.y * 11.0, 5.0) * 2.0;
	ph.x = mod(clock + off + (abs(MODEL_MATRIX[2].x) > 0.5 ? 0.0 : 11.0), 22.0);    // eje que mira este poste
	ph.y = mod(ph.x + 11.0, 22.0);                                                    // el que cruza
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
int state(float u) { return u < 8.0 ? 2 : (u < 9.6 ? 1 : 0); }
float seg7(vec2 p, int d) {      // digito de siete segmentos en 0..1
	int m = d == 0 ? 63 : d == 1 ? 6 : d == 2 ? 91 : d == 3 ? 79 : d == 4 ? 102 : d == 5 ? 109 : d == 6 ? 125 : d == 7 ? 7 : d == 8 ? 127 : 111;
	vec2 q = p * vec2(1.0, 2.0); float r = 0.0; float w = 0.13;
	float hx = step(0.18, q.x) * step(q.x, 0.82);
	float up = step(1.08, q.y) * step(q.y, 1.86); float dn = step(0.14, q.y) * step(q.y, 0.92);
	float L = step(abs(q.x - 0.13), w * 0.75); float R = step(abs(q.x - 0.87), w * 0.75);
	r += float(m & 1) * hx * step(abs(q.y - 1.88), w) + float((m >> 1) & 1) * R * up + float((m >> 2) & 1) * R * dn + float((m >> 3) & 1) * hx * step(abs(q.y - 0.12), w);
	r += float((m >> 4) & 1) * L * dn + float((m >> 5) & 1) * L * up + float((m >> 6) & 1) * hx * step(abs(q.y - 1.0), w);
	return min(r, 1.0);
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	int s = state(ph.x);
	vec3 cr = vec3(1.0, 0.035, 0.02); vec3 ca = vec3(1.0, 0.45, 0.02); vec3 cg = vec3(0.03, 1.0, 0.42);
	vec3 live = s == 2 ? cg : (s == 1 ? ca : cr);
	vec3 a = vec3(0.045, 0.048, 0.052); float ro = 0.45; float me = 0.5; vec3 e = vec3(0.0);
	int k = int(part);
	if (k == 1) { a = vec3(0.012); ro = 0.55; me = 0.0; }
	else if (k >= 2 && k <= 4) {
		vec3 c = k == 2 ? cr : (k == 3 ? ca : cg); bool on = (k == 2 && s == 0) || (k == 3 && s == 1) || (k == 4 && s == 2);
		vec2 q = UV * 2.0 - 1.0; float r = length(q);
		if (r > 1.0) { discard; }
		float dots = 0.72 + 0.28 * smoothstep(0.5, 0.2, length(fract(UV * 11.0) - 0.5));
		dots = mix(dots, 0.85, clamp(fwidth(UV.x) * 14.0, 0.0, 1.0));
		a = c * 0.05; me = 0.0; ro = 0.25; e = on ? c * dots * mix(3.4, 1.6, r) : c * 0.012;
	} else if (k >= 5 && k <= 8) {      // peatonal: figura parada o caminando
		int st = k >= 7 ? state(ph.y) : s; bool go = st == 2; bool walk = k == 6 || k == 8;
		vec2 q = (UV - 0.5) * vec2(1.0, -1.0); vec3 c = walk ? cg : cr;
		float f = smoothstep(0.10, 0.08, length(q - vec2(0.0, 0.30)));
		f = max(f, step(abs(q.x), 0.085) * step(abs(q.y - 0.05), 0.15));
		float sp = walk ? 0.55 : 0.0; float y = q.y + 0.08;
		f = max(f, step(abs(abs(q.x) - max(0.055, -y * sp)), 0.05) * step(y, 0.0) * step(-0.32, y));
		if (walk) { f = max(f, step(abs(abs(q.x) - 0.10 - (0.18 - q.y) * 0.35), 0.035) * step(abs(q.y - 0.08), 0.10)); }
		float bl = walk && (k >= 7 ? ph.y : ph.x) > 5.5 ? step(0.5, fract(TIME * 1.6)) : 1.0;
		a = vec3(0.012); me = 0.0; e = c * f * (go == walk ? 3.0 * bl : 0.03);
	} else if (k == 9) {
		float left = s == 2 ? 8.0 - ph.x : (s == 1 ? 9.6 - ph.x : 22.0 - ph.x); int n = int(ceil(left));
		float f = UV.x < 0.5 ? (n >= 10 ? seg7(vec2(UV.x * 2.0 * 1.25 - 0.12, 1.0 - UV.y) , n / 10) : 0.0) : seg7(vec2((UV.x - 0.5) * 2.0 * 1.25 - 0.12, 1.0 - UV.y), n % 10);
		a = vec3(0.01); me = 0.0; e = live * f * 3.0;
	} else if (k == 10) { a = live * 0.1; me = 0.0; e = live * mix(0.25, 1.9, night); }
	ALBEDO = a; ROUGHNESS = ro; METALLIC = me; SPECULAR = 0.4;
	EMISSION = e * corriente(wp) + city_light(wp, wn) * (a + 0.02);
}
