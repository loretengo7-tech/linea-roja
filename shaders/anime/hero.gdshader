shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/hero.gdshader
#define ANIME
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
// Personaje estilizado: una sola textura, zonas de color por vertice y sombreado suave.
#include "res://shaders/city.gdshaderinc"
varying vec3 wp;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.0);
uniform vec4 bottom : source_color = vec4(0.0);
uniform vec4 shoes : source_color = vec4(0.0);
uniform vec4 hair : source_color = vec4(0.0);
uniform vec3 top_ref = vec3(0.3);
uniform vec3 bottom_ref = vec3(0.3);
uniform vec3 shoes_ref = vec3(0.3);
uniform vec3 hair_ref = vec3(0.3);
varying flat float zone;
void vertex() { zone = COLOR.r * 8.0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 paint(vec3 c, vec4 t, vec3 r, float k) {
	float l = dot(c, vec3(0.3, 0.5, 0.2)) / max(dot(r, vec3(0.3, 0.5, 0.2)), 0.02);
	return mix(c, t.rgb * clamp(mix(1.0, l, 0.75), 0.12, 1.9), t.a * k);
}
void fragment() {
	vec4 t = texture(tex, UV);
	int z = int(zone + 0.5);
	vec3 c = t.rgb;
	if (z == 1) { c = paint(c, top, top_ref, t.a); }
	else if (z == 2) { c = paint(c, bottom, bottom_ref, t.a); }
	else if (z == 3) { c = paint(c, shoes, shoes_ref, t.a); }
	else if (z == 4) { c = paint(c, hair, hair_ref, t.a); }
#ifdef ANIME
	c = tope(c);
#endif
	ALBEDO = c * mix(1.0, 0.82, wetness); AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 0.85;
	EMISSION = c * 0.05;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION += c * rim * 0.12;
#ifdef ANIME
	EMISSION = c * 0.06 + (c * 0.35 + 0.05) * smoothstep(0.62, 0.68, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)) * mix(0.35, 0.9, night);
	if (z == 4) { EMISSION += (c * 0.5 + 0.10) * smoothstep(0.955, 0.965, dot(NORMAL, normalize(vec3(-0.12, 0.62, 0.78)))) * 0.5; }
#endif
	if (night > 0.02) {      // luz de la cuadra, igual que las demas personas
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += city_light(wp, wn) * (c * 0.26 + 0.07 * rim);
	}
}
