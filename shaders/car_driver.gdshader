shader_type spatial;
// Conductores livianos del transito: una lamina con ropa, cara y pelo.
render_mode specular_schlick_ggx, cull_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(tex, UV);
#ifdef ANIME
	t.rgb = tope(t.rgb);
#endif
	ALBEDO = t.rgb; ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA = t.a; ROUGHNESS = 0.85; SPECULAR = 0.3;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = city_light(wp, wn) * (t.rgb * 0.8 + 0.01);
}
