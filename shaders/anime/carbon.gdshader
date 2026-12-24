shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/carbon.gdshader
#define ANIME
// Fibra de carbono sarga 2x2 bajo barniz.
render_mode specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
uniform float scale = 9.0;
void fragment() {
	vec2 p = UV * scale;
	vec2 c = floor(p);
	vec2 f = fract(p);
	float w = mod(c.x + c.y * 1.0, 4.0) < 2.0 ? 1.0 : 0.0;
	float fw = clamp(1.0 - fwidth(p.x) * 0.9, 0.0, 1.0);
	float th = w > 0.5 ? sin(f.x * 3.1416) : sin(f.y * 3.1416);
	ALBEDO = mix(vec3(0.022), mix(vec3(0.012), vec3(0.045), th) * (w > 0.5 ? 1.0 : 0.6), fw);
	METALLIC = 0.4;
	ROUGHNESS = mix(0.36, mix(0.5, 0.28, w), fw);
	CLEARCOAT = 1.0 * clamp(COLOR.r * 1.4 - 0.1, 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = 0.04;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.4;
}
