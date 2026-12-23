shader_type spatial;
render_mode unshaded;
// Pantalla de la tele: imagen encajada en su proporcion, encendido, cambio de canal y brillo.
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform vec2 fit = vec2(1.0);       // parte de la pantalla que ocupa la imagen
uniform float energy = 1.15;
uniform float snow = 0.0;           // nieve al cambiar de canal
uniform float open = 1.0;           // apertura al prender
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.54); }
void fragment() {
	vec2 u = (UV - 0.5) / fit + 0.5;
	vec2 dx = dFdx(u) * 0.25, dy = dFdy(u) * 0.25;      // cuatro muestras: de lejos no titila
	vec3 c = (textureLod(tex, u + dx + dy, 0.0).rgb + textureLod(tex, u - dx + dy, 0.0).rgb + textureLod(tex, u + dx - dy, 0.0).rgb + textureLod(tex, u - dx - dy, 0.0).rgb) * 0.25;
	c *= step(abs(u.x - 0.5), 0.5) * step(abs(u.y - 0.5), 0.5);
	float s = h(floor(UV * vec2(150.0, 84.0)) + floor(TIME * 24.0) * 1.37);
	c = mix(c, vec3(s * 0.35), snow);
	float b = step(abs(UV.y - 0.5), 0.5 * open + 0.004);
	ALBEDO = c * energy * b + vec3(0.8, 0.9, 1.0) * (1.0 - open) * step(abs(UV.y - 0.5), 0.5 * open + 0.004);
}
