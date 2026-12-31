shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pack_car.gdshader
#define ANIME
render_mode cull_disabled, specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/pack_car.gdshaderinc"
#include "res://shaders/golpes.gdshaderinc"
uniform vec4 paint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float metallic = 0.5; uniform float gloss = 0.9; uniform float brake = 0.0; uniform float lit = 0.0; uniform float turn = 0.0; uniform float dirt = 0.0; uniform float damage = 0.0; uniform float wet = 0.0;
varying float code;
void vertex() { code = UV2.x; lx = VERTEX.x; lp = VERTEX; if (golpes > 0) { VERTEX += hundir(VERTEX); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a; float ro; float me; float cc; vec3 e;
	shade(UV, code, paint.rgb, metallic, gloss, brake, lit, turn, dirt, damage, NORMAL, VIEW, a, ro, me, cc, e);
	ALBEDO = a; ROUGHNESS = mix(ro, ro * 0.6, wetness); METALLIC = me; CLEARCOAT = cc; CLEARCOAT_ROUGHNESS = 0.05;
	if (golpes > 0) {
		vec3 ra = rayado(lp); vec3 px_ = dFdx(VERTEX), py_ = dFdy(VERTEX); vec3 r1_ = cross(py_, NORMAL), r2_ = cross(NORMAL, px_); float de_ = dot(px_, r1_);
		vec3 gr_ = sign(de_) * (dFdx(ra.z) * r1_ + dFdy(ra.z) * r2_);
		NORMAL = normalize(abs(de_) * NORMAL - gr_ * 0.055 * ra.y);
		ALBEDO = mix(ALBEDO * (1.0 - 0.25 * ra.y), vec3(0.20, 0.20, 0.21), ra.x); ROUGHNESS = mix(mix(ROUGHNESS, 0.42, ra.y * 0.6), 0.45, ra.x); METALLIC = mix(METALLIC, 0.55, ra.x); CLEARCOAT *= 1.0 - max(ra.x, ra.y * 0.5);
		if (int(code + 0.5) == 1) { float as_ = astillado(lp); ALBEDO = mix(ALBEDO, vec3(0.62, 0.66, 0.68), as_); ROUGHNESS = mix(ROUGHNESS, 0.7, as_); METALLIC = 0.0; }
		else if (int(code + 0.5) >= 2) { e *= 1.0 - smoothstep(0.35, 0.75, ra.y); }
	}
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	EMISSION = e + city_light(wp, wn) * (a + 0.02);
	if (night * city_k > 0.02 && cc > 0.05) {
		vec3 wv = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz; float fr = 0.05 + 0.95 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION += min(city_reflect(wp, reflect(wv, wn)), vec3(1.5)) * mix(vec3(fr), a + fr, me * 0.6) * cc * night * 0.8;
	}
	if (!FRONT_FACING) {      // la chapa por dentro: tapizado y bajos oscuros en vez de verse la calle a traves
		ALBEDO = vec3(0.030, 0.030, 0.032); ROUGHNESS = 0.95; SPECULAR = 0.15; METALLIC = 0.0; CLEARCOAT = 0.0; EMISSION = vec3(0.0);
	}
}
