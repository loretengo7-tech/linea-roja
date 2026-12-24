shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pool.gdshader
#define ANIME
// Agua quieta de piletas, baneras, fuentes y banos: se ve el fondo con la red de luz y el reflejo crece al ras.
render_mode specular_schlick_ggx, depth_draw_never, cull_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D n_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
float cell(vec2 p, float t) {
	vec2 g = floor(p); vec2 f = p - g; float a = 9.0; float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); vec2 h = fract(sin(vec2(dot(g + o, vec2(127.1, 311.7)), dot(g + o, vec2(269.5, 183.3)))) * 43758.5453);
		vec2 d = o + 0.5 + 0.42 * sin(t + TAU * h) - f; float l = dot(d, d); if (l < a) { b = a; a = l; } else if (l < b) { b = l; }
	}
	return sqrt(b) - sqrt(a);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec2 n = texture(n_tex, p * 0.31 + TIME * vec2(0.017, 0.011)).rg + texture(n_tex, p.yx * 0.72 - TIME * vec2(0.013, 0.021)).rg - 1.0;
	float up = step(0.5, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));      // chorros y cascadas: sin fondo
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz * 0.16);
	float nv = clamp(abs(dot(VIEW, NORMAL)), 0.0, 1.0); float fr = pow(1.0 - nv, 4.0);
	// El rayo entra, se quiebra y toca el fondo a unos 90 cm
	vec3 v = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz; vec3 r = refract(v, vec3(n.x * 0.10, 1.0, n.y * 0.10), 0.75); vec2 q = p + r.xz / max(-r.y, 0.25) * 0.9 * up + n * 0.16;
	float t = TIME * 1.1; float w = smoothstep(0.11, 0.0, cell(q * 1.55, t)) * 0.75 + smoothstep(0.09, 0.0, cell(q * 2.7 + 7.0, t * 1.2)) * 0.45;
	vec3 tint = vec3(0.015, 0.27, 0.40);
	ALBEDO = mix(tint, vec3(0.75, 0.97, 1.0), clamp(w * up, 0.0, 1.0) * 0.42);
#ifdef ANIME
	float w2 = smoothstep(0.10, 0.06, cell(q * 1.35, t)) * up;      // red de luz dibujada con borde neto
	ALBEDO = mix(vec3(0.03, 0.36, 0.50), vec3(0.62, 0.95, 1.0), w2 * 0.7);
#endif
	ALPHA = clamp(0.52 + 0.14 * w * up + 0.40 * fr, 0.0, 0.94);
	ROUGHNESS = 0.03; SPECULAR = 0.55; METALLIC = 0.0;
	EMISSION = vec3(0.10, 0.55, 0.62) * w * up * 0.10;
}
