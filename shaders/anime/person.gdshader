shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/person.gdshader
#define ANIME
// Personas: textura base + mascara de zonas (piel, pelo, barba, iris / piel, torso, piernas, calzado) recoloreables.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool head = false;
uniform vec3 skin_ref = vec3(0.5, 0.25, 0.15);
uniform vec3 skin = vec3(0.5, 0.25, 0.15);
uniform vec3 hair_ref = vec3(0.03);
uniform vec3 hair = vec3(0.03);
uniform vec3 iris = vec3(0.1, 0.05, 0.02);
uniform float iris_mix = 0.0;
uniform float beard = 0.0;
uniform float brow = 1.0;
uniform float bald = 0.0;      // 1 = rapado al ras, 0.6 = rapado
uniform float volume = 0.0;
uniform float crest = 0.0;
uniform vec3 top_ref = vec3(0.2);
uniform vec4 top : source_color = vec4(0.0);     // a = cuanto se recolorea
uniform vec3 bottom_ref = vec3(0.2);
uniform vec4 bottom : source_color = vec4(0.0);
uniform vec3 shoes_ref = vec3(0.2);
uniform vec4 shoes : source_color = vec4(0.0);
#include "res://shaders/city.gdshaderinc"
varying vec3 wp;
varying float scalp;
varying float ridge;
void vertex() {
	scalp = COLOR.r;
	ridge = COLOR.g;
	VERTEX += NORMAL * (scalp * volume + ridge * crest);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 dye(vec3 c, vec3 ref, vec3 to, float strength) {
	float l = dot(c, vec3(0.3, 0.59, 0.11)) / max(dot(ref, vec3(0.3, 0.59, 0.11)), 0.012);
	return mix(c, to * clamp(mix(1.0, l, 0.8), 0.15, 2.4), strength);
}
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	vec4 m = texture(mask_tex, UV);
	vec3 n = texture(normal_tex, UV).rgb;
	float rough = 0.78;
	float sk = m.r;
	float spec = 0.3;
	if (head) {
		vec3 sc = c / skin_ref * skin;
		float is_scalp = clamp(scalp * 1.5, 0.0, 1.0);
		float shaved = clamp(bald * is_scalp - ridge * step(0.001, crest) * 4.0, 0.0, 1.0);
		vec3 hc = dye(c, hair_ref, hair, 1.0);
		if (crest > 0.001) shaved = clamp(is_scalp - smoothstep(0.15, 0.45, ridge), 0.0, 1.0) * 0.8;
		float grain = texture(noise_tex, UV * 26.0).b;
		vec3 stubble = mix(skin, hair, clamp((1.0 - bald) * 2.0, 0.0, 0.8) * (0.55 + 0.5 * grain));
		hc = mix(hc, stubble, shaved * step(0.5, bald + step(0.001, crest)));
		c = mix(c, sc, m.r);
		float h = m.g;
		h *= mix(brow, 1.0, is_scalp);
		c = mix(c, sc, m.g * (1.0 - h));
		c = mix(c, hc, h);
		float hairs = texture(noise_tex, UV * vec2(58.0, 21.0)).b;
		float b = clamp(m.b * (0.35 + 1.15 * beard) + (hairs - 0.5) * 0.9 - 0.25, 0.0, 1.0) * step(0.02, beard) * smoothstep(0.02, 0.3, m.b);
		c = mix(c, hair * (0.35 + 0.8 * hairs), b * (0.45 + 0.42 * beard));
		c = mix(c, iris * (0.5 + dot(c, vec3(1.2))), m.a * iris_mix);
		rough = mix(0.5, 0.62, m.g);
		rough = mix(rough, 0.12, step(m.r + m.g + m.b, 0.05));
		spec = 0.42;
	} else {
		c = mix(c, c / skin_ref * skin, m.r);
		c = mix(c, dye(c, top_ref, top.rgb, top.a), m.g);
		c = mix(c, dye(c, bottom_ref, bottom.rgb, bottom.a), m.b);
		c = mix(c, dye(c, shoes_ref, shoes.rgb, shoes.a), m.a);
		rough = mix(mix(0.86, 0.5, m.r), 0.45, m.a);
	}
	float wet = wetness * (0.4 + 0.6 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.4, 0.0, 1.0));
	ALBEDO = clamp(c, 0.0, 1.0) * (1.0 - 0.22 * wet); AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	NORMAL_MAP = n;
	ROUGHNESS = mix(rough, rough * 0.6, wet);
	SPECULAR = spec;
	// Luz de borde calida en la piel: imita la dispersion bajo la superficie
	EMISSION = c * sk * vec3(1.0, 0.35, 0.22) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.05;
	if (night > 0.02) {      // farolas y carteles: relleno segun hacia donde mira y contraluz del color de la cuadra
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 li = city_light(wp, wn);
		EMISSION += li * (ALBEDO * 0.55 + 0.10 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0));
	}
}
