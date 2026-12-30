shader_type spatial;
// Cables entre postes: una cinta que siempre mira a la camara y nunca es mas fina que un pixel (si no, titila). UV2.x = lado, NORMAL = direccion del cable,
// UV = (lugar a lo largo, largo en metros): con eso se mece.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/cable.gdshaderinc"
global uniform float night;
global uniform float wetness;
varying float fade;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; o += vaiven(UV.x, UV.y, NORMAL); vec3 v = o - CAMERA_POSITION_WORLD; float d = length(v);
	vec3 s = normalize(cross(normalize(NORMAL), v / d) + vec3(1e-5)); float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float w = max(0.013, px * 0.55); fade = clamp(0.013 / (px * 0.55), 0.25, 1.0) * smoothstep(135.0, 100.0, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + s * UV2.x * w, 1.0);
	if (d > 135.0) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); }
}
void fragment() { ALBEDO = vec3(0.012, 0.012, 0.014) * (1.0 - night * 0.5) + vec3(0.10, 0.11, 0.13) * wetness * (1.0 - night * 0.7);
	ALPHA = fade; }
