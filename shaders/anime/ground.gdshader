shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/ground.gdshader
#define ANIME
// Terreno: base + secundaria + roca triplanar, mezcladas por color de vertice (R roca, G secundaria, B oclusion). UV = mundo XZ.
render_mode specular_disabled;
#define PISO
#define CAMPO
#include "res://shaders/toon.gdshaderinc"
global uniform float wetness;
uniform sampler2D a_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D b_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_nr : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 a_tint : source_color = vec3(1.0);
uniform vec3 b_tint : source_color = vec3(1.0);
uniform vec3 rock_tint : source_color = vec3(1.0);
uniform float a_scale = 0.22;
uniform float b_scale = 0.25;
uniform float rock_scale = 0.09;
uniform float strata = 0.0;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 mac = texture(noise_tex, wpos.xz * 0.0041).rgb;
	vec3 mid = texture(noise_tex, wpos.xz * 0.037).rgb;
	vec3 a = texture(a_tex, wpos.xz * a_scale).rgb;
	a = mix(a, texture(a_tex, wpos.zx * a_scale * 0.27).rgb, 0.45) * a_tint;
	vec4 nr = texture(a_nr, wpos.xz * a_scale);
	vec3 b = texture(b_tex, wpos.xz * b_scale).rgb;
	b = mix(b, texture(b_tex, wpos.zx * b_scale * 0.31).rgb, 0.4) * b_tint;
	float kb = smoothstep(0.35, 0.65, COLOR.g + (mid.g - 0.5) * 1.3);
	vec3 alb = mix(a, b, kb) * (0.72 + 0.56 * mac.r) * (0.85 + 0.3 * mid.r);
#ifdef ANIME
	{ float pt = texture(pint_piso, wpos.xz * 0.06).r * 0.55 + texture(pint_piso, wpos.xz * 0.27).b * 0.45; vec3 m1 = textureLod(a_tex, wpos.xz * a_scale, 7.0).rgb * a_tint; vec3 m3 = textureLod(b_tex, wpos.xz * b_scale, 7.0).rgb * b_tint; alb = pintar(vivo(mix(m1, m3, kb), 1.5) * 1.15, pt, 1.0); nr = vec4(0.5, 0.5, 1.0, 0.0); }
#endif
	float rough = mix(0.95, nr.b, 0.5);
	vec3 n = vec3(nr.rg * 2.0 - 1.0, 0.0) * (1.0 - kb * 0.4);
	float kr = smoothstep(0.35, 0.62, COLOR.r + (mid.b - 0.5) * 0.7);
	vec3 pn = vec3(0.0);
	if (kr > 0.01) {
		vec3 w = pow(abs(wn), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec2 ux = wpos.zy * rock_scale;
		vec2 uz = wpos.xy * rock_scale;
		vec2 uy = wpos.xz * rock_scale;
		vec3 r = texture(rock_tex, ux).rgb * w.x + texture(rock_tex, uz).rgb * w.z + texture(rock_tex, uy).rgb * w.y;
		vec3 r2 = texture(rock_tex, (w.x > w.z ? ux : uz) * 0.23 + 0.3).rgb;
		r = mix(r, r2, 0.4) * rock_tint;
		// Estratos horizontales (canon del desierto)
		float band = texture(noise_tex, vec2(wpos.y * 0.021 + mac.g * 0.09, 0.31)).r;
		r *= mix(1.0, 0.55 + 0.95 * band, strata);
		vec2 rn = texture(rock_nr, w.x > w.z ? ux : uz).rg * 2.0 - 1.0;
#ifdef ANIME
		r = pintar(vivo(textureLod(rock_tex, uy, 7.0).rgb * rock_tint, 1.4) * mix(1.0, 0.55 + 0.95 * band, strata), texture(pint_piso, (w.x > w.z ? ux : uz) * 0.7).r, 1.4); rn *= 0.3;
#endif
		alb = mix(alb, r, kr);
		n = mix(n, vec3(rn, 0.0) * 1.3, kr);
		rough = mix(rough, 0.86, kr);
	}
	alb *= mix(1.0, 0.55, wetness * (1.0 - kr * 0.3));
	rough = mix(rough, 0.42, wetness * 0.75);
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = mix(0.22, 0.45, wetness);
	float near = clamp(1.0 + VERTEX.z / 110.0, 0.0, 1.0);
	vec3 pert = (VIEW_MATRIX * vec4(n.x, 0.0, -n.y, 0.0)).xyz;
	NORMAL = normalize(NORMAL + pert * 0.75 * near);
	AO = COLOR.b;
	AO_LIGHT_AFFECT = 0.5;
}
