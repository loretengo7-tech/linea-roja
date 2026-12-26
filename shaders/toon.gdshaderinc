// Estilo anime: pintura a mano y luz de dos tonos. Lo incluyen las variantes de shaders/anime (tools/estilo/variantes.py).
// Cada canal es el valor de un material alrededor de 0,5 (tools/estilo/texturas.py).
#ifdef CAMPO      // pasto y sierra: son manchas grandes, el filtro caro no se nota
global uniform sampler2D pint_piso : filter_linear_mipmap, repeat_enable;
#elif defined(PISO)
global uniform sampler2D pint_piso : filter_linear_mipmap_anisotropic, repeat_enable;       // asfalto, losas, pasto, mosaico
#else
global uniform sampler2D pint_pared : filter_linear_mipmap, repeat_enable;      // revoque, ladrillo, chapa, teja
#endif
// Pinta un color plano: los claros tiran a calido y las sombras a frio, como en un fondo pintado
global uniform float mundo_real;      // 1 = mundo realista: luz suave en lugar de dos tonos (src/graphics/estilo.gd)
vec3 pintar(vec3 c, float v, float k) {
	float b = (v - 0.5) * k; c *= 1.0 + b * 1.5;
	return b > 0.0 ? mix(c, c * vec3(1.14, 1.0, 0.84), min(b * 2.2, 1.0)) : mix(c, c * vec3(0.84, 0.92, 1.24), min(-b * 2.4, 1.0));
}
vec3 vivo(vec3 c, float s) { float l = dot(c, vec3(0.3, 0.55, 0.15)); return max(mix(vec3(l), c, s), vec3(0.0)); }
#include "res://shaders/tope.gdshaderinc"
vec3 alegre(vec3 c) { return vivo(pow(max(c, vec3(0.0)), vec3(0.80)), 1.28); }      // interiores: mas claros y con mas color que la foto
// Aplana una foto en pocas bandas de valor con borde blando, como si estuviera pintada
vec3 plano(vec3 c, float n) {
	float l = dot(c, vec3(0.30, 0.55, 0.15)) + 0.0005; float g = sqrt(l) * n; float q = (floor(g) + smoothstep(0.30, 0.70, fract(g)) + 0.12) / n;
	return vivo(c * min(q * q / l, 2.5), 1.22);
}
#ifndef SIN_LUZ
// Con el sol casi de canto el mapa de sombras hace rayas y serruchos: esas caras quedan del lado de la sombra, como en un dibujo.
#ifdef HOJA
const vec2 ROCE = vec2(0.0, 0.07);
#else
const vec2 ROCE = vec2(0.13, 0.24);
#endif
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (mundo_real > 0.5) {
#ifdef HOJA
		float r = max(nl * 0.65 + 0.35, 0.0);
#else
		float r = max(nl, 0.0);
#endif
		DIFFUSE_LIGHT += LIGHT_COLOR * r * ATTENUATION * 0.31831;
	} else {
#ifdef HOJA
	nl = nl * 0.6 + 0.4;
#endif
#ifdef HOJA      // las manchas de luz ya estan pintadas: la sombra solo las apaga un poco (y no se ven rayas en la copa)
	float som = mix(0.60, 1.0, smoothstep(0.0, 1.0, ATTENUATION));
#else
	float som = smoothstep(0.18, 0.82, ATTENUATION);
#endif
	float k = LIGHT_IS_DIRECTIONAL ? smoothstep(ROCE.x, ROCE.y, nl) * som : smoothstep(0.0, 0.25, nl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * k * (0.74 + 0.26 * nl) * 0.31831;
#ifdef BRILLO
	float h = max(dot(normalize(LIGHT + VIEW), NORMAL), 0.0);      // un brillo recortado, sin degrade
	SPECULAR_LIGHT += LIGHT_COLOR * k * smoothstep(0.985, 0.990, h) * (1.0 - ROUGHNESS) * BRILLO;
#endif
	}
}
#endif
