shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/goods.gdshader
#define ANIME
// Mercaderia de las tiendas: atlas de envases. COLOR = (rugosidad, metal, oclusion, luz propia).
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef ANIME
	c = plano(texture(tex, UV, 0.6).rgb, 6.0);
#endif
	ALBEDO = c * COLOR.b; ROUGHNESS = COLOR.r; METALLIC = COLOR.g; SPECULAR = 0.5;
	AO = COLOR.b * street_ao(wp); AO_LIGHT_AFFECT = 0.35;
#ifdef ANIME
	METALLIC = COLOR.g * 0.25;
#endif
	EMISSION = c * (city_light(wp, wn) * 0.6 * COLOR.b + COLOR.a * COLOR.b * 0.95 * corriente(wp));
}
