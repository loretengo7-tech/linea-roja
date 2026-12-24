shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/terrain.gdshader
#define ANIME
// Sierras, pradera, playa y ruta: mezcla por pendiente, altura y distancia a la ruta (COLOR.r = ruta, COLOR.g = senda, COLOR.b = arena).
render_mode specular_disabled;
#define PISO
#define CAMPO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifndef ANIME
uniform sampler2D forest_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifndef ANIME
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifndef ANIME
uniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifndef ANIME
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 season : source_color = vec3(1.0);
uniform float snow = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
float band(float x, float at, float hw) { float w = fwidth(x) + 0.004; return smoothstep(hw + w, hw - w, abs(x - at)); }
void fragment() {
	vec2 p = wp.xz; vec4 m = texture(noise_tex, p * 0.009); vec4 m2 = texture(noise_tex, p * 0.06);
#ifdef ANIME
	float pt = texture(pint_piso, p * 0.045).r * 0.6 + texture(pint_piso, p.yx * 0.19).b * 0.4;
	vec3 g = pintar(mix(vec3(0.13, 0.31, 0.06), vec3(0.27, 0.45, 0.09), smoothstep(0.40, 0.62, m.r)), pt, 1.0) * season;
	vec3 r = pintar(vec3(0.34, 0.30, 0.31), texture(pint_piso, vec2(p.x + p.y, wp.y) * 0.06).r, 1.4);
#else
	vec3 g = mix(texture(grass_tex, p * 0.16).rgb, texture(forest_tex, p * 0.13).rgb, smoothstep(0.42, 0.6, m.r));
	g = mix(g, texture(grass_tex, p.yx * 0.031).rgb, 0.4) * season;
	g *= vec3(0.30, 0.46, 0.38);        // la foto de pasto viene muy clara para el sol del mediodia
	vec3 r = mix(texture(rock_tex, vec2(p.x + p.y, wp.y) * 0.10).rgb, texture(rock_tex, p * 0.07).rgb, 0.4);
#endif
	float sl = 1.0 - normalize(wn).y;
	vec3 c = mix(g, r, smoothstep(0.16, 0.30, sl + (m2.r - 0.5) * 0.12)); float ro = 0.95;
	c = mix(c, vec3(0.86, 0.89, 0.93), snow * smoothstep(0.30, 0.12, sl) * smoothstep(20.0, 75.0, wp.y + m2.g * 25.0));
#ifdef ANIME
	vec3 s = pintar(vec3(0.78, 0.66, 0.46), pt, 0.6);
#else
	vec3 s = texture(sand_tex, p * 0.2).rgb;
#endif
	 float shore = smoothstep(-0.2, -1.5, wp.y);
	c = mix(c, s * mix(1.0, 0.5, shore), COLOR.b); ro = mix(ro, 0.35, COLOR.b * shore);
#ifndef ANIME
	c *= 0.75 + 0.5 * m2.b; c *= c * 0.35 + 0.65;
#endif
	if (COLOR.g > 0.01) { c = mix(c, vec3(0.16, 0.12, 0.085) * (0.6 + 0.9 * m2.g), COLOR.g); }
	if (COLOR.r > 0.01) {
#ifdef ANIME
		vec3 a = pintar(vec3(0.125, 0.127, 0.150), pt, 0.75);
#else
		vec3 a = texture(asphalt_tex, p * 0.31).rgb; a *= 0.40 * (0.5 + 0.8 * m.r);
#endif
		float x = UV.x; float ln = max(band(abs(x), 4.05, 0.07), band(abs(x), 0.0, 0.07) * step(fract(UV.y / 9.0), 0.5));
		a = mix(a, vec3(0.7), ln * (0.5 + 0.5 * m2.r)); c = mix(c, a, step(0.5, COLOR.r)); ro = mix(ro, 0.85, step(0.5, COLOR.r));
	}
	c *= mix(1.0, 0.55, wetness); ALBEDO = c; ROUGHNESS = mix(ro, 0.4, wetness * 0.8); SPECULAR = 0.3;
	if (night * city_k > 0.02) {      // el frente encendido de la ciudad alumbra la playa y los primeros campos
		EMISSION = c * city_light(wp, normalize(wn)) * 1.25;
	}
}
