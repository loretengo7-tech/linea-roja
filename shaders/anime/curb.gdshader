shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/curb.gdshader
#define ANIME
// Borde del asfalto. COLOR.r = piano pintado (autodromo); UV = (0..1.1, distancia).
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
global uniform float wetness;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
#ifdef ANIME
	vec3 a = pintar(vec3(0.42), texture(pint_piso, UV * 0.2).r, 0.8);
#else
	vec3 a = texture(albedo_tex, UV * 0.4).rgb;
#endif
	vec3 base = a * a * 0.5;
	float n = texture(noise_tex, UV * vec2(0.4, 0.11)).b;
	vec3 stripe = mix(vec3(0.62, 0.62, 0.60), vec3(0.50, 0.02, 0.015), step(0.5, fract(UV.y / 2.4)));
	stripe *= 0.55 + 0.7 * smoothstep(0.3, 0.6, n);
	ALBEDO = mix(base, stripe, smoothstep(0.3, 0.7, COLOR.r)) * mix(1.0, 0.6, wetness * COLOR.g);
	ROUGHNESS = mix(0.8, 0.25, wetness * COLOR.g);
}
