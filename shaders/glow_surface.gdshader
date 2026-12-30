shader_type spatial;
render_mode unshaded;
#include "grow.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float energy = 3.0;
#include "res://shaders/corriente.gdshaderinc"
varying float hay;
global uniform float night;
void vertex() { hay = corriente(MODEL_MATRIX[3].xyz); VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); }
void fragment() {
	vec3 c = mix(COLOR.rgb, tint.rgb, tint.a);
	ALBEDO = c * mix(1.0, energy, 0.35 + 0.65 * night) * mix(0.12, 1.0, hay);
}
