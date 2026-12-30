shader_type spatial;
// Carteles que se mueven (tools/shibuya/anime.py). COLOR.g * 255 = clase:
//   0 bucle de anime ("GIF"): COLOR.r * 255 = cual; UV = lugar dentro del cuadro
//   1 letras que corren: COLOR.r * 255 = tira; UV.x = tramo de la tira, UV.y = alto; COLOR.b = velocidad (tiras por segundo * 5)
//   2 pantalla grande: va pasando los bucles, uno cada siete segundos; COLOR.r * 255 = con cual empieza. Si hay GIF del telefono, los intercala.
// COLOR.a = fuerza / 2.
render_mode specular_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D gifs : source_color, filter_linear_mipmap;
uniform sampler2D letras : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mios : source_color, filter_linear_mipmap, hint_default_black;      // hasta cuatro GIF propios de ocho cuadros: 8 columnas x 4 filas
uniform int mios_n = 0;
const float N = 10.0; const vec2 REJA = vec2(7.0, 24.0); const float CLIPS = 16.0;
varying vec3 wp; varying flat vec3 c;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; c = floor(COLOR.rgb * 255.0 + 0.5); }
vec4 bucle(float k, float t, vec2 uv, vec2 dx, vec2 dy) {      // ida y vuelta, para que no pegue saltos
	float f = mod(floor(t * 8.0), N * 2.0 - 2.0); f = f < N ? f : N * 2.0 - 2.0 - f; float n = k * N + f;
	vec2 p = clamp(uv, vec2(0.006), vec2(0.994)); return textureGrad(gifs, (vec2(mod(n, REJA.x), floor(n / REJA.x)) + p) / REJA, dx / REJA, dy / REJA);
}
void fragment() {
	float e = COLOR.a * 2.0; vec3 q; float led = 1.0; vec2 dx = dFdx(UV); vec2 dy = dFdy(UV);
	if (c.g < 0.5) { q = bucle(c.r, TIME + c.r * 0.37, UV, dx, dy).rgb; }
	else if (c.g < 1.5) {
		float x = UV.x + TIME * c.b / 255.0 * 0.2;
		q = textureGrad(letras, vec2(x, (c.r + clamp(UV.y, 0.02, 0.98)) / 32.0), dx * vec2(1.0, 0.03125), dy * vec2(1.0, 0.03125)).rgb;
		if (c.r < 9.0 || c.r > 21.5) {      // tablero de luces: de cerca se ven los puntitos
			vec2 g = vec2(x * 1024.0, UV.y * 32.0); float lejos = smoothstep(0.25, 0.8, max(fwidth(UV.y * 32.0), length(dx + dy) * 700.0));
			led = mix(1.25 * smoothstep(0.55, 0.30, length(fract(g) - 0.5)) + 0.12, 1.0, lejos);
		}
	} else {
		float t = TIME / 7.0 + c.r * 0.43; float k = floor(t); float corte = step(1.0 - fract(t) * 9.0, fract(UV.x * 23.0 + UV.y * 31.0)); k = c.r + mix(k - 1.0, k, corte) * 5.0;
		if (mios_n > 0 && mod(k, 3.0) < 1.0) {
			vec2 m = vec2(mod(floor(TIME * 8.0), 8.0), mod(floor(k / 3.0), float(mios_n))); q = textureGrad(mios, (m + clamp(UV, vec2(0.006), vec2(0.994))) / vec2(8.0, 4.0), dx * 0.125, dy * 0.25).rgb;
		} else { q = bucle(mod(k, CLIPS), TIME, UV, dx, dy).rgb; }
	}
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = q * 0.30; ROUGHNESS = 0.8; EMISSION = q * led * e * corriente(wp) * mix(0.62, 1.15, night) + q * city_light(wp, wn) * 0.15;
}
