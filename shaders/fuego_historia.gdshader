shader_type spatial;
// Llama pintada del fogon: dos tonos planos que suben, siempre de cara a la camara.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec3 d = CAMERA_POSITION_WORLD - c; d.y = 0.0; d = normalize(d);
	VERTEX = vec3(d.z, 0.0, -d.x) * VERTEX.x + vec3(0.0, VERTEX.y, 0.0); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(c, 1.0));
}
void fragment() {
	vec2 u = vec2(UV.x - 0.5, 1.0 - UV.y); float n = texture(noise_tex, vec2(u.x * 0.55, u.y * 0.45 - TIME * 0.55)).r + texture(noise_tex, vec2(u.x * 1.2 + 0.3, u.y * 0.9 - TIME * 0.95)).g * 0.6 - 0.8;
	float f = 1.0 - length(vec2(u.x * (2.3 + u.y * 2.2) + n * u.y * 0.9, (u.y - 0.18) * 1.15)) + n * 0.55 * u.y; float a = smoothstep(0.42, 0.46, f); float b = smoothstep(0.62, 0.66, f); float c = smoothstep(0.80, 0.84, f);
	ALBEDO = (vec3(0.95, 0.22, 0.04) * a + vec3(0.6, 0.42, 0.06) * b + vec3(0.5, 0.45, 0.25) * c) * 1.3; ALPHA = a;
}
