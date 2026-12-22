shader_type spatial;
// Profundidad de campo para menus y repeticiones. Se mezcla por alfa: lo que esta en foco no se toca.
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix, cull_disabled;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float far_start = 9.0;
uniform float far_range = 6.0;
uniform float radius = 0.006;
uniform bool skip_ground = false;   // el piso espejado del garaje no esta en la captura
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float dist_at(vec2 uv, mat4 ip) {
	vec4 v = ip * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return -v.z / v.w;
}
void fragment() {
	float c = clamp((dist_at(SCREEN_UV, INV_PROJECTION_MATRIX) - far_start) / far_range, 0.0, 1.0);
	if (skip_ground) {
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
		vec3 d = (INV_VIEW_MATRIX * vec4(normalize(v.xyz / v.w), 0.0)).xyz;
		vec3 hit = CAMERA_POSITION_WORLD + d * (-CAMERA_POSITION_WORLD.y / min(d.y, -1e-4));
		if (d.y < 0.0 && length(hit.xz) < 15.0) { c = 0.0; }
	}
	vec3 sum = vec3(0.0);
	float w = 0.0;
	vec2 asp = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	if (c > 0.01) {
		for (int i = 0; i < 20; i++) {
			float r = sqrt((float(i) + 0.5) / 20.0);
			vec2 uv = SCREEN_UV + vec2(cos(float(i) * 2.39996), sin(float(i) * 2.39996)) * r * radius * c * asp;
			// No deja que lo enfocado se derrame sobre el fondo
			float k = step(far_start, dist_at(uv, INV_PROJECTION_MATRIX)) + 0.001;
			vec3 s = min(texture(screen_tex, uv).rgb, vec3(6.0));
			k *= 1.0 + dot(s, vec3(0.3));   // Los puntos brillantes dominan, como en una lente
			sum += s * k;
			w += k;
		}
	}
	ALBEDO = sum / max(w, 1e-4);
	ALPHA = smoothstep(0.0, 0.25, c);
}
