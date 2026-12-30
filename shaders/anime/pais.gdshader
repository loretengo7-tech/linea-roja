shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pais.gdshader
#define ANIME
// Campo, sierras y costas del pais. COLOR = bosque, cultivo, edificado, nieve; UV.x = arena, UV.y = banquina de la ruta; UV2.x negativo = pegado a una ciudad.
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
#include "res://shaders/roca.gdshaderinc"
#include "res://shaders/nubes.gdshaderinc"
#endif
#ifndef ANIME
uniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 season : source_color = vec3(1.0);
uniform float snow = 0.0;
uniform sampler2D fuji_tex : filter_linear_mipmap_anisotropic, repeat_disable;      // laderas (RG), nieve (B) y roca pelada (A) del Fuji de verdad: alturas del GSI (tools/pais/fuji.py)
uniform vec3 fuji = vec3(0.0);      // centro x, z y medio lado; 0 = no hay
varying vec3 wp; varying vec3 wn;
#ifndef ANIME
global uniform float espejo_y;
#endif
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL;
#ifndef ANIME
	if ((CAMERA_VISIBLE_LAYERS & 131072u) == 0u && wp.y < espejo_y) { VERTEX.y += espejo_y - wp.y; }      // la camara del reflejo (la unica sin la capa del agua) no ve lo que esta bajo el agua
#endif
}
float al(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = wp.xz; float far = -VERTEX.z;
	vec3 m = texture(noise_tex, p * 0.0041).rgb; vec3 m2 = mix(texture(noise_tex, p * 0.031).rgb, texture(noise_tex, p.yx * 0.00173).rgb, smoothstep(120.0, 420.0, far));
	vec3 no = normalize(wn); vec4 fj = vec4(0.0); float fk = 0.0;
	vec2 fu = fuji.z > 0.0 ? (p - fuji.xy) / (2.0 * fuji.z) + 0.5 : vec2(-1.0); vec2 fdx = dFdx(p) / max(2.0 * fuji.z, 1.0); vec2 fdy = dFdy(p) / max(2.0 * fuji.z, 1.0);
	if (fu.x > 0.0 && fu.y > 0.0 && fu.x < 1.0 && fu.y < 1.0) {      // las canaletas y crestas de la ladera, aunque la malla de lejos sea gruesa
		fj = textureGrad(fuji_tex, fu, fdx, fdy); vec2 q = abs(fu - 0.5) * 2.0; fk = smoothstep(1.0, 0.86, max(q.x, q.y)) * smoothstep(60.0, 150.0, wp.y); vec2 nx = fj.rg * 2.0 - 1.0;
		no = normalize(mix(no, vec3(nx.x, sqrt(max(1.0 - dot(nx, nx), 0.04)), nx.y), fk * smoothstep(90.0, 500.0, far) * 0.85)); fj *= fk;
	}
	float sl = 1.0 - no.y;
#ifdef ANIME
	float pt = mix(texture(pint_piso, p * 0.11).b, 0.5, smoothstep(60.0, 260.0, far));
	vec3 g = pintar(mix(vec3(0.17, 0.38, 0.07), vec3(0.34, 0.52, 0.10), smoothstep(0.38, 0.62, m.r)), pt, 1.0) * season;
	vec3 f = pintar(mix(vec3(0.045, 0.165, 0.070), vec3(0.095, 0.260, 0.075), smoothstep(0.40, 0.62, m2.r)), pt, 0.9);
	vec3 r = pintar(vec3(0.36, 0.32, 0.32), texture(pint_piso, vec2(p.x + p.y, wp.y * 1.6) * 0.05).r, 1.5);
	vec3 s = pintar(vec3(0.80, 0.69, 0.50), pt, 0.6);
	vec3 ur = pintar(vec3(0.33, 0.32, 0.33), pt, 0.5);
#else
	vec3 g = mix(texture(grass_tex, p * 0.16).rgb, texture(grass_tex, p.yx * 0.031).rgb, 0.4) * season * vec3(0.30, 0.46, 0.38);
	vec3 f = texture(forest_tex, p * 0.13).rgb * vec3(0.30, 0.42, 0.34) * (0.6 + 0.8 * m2.r);
	vec3 r = mix(texture(rock_tex, vec2(p.x + p.y, wp.y) * 0.10).rgb, texture(rock_tex, p * 0.07).rgb, 0.4);
	vec3 s = texture(sand_tex, p * 0.2).rgb; vec3 ur = vec3(0.20, 0.20, 0.21) * (0.8 + 0.4 * m2.g);
#endif
	vec3 c = mix(g, f, smoothstep(0.30, 0.62, COLOR.r + (m2.b - 0.5) * 0.25));
	// Arrozales: parcelas con bordo de tierra, cada una en su momento (agua, verde tierno, dorado)
	if (COLOR.g > 0.05) {
		vec2 b0 = floor(p / 260.0); float an = floor(al(b0) * 3.0) * 0.35; mat2 R = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an)));
		vec2 q = R * p / vec2(27.0, 46.0); vec2 id = floor(q); vec2 e = abs(fract(q) - 0.5) * vec2(27.0, 46.0); float bd = min(13.5 - e.x, 23.0 - e.y);
		float k = al(id + b0 * 17.0); float w = fwidth(q.x) * 27.0;
		vec3 a = k < 0.42 ? vec3(0.26, 0.50, 0.08) : k < 0.70 ? vec3(0.42, 0.58, 0.11) : k < 0.90 ? vec3(0.66, 0.56, 0.16) : vec3(0.20, 0.38, 0.46);
		float hil = abs(fract((R * p).x * 1.1) - 0.5) * 2.0; a *= mix(1.0, 0.72 + 0.5 * smoothstep(0.25, 0.75, hil), (1.0 - smoothstep(0.25, 0.8, w * 1.1)) * step(k, 0.90));
		a = mix(vec3(0.24, 0.27, 0.10), a, smoothstep(0.5 - w, 0.9 + w, bd));
		c = mix(c, a * season, smoothstep(0.42, 0.56, COLOR.g + (m2.g - 0.5) * 0.10));
	}
	c = mix(c, ur, smoothstep(0.30, 0.70, COLOR.b + (m2.r - 0.5) * 0.35) * 0.85);
	float vol = smoothstep(0.25, 0.75, fj.a + (m2.r - 0.5) * 0.30);
	c = mix(c, mix(vec3(0.155, 0.115, 0.115), vec3(0.285, 0.185, 0.160), smoothstep(0.35, 0.65, m.g)) * (0.70 + 0.60 * m2.g), vol);      // ceniza y lava del volcan
	float ro = smoothstep(0.24, 0.40, sl + (m2.r - 0.5) * 0.10) * (1.0 - vol); bool rel = false;
#ifndef ANIME
	if (relieve > 0 && ro > 0.02 && far < 220.0) {      // de cerca la roca tiene grietas de verdad: mapa de alturas en las tres caras
		vec3 rn = no; vec3 r2 = roca(wp, rn, normalize(CAMERA_POSITION_WORLD - wp), 0.19, far); float ce = 1.0 - smoothstep(120.0, 220.0, far);
		r = mix(r, r2 * (0.60 + 0.65 * m2.g), ce); no = normalize(mix(no, rn, ro * ce)); rel = true;
	}
#endif
	c = mix(c, r, ro);
	if (UV.x < 0.0) {      // orilla de arroyo: canto rodado y musgo en vez de arena
		vec2 q = p * mix(2.9, 5.2, step(0.55, m2.b)) + m2.rg; vec2 g0 = floor(q); vec2 f0 = q - g0; float d1 = 9.0; float id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); float h = al(g0 + o); vec2 d = o + vec2(h, fract(h * 17.3)) * 0.7 + 0.15 - f0; float l = dot(d, d); if (l < d1) { d1 = l; id = h; } }
		float cerca = 1.0 - smoothstep(14.0, 40.0, far); float pi = mix(0.6, smoothstep(0.42, 0.10, d1), cerca);
		vec3 can = mix(vec3(0.10, 0.12, 0.09), mix(vec3(0.27, 0.29, 0.31), vec3(0.52, 0.50, 0.46), mix(0.4, id, cerca)), pi); can = mix(can, vec3(0.16, 0.27, 0.08), smoothstep(0.52, 0.66, m2.g) * 0.55);
		c = mix(c, can, smoothstep(0.30, 0.62, -UV.x + (m2.r - 0.5) * 0.9 + (m.g - 0.5) * 0.5));
	}
	float duna = smoothstep(1.0, 1.7, UV.x); float ar = clamp(UV.x, 0.0, 1.0);
	c = mix(c, s * mix(1.0, 0.52 + 0.13 * smoothstep(0.35, 0.65, m2.g), duna), max(ar * smoothstep(0.30, 0.14, sl), duna)); c *= mix(1.0, 0.72, ar * smoothstep(0.4, -0.6, wp.y));
	if (UV2.x + UV2.y > 0.02) {      // campos de flores: celeste parejo y lavanda en hileras
		c = mix(c, mix(vec3(0.08, 0.25, 0.62), vec3(0.24, 0.48, 0.86), smoothstep(0.35, 0.65, m2.r)), smoothstep(0.30, 0.60, UV2.x + (m2.g - 0.5) * 0.2));
		float hl = abs(fract(p.x / 1.5) - 0.5) * 2.0; float lj = smoothstep(30.0, 110.0, far);
		c = mix(c, mix(mix(vec3(0.12, 0.22, 0.05), vec3(0.17, 0.07, 0.36), smoothstep(0.30, 0.62, hl)), vec3(0.19, 0.09, 0.38), lj), smoothstep(0.35, 0.60, UV2.y));
	}
	c = mix(c, vec3(0.36, 0.33, 0.29) * (0.7 + 0.6 * m2.g), UV.y);
	float ciu = clamp(-UV2.x, 0.0, 1.0);
	if (ciu > 0.01) {      // al lado de una ciudad sigue el mismo cemento del barrio (shib_ground, tipo 3) y se deshace en manchas
		vec2 sl4 = fract(p / 4.0); float ju = (1.0 - smoothstep(20.0, 70.0, far)) * step(min(sl4.x, sl4.y), 0.008); vec3 ma = texture(noise_tex, p * 0.017).rgb;
#ifdef ANIME
		vec3 ce = pintar(vec3(0.285, 0.272, 0.252) * (0.70 + 0.55 * mix(ma.r, 0.5, 0.75)) * (1.0 - 0.35 * ju), pt, 0.5) * 0.62;
#else
		vec3 ce = vec3(0.17, 0.168, 0.163) * (0.55 + 0.8 * ma.r) * (1.0 - 0.4 * ju) * 0.62;
#endif
		c = mix(c, ce, smoothstep(0.12, 0.60, ciu + (m2.r - 0.5) * 0.45 + (m.g - 0.5) * 0.30) * (1.0 - clamp(abs(UV.x), 0.0, 1.0)) * smoothstep(0.35, 0.20, sl));
	}
	float nv = max(COLOR.a, snow * 0.9); c = mix(c, vec3(0.40, 0.47, 0.61), smoothstep(0.30, 0.55, nv + (m2.g - 0.5) * 0.35) * smoothstep(0.50, 0.26, sl) * (1.0 - UV.y * 0.7));
	if (fk > 0.0) c = mix(c, mix(vec3(0.56, 0.64, 0.80), vec3(0.86, 0.90, 0.97), smoothstep(0.35, 0.65, m2.g)), smoothstep(0.34, 0.60, fj.b + (m2.g - 0.5) * mix(0.34, 0.10, smoothstep(200.0, 900.0, far))));      // nieve en vetas
	if (fk > 0.0 || rel) NORMAL = normalize((VIEW_MATRIX * vec4(no, 0.0)).xyz);
#ifndef ANIME
	c *= bajo_nube(noise_tex, wp.xz);
#endif
	c *= mix(1.0, 0.62, wetness); ALBEDO = c; ROUGHNESS = mix(0.95, 0.5, wetness * 0.7); SPECULAR = 0.2;
	EMISSION = c * vec3(0.05, 0.06, 0.12) * night + COLOR.b * vec3(0.10, 0.07, 0.04) * night;
}
