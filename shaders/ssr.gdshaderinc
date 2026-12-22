uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform int steps = 16;
float view_z(vec2 uv, mat4 inv) { vec4 p = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0); return p.z / p.w; }
// Traza un rayo en espacio de vista. a = fuerza del acierto.
vec4 trace(vec3 o, vec3 dir, vec2 frag, float gloss, mat4 pm, mat4 ipm) {
	float len = 0.4;
	vec3 p = o + dir * len * fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
	for (int i = 0; i < steps; i++) {
		vec3 last = p;
		p += dir * len; len *= 1.32;
		vec4 c = pm * vec4(p, 1.0);
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (c.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
		float dz = view_z(uv, ipm) - p.z;
		if (dz > 0.0) {
			if (dz < len * 1.6 + 0.4) {
				vec3 a = last; vec3 b = p;
				for (int k = 0; k < 4; k++) {
					vec3 m = (a + b) * 0.5; vec4 mc = pm * vec4(m, 1.0); uv = mc.xy / mc.w * 0.5 + 0.5;
					if (view_z(uv, ipm) > m.z) { b = m; } else { a = m; }
				}
				vec2 e = smoothstep(vec2(0.0), vec2(0.12, 0.10), uv) * smoothstep(vec2(0.0), vec2(0.12, 0.04), 1.0 - uv);
				return vec4(textureLod(screen_tex, uv, mix(3.6, 0.6, gloss) + clamp(float(i) * 0.09, 0.0, 1.5)).rgb, e.x * e.y);
			}
			break;
		}
	}
	return vec4(0.0);
}
