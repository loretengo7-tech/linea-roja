shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pack_traffic.gdshader
#define ANIME
render_mode cull_disabled, specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/pack_car.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/escarcha.gdshaderinc"
#include "res://shaders/wheels.gdshaderinc"
varying float code; varying flat vec4 st; varying flat vec3 pc;
varying flat float quieto; varying vec3 lpe;
void vertex() { lpe = VERTEX; quieto = step(2.0, INSTANCE_CUSTOM.w); code = UV2.x; st = INSTANCE_CUSTOM; roll(VERTEX, NORMAL, UV2.y, COLOR.a, st.y); st.y = step(0.5, st.y); if (st.w > 2.0) { VERTEX *= grow(st.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); st.w = 0.2; } pc = COLOR.rgb; lx = VERTEX.x; lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a; float ro; float me; float cc; vec3 e;
	if (code > 7.5) { a = UV.x * mix(vec3(1.0), vec3(1.0, 0.70, 0.48), UV.y); ro = 0.7; me = 0.0; cc = 0.0; e = vec3(0.0); }      // cabina
	else shade(UV, code, pc, 0.4, 0.85, st.x, st.y, st.z, st.w, 0.0, NORMAL, VIEW, a, ro, me, cc, e);
	ALBEDO = a; ROUGHNESS = mix(ro, ro * 0.6, wetness); METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.05;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = e + city_light(wp, wn) * (a * 0.8 + 0.03);
	if (quieto > 0.5 && helada + shib_snow > 0.01) {
		vec3 es = escarcha(lpe, MODEL_MATRIX[3].xz, wn.y, shib_snow); float fi = es.x * smoothstep(-0.1, 0.8, wn.y) * 0.60;
		ALBEDO = mix(mix(ALBEDO, vec3(0.46, 0.52, 0.58) * (0.7 + 0.5 * es.z), fi), vec3(0.60, 0.64, 0.70), es.y);
		ROUGHNESS = mix(ROUGHNESS, 0.85, max(fi, es.y)); METALLIC *= 1.0 - max(fi, es.y); CLEARCOAT *= 1.0 - max(fi, es.y); EMISSION *= 1.0 - es.y;
	}
	if (!FRONT_FACING) {      // la chapa por dentro: tapizado y bajos oscuros en vez de verse la calle a traves
		ALBEDO = vec3(0.030, 0.030, 0.032); ROUGHNESS = 0.95; SPECULAR = 0.15; METALLIC = 0.0; CLEARCOAT = 0.0; EMISSION = vec3(0.0);
	}
}
