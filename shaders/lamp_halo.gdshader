shader_type spatial;
// Halo y haz de cada farola. Todos los vertices nacen en la lampara: UV2 = desplazamiento, COLOR.r: 0 halo, 1 haz hasta el piso.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
global uniform float night; global uniform float rain_amount;
#include "res://shaders/corriente.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.52);
varying flat float beam; varying float fade;
void vertex() {
	beam = COLOR.r;
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hay = corriente(o);
	vec3 v = o - CAMERA_POSITION_WORLD; float d = length(v);
	vec3 side = normalize(vec3(-v.z, 0.0, v.x) + vec3(1e-5));
	vec3 up = beam > 0.5 ? vec3(0.0, 1.0, 0.0) : normalize(cross(side, v / d));
	float s = beam > 0.5 ? 1.0 : 1.0 + min(d * 0.012, 1.4);
	o += side * UV2.x * s + up * UV2.y * s;
	fade = beam > 0.5 ? smoothstep(2.0, 9.0, d) * smoothstep(150.0, 60.0, d) : smoothstep(260.0, 140.0, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
	fade *= hay;
	if (night < 0.05 || hay < 0.01) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); }
}
void fragment() {
	float a;
	if (beam > 0.5) {
		float w = mix(0.10, 1.0, UV.y); float x = abs(UV.x * 2.0 - 1.0) / w;
		a = smoothstep(1.0, 0.0, x) * exp(-UV.y * 2.1) * (0.10 + 0.14 * rain_amount);
	} else {
		float r = length(UV * 2.0 - 1.0);
		a = pow(max(1.0 - r, 0.0), 3.0) * 0.55 + smoothstep(0.13, 0.05, r) * 3.0;
	}
	ALBEDO = tint * a * fade * smoothstep(0.1, 0.6, night);
}
