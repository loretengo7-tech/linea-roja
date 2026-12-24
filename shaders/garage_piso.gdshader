shader_type spatial;
// Azotea del garaje anime: losas pintadas, el lugar marcado para el auto y un charco de reflejo del cielo.
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float raya(vec2 q, vec2 a, vec2 b) { vec2 d = max(abs(q - (a + b) * 0.5) - (b - a) * 0.5, 0.0); float w = max(fwidth(q.x) + fwidth(q.y), 0.004); return 1.0 - smoothstep(0.0, w, length(d)); }
void fragment() {
	vec2 p = wp.xz; float v = texture(pint_piso, p * 0.075).r * 0.72 + texture(pint_piso, p.yx * 0.23 + 0.4).r * 0.28;
	vec3 c = pintar(vec3(0.20, 0.175, 0.25), v, 1.0);
	vec2 j = abs(fract(p / 4.0 + 0.5) - 0.5) * 4.0; c *= 1.0 - 0.35 * (1.0 - smoothstep(0.02, 0.035, min(j.x, j.y)));
	float w = max(raya(p, vec2(-1.62, -3.0), vec2(-1.50, 3.0)), raya(p, vec2(1.50, -3.0), vec2(1.62, 3.0))); w = max(w, raya(p, vec2(-1.62, 2.9), vec2(1.62, 3.0)));
	vec2 q = vec2(abs(p.x) - 3.12, p.y); w = max(w, max(raya(q, vec2(1.50, -3.0), vec2(1.62, 3.0)), raya(q, vec2(-1.5, 2.9), vec2(1.62, 3.0))));
	c = mix(c, vec3(0.86, 0.82, 0.86) * (0.8 + 0.4 * v), w * smoothstep(0.30, 0.42, v + 0.12));
	float r = length(p); float a = 1.0 - smoothstep(0.03, 0.05, abs(r - 5.6)); c = mix(c, vec3(0.95, 0.13, 0.07), a * 0.9);
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = vec3(0.75, 0.28, 0.34) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.42 * smoothstep(0.42, 0.60, v + 0.05);
}
