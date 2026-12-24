shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Mosaico de censura comico, como en los dibujos: agranda lo que hay detras en cuadrados grandes que tiemblan un poco.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 skin : source_color = vec3(0.98, 0.84, 0.74);
uniform vec2 cells = vec2(9.0, 13.0);
uniform vec2 size = vec2(0.66, 0.92);
uniform float ahead = 0.34;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	vec4 o = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	o.z += ahead;
	POSITION = PROJECTION_MATRIX * vec4(o.xy + (UV - 0.5) * vec2(size.x, -size.y), o.z, 1.0);
}
void fragment() {
	vec2 k = floor(UV * cells);
	float tick = floor(TIME * 7.0);
	vec2 m = (k + 0.5) / cells - 0.5;
	vec2 at = SCREEN_UV - (UV - (k + 0.5) / cells) / max(vec2(abs(dFdx(UV.x)), abs(dFdy(UV.y))), vec2(1e-6)) / VIEWPORT_SIZE;      // el centro del cuadrado, en pantalla
	at += (vec2(h(k + tick), h(k + tick + 7.0)) - 0.5) * 0.012;
	vec3 c = textureLod(screen, at, 0.0).rgb;
	float lum = clamp(dot(c, vec3(0.3, 0.6, 0.1)) * 1.4, 0.35, 1.1);
	c = mix(c, skin * lum, 0.55) * (0.92 + 0.16 * h(k * 3.1 + floor(TIME * 2.0)));
	// borde escalonado: faltan cuadrados en las puntas
	float e = length(m * vec2(1.9, 1.95));
	ALBEDO = c;
	ALPHA = step(e + (h(k) - 0.5) * 0.12, 1.02);
}
