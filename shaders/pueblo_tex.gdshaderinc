#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
// Edificios de Hoshimi-cho con textura propia (tools/pueblito_modelos.py). COLOR.a = 0: da luz de noche.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool con_tex = false;
uniform bool luces = false;            // los colores tibios y claros de la textura (faroles, vidrieras) se prenden de noche
#ifdef CARPAS
// Koinobori (tools/estilo/carpas.py): el modelo se dobla siguiendo mangas de tela ya simuladas. Fila: dos por carpa, borde de arriba y de abajo
uniform sampler3D mov : filter_linear, repeat_enable;
vec3 paso_carpa(float z, float y, float t) {
	float q = y > 7.0 ? 0.0 : y > 4.5 ? 1.0 : y > 2.1 ? 2.0 : 3.0;      // cual de las cuatro
	float c = q < 0.5 ? 8.75 : q < 1.5 ? 6.0 : q < 2.5 ? 3.25 : 0.85;
	float u = (clamp((z + 4.47) / 9.0, 0.0, 1.0) * 18.0 + 0.5) / 19.0;
	vec3 a = textureLod(mov, vec3(u, (q * 2.0 + 0.5) / 8.0, t + q * 0.23), 0.0).xyz, b = textureLod(mov, vec3(u, (q * 2.0 + 1.5) / 8.0, t + q * 0.23), 0.0).xyz;
	return mix(a, b, clamp(0.5 - (y - c) / 1.4, -0.2, 1.2));
}
#endif
varying vec3 wp; varying vec3 wn;
void vertex() {
#ifdef CARPAS
	if (VERTEX.z > -4.2) {      // el mastil queda firme
		vec3 mo = MODEL_MATRIX[3].xyz; float ct = TIME / 7.0 + fract(dot(mo, vec3(0.37, 0.71, 0.53)));
		vec3 d0 = paso_carpa(VERTEX.z, VERTEX.y, ct), d1 = paso_carpa(VERTEX.z + 0.25, VERTEX.y, ct);
		vec3 zz = normalize((d1 - d0) + vec3(0.0, 0.0, 0.25)); vec3 xx = normalize(cross(vec3(0.0, 1.0, 0.0), zz));
		mat3 gi = mat3(xx, cross(zz, xx), zz);
		VERTEX = vec3(0.0, VERTEX.y, VERTEX.z) + d0 + xx * VERTEX.x; NORMAL = gi * NORMAL;
	}
#endif
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 t = con_tex ? texture(tex, UV) : vec4(1.0); if (t.a < 0.4) { discard; }
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * t.rgb; vec3 n = FRONT_FACING ? wn : -wn;
	c = pintar(c, texture(pint_pared, wp.xy * 0.13 + wp.zz * 0.11).r, 0.35); c = tope(c);
	vec3 e = c * night * 1.6 * step(COLOR.a, 0.5);
	if (luces) { float m = max(c.r, max(c.g, c.b)); e += c * night * smoothstep(0.30, 0.55, m) * 0.7; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = e * corriente(wp) + city_light(wp, normalize(n)) * c * 0.8; ROUGHNESS = 0.9;
}
