shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_replica.gdshader
#define ANIME
// Edificios copiados a mano (tools/shibuya/replicas.py). Atlas: RGB = color, A = cuanto brilla de noche. COLOR.rgb = tinte, COLOR.a = fuerza / 2.
// Con fuerza 2 es una pantalla: el atlas trae cuatro cuadros apilados de 256 px y se van pasando.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = UV; float e = COLOR.a * 2.0; bool tele = e > 1.9;
	if (tele) {
		float t = TIME / 7.0 + floor(wp.x / 40.0) * 0.37; float k = floor(t); float f = fract(t);
		float corte = step(1.0 - f * 9.0, fract(UV.x * 23.0 + UV.y * 31.0));      // el cuadro nuevo entra en mosaico
		k = mix(k - 1.0, k, corte); uv.y += mod(k, 4.0) * 256.0 / float(textureSize(atlas, 0).y);
	}
	vec4 q = textureGrad(atlas, uv, dFdx(UV), dFdy(UV)); vec3 c = q.rgb * COLOR.rgb;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef ANIME
	float cerca = 1.0 - smoothstep(0.02, 0.12, fwidth(wp.y) + fwidth(wp.x) + fwidth(wp.z));
	if (e < 0.02) { c = pintar(vivo(c, 1.12), texture(pint_pared, vec2(wp.x + wp.z, wp.y) * 0.075).r, 0.34 * cerca + 0.12); }
#endif
	ALBEDO = c * (tele ? 0.25 : 0.80); ROUGHNESS = 0.8;
	float br = max(e, step(0.02, q.a) * 1.0) * q.a;
	EMISSION = c * br * corriente(wp) * mix(tele ? 0.85 : 0.10, tele ? 1.35 : 1.05, night) + c * city_light(wp, wn) * 0.55 * (tele ? 0.0 : 1.0);
#ifdef ANIME
	EMISSION += c * vec3(0.10, 0.08, 0.22) * night * (1.0 - q.a);
#endif
}
