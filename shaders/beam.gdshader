shader_type spatial;
// Reflectores de las torres mas altas: conos aditivos que barren el cielo.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
global uniform float night; global uniform float rain_amount;
varying flat vec3 col; varying float up;
void vertex() {
	col = COLOR.rgb; up = VERTEX.y;
	vec3 p = VERTEX; float s = INSTANCE_CUSTOM.x * TAU;
	float a = sin(TIME * (0.11 + INSTANCE_CUSTOM.y * 0.12) + s) * 0.55; float b = cos(TIME * (0.09 + INSTANCE_CUSTOM.y * 0.1) + s * 2.0) * 0.45;
	p.xz *= mix(0.12, 1.0, up); p.y *= 230.0; p.xz *= 13.0;
	p.xz += vec2(a, b) * p.y;
	VERTEX = p; NORMAL = normalize(vec3(NORMAL.x, 0.0, NORMAL.z));
	if (night < 0.05) { VERTEX = vec3(0.0); }
}
void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = col * f * pow(1.0 - up, 1.5) * 0.30 * smoothstep(0.3, 0.8, night) * (1.0 - 0.8 * rain_amount);
}
