shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
// Edificios de Hoshimi-cho con textura propia (tools/pueblito_modelos.py). COLOR.a = 0: da luz de noche.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool con_tex = false;
uniform bool luces = false;            // los colores tibios y claros de la textura (faroles, vidrieras) se prenden de noche
varying vec3 wp; varying vec3 wn;
void vertex() {
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec4 t = con_tex ? texture(tex, UV) : vec4(1.0); if (t.a < 0.4) { discard; }
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * t.rgb; vec3 n = FRONT_FACING ? wn : -wn;
	c = pintar(c, texture(pint_pared, wp.xy * 0.13 + wp.zz * 0.11).r, 0.35); c = tope(c);
	vec3 e = c * night * 1.6 * step(COLOR.a, 0.5);
	if (luces) { float m = max(c.r, max(c.g, c.b)); e += c * night * smoothstep(0.30, 0.55, m) * 0.7; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = e + city_light(wp, normalize(n)) * c * 0.8; ROUGHNESS = 0.9;
}
