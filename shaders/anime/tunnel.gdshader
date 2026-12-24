shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/tunnel.gdshader
#define ANIME
// Interior de tunel: azulejo hasta 1,2 m y hormigon arriba. La luz de las tiras se calcula aca (no hay luces reales).
render_mode unshaded, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nr_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec3 c = texture(albedo_tex, UV * 0.25).rgb * 0.85;
	float h = COLOR.r * 6.0;
	float tile_k = step(h, 3.2) * step(0.12, h);
	vec2 q = fract(UV * vec2(1.6, 3.2)) - 0.5;
	float fw = clamp(1.0 - fwidth(UV.x) * 3.0, 0.0, 1.0);
	float grout = smoothstep(0.47, 0.49, max(abs(q.x), abs(q.y))) * fw;
	vec3 t = mix(vec3(0.62, 0.60, 0.54), vec3(0.2), grout);
	t = mix(t, vec3(0.62, 0.30, 0.05), step(abs(h - 2.9), 0.12));
	c = mix(c, t, tile_k);
	float s = abs(fract(UV.x / 8.0 + 0.5) - 0.5) * 8.0;
	float d = max(5.62 - h, 0.35);
	float e = 5.2 / (d * d * 0.55 + s * s * 0.30 + 1.6);
	ALBEDO = c * vec3(1.0, 0.78, 0.52) * e * 0.62 * (0.8 + 0.2 * texture(nr_tex, UV * 0.05).b);
}
