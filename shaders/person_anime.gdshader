shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Persona de estilo anime (tools/build_vroid.py): un atlas, zonas por vertice y luz de dos tonos. La cara recibe la sombra suave para que no se manche.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/tope.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.0);
uniform vec4 bottom : source_color = vec4(0.0);
uniform vec4 shoes : source_color = vec4(0.0);
uniform vec4 hair : source_color = vec4(0.0);
uniform vec4 skin : source_color = vec4(0.0);
uniform vec4 iris : source_color = vec4(0.0);
uniform vec3 top_ref = vec3(0.3);
uniform vec3 bottom_ref = vec3(0.3);
uniform vec3 shoes_ref = vec3(0.3);
uniform vec3 hair_ref = vec3(0.3);
uniform vec3 skin_ref = vec3(0.8, 0.55, 0.42);
uniform vec3 iris_ref = vec3(0.2);
uniform bool pelo = false;
uniform bool dormido = false;
uniform float semilla = 0.0;
uniform vec4 brillo : source_color = vec4(0.0);      // ojos encendidos al usar un poder
varying vec3 wp; varying flat float zone; varying float cara; varying vec3 sombra;
void vertex() { zone = pelo ? 4.0 : COLOR.r * 8.0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 paint(vec3 c, vec4 t, vec3 r, float k, float f) {
	float l = dot(c, vec3(0.3, 0.5, 0.2)) / max(dot(r, vec3(0.3, 0.5, 0.2)), 0.02);
	return mix(c, t.rgb * clamp(mix(1.0, l, f), 0.12, 2.2), t.a * k);
}
void fragment() {
	vec4 t = texture(tex, UV); int z = int(zone + 0.5); vec3 c = t.rgb;
	bool ojo = !pelo && UV.y > 0.75 && UV.x > 0.5 && UV.x < 0.75 && !(UV.x > 0.625 && UV.y > 0.875);      // iris, blanco y brillo
	if (ojo && (dormido || fract(TIME * 0.27 + semilla * 7.0) > 0.965)) { if (z != 0) { discard; } z = 5; t.a = 1.0; c = skin_ref * 0.92; }
	if ((z == 6 || z == 8 || z == 7) && t.a < 0.45) { discard; }
	cara = !pelo && ((UV.x < 0.5 && UV.y > 0.5) || UV.y > 0.75) ? 1.0 : 0.0;
	if (z == 1) { c = paint(c, top, top_ref, t.a, 0.85); }
	else if (z == 2) { c = paint(c, bottom, bottom_ref, t.a, 0.6); }
	else if (z == 3) { c = paint(c, shoes, shoes_ref, t.a, 0.6); }
	else if (z == 4) { c = paint(c, hair, hair_ref, t.a, 0.8); }
	else if (z == 5) { c = mix(c, clamp(c / skin_ref, vec3(0.0), vec3(1.25)) * skin.rgb, skin.a * t.a); }
	else if (z == 7) { c = paint(c, iris, iris_ref, 1.0, 0.9); }
	else if (z == 8) { c = mix(c * 0.25, hair.rgb * 0.35, hair.a * 0.7); }
	c = tope(c);
	ALBEDO = c * mix(1.0, 0.88, wetness); AO = mix(street_ao(wp), 1.0, 0.4); AO_LIGHT_AFFECT = 0.0; ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	sombra = z == 5 ? vec3(0.62, 0.40, 0.42) : vec3(0.44, 0.44, 0.60);      // la sombra de la piel tira a rosado y la de la tela a violeta
	EMISSION = c * 0.05 + (c * 0.40 + 0.04) * smoothstep(0.66, 0.70, f) * mix(0.30, 0.75, night) * (1.0 - cara);
	if (z == 7) { ALBEDO = mix(ALBEDO, brillo.rgb, brillo.a * 0.5); EMISSION += brillo.rgb * brillo.a * 1.6; }
	if (z == 4) { EMISSION += (c * 0.7 + 0.05) * smoothstep(0.0, 0.03, NORMAL.y - 0.42) * smoothstep(0.60, 0.57, NORMAL.y) * smoothstep(0.35, 0.6, NORMAL.z) * 0.35; }
	if (night > 0.02) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(mix(NORMAL, VIEW, cara * 0.6), 0.0)).xyz);
		EMISSION += city_light(wp, wn) * c * 0.34;
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float k = LIGHT_IS_DIRECTIONAL ? mix(smoothstep(-0.02, 0.05, nl), smoothstep(-0.55, 0.35, nl), cara) * smoothstep(0.25, 0.70, ATTENUATION) : smoothstep(-0.1, 0.3, nl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(sombra * 0.55, vec3(0.96), k) : vec3(k)) * 0.31831;
}
