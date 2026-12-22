shader_type spatial;
// Hormigon pulido con reflejo planar aproximado por trazado en pantalla, y caida a negro hacia los bordes.
render_mode specular_schlick_ggx;
uniform sampler2D nr_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 nr = texture(nr_tex, wp.xz * 0.16).rgb;
	float r = length(wp.xz);
	vec3 a = texture(albedo_tex, wp.xz * 0.16).rgb;
	ALBEDO = a * 0.16 * smoothstep(15.0, 3.0, r);
	ROUGHNESS = 0.22 + nr.b * 0.22;
	SPECULAR = 0.5;
	vec3 up = NORMAL;
	vec3 rn = normalize(up + (VIEW_MATRIX * vec4((nr.r - 0.5) * 0.035, 0.0, (nr.g - 0.5) * 0.035, 0.0)).xyz);
	vec3 dir = reflect(-VIEW, rn);
	vec3 p = VERTEX + up * 0.01;
	float len = 0.06;
	vec3 col = vec3(0.0);
	float m = 0.0;
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	p += dir * len * j;
	for (int i = 0; i < 26; i++) {
		p += dir * len;
		len *= 1.14;
		vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
		vec4 q = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
		float dz = q.z / q.w - p.z;
		if (dz > 0.0 && dz < len * 2.0 + 0.15) {
			col = textureLod(screen_tex, uv, 1.0 + float(i) * 0.12).rgb;
			m = smoothstep(0.0, 0.1, uv.y) * smoothstep(0.0, 0.1, 1.0 - uv.y) * smoothstep(1.0, 0.6, float(i) / 26.0);
			break;
		}
	}
	float f = 0.05 + 0.6 * pow(1.0 - clamp(dot(VIEW, up), 0.0, 1.0), 4.0);
	EMISSION = min(col, vec3(4.0)) * m * f;
	SPECULAR *= 1.0 - m * 0.8;
}
