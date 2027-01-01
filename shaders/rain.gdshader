shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/techado.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0);
void vertex() {
	// Gira cada gota alrededor de su eje para mirar a la camara
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 o = MODEL_MATRIX[3].xyz - INSTANCE_CUSTOM.xyz * (1.0 - COLOR.r);      // un paso atras: ahi ya se comprobo que no hay techo (lluvia_cae.gdshader)
	vec3 v = normalize(CAMERA_POSITION_WORLD - o);
	vec3 r = normalize(cross(up, v));
	float near = smoothstep(1.2, 3.0, distance(CAMERA_POSITION_WORLD, o)) * float(!bajo_tapa(o));     // sin gotas gigantes pegadas a la camara
	vec3 w = o + (r * VERTEX.x + up * VERTEX.y) * near;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	ALBEDO = col.rgb;
	ALPHA = col.a * COLOR.a * smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.7, UV.y);
}
