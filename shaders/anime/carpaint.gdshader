shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/carpaint.gdshader
#define ANIME
// Pintura automotriz de dos capas: base metalica con escamas + barniz (clearcoat).
render_mode cull_disabled, specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
uniform vec3 paint : source_color = vec3(0.5, 0.02, 0.02);
uniform float metallic : hint_range(0, 1) = 0.6;
uniform float gloss : hint_range(0, 1) = 0.9;
uniform float flake : hint_range(0, 1) = 0.5;
uniform bool livery = false;
uniform bool recolor = false;
uniform vec3 key : source_color = vec3(0.02, 0.03, 0.12);
uniform sampler2D livery_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wet : hint_range(0, 1) = 0.0;
uniform float dirt = 0.0;
uniform float damage = 0.0;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/golpes.gdshaderinc"
varying vec3 opos; varying vec3 wp;
void vertex() { opos = VERTEX; if (golpes > 0) { VERTEX += hundir(VERTEX); } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 base = paint;
	float met = metallic;
	if (livery) {
		vec3 t = texture(livery_tex, UV).rgb;
		base = t;
		met = 0.15;
		if (recolor) {
			// Reemplaza solo el azul base: conserva logos y graficos
			float k = smoothstep(0.10, 0.03, distance(t, key));
			base = mix(t, paint * 0.9 + (t - key) * 0.5, k);
			met = mix(0.1, metallic, k);
		}
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	base = mix(base, base * 0.55, fres * met);
	float fl = texture(noise_tex, opos.xz * 9.0 + opos.y * 7.0).b - 0.5;
	float near = clamp(1.0 - (-VERTEX.z - 2.0) / 7.0, 0.0, 1.0);
	ALBEDO = base * (1.0 + fl * flake * met * near * 1.4);
	METALLIC = met * 0.92;
	ROUGHNESS = mix(0.62, 0.24, gloss) + fl * 0.06 * flake * near;
	SPECULAR = 0.5;
	CLEARCOAT = gloss * clamp(COLOR.r * 1.4 - 0.1, 0.0, 1.0);
	CLEARCOAT_ROUGHNESS = mix(0.35, 0.03, gloss);
	if (wet > 0.01) {
		// Gotas perladas sobre la carroceria
		float d = texture(noise_tex, opos.xz * 2.2 + vec2(opos.y * 1.7)).b;
		float drop = smoothstep(0.62, 0.72, d) * wet * near;
		NORMAL = normalize(NORMAL + vec3(dFdx(d), dFdy(d), 0.0) * drop * 5.0);
		ROUGHNESS = mix(ROUGHNESS, 0.05, drop);
	}
	if (dirt + damage > 0.01) {
		float dn = texture(noise_tex, opos.zy * 0.55 + opos.x * 0.2).b; float sc = texture(noise_tex, opos.zy * vec2(2.7, 0.7)).g;
		float k = dirt * smoothstep(0.75 - dirt * 0.6, 1.0, dn + dirt * 0.25 + 0.35 * smoothstep(0.9, 0.2, opos.y));
		float rs = smoothstep(1.02 - damage * 0.55, 1.08 - damage * 0.5, sc + dn * 0.35);
		ALBEDO = mix(mix(ALBEDO, vec3(0.13, 0.10, 0.07), k), vec3(0.16, 0.06, 0.03), rs);
		ROUGHNESS = mix(ROUGHNESS, 0.88, max(k, rs)); CLEARCOAT *= 1.0 - max(k, rs);
	}
	if (golpes > 0) {
		vec3 ra = rayado(opos); vec3 px_ = dFdx(VERTEX), py_ = dFdy(VERTEX); vec3 r1_ = cross(py_, NORMAL), r2_ = cross(NORMAL, px_); float de_ = dot(px_, r1_);
		vec3 gr_ = sign(de_) * (dFdx(ra.z) * r1_ + dFdy(ra.z) * r2_);
		NORMAL = normalize(abs(de_) * NORMAL - gr_ * 0.055 * ra.y);
		ALBEDO = mix(ALBEDO * (1.0 - 0.25 * ra.y), vec3(0.20, 0.20, 0.21), ra.x); ROUGHNESS = mix(mix(ROUGHNESS, 0.42, ra.y * 0.6), 0.45, ra.x); METALLIC = mix(METALLIC, 0.55, ra.x); CLEARCOAT *= 1.0 - max(ra.x, ra.y * 0.5);
	}
	// Relleno minimo: de noche la silueta del auto no se pierde
	EMISSION = (base + 0.03) * (0.6 + 0.4 * dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)) * COLOR.r * night * 0.10;
	if (night * city_k > 0.02) {      // en la ciudad: farolas y carteles sobre la chapa, y las fachadas encendidas reflejadas en el barniz
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 wv = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		float fr = 0.05 + 0.95 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION += (city_light(wp, wn) * (base * 0.42 + 0.01) + min(city_reflect(wp, reflect(wv, wn)), vec3(1.5)) * mix(vec3(fr), base + fr, met * 0.6) * gloss * night * 0.8) * COLOR.r;
	}
	AO = COLOR.r * street_ao(wp);
	AO_LIGHT_AFFECT = 0.35;
	if (!FRONT_FACING) {      // la chapa por dentro: tapizado y bajos oscuros en vez de verse la calle a traves
		ALBEDO = vec3(0.030, 0.030, 0.032); ROUGHNESS = 0.95; SPECULAR = 0.15; METALLIC = 0.0; CLEARCOAT = 0.0; EMISSION = vec3(0.0);
	}
}
