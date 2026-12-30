shader_type spatial;
// Agua que cae: hilos blancos que se aceleran, se abren y se deshacen abajo. UV.y = 0 arriba, 1 abajo.
render_mode specular_disabled, cull_disabled, depth_draw_opaque;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 medida = vec2(8.0, 40.0);
void fragment() {
	vec2 p = UV * medida; float cae = sqrt(UV.y + 0.03);      // raiz: el agua acelera al caer y el dibujo se estira
	float t = TIME * 0.55; float x = p.x + (texture(noise_tex, vec2(UV.x * 0.7, UV.y * 0.5 - TIME * 0.06)).r - 0.5) * 0.9 * UV.y;
	float a = texture(noise_tex, vec2(x * 0.115, cae * 0.62 - t * 0.55)).r; float b = texture(noise_tex, vec2(x * 0.31 + 0.4, cae * 0.95 - t)).g; float f = texture(noise_tex, vec2(x * 0.93 + 0.7, cae * 1.35 - t * 1.45)).b;
	float hilo = smoothstep(0.44, 0.62, a * 0.40 + b * 0.34 + f * 0.28); float abajo = smoothstep(0.72, 1.0, UV.y);
	float borde = smoothstep(0.0, 0.20, UV.x + (a - 0.5) * 0.30) * smoothstep(1.0, 0.80, UV.x + (b - 0.5) * 0.30);
	vec3 c = mix(vec3(0.10, 0.17, 0.21), vec3(0.62, 0.70, 0.76), clamp(hilo + abajo * 0.5, 0.0, 1.0));
	ALBEDO = c; EMISSION = c * mix(0.05, 0.02, night); ROUGHNESS = 0.8; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((f - 0.5) * 0.7, 0.2, 0.0, 0.0)).xyz);
	ALPHA = clamp(borde * mix(0.22 + 0.25 * UV.y, 0.94, hilo) * (1.0 - 0.35 * abajo * (1.0 - f)) * smoothstep(0.0, 0.02, UV.y) * smoothstep(1.0, 0.90 + 0.09 * b, UV.y), 0.0, 1.0);
}
