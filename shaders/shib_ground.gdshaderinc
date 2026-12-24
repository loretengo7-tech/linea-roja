// Calles de los barrios de Tokio: el material sale del tipo de suelo que trae cada vertice en UV.x.
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D nh_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#ifndef ANIME
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
#ifdef ANIME
// Mancha de pincel del suelo en dos escalas: 0,5 = sin cambio
#ifdef LITE
float pincel(vec2 p) { return texture(pint_piso, p * 0.085).r; }
#else
float pincel(vec2 p) { return texture(pint_piso, p * 0.075).r * 0.72 + texture(pint_piso, p.yx * 0.23 + 0.4).r * 0.28; }
#endif
#endif
varying vec3 wpos;
varying flat float kind;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV.x; }
vec3 pave(vec2 p, vec2 s, vec3 a, vec3 b, float j) {      // baldosas trabadas
	vec2 t = p / s; t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 w = fwidth(t); float jn = max(1.0 - smoothstep(0.0, j / s.x + w.x, min(f.x, 1.0 - f.x)), 1.0 - smoothstep(0.0, j / s.y + w.y, min(f.y, 1.0 - f.y)));
	float fade = 1.0 - clamp(max(w.x, w.y) * 1.5, 0.0, 1.0);
#ifdef ANIME
	vec2 mm = f * s; float h1 = chash(floor(t)); float h2 = chash(floor(t) + 17.3); vec3 c = mix(a, b, mix(0.5, h1, fade)); c *= mix(vec3(1.0), mix(vec3(1.18, 0.98, 0.84), vec3(0.84, 0.95, 1.20), h2) * (0.90 + 0.20 * h1), fade);
	float luz = smoothstep(j * 3.4, j * 1.6, s.y - mm.y) + 0.7 * smoothstep(j * 3.0, j * 1.4, mm.x); return c * 1.25 * (1.0 + 0.42 * clamp(luz, 0.0, 1.0) * fade) * (1.0 - 0.50 * jn * fade);
#else
	return mix(a, b, mix(0.5, chash(floor(t)), fade)) * (1.0 - 0.45 * jn * fade);
#endif
}
void shib_surface(vec3 wn, out vec3 alb, out vec3 n, out float rough, out float puddle) {
	vec2 p = wpos.xz; int k = int(kind + 0.5);
#ifdef LITE
	vec4 mac = texture(noise_tex, p * 0.031); vec4 mid = mac.gbra;
#else
	vec4 mac = texture(noise_tex, p * 0.017); vec4 mid = texture(noise_tex, p * 0.11);
#endif
#if defined(ANIME) && defined(LITE)
	vec3 nh = vec3(0.5);      // el suelo pintado casi no usa el relieve: en Bajo ni se lee
#else
	vec3 nh = texture(nh_tex, p * 0.31).rgb;
#endif
	n = vec3(nh.x * 2.0 - 1.0, 0.0, nh.y * 2.0 - 1.0); float dip = 0.0;
#ifdef ANIME
	float pt = pincel(p); vec3 a = pintar(vec3(0.170, 0.172, 0.205), pt, 0.75); mac = mix(mac, vec4(0.5), 0.75); mid = mix(mid, vec4(0.5), 0.5); n *= 0.15; nh = vec3(0.5);
#else
	vec3 a = texture(albedo_tex, p * 0.31).rgb;
#ifndef LITE
	a = mix(a, texture(albedo_tex, p.yx * 0.083 + 0.37).rgb, 0.42);
#endif
	a = mix(vec3(0.112, 0.110, 0.106), a, 0.66);      // el grano crudo de la foto se ve como grava
#endif
	if (k == 0 || k == 1 || k == 7 || k == 8) {
		alb = a * (0.55 + 0.6 * mac.r) * (k == 1 ? vec3(0.86, 0.86, 0.87) : vec3(0.46, 0.47, 0.50)); rough = 0.88 - 0.12 * nh.b;
#ifndef LITE
		alb *= mix(1.0, 0.80, smoothstep(0.62, 0.64, texture(noise_tex, floor(p / vec2(4.1, 6.0)) * 0.137).g));
#endif
		if (k >= 7) { float worn = 0.62 + 0.38 * smoothstep(0.34, 0.55, mid.b + nh.b * 0.3); alb = mix(alb, k == 7 ? vec3(0.56) : vec3(0.62, 0.38, 0.07), worn); rough = 0.5; }
		dip = 0.10;
	} else if (k == 2) { alb = pave(p, vec2(0.60, 0.30), vec3(0.17, 0.167, 0.16), vec3(0.245, 0.235, 0.22), 0.012) * (0.62 + 0.6 * mac.r); rough = 0.78; dip = 0.04; }
	else if (k == 10) { vec2 q = mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77)) * p; float st = step(0.86, fract(q.y / 5.0)); alb = mix(pave(q, vec2(0.30, 0.15), vec3(0.19, 0.135, 0.115), vec3(0.27, 0.205, 0.17), 0.010), vec3(0.28, 0.272, 0.25), st * 0.8) * (0.62 + 0.6 * mac.r); rough = 0.74; dip = 0.06; }
	else if (k == 9) { vec2 f = fract(p / 0.10) - 0.5; float d = smoothstep(0.32, 0.22, length(f)) * (1.0 - clamp(fwidth(p.x) * 14.0, 0.0, 1.0)); alb = vec3(0.52, 0.35, 0.05) * (0.6 + 0.4 * mac.r) * (0.85 + 0.25 * d); n.xz += f * d * 2.0; rough = 0.7; }
	else if (k == 3) { vec2 s = fract(p / 4.0); alb = vec3(0.17, 0.168, 0.163) * (0.55 + 0.8 * mac.r) * (1.0 - 0.4 * step(min(s.x, s.y), 0.008)) * (1.0 - 0.35 * smoothstep(0.62, 0.8, mid.g)); rough = 0.8; }
	
#ifdef ANIME
	else if (k == 4 || k == 14) { alb = pintar(mix(vec3(0.15, 0.33, 0.06), vec3(0.26, 0.44, 0.08), mac.g + (pt - 0.5) * 1.6), texture(pint_piso, p * 0.31).b, 0.9); rough = 0.95; n *= 0.0; }
#else
	else if (k == 4) { vec3 g = texture(grass_tex, p * 0.22).rgb; alb = mix(vec3(dot(g, vec3(0.33))), g, 1.1) * (0.7 + 0.6 * mac.g) * vec3(0.22, 0.36, 0.24); rough = 0.95; n *= 1.6; }
#endif
	else if (k == 12) {      // canal: ondas chicas y el reflejo de las luces de las orillas
		vec2 q = p * 0.23; vec2 u = vec2(TIME * 0.045, TIME * 0.03); vec2 r1 = texture(noise_tex, q + u).rg - 0.5; vec2 r2 = texture(noise_tex, q.yx * 1.9 - u * 1.4).rg - 0.5;
		vec2 rp = (r1 + r2) * 0.42; n = normalize(wn + vec3(rp.x, 0.0, rp.y)); alb = vec3(0.012, 0.030, 0.030); rough = 0.06; puddle = 1.0; return;
	}
	else if (k == 13) { float up = step(0.5, wn.y); vec2 s = vec2(dot(p, vec2(wn.z, -wn.x)), wpos.y); vec2 f = fract(s / vec2(2.4, 1.2)); float jn = max(step(f.x, 0.012), step(f.y, 0.022)) * (1.0 - up); alb = vec3(0.25, 0.245, 0.235) * (0.5 + 0.7 * mac.r) * (1.0 - 0.4 * jn) * mix(mix(0.5, 1.0, smoothstep(-3.2, -0.6, wpos.y)), 1.0, up); rough = 0.85; }
#ifndef ANIME
	else if (k == 14) { vec3 g = texture(grass_tex, p * 0.19).rgb; vec3 g2 = texture(grass_tex, p.yx * 0.047 + 0.3).rgb; alb = mix(g, g2, 0.45) * (0.5 + 0.8 * mac.g) * vec3(0.30, 0.42, 0.24); alb = mix(alb, vec3(0.16, 0.12, 0.08), smoothstep(0.60, 0.74, mid.r) * 0.6); rough = 0.95; n *= 1.8; }
#endif
	else if (k == 11) { alb = vec3(0.17, 0.172, 0.175) * (0.55 + 0.8 * mac.r); rough = 0.9; }
	else { alb = vec3(0.26, 0.256, 0.25) * (0.6 + 0.5 * mid.r); rough = 0.8; }
	float w = max(wetness, (k == 0 || k == 1 || (k >= 7 && k < 13) ? 0.34 : 0.2) * night);
	float h = nh.b * 0.35 + mac.g * 0.75 + mid.r * 0.3 - dip; puddle = smoothstep(0.62, 0.42, h + (1.0 - w) * 0.8) * w * step(0.9, wn.y);
	alb *= mix(1.0, 0.46, w); rough = mix(mix(rough, 0.32, w), 0.04, puddle); n *= mix(1.0, 0.4, w) * (1.0 - puddle);
	if (rain_amount > 0.01 && puddle > 0.05) {
		vec2 g = p * 2.3; vec2 c = floor(g); float r0 = chash(c); float tt = fract(TIME * 1.4 + r0);
		vec2 dd = fract(g) - 0.5 - (vec2(r0, fract(r0 * 7.31)) - 0.5) * 0.5; float r = length(dd);
		n.xz += dd / max(r, 0.01) * sin((r - tt * 0.45) * 60.0) * exp(-abs(r - tt * 0.45) * 26.0) * (1.0 - tt) * 0.7 * puddle * rain_amount;
	}
#ifdef ANIME
	if (k > 1) { alb = pintar(alb, pt, 0.5); }
#endif
	alb *= (k == 2 || k == 3 || k == 10) ? 0.62 : (k >= 11 ? 0.8 : 0.85);
	n = normalize(wn + vec3(n.x, 0.0, n.z) * 0.5);
}
