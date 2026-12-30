shader_type spatial;
// Acantilado (src/pais/acantilado.gd). La forma ya viene desplazada en la malla. COLOR.r = grieta (0) o saliente (1), COLOR.g = mojado por la cascada.
render_mode specular_schlick_ggx;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/roca.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float far = -VERTEX.z; vec3 n = normalize(wn); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float arriba = n.y;
	vec3 m = texture(noise_tex, vec2(wp.x + wp.z, wp.y) * 0.021).rgb; vec3 m2 = texture(noise_tex, vec2(wp.x - wp.z, wp.y * 0.8) * 0.13).rgb;
	vec3 c = roca(wp, n, v, 0.17, far); c = mix(c, vec3(dot(c, vec3(0.33))), 0.35) * vec3(0.92, 0.95, 1.02);
	c *= (0.55 + 0.75 * m.g) * mix(0.42, 1.12, smoothstep(0.0, 0.55, COLOR.r));
	c = mix(c, c * vec3(1.15, 0.95, 0.75), smoothstep(0.5, 0.7, m.b) * 0.5);      // vetas de oxido
	float mus = smoothstep(0.30, 0.62, arriba * 0.9 + (m2.g - 0.5) * 0.9 + (m.r - 0.45) * 0.8) * (1.0 - 0.5 * COLOR.g);
	c = mix(c, mix(vec3(0.045, 0.085, 0.018), vec3(0.13, 0.20, 0.045), m2.r), mus);
	float moja = max(clamp(COLOR.g * (0.6 + 0.8 * m2.b), 0.0, 1.0), wetness * 0.8);
	ALBEDO = c * mix(1.0, 0.45, moja); ROUGHNESS = mix(0.92, 0.28, moja * (1.0 - mus * 0.7)); SPECULAR = mix(0.25, 0.5, moja);
	AO = mix(0.5, 1.0, smoothstep(0.0, 0.5, COLOR.r)); AO_LIGHT_AFFECT = 0.25;
	EMISSION = c * vec3(0.05, 0.06, 0.12) * night; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
