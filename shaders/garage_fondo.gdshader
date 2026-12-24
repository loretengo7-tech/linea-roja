shader_type spatial;
// Garaje del estilo anime: cielo pintado y dos filas de edificios con ventanas encendidas, sobre un cilindro.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D cielo : source_color, filter_linear, repeat_enable;
varying vec3 dir;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// x = a lo largo, y = altura en grados. Devuelve color y cubierta
vec4 fila(vec2 p, float ancho, float alto, float s, vec3 base, vec3 luz, float k) {
	float id = floor(p.x / ancho); float f = fract(p.x / ancho); float h = alto * (0.35 + 0.65 * h1(id + s)); h += step(0.72, h1(id * 1.7 + s)) * alto * 0.35;
	float tapa = step(p.y, h) * step(0.04 * h1(id + 3.0), f);
	float antena = step(abs(f - 0.5), 0.012) * step(p.y, h * 1.22) * step(0.6, h1(id + s + 9.0));
	vec2 g = vec2(f * floor(4.0 + 4.0 * h1(id + 5.0)), p.y / (alto * 0.055)); vec2 c = fract(g); float on = step(0.52, h2(floor(g) + vec2(id * 7.0, s)));
	float v = step(0.24, c.x) * step(c.x, 0.76) * step(0.30, c.y) * step(c.y, 0.74) * step(p.y, h * 0.95) * tapa;
	vec3 col = base * (1.0 + 0.35 * step(f, 0.34)); col = mix(col, mix(luz, vec3(1.0, 0.35, 0.55), step(0.86, h2(floor(g) + 3.0))), v * on * k);
	return vec4(col, max(tapa, antena));
}
void vertex() { dir = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, 0.9, 0.0); }
void fragment() {
	vec3 d = normalize(dir); float u = atan(d.x, d.z) / 6.2831853; float e = asin(d.y) * 57.29578;
	float v = pow(clamp(e, 0.0, 90.0) / 90.0, 0.7407);
	vec3 c = textureLod(cielo, vec2(u + TIME * 0.00025, 1.0 - max(v, 0.004)), 0.0).rgb;
	vec2 p = vec2(u * 360.0, e + 2.0);
	vec4 a = fila(p + vec2(40.0, 0.0), 7.5, 11.0, 2.0, vec3(0.36, 0.16, 0.36), vec3(1.0, 0.62, 0.34), 0.55); c = mix(c, a.rgb, a.a * 0.86);
	vec4 b = fila(p, 12.0, 7.5, 17.0, vec3(0.085, 0.045, 0.14), vec3(1.0, 0.74, 0.36), 0.95); c = mix(c, b.rgb, b.a);
	c = mix(c, vec3(0.95, 0.42, 0.34), smoothstep(9.0, -2.0, e) * 0.16);
	ALBEDO = c * 0.84;
}
