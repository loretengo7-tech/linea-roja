// Calles de los barrios de Tokio: el material sale del tipo de suelo que trae cada vertice en UV.x.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
#include "res://shaders/riada.gdshaderinc"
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
uniform bool calle_shibuya = false;
varying vec3 wpos;
varying flat float kind;
varying float nev;      // cuanta nieve por altura (solo el horizonte)
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV.x; nev = UV.y; }
#if !defined(ANIME) && !defined(LITE)
vec2 bisel(vec2 p, vec2 s, float j) {      // canto gastado de cada pieza: inclina la luz junto a la junta, solo de cerca; y cada una quedo apenas torcida
	vec2 t = p / s; t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 w = fwidth(p / s); float cerca = 1.0 - smoothstep(0.10, 0.55, max(w.x, w.y));
	vec2 cu = 1.0 - smoothstep(vec2(0.0), vec2(j * 1.6 + 0.004), min(f, 1.0 - f) * s);
	return (sign(f - 0.5) * cu * 0.55 + (vec2(chash(floor(t) + 3.1), chash(floor(t) + 8.7)) - 0.5) * 0.10) * cerca;
}
#endif
vec3 pave(vec2 p, vec2 s, vec3 a, vec3 b, float j) {      // baldosas trabadas
	vec2 t = p / s; t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 w = fwidth(p / s); float jn = max(1.0 - smoothstep(0.0, j / s.x + w.x, min(f.x, 1.0 - f.x)), 1.0 - smoothstep(0.0, j / s.y + w.y, min(f.y, 1.0 - f.y)));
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
#if !defined(ANIME) && !defined(LITE)
		// Reparaciones, árido y desgaste a dos escalas, sin lecturas de textura extra.
		float parche = smoothstep(0.53, 0.59, mac.b * 0.75 + mid.g * 0.25);
		alb *= mix(vec3(0.84, 0.91, 1.0), vec3(1.14, 1.09, 1.02), parche);
		rough = clamp(rough + 0.16 * (mid.b - 0.5) - 0.12 * parche, 0.48, 0.95);
#endif
		if (k >= 7) { float worn = 0.62 + 0.38 * smoothstep(0.34, 0.55, mid.b + nh.b * 0.3); alb = mix(alb, k == 7 ? vec3(0.56) : vec3(0.62, 0.38, 0.07), worn); rough = 0.5; }
		dip = 0.10;
	} else if (k == 2) { alb = pave(p, vec2(0.60, 0.30), vec3(0.17, 0.167, 0.16), vec3(0.245, 0.235, 0.22), 0.012) * (0.62 + 0.6 * mac.r); rough = 0.78; dip = 0.04;
#if !defined(ANIME) && !defined(LITE)
		n.xz = n.xz * 0.5 + bisel(p, vec2(0.60, 0.30), 0.012);
#endif
	}
	else if (k == 10) { vec2 q = mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77)) * p; float st = step(0.86, fract(q.y / 5.0)); alb = mix(pave(q, vec2(0.30, 0.15), vec3(0.19, 0.135, 0.115), vec3(0.27, 0.205, 0.17), 0.010), vec3(0.28, 0.272, 0.25), st * 0.8) * (0.62 + 0.6 * mac.r); rough = 0.74; dip = 0.06;
#if !defined(ANIME) && !defined(LITE)
		n.xz = n.xz * 0.5 + bisel(q, vec2(0.30, 0.15), 0.010) * mat2(vec2(0.77, 0.64), vec2(-0.64, 0.77));
#endif
	}
	else if (k == 9) { vec2 f = fract(p / 0.10) - 0.5; float d = smoothstep(0.32, 0.22, length(f)) * (1.0 - clamp(fwidth(p.x) * 14.0, 0.0, 1.0)); alb = vec3(0.52, 0.35, 0.05) * (0.6 + 0.4 * mac.r) * (0.85 + 0.25 * d); n.xz += f * d * 2.0; rough = 0.7; }
#ifdef ANIME
	else if (k == 3) { vec2 s = fract(p / 4.0); alb = vec3(0.285, 0.272, 0.252) * (0.70 + 0.55 * mac.r) * (1.0 - 0.35 * step(min(s.x, s.y), 0.008)) * (1.0 - 0.22 * smoothstep(0.55, 0.8, mid.g)); rough = 0.8; }      // patio de cemento claro
#else
	else if (k == 3) { vec2 s = fract(p / 4.0); alb = vec3(0.17, 0.168, 0.163) * (0.55 + 0.8 * mac.r) * (1.0 - 0.4 * step(min(s.x, s.y), 0.008)) * (1.0 - 0.35 * smoothstep(0.62, 0.8, mid.g)); rough = 0.8; }
#endif
	
#ifdef ANIME
	else if (k == 4 || k == 14) { alb = pintar(mix(vec3(0.15, 0.33, 0.06), vec3(0.26, 0.44, 0.08), mac.g + (pt - 0.5) * 1.6), texture(pint_piso, p * 0.31).b, 0.9); rough = 0.95; n *= 0.0; }
#else
	else if (k == 4) { vec3 g = texture(grass_tex, p * 0.22).rgb; alb = mix(vec3(dot(g, vec3(0.33))), g, 1.1) * (0.7 + 0.6 * mac.g) * vec3(0.22, 0.36, 0.24); rough = 0.95; n *= 1.6; }
#endif
	else if (k == 12) {      // canal: ondas chicas y el reflejo de las luces de las orillas
		vec2 q = p * 0.23; vec2 u = vec2(TIME * 0.045, TIME * 0.03); vec2 r1 = texture(noise_tex, q + u).rg - 0.5; vec2 r2 = texture(noise_tex, q.yx * 1.9 - u * 1.4).rg - 0.5;
		vec2 rp = (r1 + r2) * 0.42; n = normalize(wn + vec3(rp.x, 0.0, rp.y)); alb = vec3(0.012, 0.030, 0.030); rough = 0.06; puddle = 1.0;
#ifndef ANIME
		// Agua de canal: rizos finos que corren, calmos en unas zonas y peinados por el viento en otras, y el fondo de piedra verdosa que se adivina
		float fz = fwidth(p.x) + fwidth(p.y); vec2 co = TIME * vec2(0.055, 0.038); float br = 0.35 + 0.9 * smoothstep(0.38, 0.66, texture(noise_tex, p * 0.019 + co * 0.10).r);
		vec2 w1 = texture(noise_tex, vec2(p.x * 0.34, p.y * 0.62) + co).rg - 0.5; vec2 w2 = texture(noise_tex, vec2(p.y * 1.10, p.x * 0.74) - co * 1.7).rg - 0.5; vec2 w3 = texture(noise_tex, p * 0.075 - co * 0.35).rg - 0.5;
		rp = w1 * 0.085 * br * (1.0 - smoothstep(0.25, 1.2, fz)) + w2 * 0.075 * br * (1.0 - smoothstep(0.08, 0.5, fz)) + w3 * 0.045; n = normalize(wn + vec3(rp.x, 0.0, rp.y));
		vec2 ho = p + rp * 6.0; float pi = texture(noise_tex, ho * 0.46).b; alb = mix(vec3(0.012, 0.034, 0.028), vec3(0.050, 0.066, 0.038), smoothstep(0.42, 0.70, pi) * 0.8 + 0.25 * texture(noise_tex, ho * 0.05).g);
		rough = 0.05 + 0.10 * br * smoothstep(0.1, 1.0, fz);
#endif
#ifdef ANIME
		// pintado como el mar: dos azules y pinceladas claras, en dos escalas que no se repiten juntas
		float a1 = texture(noise_tex, vec2(p.x * 0.013, p.y * 0.037) + TIME * vec2(0.004, 0.006)).r; float a2 = texture(noise_tex, vec2(p.x * 0.041 + p.y * 0.011, p.y * 0.107) - TIME * vec2(0.005, 0.008)).b;
		float a3 = texture(noise_tex, p.yx * 0.0031).g; float lz = 1.0 - smoothstep(0.04, 0.30, fwidth(p.x) + fwidth(p.y));
		alb = mix(vec3(0.012, 0.125, 0.235), vec3(0.030, 0.270, 0.330), smoothstep(0.35, 0.65, a3 * 0.6 + a1 * 0.4));
		alb = mix(alb, alb * 1.5 + vec3(0.0, 0.02, 0.03), smoothstep(0.52, 0.57, a1) * (0.35 + 0.5 * lz)); alb = mix(alb, vec3(0.30, 0.62, 0.70), smoothstep(0.64, 0.68, a2) * 0.55 * lz);
		n = normalize(wn + vec3(rp.x, 0.0, rp.y) * 0.25); rough = 0.30; puddle = 0.30;
#endif
		return;
	}
	else if (k == 13) { float up = step(0.5, wn.y); vec2 s = vec2(dot(p, vec2(wn.z, -wn.x)), wpos.y); vec2 f = fract(s / vec2(2.4, 1.2)); float jn = max(step(f.x, 0.012), step(f.y, 0.022)) * (1.0 - up); alb = vec3(0.25, 0.245, 0.235) * (0.5 + 0.7 * mac.r) * (1.0 - 0.4 * jn) * mix(mix(0.5, 1.0, smoothstep(-3.2, -0.6, wpos.y)), 1.0, up); rough = 0.85; }
	else if (k == 15) {      // arrozal: hileras de plantas con agua en medio y bordos de tierra
		vec2 q = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79)) * p; vec2 c = q / vec2(31.0, 19.0); vec2 b = min(fract(c), 1.0 - fract(c)) * vec2(31.0, 19.0); float lejos = clamp(fwidth(q.x) * 2.2, 0.0, 1.0); float ho = chash(floor(c));
		float hil = mix(smoothstep(0.18, 0.42, abs(fract(q.x / 0.62) - 0.5) + 0.10 * mid.g), 0.55, lejos); vec3 pl = mix(vec3(0.20, 0.42, 0.07), vec3(0.42, 0.46, 0.10), ho * 0.7) * (0.75 + 0.5 * mac.g);
		alb = mix(vec3(0.07, 0.11, 0.10), pl, hil); float bo = smoothstep(0.75, 0.55, min(b.x, b.y)); alb = mix(alb, mix(vec3(0.24, 0.36, 0.08), vec3(0.27, 0.19, 0.11), step(0.5, mid.r)), bo); rough = mix(0.35, 0.95, max(hil, bo)); n *= 0.0;
	}
	else if (k == 16) {      // escalera: la huella y la contrahuella salen de la altura
		float s = wpos.y / 0.165; float f = fract(s); float w0 = clamp(fwidth(s) * 1.6, 0.0, 1.0); alb = vec3(0.30, 0.292, 0.275) * (0.72 + 0.5 * mac.r); alb *= mix(mix(0.50, 1.12, smoothstep(0.10, 0.30, f)) + 0.35 * smoothstep(0.88, 0.96, f), 0.95, w0); alb *= mix(1.0 - 0.25 * step(0.965, fract(dot(p, vec2(0.7, 0.71)) / 1.3)), 1.0, w0); alb = mix(alb, vec3(0.16, 0.24, 0.08), 0.35 * smoothstep(0.60, 0.72, mid.g)); rough = 0.9; n *= 0.0;
	}
	else if (k == 17) { alb = mix(vec3(0.30, 0.225, 0.14), vec3(0.40, 0.32, 0.21), mac.g) * (0.75 + 0.45 * mid.r); alb = mix(alb, vec3(0.20, 0.32, 0.08), smoothstep(0.58, 0.70, mid.b)); rough = 0.95; n *= 0.3; }
	else if (k == 22) {      // terreno de casa de pueblo: grava clara, canteros y pasto
		float g = texture(noise_tex, p * 0.017).g * 0.6 + texture(noise_tex, p.yx * 0.071 + 0.4).r * 0.4; vec3 gra = mix(vec3(0.33, 0.30, 0.25), vec3(0.44, 0.41, 0.35), mid.r) * (0.80 + 0.35 * mac.r); vec3 ver = mix(vec3(0.12, 0.27, 0.06), vec3(0.23, 0.38, 0.09), mid.g);
#ifndef ANIME
		{ vec3 hoja = texture(grass_tex, p * 0.42).rgb / (textureLod(grass_tex, p, 9.0).rgb + 0.02); ver = ver * vec3(0.80, 0.78, 0.90) * mix(vec3(1.0), hoja, 0.85); gra *= 0.55 + 0.9 * texture(noise_tex, p * 1.7).r; gra *= vec3(0.86, 0.84, 0.86); }
#endif
		alb = mix(gra, ver, smoothstep(0.44, 0.60, g + (texture(noise_tex, p * 0.9).g - 0.5) * 0.16)); alb *= 1.0 - 0.25 * smoothstep(0.03, 0.0, abs(g - 0.51)); rough = 0.95; n *= 0.4;
	}
	else if (k == 23) {      // suelo del monte: hojas y sotobosque de cerca, copas de lejos
		float le = smoothstep(0.12, 0.5, fwidth(p.x) + fwidth(p.y)); vec3 cer = mix(vec3(0.075, 0.15, 0.045), vec3(0.20, 0.17, 0.09), smoothstep(0.45, 0.65, mid.g)) * (0.75 + 0.5 * mid.r);
#ifndef ANIME
		cer *= mix(vec3(1.0), texture(grass_tex, p * 0.37).rgb / (textureLod(grass_tex, p, 9.0).rgb + 0.02), 0.8) * 0.9;
#endif
		float c1 = texture(noise_tex, p * 0.045 + wpos.y * 0.017).g; float c2 = texture(noise_tex, p.yx * 0.013).r;
		alb = mix(cer, mix(vec3(0.04, 0.115, 0.05), vec3(0.125, 0.26, 0.075), smoothstep(0.32, 0.70, c1 * 0.7 + c2 * 0.35)), le); rough = 1.0; n *= 0.0;
	}
	else if (k == 25) { alb = vec3(0.60, 0.13, 0.24) * (0.80 + 0.25 * mac.r) * mix(0.72, 1.0, smoothstep(0.30, 0.55, mid.b)); rough = 0.6; }      // franja rosa del borde
	else if (k == 26) { vec2 q = abs(fract(p * 9.0) - 0.5); float f = clamp(fwidth(p.x) * 22.0, 0.0, 1.0); alb = vec3(0.115, 0.108, 0.105) * mix(1.0 + 0.9 * smoothstep(0.30, 0.36, max(q.x, q.y)), 1.35, f); rough = 0.5; }      // tapa de hierro
	else if (k == 28) { alb = vec3(0.31, 0.305, 0.30) * (0.74 + 0.45 * mac.r) * (1.0 - 0.25 * smoothstep(0.62, 0.80, mid.g)); rough = 0.85; }      // canaleta de hormigon
	else if (k == 24) {      // campos de alrededor: parcelas de distintos verdes y caserios
		vec2 q = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * p; vec2 c = q / vec2(64.0, 38.0); float h = chash(floor(c)); vec2 f = min(fract(c), 1.0 - fract(c)); vec3 v = h < 0.3 ? vec3(0.18, 0.36, 0.08) : (h < 0.55 ? vec3(0.27, 0.42, 0.10) : (h < 0.75 ? vec3(0.38, 0.40, 0.13) : (h < 0.88 ? vec3(0.12, 0.27, 0.07) : vec3(0.30, 0.27, 0.23))));
		alb = v * (0.8 + 0.4 * mac.g); alb = mix(alb, vec3(0.33, 0.32, 0.30), smoothstep(0.035, 0.02, min(f.x * 1.7, f.y)) * 0.7); rough = 0.95; n *= 0.0;
	}
	else if (k == 20 || k == 21) {      // montes del fondo: copas pintadas; arriba, roca y nieve
		float c1 = texture(noise_tex, p * 0.0061 + wpos.y * 0.0021).g; float c2 = texture(noise_tex, p.yx * 0.031 + wpos.y * 0.013).r; vec3 bo = mix(vec3(0.045, 0.130, 0.060), vec3(0.13, 0.27, 0.075), smoothstep(0.30, 0.72, c1 * 0.55 + c2 * 0.5));
		alb = bo * (0.75 + 0.5 * max(wn.y, 0.0)); float al = k == 21 ? 1.0 : nev + (nev > 0.001 ? (c2 - 0.5) * 0.55 + (wn.y - 0.8) * 0.35 : 0.0);
		vec3 ro = mix(vec3(0.16, 0.19, 0.30), vec3(0.24, 0.25, 0.36), c2); alb = mix(alb, ro, smoothstep(0.02, 0.16, al)); alb = mix(alb, vec3(0.88, 0.92, 1.0), smoothstep(0.30, 0.42, al));
#if !defined(ANIME) && !defined(LITE)
		// Estratos en pendientes rocosas. La nieve se queda en las caras horizontales.
		float roca = (1.0 - smoothstep(0.38, 0.76, wn.y)) * smoothstep(0.1, 0.6, al);
		float estrato = texture(noise_tex, vec2(dot(p, vec2(0.021, 0.017)), wpos.y * 0.12 + c2 * 0.17)).g;
		alb = mix(alb, vec3(0.28, 0.265, 0.25) * (0.35 + estrato * 1.20), roca);
#endif
		rough = 1.0; n *= 0.0;
	}
#ifndef ANIME
	else if (k == 14) { vec3 g = texture(grass_tex, p * 0.19).rgb; vec3 g2 = texture(grass_tex, p.yx * 0.047 + 0.3).rgb; alb = mix(g, g2, 0.45) * (0.5 + 0.8 * mac.g) * vec3(0.30, 0.42, 0.24); alb = mix(alb, vec3(0.16, 0.12, 0.08), smoothstep(0.60, 0.74, mid.r) * 0.6); rough = 0.95; n *= 1.8; }
#endif
	else if (k == 11) { alb = vec3(0.17, 0.172, 0.175) * (0.55 + 0.8 * mac.r); rough = 0.9; }
	else { alb = vec3(0.26, 0.256, 0.25) * (0.6 + 0.5 * mid.r); rough = 0.8; }
	// Banda antideslizante bajo las flechas. El desgaste sigue el grano del asfalto.
	if (k == 29) {
		alb = vec3(0.315, 0.065, 0.043) * (0.46 + 0.55 * mac.r + 0.54 * nh.b);
		rough = 0.79;
		dip = 0.10;
	}
#ifndef ANIME
	if (calle_shibuya) {
		if (k < 2 || k == 29) {
			if (k < 2) { alb *= vec3(1.04, 1.28, 1.62); }
			alb *= 0.78 + 0.44 * nh.b;
			n *= 1.24;
		} else if (k == 2) {
			alb *= vec3(0.87, 0.99, 1.17);
			rough = 0.69;
		} else if (k == 7) {
			alb *= vec3(1.02, 1.09, 1.16);
		}
	}
#endif
	float derrite = 0.0;
	if (shib_snow > 0.01 && k != 12) {      // nieve: tapa el pasto y los techos; la calle queda pisada
		float pis = (k < 2 || k == 29 || k == 7 || k == 8 || k == 10) ? 0.42 : (k == 2 || k == 9 || k == 16 ? 0.62 : 1.0); vec2 pn = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p; float man = texture(noise_tex, pn * 0.0137).g * 0.45 + texture(noise_tex, pn.yx * 0.0512 + 0.3).b * 0.30 + mac.b * 0.25; if (k == 20 || k == 23) { man += 0.06; }      // manchas grandes giradas: sin cuadricula
		float sn = smoothstep(0.66, 0.42, man + (1.0 - pis) * 0.42) * smoothstep(0.35, 0.75, wn.y) * shib_snow;
		if (k == 20) { sn *= 0.60 * (1.0 - smoothstep(0.30, 0.42, nev)); } 
#ifndef ANIME
		vec3 nieve = vec3(0.50, 0.58, 0.70) * (0.72 + 0.40 * mac.r + 0.18 * mid.g);      // al sol se leen los bultos en vez de quedar todo quemado
#else
		vec3 nieve = vec3(0.74, 0.80, 0.92) * (0.88 + 0.16 * mac.r);
#endif
		alb = mix(alb, nieve, clamp(sn, 0.0, 1.0)); rough = mix(rough, 0.95, sn);
		if (k < 4 || k == 29 || (k >= 7 && k <= 10) || k == 16) {      // donde se la pisa, el borde queda gris y con barro; de dia chorrea y moja lo que toca
			float filo = clamp(sn * (1.0 - clamp(sn, 0.0, 1.0)) * 4.0, 0.0, 1.0); float barro = filo * smoothstep(0.30, 0.62, mid.g * 0.6 + nh.b * 0.4) * (k < 2 || k == 29 ? 1.0 : 0.65);
			alb = mix(alb, vec3(0.205, 0.180, 0.155), barro * 0.62); rough = mix(rough, 0.70, barro);
			derrite = smoothstep(0.02, 0.30, sn) * (1.0 - smoothstep(0.55, 0.95, sn)) * (1.0 - night) * 0.62;
		}
	}
	float w = max(max(wetness, derrite), (k == 0 || k == 1 || k == 29 || (k >= 7 && k < 13) ? 0.34 : 0.2) * night);
	float h = nh.b * 0.35 + mac.g * 0.75 + mid.r * 0.3 - dip; puddle = smoothstep(0.62, 0.42, h + (1.0 - w) * 0.8) * w * step(0.9, wn.y);
	alb *= mix(1.0, 0.46, w); rough = mix(mix(rough, 0.32, w), 0.04, puddle); n *= mix(1.0, 0.4, w) * (1.0 - puddle);
	if (riada > 0.01 && (k < 4 || k == 29 || (k >= 7 && k <= 10) || k == 16)) {      // tifon: agua marron con olitas que empuja el viento; en la vereda solo donde es mas hondo
		float ag = anegado(p, wn.y); ag = smoothstep((k == 2 || k == 3 || k == 9 || k == 16) ? 0.52 : 0.20, 0.62, ag + (h - 0.7) * 0.25); 
		vec2 co = aire.xy * TIME; vec2 o1 = texture(noise_tex, p * 0.23 - co * 0.11).rg - 0.5; vec2 o2 = texture(noise_tex, p.yx * 0.61 - co.yx * 0.23).gb - 0.5;
		alb = mix(alb, vec3(0.070, 0.058, 0.040) * (0.85 + 0.5 * mid.g), ag * 0.90); rough = mix(rough, 0.07, ag); puddle = max(puddle, ag * 0.80); n = mix(n, vec3(o1.x + o2.x * 0.6, 0.0, o1.y + o2.y * 0.6) * (0.10 + 0.22 * viento), ag);
	}
	if (rain_amount > 0.01 && puddle > 0.05) {
		vec2 g = p * 2.3; vec2 c = floor(g); float r0 = chash(c); float tt = fract(TIME * 1.4 + r0);
		vec2 dd = fract(g) - 0.5 - (vec2(r0, fract(r0 * 7.31)) - 0.5) * 0.5; float r = length(dd);
		n.xz += dd / max(r, 0.01) * sin((r - tt * 0.45) * 60.0) * exp(-abs(r - tt * 0.45) * 26.0) * (1.0 - tt) * 0.7 * puddle * rain_amount;
		if (rain_amount > 0.45 && puddle > 0.35) {      // con lluvia fuerte la gota deja una burbuja que corre un poco y revienta
			vec2 gb = p * 3.1 + 17.0; vec2 cb = floor(gb); float az = chash(cb + 5.0); float tb = fract(TIME * 0.55 + az); float rb = 0.05 + 0.07 * fract(az * 13.7);
			vec2 db = fract(gb) - 0.5 - (vec2(fract(az * 5.3), fract(az * 9.1)) - 0.5) * 0.5 - aire.xy * tb * 0.12; float lb = length(db) / rb;
			float hay = step(az, 0.55 * rain_amount) * step(tb, 0.45 + 0.4 * fract(az * 3.3)) * smoothstep(0.0, 0.05, tb) * smoothstep(1.0, 0.92, lb) * smoothstep(0.045, 0.018, fwidth(p.x) + fwidth(p.y));
			n.xz = mix(n.xz, db / rb * 1.6, hay * 0.8); alb = mix(alb, alb + vec3(0.10, 0.11, 0.12), hay * smoothstep(0.62, 0.95, lb));
		}
	}
#ifdef ANIME
	if (k > 1) { alb = pintar(alb, pt, 0.5); }
#endif
	alb *= (k == 2 || k == 3 || k == 10) ? 0.62 : (k >= 11 ? 0.8 : 0.85);
	n = normalize(wn + vec3(n.x, 0.0, n.z) * 0.5);
}
