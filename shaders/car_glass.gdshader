shader_type spatial;
// Vidrios de los autos: se ve la cabina de frente y reflejan el cielo y los carteles de costado.
render_mode specular_schlick_ggx, depth_draw_never;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/escarcha.gdshaderinc"
#include "res://shaders/golpes.gdshaderinc"
uniform float base : hint_range(0.0, 1.0) = 0.48;
varying vec3 wp; varying flat float quieto; varying vec3 lp;
void vertex() { lp = VERTEX; if (golpes > 0) { VERTEX += hundir(VERTEX); } quieto = 0.0; if (INSTANCE_CUSTOM.w > 2.0) { quieto = 1.0; VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = vec3(0.012, 0.016, 0.019); ROUGHNESS = 0.04; SPECULAR = 0.7; METALLIC = 0.0;
	ALPHA = mix(base, 0.92, fr);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = city_light(wp, wn) * (0.02 + 0.22 * fr);
	if (golpes > 0) { float as_ = astillado(lp); ALBEDO = mix(ALBEDO, vec3(0.62, 0.66, 0.68), as_); ROUGHNESS = mix(ROUGHNESS, 0.7, as_); ALPHA = max(ALPHA, as_ * 0.9); }
	if (quieto > 0.5 && helada + shib_snow > 0.01) {
		vec3 es = escarcha(lp, MODEL_MATRIX[3].xz, wn.y, shib_snow);
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.48, 0.55) * (0.65 + 0.55 * es.z), es.x); ROUGHNESS = mix(ROUGHNESS, 0.6, es.x); ALPHA = mix(ALPHA, max(ALPHA, 0.80), es.x);
		ALBEDO = mix(ALBEDO, vec3(0.60, 0.64, 0.70), es.y); ROUGHNESS = mix(ROUGHNESS, 0.95, es.y); ALPHA = mix(ALPHA, 1.0, es.y); SPECULAR = mix(SPECULAR, 0.2, max(es.x * 0.6, es.y)); EMISSION *= 1.0 - es.y;
	}
}
