shader_type spatial;
// Espuma donde cae una cascada: anillos y manchas que la corriente se lleva hacia afuera (mapa de flujo radial, dos fases). VERTEX.xz = metros
// desde donde pega el agua; COLOR.a = se borra en la orilla.
render_mode specular_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float ancho = 7.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
float capa(vec2 q, vec2 f, float t, float a) {
	vec2 u = q - f * (t - 0.5) * 2.6 + a; float m = texture(noise_tex, u * 0.10).b; float g = texture(noise_tex, u * 0.31).r; return m * 0.55 + g * 0.45;
}
void fragment() {
	vec2 c = vec2(clamp(p.x, -ancho * 0.45, ancho * 0.45), 0.0); vec2 h = p - c; float d = length(h); vec2 f = h / max(d, 0.05) * (1.0 / (0.5 + d * 0.30)) + vec2(0.12, 0.0) * sin(p.y * 0.8);
	float t = TIME * 0.42; float t0 = fract(t); float t1 = fract(t + 0.5); float n = mix(capa(p, f, t0, 0.0), capa(p, f, t1, 3.7), abs(t0 * 2.0 - 1.0));
	float bulle = smoothstep(2.6, 0.3, d); float corte = mix(0.56, 0.42, bulle) + smoothstep(2.0, 9.0, d) * 0.10;
	float onda = 0.04 * sin(d * 5.0 - TIME * 3.2) * smoothstep(8.0, 1.0, d);
	float e = smoothstep(corte, corte + 0.09, n + onda);
	ALBEDO = vec3(0.72, 0.79, 0.83); EMISSION = ALBEDO * mix(0.04, 0.02, night); ROUGHNESS = 0.9;
	ALPHA = clamp(e * mix(0.55, 0.92, bulle) + bulle * 0.12, 0.0, 1.0) * COLOR.a;
}
