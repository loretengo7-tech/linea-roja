shader_type spatial;
// Vidrios de los autos: se ve la cabina de frente y reflejan el cielo y los carteles de costado.
render_mode specular_schlick_ggx, depth_draw_never;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
uniform float base : hint_range(0.0, 1.0) = 0.30;
varying vec3 wp;
void vertex() { if (INSTANCE_CUSTOM.w > 2.0) { VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = vec3(0.012, 0.016, 0.019); ROUGHNESS = 0.04; SPECULAR = 0.7; METALLIC = 0.0;
	ALPHA = mix(base, 0.92, fr);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = city_light(wp, wn) * (0.02 + 0.22 * fr);
}
