shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform vec4 color : source_color = vec4(1.0);
uniform float dir = 1.0;   // hacia donde alumbra en Z local
varying float facing;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - o;
	facing = smoothstep(0.05, 0.75, dot(normalize(to), normalize(MODEL_MATRIX[2].xyz) * dir)) * smoothstep(1.0, 4.0, length(to));
	// Crece algo con la distancia: de lejos se ve el destello, no el faro
	float s = 1.0 + min(length(to) * 0.018, 1.6);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(o, 1.0) + vec4(VERTEX.xy * s, 0.0, 0.0));
}
void fragment() {
	ALBEDO = color.rgb * color.a * texture(tex, UV).rgb * texture(tex, UV).a * facing * 1.6;
}
