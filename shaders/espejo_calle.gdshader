shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// Espejo convexo de esquina: lo que ve la camara de src/open/espejo_calle.gd, dado vuelta y con la panza del vidrio. UV va de -1 a 1 dentro del disco.
uniform sampler2D vista : source_color, hint_default_black, filter_linear, repeat_disable;
uniform float on = 0.0;
void fragment() {
	float r2 = dot(UV, UV);
	vec2 p = UV * (0.58 + 0.36 * r2);      // el centro mas grande y los bordes apretados
	vec3 c = texture(vista, vec2(0.5 - p.x * 0.5, 0.5 - p.y * 0.5)).rgb * vec3(0.90, 0.94, 0.96);
	c *= 1.0 - 0.35 * smoothstep(0.72, 1.0, r2);
	float d = UV.x * 0.8 - UV.y;
	c += 0.05 * smoothstep(0.72, 0.76, -d) * (1.0 - smoothstep(0.92, 0.96, -d));
	ALBEDO = c;
	ALPHA = on;
}
