shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
instance uniform float heat = 1.0;
void vertex() {
	vec3 up = normalize(MODEL_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 r = normalize(cross(normalize(up), normalize(CAMERA_POSITION_WORLD - o)));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + r * VERTEX.x + up * VERTEX.y, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float n = texture(noise_tex, vec2(UV.x * 0.5, UV.y * 0.6 + TIME * 3.0)).g;
	float w = mix(0.42, 0.10, y) * smoothstep(0.0, 0.06, y);
	float body = smoothstep(w + 0.25 * n, w * 0.3, x) * smoothstep(1.0, 0.15, y + (n - 0.5) * 0.7);
	float core = smoothstep(w * 0.7, 0.0, x) * smoothstep(0.6, 0.0, y);
	float dia = 0.6 + 0.4 * sin(y * 34.0 - TIME * 40.0);
	vec3 blue = vec3(0.12, 0.32, 1.6) * body + vec3(1.3, 1.2, 1.8) * core * dia;
	vec3 warm = vec3(1.8, 0.62, 0.10) * body + vec3(2.0, 1.4, 0.7) * core;
	ALBEDO = mix(warm, blue, heat) * 1.7;
}
