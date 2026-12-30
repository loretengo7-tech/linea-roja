shader_type spatial;
// Carteles del barrio, ya horneados en la malla: caja de luz con el dibujo del atlas. COLOR.a = fuerza / 2.
render_mode specular_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(atlas, UV).rgb; float e = COLOR.a * 2.0;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = c * 0.75; ROUGHNESS = 0.7;
	EMISSION = c * e * corriente(wp) * mix(0.16, 1.25, night) + c * city_light(wp, wn) * 0.4;
}
