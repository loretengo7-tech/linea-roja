shader_type spatial;
// Agua que cae: hilos blancos que bajan, mas abiertos y espumosos abajo. UV.y = 0 arriba, 1 abajo.
render_mode specular_disabled, cull_disabled, depth_draw_opaque;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 medida = vec2(8.0, 40.0);
void fragment() {
	vec2 p = UV * medida; float t = TIME;
	float a = texture(noise_tex, vec2(p.x * 0.11, p.y * 0.012 - t * 0.42)).r; float b = texture(noise_tex, vec2(p.x * 0.23 + 0.4, p.y * 0.03 - t * 0.75)).g;
	float k = smoothstep(0.34, 0.66, a * 0.6 + b * 0.5);
	float borde = smoothstep(0.0, 0.16, UV.x + (a - 0.5) * 0.18) * smoothstep(1.0, 0.84, UV.x + (b - 0.5) * 0.18);
	vec3 c = mix(vec3(0.42, 0.68, 0.84), vec3(0.94, 0.98, 1.0), k * 0.8 + 0.2 * smoothstep(0.7, 1.0, UV.y));
	ALBEDO = c; EMISSION = c * mix(0.10, 0.03, night); ROUGHNESS = 0.8; ALPHA = borde * mix(0.72, 0.95, k);
}
