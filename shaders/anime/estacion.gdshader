shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/estacion.gdshader
#define ANIME
// La estacion de los paradores (tools/pais/estacion.py). UV2.x = que foto de la hoja; COLOR.r = cuanto brilla, COLOR.g = 1 adentro, donde hay tubos prendidos.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2DArray hoja : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp; varying flat float capa;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; capa = floor(UV2.x); }
void fragment() {
	vec3 u = vec3(UV, capa); vec3 c = texture(hoja, u).rgb; if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef ANIME
	c = mix(texture(hoja, u, 2.0).rgb, plano(texture(hoja, u, 0.6).rgb, 5.0), 0.6); c = alegre(c);
#endif
	float arriba = 0.95 + 0.05 * wn.y;
	ALBEDO = c; ROUGHNESS = mix(0.72, 0.5, COLOR.g); SPECULAR = 0.35;
	EMISSION = c * (COLOR.r * mix(0.45, 2.2, night) + COLOR.g * arriba * mix(0.22, 0.60, night) * vec3(1.0, 0.97, 0.90)) + c * city_light(wp, wn) * 0.6;
}
