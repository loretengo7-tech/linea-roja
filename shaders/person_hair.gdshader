shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 hair_ref = vec3(0.03);
uniform vec3 hair = vec3(0.03);
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	if (t.a < 0.42) discard;
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)) / max(dot(hair_ref, vec3(0.3, 0.59, 0.11)), 0.012);
	ALBEDO = clamp(hair * clamp(l, 0.3, 2.2), 0.0, 1.0);
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
