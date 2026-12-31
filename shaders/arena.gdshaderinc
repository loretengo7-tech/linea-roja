// Arena de la playa de un barrio (src/shibuya/playa.gd): seca arriba, mojada y oscura hasta donde llego la ultima ola, con conchillas y algas en esa linea.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform vec2 oleada; global uniform float mundo_real;
varying vec3 wp; varying vec3 wn; varying float de_;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); de_ = COLOR.r * 10.0 - 5.0; }
void fragment() {
	vec2 p = wp.xz; float far = -VERTEX.z; float cerca = 1.0 - smoothstep(12.0, 50.0, far);
	vec4 m1 = texture(noise_tex, p * 0.021); vec4 m2 = texture(noise_tex, p * 0.17); vec4 m3 = texture(noise_tex, p.yx * 1.3);
#ifdef BORDE
	// la arena entra en el pasto a manchones: metros hacia el mar contra ruido
	if (de_ < min(-4.6 + 6.2 * (m2.g * 0.45 + m1.g * 0.35 + m3.r * 0.20), -1.1)) { discard; }
#endif
	vec3 t = texture(sand_tex, p * 0.23).rgb; float g = dot(t, vec3(0.33));
	vec3 c = mix(vec3(0.46, 0.38, 0.27), vec3(0.58, 0.50, 0.37), m1.r) * (0.72 + 0.62 * g); c *= mix(1.0, 0.90 + 0.2 * m3.b, cerca);
	if (mundo_real < 0.5) { c = mix(vec3(0.74, 0.58, 0.34), vec3(0.88, 0.72, 0.45), smoothstep(0.45, 0.55, m1.r * 0.6 + m2.g * 0.4)); }
	c *= mix(1.0, 0.80 + 0.40 * m2.r, 0.7) * mix(1.0, 0.84 + 0.32 * m1.b, 0.8);      // pisoteada y despareja
	float a = wp.y + 1.6; float tope_ = oleada.y * (0.75 + 0.5 * m2.r);
	float moj = 1.0 - smoothstep(tope_, tope_ + 0.05, a); moj = max(moj, wetness * 0.8 * (1.0 - shib_snow));
	float linea = smoothstep(0.09, 0.0, abs(a - oleada.y * 1.15 - (m1.g - 0.5) * 0.25)) * step(0.0, a);      // lo que deja la marea
	float alga = linea * smoothstep(0.60, 0.70, m2.b) * smoothstep(0.35, 0.6, m3.r); c = mix(c, vec3(0.05, 0.055, 0.025), alga * 0.8 * (0.3 + 0.7 * cerca));
	vec2 q = p * 5.0; vec2 ce = floor(q); vec2 az = fract(sin(vec2(dot(ce, vec2(127.1, 311.7)), dot(ce, vec2(269.5, 183.3)))) * 43758.5); float con = smoothstep(0.11, 0.07, length((fract(q) - 0.5 - (az - 0.5) * 0.6) * vec2(1.0, 1.5))) * step(0.985 - linea * 0.10, az.x) * cerca;
	c = mix(c, vec3(0.80, 0.74, 0.66), con);
	c *= mix(1.0, 0.52, moj);
	// ondas que peino el viento, solo en la seca
	float o = p.x * 9.0 + m1.r * 26.0 + p.y * 3.0; float ond = cerca * (1.0 - moj) * smoothstep(0.42, 0.62, m1.b) * (1.0 - smoothstep(0.02, 0.12, fwidth(p.x) + fwidth(p.y)));
	vec3 n = normalize(wn + vec3(cos(o) * 0.10 * ond + (m3.r - 0.5) * 0.22 * cerca * (1.0 - moj), 0.0, cos(o) * 0.04 * ond + (m3.g - 0.5) * 0.22 * cerca * (1.0 - moj)));
	if (shib_snow > 0.01) { c = mix(c, vec3(0.80, 0.87, 0.98), shib_snow * smoothstep(0.3, 0.6, a) * 0.95); }
	vec3 luz = vec3(0.0); if (night * city_k > 0.02) { luz = min(city_light(wp, vec3(0.0, 1.0, 0.0)), vec3(2.0)); }
	ALBEDO = c; EMISSION = luz * c * 0.8; ROUGHNESS = mix(0.95, 0.28, moj); SPECULAR = mix(0.15, 0.5, moj); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
