shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
global uniform float wetness;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.12;
uniform float cut = 0.42;
uniform vec3 trans : source_color = vec3(0.35, 0.42, 0.12);
varying float var;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	float k = sway * clamp(VERTEX.y * 0.12, 0.0, 1.0) * (0.4 + UV.y);
	VERTEX.x += sin(TIME * 1.6 + o.x * 0.3 + VERTEX.y * 0.7) * k;
	VERTEX.z += cos(TIME * 1.25 + o.z * 0.3 + VERTEX.x) * k * 0.7;
}
void fragment() {
	vec4 t = texture(tex, UV);
	// Compensa la perdida de cobertura de los mips
	float a = t.a * (1.0 + max(0.0, length(fwidth(UV * 512.0)) - 1.0) * 0.22);
	if (a < cut) { discard; }
	ALBEDO = t.rgb * tint * (0.72 + 0.5 * var) * COLOR.rgb * mix(1.0, 0.7, wetness);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.25));
}
