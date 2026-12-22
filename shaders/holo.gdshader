shader_type spatial;
// Hologramas gigantes: aditivos, con lineas de barrido y borde luminoso.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float night;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec4 cut = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 tint : source_color = vec4(0.2, 0.8, 1.0, 1.0);
uniform bool textured = false;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float scan = 0.65 + 0.35 * sin(wp.y * 9.0 - TIME * 5.0);
	float sweep = exp(-pow(fract(wp.y * 0.02 - TIME * 0.12) * 12.0 - 3.0, 2.0));
	vec3 c = tint.rgb;
	float a;
	if (textured) { vec3 t = texture(atlas, cut.xy + UV * cut.zw).rgb; c = t * 1.3 + tint.rgb * 0.12; a = 0.75; }
	else { a = 0.12 + 0.9 * pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); }
	float gl = step(0.97, fract(sin(floor(TIME * 9.0)) * 43758.5));
	ALBEDO = c * a * (scan + sweep * 0.8) * (1.0 - gl * 0.6) * mix(0.22, 1.25, night);
}
