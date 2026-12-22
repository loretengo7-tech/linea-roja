shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float energy = 3.0;
global uniform float night;
void fragment() {
	vec3 c = mix(COLOR.rgb, tint.rgb, tint.a);
	ALBEDO = c * mix(1.0, energy, 0.35 + 0.65 * night);
}
