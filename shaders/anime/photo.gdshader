shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/photo.gdshader
#define ANIME
// Modelos de dominio publico con textura fotografica: COLOR = (rugosidad, metal, oclusion).
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef ANIME
	c = mix(texture(tex, UV, 3.0).rgb, plano(texture(tex, UV, 1.3).rgb, 5.0), 0.72); c = alegre(c); c += c * COLOR.g * 0.5 * smoothstep(0.55, 0.60, NORMAL.y * 0.5 + 0.5);
#endif
	ALBEDO = c; ROUGHNESS = COLOR.r; METALLIC = COLOR.g; SPECULAR = 0.45;
#ifdef ANIME
	METALLIC = COLOR.g * 0.25;
#endif
	EMISSION = c * city_light(wp, wn) * 0.6;
}
