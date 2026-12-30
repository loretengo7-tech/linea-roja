shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_signal.gdshader
#define ANIME
// Semaforos de Shibuya. COLOR.r * 16 = pieza: 0 poste gris, 1 caja, 2 rojo, 3 ambar, 4 verde, 5 peaton espera, 6 peaton cruza, 7 barra de tiempo.
// INSTANCE_CUSTOM = ciclo, desfase, segundos de verde, inicio del paso de peatones respecto de ese verde (ShibGraph.lamp): la misma cuenta que usan autos y gente.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform float clock = 0.0;
varying flat float part; varying flat vec4 c; varying vec3 wp;
void vertex() {
	part = floor(COLOR.r * 16.0 + 0.5); c = INSTANCE_CUSTOM;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float u = mod(clock + c.y, max(c.x, 1.0));
	int s = u < c.z ? 2 : (u < c.z + 1.6 ? 1 : 0);
	float len = c.x > 50.0 ? 33.0 : 13.5; float v = mod(u - c.w, max(c.x, 1.0)); bool go = v < len;
	int k = int(part);
	vec3 a = vec3(0.30, 0.31, 0.32); float ro = 0.5; float me = 0.35; vec3 e = vec3(0.0);
	if (k == 1) { a = vec3(0.20, 0.21, 0.215); me = 0.1; }
	else if (k >= 2 && k <= 4) {
		vec3 q0 = k == 2 ? vec3(1.0, 0.035, 0.02) : (k == 3 ? vec3(1.0, 0.45, 0.02) : vec3(0.02, 0.95, 0.62));
		bool on = (k == 2 && s == 0) || (k == 3 && s == 1) || (k == 4 && s == 2);
		float r = length(UV * 2.0 - 1.0); if (r > 1.0) { discard; }
		float dots = mix(0.72 + 0.28 * smoothstep(0.5, 0.2, length(fract(UV * 11.0) - 0.5)), 0.85, clamp(fwidth(UV.x) * 14.0, 0.0, 1.0));
		a = q0 * 0.05; me = 0.0; ro = 0.25; e = on ? q0 * dots * mix(3.4, 1.6, r) : q0 * 0.012;
	} else if (k == 5 || k == 6) {
		bool walk = k == 6; vec2 q = (UV - 0.5) * vec2(1.0, -1.0);
		float f = smoothstep(0.10, 0.08, length(q - vec2(0.0, 0.30)));
		f = max(f, step(abs(q.x), 0.085) * step(abs(q.y - 0.05), 0.15));
		float y = q.y + 0.08; float sp = walk ? 0.55 : 0.0;
		f = max(f, step(abs(abs(q.x) - max(0.055, -y * sp)), 0.05) * step(y, 0.0) * step(-0.32, y));
		if (walk) { f = max(f, step(abs(abs(q.x) - 0.10 - (0.18 - q.y) * 0.35), 0.035) * step(abs(q.y - 0.08), 0.10)); }
		float bl = walk && v > len - 4.5 ? step(0.5, fract(clock * 2.0)) : 1.0;
		vec3 bg = walk ? vec3(0.01, 0.55, 0.38) : vec3(0.75, 0.03, 0.02);          // en Japon la figura es blanca sobre fondo de color
		a = vec3(0.012); me = 0.0; e = (go == walk ? mix(bg, vec3(1.0), f) * 2.3 * bl : bg * 0.02);
	} else if (k == 7) {
		float left = go ? 1.0 - v / len : (v - len) / (c.x - len);
		float on = step(UV.y, go ? left : 1.0 - left) * step(0.25, fract(UV.y * 8.0));
		a = vec3(0.012); me = 0.0; e = (go ? vec3(0.02, 0.9, 0.55) : vec3(1.0, 0.1, 0.04)) * on * 2.0;
	}
	ALBEDO = a; ROUGHNESS = ro; METALLIC = me; SPECULAR = 0.4; EMISSION = e * corriente(wp) + city_light(wp, wn) * (a + 0.02);
}
