// Estilo anime: pintura a mano y luz de dos tonos. Lo incluyen las variantes de shaders/anime (tools/estilo/variantes.py).
// Cada canal es el valor de un material alrededor de 0,5 (tools/estilo/texturas.py).
#ifdef PISO
global uniform sampler2D pint_piso : filter_linear_mipmap_anisotropic, repeat_enable;       // asfalto, losas, pasto, mosaico
#else
global uniform sampler2D pint_pared : filter_linear_mipmap, repeat_enable;      // revoque, ladrillo, chapa, teja
#endif
// Pinta un color plano: los claros tiran a calido y las sombras a frio, como en un fondo pintado
vec3 pintar(vec3 c, float v, float k) {
	float b = (v - 0.5) * k; c *= 1.0 + b * 1.5;
	return b > 0.0 ? mix(c, c * vec3(1.14, 1.0, 0.84), min(b * 2.2, 1.0)) : mix(c, c * vec3(0.84, 0.92, 1.24), min(-b * 2.4, 1.0));
}
vec3 vivo(vec3 c, float s) { float l = dot(c, vec3(0.3, 0.55, 0.15)); return max(mix(vec3(l), c, s), vec3(0.0)); }
#include "res://shaders/tope.gdshaderinc"
#ifndef SIN_LUZ
void light() {
	float nl = dot(NORMAL, LIGHT);
#ifdef HOJA
	nl = nl * 0.6 + 0.4;
#endif
	float k = LIGHT_IS_DIRECTIONAL ? smoothstep(0.0, 0.07, nl) * smoothstep(0.28, 0.72, ATTENUATION) : smoothstep(0.0, 0.25, nl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * k * (0.74 + 0.26 * nl) * 0.31831;
#ifdef BRILLO
	float h = max(dot(normalize(LIGHT + VIEW), NORMAL), 0.0);      // un brillo recortado, sin degrade
	SPECULAR_LIGHT += LIGHT_COLOR * k * smoothstep(0.985, 0.990, h) * (1.0 - ROUGHNESS) * BRILLO;
#endif
}
#endif
