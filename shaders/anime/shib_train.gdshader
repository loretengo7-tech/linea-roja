shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_train.gdshader
#define ANIME
// Tren urbano de diseño propio. UV en metros. COLOR.r * 16: 0 acero con franja, 1 ventana con pasajeros, 2 puerta, 3 techo/bajos, 4 faro, 5 cartel de destino.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform vec3 line : source_color = vec3(0.45, 0.72, 0.10);
varying flat float part; varying vec3 wp; varying flat float id;
float hh(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { part = floor(COLOR.r * 16.0 + 0.5); id = float(INSTANCE_ID); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); int k = int(part);
	vec3 a = vec3(0.62, 0.635, 0.65); float ro = 0.32; float me = 0.55; vec3 e = vec3(0.0);
	if (k == 0) { float b = step(2.55, UV.y) * step(UV.y, 2.85) + step(0.62, UV.y) * step(UV.y, 0.74); a = mix(a, line, b); me *= 1.0 - b; }
	else if (k == 1 || k == 2) {
		float w = k == 1 ? 0.55 : 0.62; vec2 c = vec2(floor(UV.x / w), id); vec2 f = vec2(fract(UV.x / w), UV.y);
		float man = step(0.42, hh(c)); vec2 g = vec2((f.x - 0.5) * w, f.y - 1.25 - hh(c + 3.0) * 0.12);
		float body = max(step(length(g - vec2(0.0, 0.42)), 0.095), step(abs(g.x), 0.17) * step(g.y, 0.28)) * man;
		vec3 room = vec3(0.92, 0.94, 0.90) * (0.65 + 0.35 * smoothstep(1.0, 2.2, UV.y)); room = mix(room, 0.05 + 0.35 * vec3(hh(c + 1.0), hh(c + 1.7), hh(c + 2.3)) * hh(c + 5.0), body);
		a = vec3(0.03); me = 0.0; ro = 0.05; e = room * mix(0.16, 0.95, night);
	} else if (k == 3) { a = vec3(0.17, 0.175, 0.18); me = 0.2; ro = 0.6; }
	else if (k == 4) { a = vec3(0.8); e = vec3(1.0, 0.96, 0.86) * 5.0; }
	else { a = vec3(0.01); e = vec3(0.25, 1.0, 0.35) * step(0.5, hh(floor(UV * vec2(14.0, 22.0)))) * 1.6; }
	ALBEDO = a; METALLIC = me; ROUGHNESS = ro; EMISSION = e + city_light(wp, wn) * (a * 0.7 + 0.02);
}
