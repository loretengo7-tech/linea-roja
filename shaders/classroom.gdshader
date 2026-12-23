shader_type spatial;
// Aula con la luz de atardecer ya pintada en la textura: solo se ajusta la exposicion.
render_mode unshaded, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float gain = 2.7;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, mix(0.55, 1.0, smoothstep(0.12, 0.4, l)));
	ALBEDO = c * mix(gain, 1.25, smoothstep(0.12, 0.55, l));   // levanta la sombra sin quemar los rayos de sol
}
