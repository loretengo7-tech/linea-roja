// Edificios de Shibuya (volumen real de PLATEAU). La malla trae todo por vertice, sin instancias:
// UV = metros a lo largo y alto sobre el suelo del lote; UV2 = ancho y alto de la pared; COLOR = acento, desnivel de la vereda;
// CUSTOM0 = semilla, estilo / 32 (mas 16 si da a la calle con local), semilla 2, tono.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/vidriera.gdshaderinc"
#ifdef LITE
const int PASOS = 7;
#else
const int PASOS = 12;
#endif
#include "res://shaders/vela.gdshaderinc"
#ifndef ANIME
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
uniform sampler2D greeble_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#ifndef FAR
uniform sampler2D fachada_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;      // fachadas reales redibujadas (tools/shibuya/fachadas.py): RGB muro, A vidrio
varying vec2 fu;
#endif
varying vec2 pm;
varying flat vec4 seed;
varying flat vec4 acc;
varying flat vec2 dims;
varying vec3 vdir;
varying vec3 wpos;
// Azar entero: da lo mismo en cualquier placa y en tools/shibuya/relieves.py, que con esto sabe donde quedo cada ventana.
uniform float relieve = 0.0;      // hasta cuantos metros hay balcones, toldos y aires de verdad (src/world/relieves.gd); en 0 se pintan
float uh(ivec4 k) { uvec4 u = uvec4(k + 1000); uint h = u.x * 374761393u + u.y * 668265263u + u.z * 2246822519u + u.w * 3266489917u; h = (h ^ (h >> 13u)) * 1274126177u; h ^= h >> 16u; h = (h ^ (h >> 11u)) * 2654435761u; return float((h ^ (h >> 15u)) & 65535u) / 65536.0; }
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
#ifdef ANIME
#include "res://shaders/fachada_pintada.gdshaderinc"
#endif
float ln(float x, float at, float hw) { float w = fwidth(x) + 0.002; return smoothstep(hw + w, hw - w, abs(x - at)); }
void vertex() {
#ifndef FAR
	fu = CUSTOM1.xy;
#endif
	seed = CUSTOM0; acc = COLOR; dims = UV2; pm = UV;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL); vec3 tg = normalize(vec3(n.z, 0.0, -n.x) + vec3(1e-5, 0.0, 0.0));
	vec3 v = wpos - CAMERA_POSITION_WORLD;
	vdir = vec3(dot(v, tg), v.y, -dot(v, n));
}
vec3 tile_wall(float k, float t) {      // paleta de Tokio: azulejo beige, blanco, gris, ladrillo, oliva, carbon
	return k < 0.13 ? vec3(0.50, 0.43, 0.34) : (k < 0.38 ? vec3(0.62, 0.635, 0.65) : (k < 0.56 ? vec3(0.33, 0.355, 0.39) : (k < 0.70 ? vec3(0.33, 0.175, 0.125) : (k < 0.80 ? vec3(0.40, 0.42, 0.36) * (0.8 + 0.2 * t) : (k < 0.90 ? vec3(0.13, 0.14, 0.165) : vec3(0.23, 0.30, 0.34))))));
}
#ifdef CUT
uniform mat4 cut_inv; uniform vec3 cut_lo; uniform vec3 cut_hi;      // hueco del departamento en el que se esta
#endif
void fragment() {
#ifdef CUT
	vec3 cq = (cut_inv * vec4(wpos, 1.0)).xyz;
	if (all(greaterThan(cq, cut_lo)) && all(lessThan(cq, cut_hi))) { discard; }
#endif
#ifndef FAR
	// De la foto real quedan el color del muro y cuanto vidrio tiene cada paño; las ventanas se dibujan nitidas (la foto aerea tiene muy pocos puntos por metro y sale borrosa)
	const vec4 fo = vec4(0.0); const bool hayfo = false; bool foto = fu.x > 0.0; vec2 pdx = dFdx(pm); vec2 pdy = dFdy(pm); vec2 fk = (dFdx(fu) * pdx + dFdy(fu) * pdy) / max(pdx * pdx + pdy * pdy, vec2(1e-9));
#else
	const vec4 fo = vec4(0.0); const bool hayfo = false; const bool foto = false;
#endif
	int code = int(seed.y * 32.0 + 0.5); bool shopw = code >= 16; int st = code >= 16 ? code - 16 : code;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#if defined(FAR) || defined(ANIME)
	vec3 con = vec3(0.46);
#else
	vec3 con = mix(vec3(0.46), vec3(dot(texture(concrete_tex, pm * 0.17).rgb, vec3(0.33))), 0.34);
#endif
	vec3 alb; vec3 emi = vec3(0.0); float rough = 0.8; float metal = 0.0; float sp = 0.35;
	float low = pm.y - (acc.a * 16.0 - 8.0);                 // alto sobre la vereda
	if (st == 7 && abs(wn.y) > 0.35) {                       // azotea
		vec3 g = texture(greeble_tex, wpos.xz * 0.045).rgb; float n = texture(noise_tex, wpos.xz * 0.03).r;
		alb = (seed.w < 0.3 ? vec3(0.13, 0.19, 0.16) : (seed.w < 0.65 ? vec3(0.20) : vec3(0.27, 0.26, 0.245))) * con * 1.25 * (0.65 + 0.6 * n) * (0.8 + 0.3 * g.r); rough = mix(0.9, 0.3, wetness * step(g.g, 0.5));
	} else if (st == 12) {                                   // tejado
		float r = fract(pm.y * 2.6); float c = fract(pm.x * 3.4 + 0.5 * step(1.0, mod(pm.y * 2.6, 2.0)));
		float tj = fract(seed.x * 9.7 + seed.z * 4.3); float chapa = step(0.78, fract(seed.z * 7.9 + seed.x * 2.3)) * step(0.2, wn.y);      // una de cada cinco es de chapa con junta parada
		if (chapa > 0.5) { r = 1.0; c = mix(smoothstep(0.0, 0.06, abs(fract(pm.x * 2.2) - 0.5)), 0.9, clamp(fwidth(pm.x) * 6.0, 0.0, 1.0)); }
		alb = (tj < 0.30 ? vec3(0.10, 0.11, 0.13) : (tj < 0.46 ? vec3(0.17, 0.17, 0.175) : (tj < 0.62 ? vec3(0.16, 0.10, 0.08) : (tj < 0.76 ? vec3(0.09, 0.13, 0.12) : (tj < 0.88 ? vec3(0.13, 0.095, 0.07) : vec3(0.20, 0.215, 0.23)))))) * (0.55 + 0.6 * r) * (0.8 + 0.3 * smoothstep(0.0, 0.2, c)) * (0.7 + 0.5 * texture(noise_tex, wpos.xz * 0.05).r); rough = 0.55;
#if defined(ANIME) && !defined(FAR)
		alb = pintar(tj < 0.30 ? vec3(0.10, 0.14, 0.24) : (tj < 0.46 ? vec3(0.17, 0.18, 0.22) : (tj < 0.62 ? vec3(0.34, 0.13, 0.08) : (tj < 0.76 ? vec3(0.08, 0.20, 0.18) : (tj < 0.88 ? vec3(0.21, 0.13, 0.09) : vec3(0.27, 0.32, 0.38))))), chapa > 0.5 ? 0.5 : texture(pint_pared, pm * 0.42).a, 1.1) * (0.72 + 0.28 * c);
#endif
		if (wn.y < -0.2) { alb = vec3(0.30, 0.185, 0.105) * (0.62 + 0.5 * smoothstep(0.10, 0.16, abs(fract((pm.x + pm.y) * 1.3) - 0.5))); rough = 0.85; }      // por debajo del alero: tablas y tirantes
	} else if (st == 10) {                                   // equipos de azotea
		vec2 q = fract(pm / vec2(0.8, 0.9)); float fan = smoothstep(0.36, 0.33, length(q - 0.5)); float gr = step(0.5, fract(pm.y * 14.0));
		alb = mix(vec3(0.46, 0.46, 0.44), vec3(0.05) + 0.12 * gr, fan * step(abs(wn.y), 0.4)) * (0.65 + 0.5 * texture(noise_tex, pm * 0.2 + seed.x).r); rough = 0.6; metal = 0.2;
	} else if (st == 11) {                                   // viaductos y puentes
		float n = texture(noise_tex, wpos.xz * 0.05 + wpos.y * 0.03).r; alb = con * 0.40 * (0.6 + 0.6 * n) * (wn.y > 0.6 ? vec3(0.6, 0.58, 0.55) : vec3(0.95, 0.98, 1.0)); rough = 0.85;
		alb *= mix(1.0, 0.62, smoothstep(0.45, 0.8, texture(noise_tex, vec2(pm.x * 0.12, pm.y * 0.02)).b));
	} else if (st == 15) {                                   // techo de paja: capas gruesas y borde cortado a mano
		float n = texture(noise_tex, vec2(dot(wpos.xz, vec2(0.9, 0.43)) * 0.35, wpos.y * 0.09)).r; float ca = fract(wpos.y / 0.62 + n * 0.25); alb = mix(vec3(0.20, 0.145, 0.085), vec3(0.42, 0.32, 0.19), n) * (0.70 + 0.42 * smoothstep(0.0, 0.5, ca)); alb = mix(alb, vec3(0.13, 0.20, 0.07), 0.45 * smoothstep(0.60, 0.74, texture(noise_tex, wpos.xz * 0.11).g)); if (wn.y < 0.0) { alb *= 0.55; } rough = 0.95;
#if !defined(ANIME) && !defined(FAR)
		// Fibras siguiendo la caída del techo y sombra bajo cada hilera.
		vec2 eje = vec2(wn.z, -wn.x);
		float ancho = dot(wpos.xz, eje / max(length(eje), 0.01));
		float fibra = texture(noise_tex, vec2(ancho * 1.8, wpos.y * 0.09)).g;
		alb *= (0.55 + fibra * 0.90) * (0.65 + 0.35 * smoothstep(0.0, 0.2, ca));
#endif
	} else if (st == 13 || st == 14) {                       // casa de madera con reja (machiya) y deposito blanco (kura)
		float k = seed.w; float pb = step(low, 2.85); float bw = dims.x / max(floor(dims.x / 1.82 + 0.5), 1.0); float bx = pm.x / bw; float bi = floor(bx); float fx = fract(bx); float mpp = max(fwidth(pm.x), 0.001); float lejos = clamp(mpp * 14.0 - 0.35, 0.0, 1.0);
		float piso = max(floor((low - 2.85) / 2.75), 0.0) * (1.0 - pb); float tope = dims.y + low - pm.y; float hh = h3(vec3(bi, pb + piso * 1.7, seed.x * 91.0)); float hay = pb > 0.5 ? 1.0 : step(2.85 + piso * 2.75 + 2.2, tope); vec3 wood = k < 0.45 ? vec3(0.165, 0.088, 0.052) : (k < 0.78 ? vec3(0.27, 0.155, 0.085) : vec3(0.095, 0.070, 0.062)); vec3 yeso = k < 0.5 ? vec3(0.66, 0.60, 0.47) : vec3(0.76, 0.755, 0.72); float y = pb > 0.5 ? low : low - 2.85 - piso * 2.75; float on = step(0.42, hh); vec3 luz = vec3(1.0, 0.66, 0.34);
#if !defined(ANIME) && !defined(FAR)
		if (st == 13) {
			// Veta longitudinal en los postes y marcas de agua en el revoque.
			float veta = texture(noise_tex, pm * vec2(1.7, 0.045) + seed.z).g;
			float anillo = sin(pm.x * 105.0 + 9.0 * veta + seed.x * 13.0);
			float veta_fina = anillo * (1.0 - smoothstep(0.012, 0.032, mpp));
			wood *= vec3(1.12, 0.95, 0.82) * mix(0.96, 0.40 + 1.12 * veta + 0.12 * veta_fina, 1.0 - lejos);
			yeso *= 0.84 + 0.21 * texture(noise_tex, pm * 0.34).b;
		}
#endif
		float poste = max(ln(fx * bw, 0.0, 0.07), ln(fx * bw, bw, 0.07)); float viga = max(pb > 0.5 ? 0.0 : ln(y, 0.0, 0.10), ln(pm.y, dims.y - 0.12, 0.12));
		if (dims.x < 1.7) { alb = mix(st == 14 ? vec3(0.80, 0.79, 0.76) : yeso, wood, poste * float(st == 13)); }
		else if (st == 14) {
			alb = vec3(0.82, 0.81, 0.78) * (0.92 + 0.12 * texture(noise_tex, pm * 0.06 + seed.x).r); vec2 d2 = vec2(pm.x + low, pm.x - low) / 0.62; vec2 fd = abs(fract(d2) - 0.5); float re = smoothstep(0.38, 0.42, max(fd.x, fd.y)); vec3 nam = mix(vec3(0.13, 0.14, 0.17), vec3(0.80, 0.79, 0.77), mix(re, 0.32, lejos)); alb = mix(alb, nam, step(low, 1.75) * step(0.0, low));
			float vw = step(abs(fx - 0.5) * bw, 0.55) * step(abs(y - 1.35), 0.62) * (1.0 - pb) * step(0.45, hh); float vm = step(abs(fx - 0.5) * bw, 0.40) * step(abs(y - 1.35), 0.47) * (1.0 - pb) * step(0.45, hh); alb = mix(alb, vec3(0.10, 0.10, 0.12), vw); alb = mix(alb, mix(vec3(0.20, 0.17, 0.14), luz * 0.35, night), vm); emi += luz * vm * night * 0.9 * step(0.62, hh); alb = mix(alb, vec3(0.62, 0.61, 0.60), viga * 0.5);
		} else if (shopw && low < 3.35) {      // negocio: frente abierto con cortina corta de tela
			float nx = fract(fx * 3.0); float nor = step(2.05, low) * step(low, 2.72) * step(0.045, nx); vec3 tela = hh < 0.34 ? vec3(0.055, 0.085, 0.25) : (hh < 0.67 ? vec3(0.42, 0.055, 0.045) : vec3(0.62, 0.57, 0.44)); float dib = smoothstep(0.17, 0.14, length(vec2((nx - 0.5) * bw / 3.0, low - 2.38)));
			vec3 ad = mix(vec3(0.40, 0.26, 0.15), vec3(0.62, 0.45, 0.27), step(0.5, fract(low * 1.7 + hh))) * (0.55 + 0.45 * step(0.12, fract(low * 1.7 + hh))); alb = mix(ad, wood * 0.8, step(low, 0.42)); emi += ad * luz * (0.10 + 1.15 * night) * step(0.42, low); alb = mix(alb, mix(tela, vec3(0.80, 0.77, 0.68), dib), nor); emi = mix(emi, mix(tela, vec3(0.8), dib) * luz * night * 0.7, nor); float ma = max(poste, max(step(2.72, low), 0.0)); alb = mix(alb, wood, ma); emi *= 1.0 - ma;
		} else {
			float ven = pb > 0.5 ? step(0.30, hh) * step(0.55, y) * step(y, 2.35) : hay * step(dims.y > 7.6 ? 0.12 : 0.34, hh) * step(0.75, y) * step(y, 1.95); float pue = pb * step(hh, 0.16) * step(y, 2.2); float mar = step(0.10, fx) * step(fx, 0.90);
			float bar = mix(smoothstep(0.20, 0.32, abs(fract(pm.x / 0.13) - 0.5)), 0.55, lejos); vec3 pan = mix(wood, yeso, step(0.5, fract(hh * 5.3))); alb = pb > 0.5 ? mix(pan, wood * 0.9, step(y, 0.55)) : yeso; alb *= 0.92 + 0.14 * texture(noise_tex, pm * vec2(0.5, 0.07) + seed.x).r;
			vec3 vid = mix(vec3(0.70, 0.66, 0.56) * 0.55, luz, night * on * 0.6); alb = mix(alb, mix(vid, wood * 0.75, bar), ven * mar); emi += luz * ven * mar * (1.0 - bar) * on * night * 0.85;
			vec2 sh = abs(fract(vec2(fx * 4.0, y * 3.0)) - 0.5); float pap = step(max(sh.x, sh.y), 0.44); alb = mix(alb, mix(wood, vec3(0.74, 0.70, 0.60), pap), pue * mar); emi += luz * pap * pue * mar * night * 0.6; alb = mix(alb, wood, max(poste, viga));
			if (pb < 0.5 && hay > 0.5) { float hor = ln(y, 0.70, 0.05) + ln(y, 2.0, 0.05); alb = mix(alb, wood, clamp(hor, 0.0, 1.0)); }
		}
#ifndef ANIME
		if (st == 13) {
			float sombra = 1.0 - smoothstep(0.0, 0.22, min(fx, 1.0 - fx) * bw);
			alb *= 1.0 - 0.34 * sombra * (1.0 - poste) * (1.0 - lejos);
			alb *= 0.59 + 0.41 * smoothstep(0.0, 0.54, min(low, 2.76 - y));
		}
#endif
		alb *= 0.80 + 0.20 * smoothstep(0.0, 2.5, low); rough = 0.85; sp = 0.2;
#ifdef ANIME
#ifndef FAR
		alb = pintar(alb, texture(pint_pared, pm * 0.33).a, 0.22);
#endif
#endif
	} else {
		float k = seed.w; vec3 wall; vec2 cs = vec2(2.6, 3.6); vec2 lo = vec2(0.14, 0.26); vec2 hi = vec2(0.86, 0.82); float litp = 0.42; float cur = 0.0; float tile = 0.0; int casa = -1; int mat_c = 0; float nada = 0.0; float puerta = 0.0; float balcon = 0.0; float corre = 0.0; int tipo = -1; ivec2 is = ivec2(seed.xz * 255.0 + 0.5); float pint3 = relieve > 1.0 ? smoothstep(relieve - 9.0, relieve - 2.0, length(vdir)) : 1.0;
		if (st == 0) { wall = k < 0.5 ? vec3(0.06, 0.07, 0.085) : (k < 0.8 ? vec3(0.22, 0.24, 0.26) : vec3(0.42, 0.43, 0.43)); cs = vec2(1.5, 3.9); lo = vec2(0.04, 0.16); hi = vec2(0.96, 0.94); litp = 0.46; cur = 1.0; }
		else if (st == 1) { wall = tile_wall(k, seed.z); cs = vec2(3.0, 3.7); lo = vec2(0.0, 0.30); hi = vec2(1.0, 0.82); litp = 0.50; cur = 0.5; tile = 1.0; }
		else if (st == 2) { wall = tile_wall(fract(k * 3.7), seed.z); cs = vec2(max(dims.x, 1.0), 3.3); lo = vec2(0.09, 0.22); hi = vec2(0.91, 0.84); litp = 0.70; tile = 1.0; if (dims.x > 7.5) { cs.x = 3.4; lo.x = 0.06; hi.x = 0.94; } }
		else if (st == 3) { wall = tile_wall(k * 0.72, seed.z); cs = vec2(3.3, 2.95); lo = vec2(0.12, 0.10); hi = vec2(0.88, 0.80); litp = 0.46; tile = 1.0; }
		else if (st == 4) { wall = k < 0.35 ? vec3(0.55, 0.56, 0.57) : (k < 0.7 ? vec3(0.42, 0.44, 0.47) : vec3(0.27, 0.28, 0.31)); cs = vec2(3.2, 3.6); lo = vec2(0.24, 0.32); hi = vec2(0.76, 0.76); litp = 0.42; }
		else if (st == 5) { wall = k < 0.5 ? vec3(0.62, 0.61, 0.59) : vec3(0.36, 0.33, 0.31); cs = vec2(5.4, 5.2); lo = vec2(0.10, 0.18); hi = vec2(0.90, 0.80); litp = 0.60; tile = 1.0; }
		else if (st == 8) {      // casa: doce tipos de frente, con el color, el material y las ventanas de cada una
			float cb = fract(seed.x * 7.1 + seed.z * 17.9); float cd = fract(seed.z * 31.3 + seed.x * 3.7); casa = int(uh(ivec4(is, 1, 5)) * 12.0); float alta = step(2.9, pm.y);
			vec3 claro = cb < 0.16 ? vec3(0.66, 0.65, 0.62) : (cb < 0.30 ? vec3(0.64, 0.56, 0.42) : (cb < 0.42 ? vec3(0.50, 0.57, 0.62) : (cb < 0.54 ? vec3(0.64, 0.49, 0.40) : (cb < 0.66 ? vec3(0.50, 0.56, 0.44) : (cb < 0.78 ? vec3(0.62, 0.61, 0.49) : (cb < 0.90 ? vec3(0.44, 0.43, 0.41) : vec3(0.60, 0.50, 0.50)))))));
			vec3 fuerte = cd < 0.14 ? vec3(0.13, 0.14, 0.17) : (cd < 0.28 ? vec3(0.27, 0.165, 0.10) : (cd < 0.40 ? vec3(0.14, 0.22, 0.35) : (cd < 0.52 ? vec3(0.44, 0.20, 0.13) : (cd < 0.64 ? vec3(0.22, 0.33, 0.24) : (cd < 0.75 ? vec3(0.36, 0.37, 0.39) : (cd < 0.88 ? vec3(0.50, 0.38, 0.19) : vec3(0.15, 0.31, 0.32)))))));
			if (casa == 0) { float fr = step(abs(pm.x / dims.x - (cb < 0.5 ? 0.22 : 0.78)), 0.22) * step(3.5, dims.x); wall = mix(claro, fuerte, fr); mat_c = cd < 0.5 && fr > 0.5 ? 2 : 0; }
			else if (casa == 1) { wall = claro; }
			else if (casa == 2) { wall = mix(cd < 0.5 ? vec3(0.24, 0.15, 0.095) : vec3(0.12, 0.10, 0.095), claro, alta); mat_c = alta < 0.5 ? 2 : 0; }
			else if (casa == 3) { wall = fuerte * 1.15; mat_c = 1; }
			else if (casa == 4) { wall = mix(cd < 0.5 ? vec3(0.40, 0.23, 0.17) : vec3(0.42, 0.38, 0.33), claro, alta); tile = 1.0 - alta; }
			else if (casa == 5) { wall = mix(claro * 0.86, mix(fuerte, vec3(0.42, 0.45, 0.46), 0.45), alta); mat_c = alta > 0.5 ? 3 : 1; }
			else if (casa == 6) {      // madera vieja: postes y vigas a la vista sobre revoque de tierra
				vec3 mad = cd < 0.5 ? vec3(0.17, 0.105, 0.07) : vec3(0.10, 0.085, 0.075); float px = abs(fract(pm.x / 1.82 + 0.5) - 0.5) * 1.82; float py = min(abs(pm.y - 2.85), min(abs(pm.y - 5.75), abs(pm.y - 0.95))); float pw8 = fwidth(pm.x) + fwidth(pm.y);
				wall = mix(cb < 0.5 ? vec3(0.66, 0.61, 0.50) : vec3(0.58, 0.47, 0.32), mad, max(smoothstep(0.07 + pw8, 0.06, px), smoothstep(0.08 + pw8, 0.07, py))); if (pm.y < 0.95) { wall = mad * 1.15; mat_c = 2; }
			}
			else if (casa == 7) { wall = mix(fuerte * 1.1, claro, alta); wall = mix(wall, vec3(0.66), smoothstep(0.17, 0.15, abs(pm.y - 2.90))); }      // dos colores con faja blanca
			else if (casa == 8) { wall = cd < 0.5 ? vec3(0.085, 0.09, 0.10) : vec3(0.68, 0.68, 0.67); wall = mix(wall, vec3(0.34, 0.20, 0.11), step(pm.x, dims.x * 0.30) * step(4.0, dims.x) * step(cb, 0.6)); mat_c = step(pm.x, dims.x * 0.30) * step(4.0, dims.x) * step(cb, 0.6) > 0.5 ? 1 : 0; }      // cubo moderno con un paño de listones
			else if (casa == 9) { wall = cb < 0.5 ? vec3(0.48, 0.43, 0.35) : vec3(0.42, 0.44, 0.40); mat_c = pm.y < 2.6 ? 0 : 3; }      // mortero viejo abajo, chapa arriba
			else if (casa == 10) { wall = cd < 0.25 ? vec3(0.44, 0.60, 0.66) : (cd < 0.5 ? vec3(0.66, 0.46, 0.45) : (cd < 0.75 ? vec3(0.46, 0.61, 0.50) : vec3(0.67, 0.56, 0.32))); mat_c = 1; float bl = step(min(pm.x, dims.x - pm.x), 0.14); wall = mix(wall, vec3(0.70), bl); }      // pastel de tablas con esquineros blancos
			else {      // hormigon visto: paños con sus agujeros
				vec2 hp8 = fract(pm / vec2(1.8, 0.9)); float cer8 = 1.0 - smoothstep(0.015, 0.05, fwidth(pm.x)); wall = vec3(0.47, 0.47, 0.46) * (1.0 - 0.25 * cer8 * max(step(hp8.x, 0.008), step(hp8.y, 0.016))); vec2 ag = (abs(fract(pm / vec2(0.9, 0.9)) - 0.5) - vec2(0.0)) * 0.9; wall *= 1.0 - 0.5 * cer8 * step(length(ag), 0.022);
			}
			cs = vec2(2.3 + 1.3 * uh(ivec4(is, 2, 5)), 2.9); lo = vec2(0.26, 0.34); hi = vec2(0.74, 0.76); litp = 0.48;
		}
		else if (st == 9) { wall = k < 0.5 ? vec3(0.50, 0.42, 0.35) : vec3(0.56, 0.55, 0.53); cs = vec2(2.4, 3.1); lo = vec2(0.20, 0.30); hi = vec2(0.80, 0.80); litp = 0.55; tile = 1.0; }
		else { wall = k < 0.5 ? vec3(0.44, 0.43, 0.41) : vec3(0.34, 0.35, 0.36); cs = vec2(4.6, 3.6); lo = vec2(0.42, 0.44); hi = vec2(0.58, 0.72); litp = 0.35; }
		if (st == 2 && dims.x > 7.5 || st == 3 || st == 4 || st == 9) { float va = fract(seed.x * 5.9 + seed.z * 11.3); cs.x *= 0.82 + 0.46 * va; if (st == 4) { float vb = fract(seed.z * 19.1 + seed.x * 2.9); lo = vb < 0.3 ? vec2(0.08, 0.34) : (vb < 0.55 ? vec2(0.34, 0.20) : lo); hi = vb < 0.3 ? vec2(0.92, 0.74) : (vb < 0.55 ? vec2(0.66, 0.84) : hi); } }
		float top = shopw ? 4.35 : 0.0;
		bool shop = shopw && low < top; bool real = hayfo && !shop;
		if (real) { cs = vec2(3.0, 3.5); lo = vec2(0.0); hi = vec2(1.0); tile = 0.0; if (st == 3) { cur = 0.0; } }
		vec2 q = vec2(pm.x, shop ? low : pm.y);
		if (shop) { cs = vec2(3.4, 4.35); lo = vec2(0.035, 0.05); hi = vec2(0.965, 0.66); }
		cs.x = dims.x / max(floor(dims.x / cs.x + 0.5), 1.0);
		vec2 g = q / cs; vec2 id = floor(g); vec2 f = fract(g); vec2 fw = fwidth(g);
#ifndef FAR
		if (foto && !shop) {
			vec2 ce = clamp((id + 0.5) * cs, vec2(min(1.0, dims.x * 0.5), 1.0), max(dims - 1.0, vec2(dims.x * 0.5, 1.0))); vec2 te = abs(fk) * cs * vec2(textureSize(fachada_tex, 0));
			vec4 mu = textureLod(fachada_tex, fu + (ce - pm) * fk, clamp(log2(max(max(te.x, te.y), 1.0)), 0.0, 5.0));
#ifdef ANIME
			wall = mu.rgb * 0.95 / max(con.r * 0.72, 0.01);
#else
			wall = mu.rgb * 2.08;      // la foto se saco con bruma y a la sombra
#endif
			tile *= 0.6;
			if (mu.a < 0.10) { nada = 1.0; } else if (st != 3) {
				lo = mu.a < 0.30 ? vec2(0.27, 0.33) : (mu.a < 0.56 ? vec2(0.10, 0.27) : vec2(0.025, 0.16)); hi = mu.a < 0.30 ? vec2(0.73, 0.78) : (mu.a < 0.56 ? vec2(0.90, 0.83) : vec2(0.975, 0.95));
			}
		}
#endif
		if (casa >= 0 && !shop) {      // cada paño de la casa lleva lo suyo: puerta, ventanal con balcon, corrediza, ventanita o nada
			ivec2 ci = ivec2(id); float ch = uh(ivec4(ci, is)); float pared = uh(ivec4(ci.y, is.y, int(dims.x * 2.0), 77));      // lo mismo que celda() en tools/shibuya/relieves.py
			balcon = step(0.5, id.y) * step(id.y, 2.5) * step(casa == 3 || casa == 2 || casa == 8 ? 0.72 : 0.45, pared) * step(4.2, dims.x) * step(pm.y - f.y * cs.y + 3.0, dims.y); corre = 1.0;
			tipo = balcon > 0.5 ? 1 : (ch < 0.13 ? 0 : (ch < 0.27 ? (ci.y == 0 ? 2 : 3) : (ch < 0.37 ? 4 : (ch < 0.48 ? 5 : (ch < 0.56 ? 6 : (ch < 0.64 ? 7 : (ch > 0.86 && ci.y == 0 ? 8 : 9)))))));
			if (casa == 8 && (tipo == 9 || tipo == 6)) { tipo = ch < 0.74 ? 4 : 7; }
			vec2 wz = vec2(1.65, 1.10); float y0 = 0.90;
			if (tipo == 1) { wz = vec2(1.95, 2.00); y0 = 0.08; } else if (tipo == 0) { nada = 1.0; } else if (tipo == 2) { puerta = 1.0; nada = 1.0; }
			else if (tipo == 3) { wz = vec2(0.62, 0.55); y0 = 1.45; corre = 0.0; } else if (tipo == 4) { wz = vec2(0.42, 1.70); y0 = 0.55; corre = 0.0; } else if (tipo == 5) { wz = vec2(1.15, 1.15); }
			else if (tipo == 6) { wz = vec2(1.50, 1.15); y0 = 0.85; } else if (tipo == 7) { wz = vec2(1.70, 0.42); y0 = 1.75; corre = 0.0; } else if (tipo == 8) { wz = vec2(1.85, 1.95); y0 = 0.12; }
			wz.x = min(wz.x, cs.x - 0.35); lo = vec2(0.5 - wz.x / cs.x * 0.5, y0 / cs.y); hi = lo + wz / cs;
		}
		vec2 e = smoothstep(lo - fw, lo + fw, f) * smoothstep(hi + fw, hi - fw, f);
		if (hi.x > 0.995) { e.x = 1.0; }
		float win = e.x * e.y; float h = h3(vec3(id, seed.x * 91.0)); float h2 = h3(vec3(id.yx + 7.0, seed.z * 53.0));
		float far = clamp(max(fw.x, fw.y) * 1.8 - 0.60, 0.0, 1.0);
		float blank = 0.0;
		if (!shop) {
			if (foto) { blank = 0.0; }
			else if (st == 5) { blank = step(0.42, h3(vec3(floor(id.y / 2.0), 3.0, seed.x * 13.0))) * step(h3(vec3(id.x, 1.0, seed.x)), 0.86); }
			else if (st == 7) { blank = step(0.42, h3(vec3(id.x, seed.x * 31.0, 2.0))); }
			else if (st == 2 && dims.x < 7.5) { blank = 0.0; }
			else { blank = step(0.90, uh(ivec4(int(floor(id.x / 2.0)), is, 31))) * step(float(st), 4.5); }
			blank = max(max(blank, nada), step(dims.y - 1.1, pm.y));
			if (dims.x < 1.3) { blank = 1.0; }
			win *= 1.0 - blank;
			if (real) { blank = 0.0; float wa = clamp(0.95 * max(fwidth(pm.x), fwidth(pm.y)), 0.28, 0.5); win = smoothstep(0.5 - wa, 0.5 + wa, fo.a); }
		}
		bool shut = shop && h2 > 0.80;                       // persiana baja: el local esta cerrado
		float lit = shop ? float(!shut) : step(1.0 - litp * (0.65 + 0.7 * seed.z), cur > 0.4 ? mix(h, h3(vec3(id.y, 3.0, seed.w * 77.0)), 0.5) : h);
		float hogar = st == 3 || st == 8 ? 1.0 : 0.0; if (!shop) { lit *= despierto(h3(vec3(id.yx + 3.0, seed.z * 71.0 + 1.0)), hogar); }
		vec3 warm = h2 < 0.42 ? vec3(1.0, 0.74, 0.46) : (h2 < 0.88 ? vec3(0.84, 0.94, 1.0) : mix(acc.rgb, vec3(1.0), 0.25));
		if (st == 3 || st == 8) { warm = h2 < 0.72 ? vec3(1.0, 0.76, 0.50) : vec3(0.90, 0.96, 1.0); }
		vec2 rub = vec2(uh(ivec4(int(floor(id.x / 2.0)), is, 53)), h3(vec3(id.x, seed.z * 29.0, 3.0))); float mpp = max(fwidth(pm.x), fwidth(pm.y));
		float near_lamp = 1.0 - smoothstep(0.03, 0.11, max(fw.x, fw.y));      // de lejos los tubos del cielorraso titilan: se funden en el brillo medio
#ifndef FAR
		// Cada dos paños hay un local: el rayo entra por el vidrio y choca contra lo que hay adentro
		vec3 local_ = vec3(0.0); float su = 0.0;
		if (shop) {
			float es = SALA.x / (2.0 * cs.x); float par = mod(id.x, 2.0); float solo = step(par, 0.5) * step(floor(dims.x / cs.x + 0.5) - 1.5, id.x); su = (par + f.x) * cs.x;
			if (h2 <= 0.80) { vec3 dv = normalize(vdir + vec3(1e-5)); local_ = vitrina(vec3(su * es, f.y * cs.y, 0.0), dv * vec3(es, 1.0, 1.0), vec2(0.0, solo > 0.5 ? SALA.x * 0.5 : SALA.x), rub.x, mpp, mpp > 0.045 ? 5 : PASOS); }
		}
#endif
#if defined(ANIME) && !defined(FAR)
		vec3 room = shop ? local_ : cuarto_pintado((f - lo) / (hi - lo), acc.rgb, h, h2, id, (hi - lo) * cs, tipo);
#elif defined(FAR)
		vec3 room = shop ? shop_mean(rub.x, f.y * 1.4) : mix(vec3(0.46, 0.42, 0.38), vec3(0.36, 0.40, 0.44), h2) * (0.45 + 0.75 * f.y);
#elif defined(LITE)
		vec3 room = mix(vec3(0.46, 0.42, 0.38), vec3(0.36, 0.40, 0.44), h2) * (0.45 + 0.75 * f.y);
		if (shop) { room = local_; }
#else
		vec3 d = normalize(vdir + vec3(1e-5)); vec3 rm = vec3(cs, shop ? 3.0 : 4.4); vec3 o = vec3(f * cs, 0.0); vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
		vec3 tt = (step(vec3(0.0), d) * rm - o) * inv; bool hy = tt.y <= tt.x && tt.y <= tt.z; bool hz = !hy && tt.z <= tt.x; float tm = hy ? tt.y : (hz ? tt.z : tt.x); vec3 hp = o + d * tm;
		vec3 room = mix(vec3(0.56, 0.52, 0.47), vec3(0.42, 0.47, 0.52), h2);
		if (hy) { room *= d.y > 0.0 ? 1.1 : 0.45; if (d.y > 0.0) { room += vec3(1.5) * near_lamp * step(abs(fract(hp.x * 0.5) - 0.5), 0.09) * step(abs(fract(hp.z * 0.45) - 0.5), 0.40); } }
		else {
			vec2 wu = vec2(hz ? hp.x : hp.z + 7.0, hp.y);
			if (!shop) { vec2 mu = floor(wu * vec2(1.8, 2.4)); float fh = h3(vec3(mu.x, h * 57.0, h2 * 9.0)); room *= mix(1.0, 0.22 + 0.45 * fh, step(hp.y, 0.7 + 1.3 * fh)); room += acc.rgb * 0.5 * step(0.94, fh) * step(abs(hp.y - 1.6), 0.4); }
		}
		room *= 0.35 + 0.85 * smoothstep(0.0, rm.y, hp.y); if (shop) { room = local_; }
#endif
		float cort = (!shop && !real && st != 0) ? step(0.52, h2) * step(1.0 - fract(h2 * 7.0) * 0.85, (f.y - lo.y) / (hi.y - lo.y)) : 0.0;     // cortina o persiana americana
		room = mix(room, vec3(0.62, 0.58, 0.50) * (0.75 + 0.25 * step(0.35, fract(pm.y * 8.0))), cort);
		float som = 0.0;
#ifndef FAR
		// Alguien detras de la cortina: en pocas ventanas y de a ratos. Pasa de un lado al otro, se queda y se va.
		if (hogar * lit * night > 0.4 && !real && !foto && far < 0.6) {
			float hs = h3(vec3(id + 5.0, seed.w * 43.0)); float ts = TIME * 0.045 + hs * 57.0; float turno = fract(ts); float hay = step(0.80, hs) * smoothstep(0.08, 0.14, turno) * smoothstep(0.62, 0.55, turno);
			if (step(0.80, hs) > 0.5) { cort = 1.0; room = vec3(0.62, 0.58, 0.50) * (0.90 + 0.10 * sin(f.x * cs.x * 34.0 + hs * 9.0)); }
			if (hay > 0.0) {
				float anda = smoothstep(0.08, 0.26, turno) - smoothstep(0.46, 0.62, turno) * step(0.5, fract(ts * 0.37 + hs)); vec2 q = vec2((f.x - mix(lo.x - 0.05, 0.30 + 0.40 * fract(hs * 31.0), anda)) * cs.x, f.y * cs.y - 0.16);
				float alto = 1.50 + 0.18 * fract(hs * 17.0); q.x += 0.02 * sin(TIME * 0.9 + hs * 20.0); vec2 cab = (q - vec2(0.0, alto)) / vec2(0.105, 0.135); float ho = 0.21 * smoothstep(alto - 0.10, alto - 0.34, q.y) + 0.045;
				som = hay * max(1.0 - smoothstep(0.80, 1.25, length(cab)), (1.0 - smoothstep(ho - 0.03, ho + 0.05, abs(q.x))) * step(q.y, alto - 0.08));
			}
		}
#endif
		vec3 inside = room * (shop ? mix(vec3(1.0), warm, 0.22) : warm) * lit * (1.0 - 0.62 * som);
#ifndef FAR
		// Luz estable por ambiente. La cortina difunde la luz de la lámpara.
		if (!shop) {
			vec2 delta = f - vec2(0.25 + 0.5 * h2, 0.64);
			float halo = 1.0 - smoothstep(0.0, 0.38, dot(delta, delta));
			float intensidad = mix(0.52 + 0.69 * halo, 0.82, cort);
			inside *= mix(vec3(1.0), intensidad * mix(vec3(1.0, 0.90, 0.77), vec3(0.83, 0.96, 1.14), h2), night);
		}
#endif
		// muro
		wall *= con * 0.72;
#ifdef ANIME
		if (!shop && !real && !foto && (st == 8 || st == 3 || st == 4 || st == 9 || st == 2)) {      // en los barrios las casas son crema, blancas y beige: solo quedan oscuras las de color fuerte
			float lu = dot(wall, vec3(0.3, 0.55, 0.15)); wall *= mix(1.12, 1.62, smoothstep(0.075, 0.19, lu)); wall = mix(wall, wall * vec3(1.05, 1.0, 0.90), 0.6);
		}
#endif
#ifdef FAR
		wall *= st == 0 ? 0.98 : 0.92; if (tile > 0.5) { rough = 0.5; }
#else
		if (tile > 0.5) { vec2 tq = q / vec2(0.30, 0.10); tq.x += 0.5 * step(1.0, mod(tq.y, 2.0)); vec2 tf = fract(tq); vec2 tw = fwidth(tq); float jn = max(1.0 - smoothstep(0.0, 0.10 + tw.x, min(tf.x, 1.0 - tf.x)), 1.0 - smoothstep(0.0, 0.14 + tw.y, min(tf.y, 1.0 - tf.y))); float fade = 1.0 - clamp(max(tw.x, tw.y) * 1.6, 0.0, 1.0); wall *= 1.0 - 0.24 * jn * fade; wall *= 1.0 + 0.07 * (h3(vec3(floor(tq), 2.0)) - 0.5) * fade; rough = 0.5; }
		if (mat_c > 0) {      // tablas acostadas, tablas paradas o chapa acanalada; de lejos se funden
			float u = mat_c == 1 ? q.y * 5.0 : (mat_c == 2 ? q.x * 5.5 : q.x * 9.0); float junta = mat_c == 3 ? 0.5 + 0.5 * sin(u * 6.283) : smoothstep(0.0, 0.16, fract(u)); wall *= mix(0.72 + 0.36 * junta, 1.0, clamp(fwidth(u) * 1.5, 0.0, 1.0));
			if (mat_c == 2) { wall *= 0.88 + 0.24 * h3(vec3(floor(u), seed.x * 9.0, 1.0)); }
		}
		#ifndef ANIME
		wall *= mix(1.0, 0.60, smoothstep(0.50, 0.82, texture(noise_tex, vec2(pm.x * 0.06, pm.y * 0.018) + seed.x).b) * (st == 0 ? 0.1 : 0.45));
#endif
		if (st == 7 && !real) {   // medianera: caños, bajadas y equipos
			float cx = fract(pm.x / 4.6 + seed.x); wall = mix(wall, vec3(0.30) * con, ln(cx * 4.6, 0.6, 0.05) + ln(cx * 4.6, 0.8, 0.035));
			vec2 aq = vec2(cx * 4.6 - 2.9, fract(pm.y / 3.6) * 3.6 - 1.2); float ac = step(abs(aq.x), 0.42) * step(abs(aq.y), 0.30) * step(0.45, h3(vec3(floor(pm.y / 3.6), floor(pm.x / 4.6 + seed.x), 8.0))) * step(3.0, low);
			wall = mix(wall, mix(vec3(0.34), vec3(0.09), smoothstep(0.25, 0.22, length(aq - vec2(0.1, 0.0)))), ac * (1.0 - smoothstep(0.05, 0.16, fwidth(pm.y))));
		}
#endif
		if (st == 3 && !real) {   // balcon con baranda, tabique y ropa tendida
			float bal = 1.0 - blank; float slab = smoothstep(0.05 + fw.y, 0.05 - fw.y, f.y); float bar = step(f.y, 0.36) * step(0.05, f.y);
			float solidb = step(0.5, seed.x); float rk = bar * bal * mix((step(0.78, fract(pm.x * 7.5)) + step(0.335, f.y)) * (1.0 - far) + 0.35 * far, 1.0, solidb); rk = clamp(rk, 0.0, 1.0) * (foto ? 1.0 : pint3);
			wall = mix(wall, vec3(0.60) * con, slab * bal); win *= 1.0 - slab * bal;
			vec3 rc = solidb > 0.5 ? wall * 1.12 : vec3(0.10); inside *= 1.0 - rk; room *= 1.0 - rk; win *= 1.0 - rk; wall = mix(wall, rc, rk);
			float div = step(0.965, f.x) * step(f.y, 0.75); wall = mix(wall, vec3(0.62), div * bal); win *= 1.0 - div;
#ifndef FAR
			vec2 cl = vec2(fract(f.x * 5.0), f.y); float hang = step(0.80, h3(vec3(id, 5.0))) * step(0.36, f.y) * step(f.y, 0.66) * step(0.2, cl.x) * step(cl.x, 0.8) * step(0.2, f.x) * step(f.x, 0.8) * (foto ? 1.0 : pint3);
			vec3 cc = vec3(h3(vec3(floor(f.x * 5.0), id)), h3(vec3(floor(f.x * 5.0), id.yx)), h3(vec3(id, floor(f.x * 5.0)))); wall = mix(wall, 0.25 + 0.5 * cc, hang * (1.0 - night) * (1.0 - far)); win *= 1.0 - hang * (1.0 - night) * (1.0 - far);
#endif
		}
		if (casa >= 0 && !shop && st == 8) {
			vec2 m = f * cs; float cx = abs(m.x - cs.x * 0.5); float dt8 = 1.0 - smoothstep(0.03, 0.12, max(fwidth(pm.x), fwidth(pm.y))); vec2 lm = lo * cs; vec2 hm = hi * cs; float ab = 1.0 - blank;
			float hoja = ln(m.x, cs.x * 0.5, 0.030) * corre * step(lm.y, m.y) * step(m.y, hm.y) * ab * dt8; win *= 1.0 - hoja; wall = mix(wall, vec3(0.30) * con, hoja);      // parante de la corrediza
			float tob = step(hm.x + 0.05, m.x) * step(m.x, min(hm.x + 0.58, cs.x - 0.06)) * step(lm.y - 0.04, m.y) * step(m.y, hm.y + 0.04) * ab * corre * (1.0 - balcon) * step(0.4, seed.z) * pint3;      // cajon del postigo
			wall = mix(wall, mix(wall, vec3(0.42, 0.41, 0.39) * con * 1.6, 0.75) * (0.80 + 0.28 * step(0.3, fract(m.y * 7.0)) * dt8), tob);
			if (puerta > 0.5) {
				vec3 pc = casa == 0 ? vec3(0.09, 0.09, 0.10) : (casa == 3 ? vec3(0.44, 0.40, 0.33) : (seed.z < 0.5 ? vec3(0.26, 0.145, 0.075) : vec3(0.13, 0.19, 0.22))); float ho = step(cx, 0.48) * step(m.y, 2.15); float ma = step(cx, 0.60) * step(m.y, 2.28) * (1.0 - ho);
				float vi = step(abs(m.x - cs.x * 0.5 + 0.20), 0.07) * step(abs(m.y - 1.25), 0.65); pc = mix(pc * (0.85 + 0.2 * step(0.1, fract(m.x * 6.0))), vec3(0.75, 0.60, 0.36) * mix(0.35, 1.0, night), vi); wall = mix(wall, vec3(0.50) * con, ma); wall = mix(wall, pc * 0.6, ho); wall = mix(wall, vec3(0.55, 0.50, 0.35), step(abs(m.x - cs.x * 0.5 - 0.34), 0.025) * step(abs(m.y - 1.05), 0.16));
				wall = mix(wall, vec3(0.13, 0.12, 0.13), step(cx, 0.85) * step(abs(m.y - 2.42), 0.07)); wall *= 1.0 - 0.45 * step(cx, 0.80) * smoothstep(1.75, 2.34, m.y) * step(m.y, 2.35); emi += vec3(1.0, 0.72, 0.42) * 0.9 * night * smoothstep(0.55, 0.0, length(vec2(m.x - cs.x * 0.5 - 0.72, (m.y - 1.9) * 0.8)));
			}
			if (balcon > 0.5) {
				float maciza = step(0.45, fract(seed.x * 23.0)); float ba = step(m.y, 1.02); float rejas = clamp((step(0.80, fract(pm.x * 8.0)) + step(0.95, m.y) + step(m.y, 0.10)) * dt8 + 0.35 * (1.0 - dt8), 0.0, 1.0); float rk8 = ba * mix(rejas, 1.0, maciza) * pint3; maciza *= pint3;
				vec3 rc8 = maciza > 0.5 ? (casa == 0 ? vec3(0.17) : wall * 1.18) : vec3(0.13, 0.115, 0.11); wall = mix(wall, rc8, rk8); win *= 1.0 - rk8; wall = mix(wall, wall * 1.5 + 0.03, ba * step(0.96, m.y) * maciza); wall *= mix(1.0, 0.62, smoothstep(1.35, 1.02, m.y) * (1.0 - ba));
				float ro = step(0.5, h3(vec3(id, 8.0))) * step(1.05, m.y) * step(m.y, 1.75) * (1.0 - night) * dt8 * pint3; vec2 cl8 = vec2(fract(m.x * 1.9), m.y); ro *= step(0.18, cl8.x) * step(cl8.x, 0.82); vec3 tc8 = 0.28 + 0.5 * vec3(h3(vec3(floor(m.x * 1.9), id)), h3(vec3(id, floor(m.x * 1.9))), h3(vec3(floor(m.x * 1.9), id.yx))); wall = mix(wall, tc8, ro * 0.9); win *= 1.0 - ro;
			}
			float bajada = ln(pm.x, dims.x - 0.22, 0.045) * step(3.0, dims.x) * dt8 * pint3; wall = mix(wall, vec3(0.24, 0.23, 0.22) * con * 1.4, bajada); win *= 1.0 - bajada;
			float aq8 = pint3 * step(0.70, h3(vec3(id, 21.0))) * nada * (1.0 - puerta) * step(abs(m.x - cs.x * 0.5), 0.40) * step(abs(m.y - 0.42), 0.30) * step(id.y, 0.5) * dt8; wall = mix(wall, mix(vec3(0.33), vec3(0.08), smoothstep(0.24, 0.21, length(vec2(m.x - cs.x * 0.5 + 0.08, m.y - 0.42)))), aq8);
			wall = mix(wall, vec3(0.30, 0.295, 0.285) * con * 1.3, step(low, 0.42) * step(float(casa), 1.5 + 4.0 * step(0.5, seed.x)) * (1.0 - puerta * step(cx, 0.5)));      // zocalo
			wall *= mix(1.0, 0.66, smoothstep(0.55, 0.0, dims.y - pm.y - 0.25) * step(1.0, dims.y));      // sombra del alero
		}
#ifndef FAR
		float marco = 0.0; vec3 marco_c = vec3(0.1);
		if (casa >= 0 && !shop && blank < 0.5) {      // marco, hojas y travesaños: cada casa compro sus ventanas
			float mf = uh(ivec4(is, 3, 5)); marco_c = mf < 0.34 ? vec3(0.060, 0.058, 0.060) : (mf < 0.60 ? vec3(0.50, 0.51, 0.52) : (mf < 0.80 ? vec3(0.20, 0.125, 0.075) : vec3(0.72, 0.72, 0.70)));
			vec2 va = lo * cs; vec2 vb = hi * cs; vec2 mm = f * cs; float mq = max(fwidth(pm.x), fwidth(pm.y)); float bo = min(min(mm.x - va.x, vb.x - mm.x), min(mm.y - va.y, vb.y - mm.y)); marco = 1.0 - smoothstep(0.05 - mq, 0.05 + mq, bo);
			float tr = tipo == 9 || tipo == 8 || tipo == 1 || tipo == 6 ? abs(mm.x - (va.x + vb.x) * 0.5) : (tipo == 7 ? abs(fract((mm.x - va.x) / (vb.x - va.x) * 3.0 + 0.5) - 0.5) * (vb.x - va.x) / 3.0 : 9.0); if (tipo == 5 && mf > 0.60) { tr = min(abs(mm.x - (va.x + vb.x) * 0.5), abs(mm.y - (va.y + vb.y) * 0.5)); } if (casa == 6 && tipo != 3) { tr = min(tr, abs(fract((mm.y - va.y) / 0.32 + 0.5) - 0.5) * 0.32 + 0.012); }
			marco = max(marco, 1.0 - smoothstep(0.024 - mq * 0.5, 0.024 + mq, tr)) * (1.0 - smoothstep(0.06, 0.18, mq)) * win;
		}
#endif
		vec3 glass = mix(vec3(0.014, 0.02, 0.026), vec3(0.035, 0.055, 0.065), seed.w);
#ifdef ANIME
#ifdef FAR
		wall = tono_pared(wall, seed); glass = mix(vec3(0.10, 0.22, 0.35), vec3(0.037, 0.036, 0.105), night);
#else
		if (real) { pintar_real(wall, glass, fo, pm, f, h2, seed); } else { pintar_fachada(wall, glass, pm, f, cs, lo, hi, dims, blank, h2, seed, tile); }
#endif
#endif
#if !defined(ANIME) && !defined(FAR)
		// Carpinteria de cada ventana en metros (marco, parantes y alfeizar) y la sombra del dintel: idea de "Procedural Tokyo" (Yong Su, MIT)
		if (!shop && win > 0.001 && dims.x > 1.3) {
			vec2 va = lo * cs; vec2 vb = hi * cs; vec2 mm = f * cs; float mq = max(fwidth(pm.x), fwidth(pm.y)); float cerca = 1.0 - smoothstep(0.05, 0.16, mq);
			float bo = min(hi.x > 0.995 ? 9.0 : min(mm.x - va.x, vb.x - mm.x), min(mm.y - va.y, vb.y - mm.y)); float an = st == 0 ? 0.035 : 0.055;
			float np = max(1.0, floor((vb.x - va.x) / 1.15 + 0.5)); float mx = abs(fract((mm.x - va.x) / (vb.x - va.x) * np + 0.5) - 0.5) * (vb.x - va.x) / np;
			float mar = 1.0 - smoothstep(an - mq, an + mq, bo); if (np > 1.5 || hi.x > 0.995) { mar = max(mar, 1.0 - smoothstep(0.022 - mq * 0.5, 0.022 + mq, mx)); }
			mar *= cerca; vec3 mc = fract(seed.x * 33.0) < 0.55 ? vec3(0.085, 0.09, 0.095) : vec3(0.46, 0.465, 0.47);
			wall = mix(wall, mc, mar); win *= 1.0 - mar;
			float din = 1.0 - smoothstep(0.0, 0.22, vb.y - mm.y); room *= 1.0 - 0.55 * din * cerca; glass *= 1.0 - 0.4 * din * cerca;
		}
		if (!shop && blank < 0.5 && st != 0 && dims.x > 1.3) {      // alfeizar saliente y su sombra
			float ya = (f.y - lo.y) * cs.y; float dx = step(lo.x - 0.02, f.x) * step(f.x, hi.x + 0.02); float al = (1.0 - smoothstep(0.03, 0.16, fwidth(pm.y))) * dx * (1.0 - win);
			wall *= 1.0 + 0.22 * al * smoothstep(-0.075, -0.06, ya) * smoothstep(0.005, -0.005, ya) - 0.28 * al * smoothstep(-0.24, -0.075, ya) * step(ya, -0.07);
		}
		wall *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 1.8, low)) - 0.20 * smoothstep(2.6, 0.0, dims.y - pm.y) * texture(noise_tex, vec2(pm.x * 0.31, pm.y * 0.03) + seed.z).g;      // zocalo sucio y chorreaduras bajo la cornisa
#endif
		if (st == 0 && !real) { vec2 sp2 = smoothstep(vec2(0.02) + fw, vec2(0.0), min(f, 1.0 - f)); wall = mix(glass * 1.8, wall, max(max(sp2.x, sp2.y), 0.35)); metal = 0.35; rough = 0.3; }
#ifndef FAR
		if (marco > 0.0) { wall = mix(wall, marco_c, marco); win *= 1.0 - marco; }
#endif
		if (shut) {
			inside = vec3(0.0);
			room = vec3(0.0);
			float lama = fract(q.y * 9.0);
			float detalle = 1.0 - smoothstep(0.018, 0.064, fw.y * cs.y);
			float pliegue = smoothstep(0.0, 0.17, lama) * (1.0 - smoothstep(0.74, 1.0, lama));
			vec3 chapa = mix(vec3(0.19, 0.23, 0.27), vec3(0.34, 0.35, 0.35), seed.z);
			chapa *= mix(0.84, 0.5 + 0.42 * pliegue + 0.18 * smoothstep(0.55, 0.74, lama), detalle);
			chapa *= 0.62 + 0.38 * smoothstep(0.0, 0.4, low);
			wall = mix(wall, chapa, win);
			win = 0.0;
			metal = 0.3;
		}
#ifndef FAR
		if (shop && !shut) {      // carpinteria del frente: zocalo, parantes y la puerta corrediza con su manija
			float cer = 1.0 - smoothstep(0.03, 0.10, mpp); float ym = f.y * cs.y; float an = 0.032 + mpp * 0.5; float ho = cs.x * 0.93 / 3.0; float xm = (f.x - 0.035) * cs.x; float ip = floor(xm / ho); float xp = abs(fract(xm / ho + 0.5) - 0.5) * ho;
			float pta = step(abs(ip - 1.0), 0.1) * step(mod(id.x, 2.0), 0.5); float mar = smoothstep(an + 0.004, an - 0.004, xp); mar = max(mar, max(smoothstep(0.06, 0.05, hi.y * cs.y - ym), (1.0 - pta) * step(ym, 0.42)));
			mar = max(mar, pta * max(smoothstep(0.10, 0.09, xp), max(step(ym, 0.34), step(abs(ym - 2.20), 0.05)))); float man = pta * step(abs(fract(xm / ho) * ho - 0.19), 0.016) * step(abs(ym - 1.10), 0.24);
			vec3 mc = fract(seed.x * 33.0 + floor(id.x / 2.0) * 0.37) < 0.4 ? vec3(0.055, 0.056, 0.060) : (fract(seed.x * 33.0 + floor(id.x / 2.0) * 0.37) < 0.72 ? vec3(0.50, 0.50, 0.49) : vec3(0.21, 0.125, 0.070)); mar *= mix(0.45, 1.0, cer);
			wall = mix(wall, mc, mar * win); win *= 1.0 - mar; wall = mix(wall, vec3(0.62), man * win); win *= 1.0 - man;
		}
#endif
		if (shop) {      // dintel con toldo, cartelera y zocalo
			float dl = step(0.68, f.y); vec3 sat = acc.rgb * acc.rgb; vec3 fas = h < 0.38 ? vec3(0.055) : (h < 0.80 ? sat * 0.42 + 0.02 : vec3(0.42)); fas *= 1.0 - 0.45 * max(smoothstep(0.70, 0.69, f.y), smoothstep(0.985, 0.995, f.y)) ; fas *= 0.90 + 0.10 * step(0.02, fract(q.x / 0.62)); wall = mix(wall * 0.9, fas, dl); emi += sat * dl * 0.16 * night * float(!shut) * smoothstep(1.0, 0.68, f.y);
			float tol = step(uh(ivec4(int(floor(id.x / 2.0)), is, 51)), 0.5) * step(0.58, f.y) * step(f.y, 0.68) * pint3; vec3 tc = mix(sat * 0.5, vec3(0.55), step(0.5, fract(q.x * 1.6)) * step(0.5, h2)); wall = mix(wall, tc, tol); win *= 1.0 - tol; emi += tc * tol * 0.12 * night;
		}
#if !defined(ANIME) && !defined(FAR)
		// Cada panel toma un tono de cielo distinto según su inclinación aparente.
		float altura_cielo = smoothstep(-0.08, 0.65, -dot(VIEW, VIEW_MATRIX[1].xyz));
		float tinte = mix(0.65, 1.0, h2) * (1.0 - night) * (1.0 - far);
		glass += mix(vec3(0.008, 0.019, 0.024), vec3(0.085, 0.14, 0.18), altura_cielo) * tinte;
#endif
#if defined(ANIME) && !defined(FAR)
		glass *= shop ? 0.30 : mix(0.55, 1.0, night);
		alb = mix(wall, glass + room * (shop ? 0.46 : 0.34) * (1.0 - night), win);
#else
		alb = mix(wall, glass + room * (shop ? 0.34 : 0.10) * (1.0 - night), win);
#endif
		rough = mix(mix(rough, 0.35, wetness * 0.6), 0.06, win * (1.0 - far)); sp = mix(sp, 0.9, win); metal = mix(metal, cur * 0.4, win);
		#ifdef ANIME
		rough = 0.9; sp = 0.2; metal = 0.0; if (!shop) { inside *= vec3(1.45, 1.20, 0.86); emi += alb * win * (1.0 - lit) * 0.5 * night; }
#endif
		float pw = shop ? 0.85 + 0.35 * h2 : 0.20 + 0.75 * h3(vec3(id.y, id.x, 5.0));
		vec3 avg = mix(vec3(0.34, 0.31, 0.27), warm * 0.3, 0.4) * (shop ? 1.6 : litp * (0.5 + seed.z) * 0.62) * (1.0 - blank) * (real ? win * 0.8 : 1.0) * (hi.x - lo.x) * (hi.y - lo.y) * 1.5;
		// De lejos una ventana mide menos que un pixel: se agrupan en manzanas de 2, 4, 8... para que la fachada siga titilando y no quede de un solo color
		if (far > 0.01 && !shop) { vec2 grp = exp2(ceil(log2(max(fw, vec2(0.5)) * 1.3))); float gh = h3(vec3(floor(g / grp) + 0.5, seed.x * 37.0)); float gh2 = h3(vec3(floor(g / grp).yx + 3.5, seed.z * 23.0)); float g3 = gh * gh * gh; avg *= 0.13 + 6.4 * g3 * g3 * gh * (1.0 - 0.7 * (1.0 - far) * (1.0 - e.y)); avg *= mix(vec3(1.25, 0.95, 0.66), vec3(0.80, 1.0, 1.22), step(0.55, gh2)); }
		if (!shop) { avg *= mix(vela.y, vela.x, hogar); }
		float reach = 1.0 + 1.5 * smoothstep(50.0, 260.0, length(vdir)) * night;      // la vista desde lo alto se expone para las luces, como una foto nocturna
		emi += mix(inside * win * pw, avg * step(0.01, win + far), far) * mix(shop ? 0.20 : 0.035, 1.0, night) * reach;
		if (dims.y > 70.0) {      // corona y balizas de las torres
			emi += mix(acc.rgb, vec3(1.0), 0.5) * ln(pm.y, dims.y - 1.4, 0.22) * 1.6 * night * step(0.35, seed.x);
			emi += vec3(3.2, 0.06, 0.03) * step(dims.y - 0.7, pm.y) * step(abs(f.x - 0.5), 0.12) * step(0.8, h) * (0.5 + 0.5 * sin(TIME * 2.0 + seed.x * 6.0)) * night;
		}
		alb *= 0.72 + 0.28 * smoothstep(0.0, 6.0, low);
	}
	if (shib_snow > 0.01 && wn.y > 0.30) { float sn = shib_snow * smoothstep(0.30, 0.55, wn.y) * smoothstep(0.70, 0.45, texture(noise_tex, wpos.xz * 0.09).g);
#ifndef ANIME
		// La paja asoma en la pendiente. Evitar quemar los blancos al sol.
		if (st == 15) { sn *= 0.48 + 0.44 * smoothstep(0.35, 0.75, wn.y); }
		alb = mix(alb, vec3(0.50, 0.59, 0.71), sn);
#else
		alb = mix(alb, vec3(0.78, 0.84, 0.95), sn);
#endif
		 rough = 0.95; }
	alb *= mix(1.0, 0.72, wetness * step(0.5, wn.y));
	ALBEDO = alb; ROUGHNESS = rough; METALLIC = metal; SPECULAR = sp;
	AO = facade_ao(wpos, wn, low, dims.y); AO_LIGHT_AFFECT = 0.0;
	EMISSION = emi * corriente(wpos) + city_light(wpos, wn) * alb * 0.8 + alb * vec3(0.020, 0.022, 0.034) * night;
#ifdef ANIME
	EMISSION += alb * vec3(0.16, 0.11, 0.32) * (0.40 + 0.60 * step(0.2, dot(wn, normalize(vec3(0.6, 0.35, 0.5))))) * night * mix(1.2, 0.75, smoothstep(0.0, 60.0, wpos.y));
#endif
}
