shader_type spatial;
// Carteles: recorte del atlas por instancia. INSTANCE_CUSTOM = (u, v, ancho, alto) en 0..1; COLOR.a = parpadeo; COLOR.r > 0 = pantalla publicitaria.
render_mode unshaded, cull_disabled;
global uniform float night;
#include "res://shaders/corriente.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform bool hologram = false;
varying flat vec4 cut; varying flat vec4 par; varying vec3 wp;
void vertex() { cut = INSTANCE_CUSTOM; par = COLOR; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = UV; float front = FRONT_FACING ? 1.0 : 0.0;
	if (!FRONT_FACING) { u.x = 1.0 - u.x; }
	float t = TIME + par.g * 40.0;
	float gl = step(0.985, fract(sin(floor(t * 7.0) * 12.9898) * 43758.5)) * par.a;
	u.x = fract(u.x + gl * 0.08 * sin(u.y * 40.0));
	vec3 c = texture(atlas, cut.xy + clamp(u, 0.004, 0.996) * cut.zw).rgb;
	float fl = 1.0 - par.a * step(0.93, fract(sin(floor(t * 11.0) * 78.233) * 4375.5)) * 0.8;
	c *= c; float k = mix(0.6, 1.9, night);
	if (par.r > 0.5) { c *= 0.75 + 0.25 * step(0.3, fract(u.y * 90.0)); c *= 0.9 + 0.35 * exp(-pow((fract(t * 0.16) * 1.4 - 0.2 - u.y) * 14.0, 2.0)); k = mix(0.85, 0.95, night); }
	ALBEDO = c * k * fl * mix(0.03, 1.0, corriente(wp)) + vec3(0.006);
}
