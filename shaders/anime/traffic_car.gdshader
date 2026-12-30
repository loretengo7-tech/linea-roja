shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/traffic_car.gdshader
#define ANIME
// Trafico en MultiMesh: UV.x = rol, UV2.y = rueda. COLOR de instancia = pintura; INSTANCE_CUSTOM = (freno, luces y volante, giro izq/der -1..1, suciedad).
render_mode cull_disabled, specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/escarcha.gdshaderinc"
#include "res://shaders/wheels.gdshaderinc"
varying flat vec4 st; varying flat vec3 paint; varying vec3 wp; varying float lx;
varying flat float quieto; varying vec3 lpe;
void vertex() { lpe = VERTEX; quieto = step(2.0, INSTANCE_CUSTOM.w); st = INSTANCE_CUSTOM; roll(VERTEX, NORMAL, UV2.y, COLOR.a, st.y); st.y = step(0.5, st.y); if (st.w > 2.0) { VERTEX *= grow(st.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); st.w = 0.2; } paint = INSTANCE_ID >= 0 ? COLOR.rgb : vec3(0.5); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lx = VERTEX.x; }
void fragment() {
	int r = int(UV.x);
	vec3 a = vec3(0.03); float ro = 0.4; float me = 0.0; vec3 e = vec3(0.0); float cc = 0.0;
	if (r == 0) { a = paint; ro = 0.32; me = 0.35; cc = 1.0; }
	else if (r == 1) { a = vec3(0.02); ro = 0.2; }
	else if (r == 2) { a = vec3(0.015, 0.018, 0.022); ro = 0.05; }
	else if (r == 3) { a = vec3(0.7); ro = 0.1; e = vec3(1.0, 0.95, 0.85) * 7.0 * st.y; }
	else if (r == 4) { a = vec3(0.35, 0.01, 0.01); ro = 0.15; e = vec3(1.0, 0.03, 0.015) * (1.4 * st.y + 6.0 * st.x); }
	else if (r == 5) { a = vec3(0.5); ro = 0.25; me = 0.9; }
	else if (r == 6) { a = vec3(0.018); ro = 0.9; }
	else if (r == 7) { a = vec3(0.10); ro = 0.75; }
	else if (r == 8) { a = vec3(0.9, 0.7, 0.2); e = vec3(1.0, 0.72, 0.2) * (0.6 + 2.0 * st.y); }
	else if (r == 10) { a = UV.y * mix(vec3(1.0), vec3(1.0, 0.70, 0.48), UV2.x); ro = 0.7; }
	else { a = vec3(0.6); e = vec3(0.4, 0.8, 1.0) * (0.8 + 2.0 * st.y); }
	if (abs(st.z) > 0.3 && (r == 3 || r == 4) && lx * st.z > 0.0) { e += vec3(1.0, 0.36, 0.0) * 6.0 * step(0.5, fract(TIME * 1.4)); }
	a = mix(a, vec3(0.12, 0.10, 0.08), st.w * 0.4 * float(r == 0));
	ALBEDO = a; ROUGHNESS = mix(ro, ro * 0.6, wetness); METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.05; AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = e + city_light(wp, wn) * (a * 0.8 + 0.03 + 0.2 * float(r == 2 || r == 0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0));
	if (quieto > 0.5 && helada + shib_snow > 0.01) {
		vec3 es = escarcha(lpe, MODEL_MATRIX[3].xz, wn.y, shib_snow); float fi = es.x * smoothstep(-0.1, 0.8, wn.y) * 0.60;
		ALBEDO = mix(mix(ALBEDO, vec3(0.46, 0.52, 0.58) * (0.7 + 0.5 * es.z), fi), vec3(0.60, 0.64, 0.70), es.y);
		ROUGHNESS = mix(ROUGHNESS, 0.85, max(fi, es.y)); METALLIC *= 1.0 - max(fi, es.y); CLEARCOAT *= 1.0 - max(fi, es.y); EMISSION *= 1.0 - es.y;
	}
	if (!FRONT_FACING) {      // la chapa por dentro: tapizado y bajos oscuros en vez de verse la calle a traves
		ALBEDO = vec3(0.030, 0.030, 0.032); ROUGHNESS = 0.95; SPECULAR = 0.15; METALLIC = 0.0; CLEARCOAT = 0.0; EMISSION = vec3(0.0);
	}
}
