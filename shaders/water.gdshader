shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D n_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.01, 0.055, 0.085);
uniform vec3 shallow : source_color = vec3(0.04, 0.22, 0.22);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 a = texture(n_tex, p * 0.021 + TIME * vec2(0.010, 0.006)).rgb;
	vec3 b = texture(n_tex, p.yx * 0.0067 - TIME * vec2(0.004, 0.0055)).rgb;
	vec3 c = texture(n_tex, p * 0.093 + TIME * vec2(-0.02, 0.013)).rgb;
	float dist = clamp(-VERTEX.z / 900.0, 0.0, 1.0);
	vec2 n = (a.rg + b.rg * 1.4 + c.rg * 0.6 - 1.5) * mix(0.55, 0.16, dist);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz);
	float shore = COLOR.r;
	float wave = sin(shore * 26.0 - TIME * 0.9 + texture(noise_tex, p * 0.008).r * 9.0);
	float foam = smoothstep(0.55, 1.0, shore) * smoothstep(0.35, 0.95, wave) * smoothstep(0.42, 0.62, texture(noise_tex, p * 0.06 + TIME * 0.01).b);
	foam += smoothstep(0.80, 0.9, a.b * 0.5 + b.b * 0.5) * 0.0;
	ALBEDO = mix(mix(deep, shallow, shore * 0.8), vec3(0.85), foam);
	ROUGHNESS = mix(0.09 + dist * 0.16, 0.8, foam);
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
