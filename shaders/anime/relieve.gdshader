shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/relieve.gdshader
#define ANIME
// Piezas con volumen pegadas a las casas (src/world/relieves.gd, tools/shibuya/relieves.py): una caja sin fondo que cada tipo recorta y pinta a su manera.
// COLOR = color (a = 1: solo el borde, un pasamanos). INSTANCE_CUSTOM = tipo / 32, azar.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
global uniform float mundo_real;
#endif
uniform float alcance = 45.0;
uniform sampler2D rotulos : source_color, filter_linear_mipmap_anisotropic, repeat_disable;      // 32 carteles, uno por rubro (tools/shibuya/rotulos.py)
varying vec3 wp; varying vec3 p; varying flat vec3 tam; varying flat vec3 cara; varying flat float tipo; varying flat float az; varying flat vec4 tinte;
void vertex() {
	tipo = floor(INSTANCE_CUSTOM.x * 32.0 + 0.5); az = INSTANCE_CUSTOM.y; tinte = COLOR; cara = NORMAL;
	tam = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (tipo == 4.0 || tipo == 13.0) { if (VERTEX.z > 0.5) { VERTEX.y = VERTEX.y > 0.5 ? 0.42 : 0.0; } NORMAL = cara.y > 0.5 ? normalize(vec3(0.0, tam.z, 0.58 * tam.y) * tam) : NORMAL; }      // tejadito y toldo: caen hacia la calle
	if (tipo == 7.0) { VERTEX.z += 0.6 * sin(TIME * 1.3 + az * 40.0 + VERTEX.x * 3.0) * (1.0 - VERTEX.y); }
	p = VERTEX * tam; float lejos = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	VERTEX.z *= max(1.0 - smoothstep(alcance - 9.0, alcance - 2.0, lejos), 0.004);      // de lejos se hunde en la pared, donde queda pintado
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float r1(vec2 q) { vec3 v = fract(vec3(q.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
float raya(float x, float paso, float an, float f) { return smoothstep(an + f, an - f, abs(fract(x / paso + 0.5) - 0.5) * paso); }
void fragment() {
	int k = int(tipo + 0.5); vec3 c = tinte.rgb; vec3 e = vec3(0.0); float ru = 0.8; float me = 0.0; float es = 0.35; bool frente = cara.z > 0.5; bool lado = abs(cara.x) > 0.5; bool techo = abs(cara.y) > 0.5;
	vec2 q = lado ? vec2(p.z, p.y) : (techo ? p.xz : vec2(p.x + tam.x * 0.5, p.y)); vec2 m = lado ? tam.zy : (techo ? tam.xz : tam.xy); float f = max(fwidth(q.x), fwidth(q.y)) * 0.7 + 1e-4; vec2 b2 = min(q, m - q); float borde = min(b2.x, b2.y);
	if (tinte.a > 0.5 && techo && p.z < tam.z - 0.06 && abs(p.x) < tam.x * 0.5 - 0.05) { discard; }
	if (k == 0) { c *= 1.0 - 0.14 * smoothstep(0.03, 0.0, borde) ; if (frente && m.y > 0.6) { c *= 1.0 - 0.10 * raya(q.x, 0.9, 0.006, f); } }
	else if (k == 1) {      // baranda de barrotes
		if (techo) { discard; } float v = max(raya(q.x, 0.11, 0.010, f), max(smoothstep(0.05 + f, 0.05, abs(q.y - 0.05)), smoothstep(0.03 + f, 0.03, m.y - q.y))); if (v < mix(0.5, 0.28, clamp(f * 30.0, 0.0, 1.0))) { discard; } me = 0.2; ru = 0.45;
	}
	else if (k == 2) { if (techo) { discard; } float v = max(raya(q.x, 1.1, 0.022, f), smoothstep(0.035 + f, 0.035, b2.y)); c = mix(c * (0.80 + 0.25 * q.y), vec3(0.46, 0.47, 0.48), v); ru = mix(0.18, 0.4, v); es = 0.6; }      // vidrio esmerilado
	else if (k == 3) {      // equipo de aire
		c = vec3(0.70, 0.70, 0.67) * (0.90 + 0.10 * az);
		if (frente) { vec2 o = q - vec2(m.x * 0.40, m.y * 0.5); float r = length(o) / 0.235; float a = atan(o.y, o.x) + TIME * (2.0 + 5.0 * az); float pal = 0.08 + 0.16 * smoothstep(-0.2, 0.6, sin(a * 3.0 + r * 1.8)); c = mix(c, vec3(pal), smoothstep(1.0 + f * 5.0, 1.0, r)); c = mix(c, vec3(0.42), max(raya(r, 0.17, 0.018, f * 4.0), step(r, 0.18)) * step(r, 1.0) * (1.0 - smoothstep(0.01, 0.03, f))); c = mix(c, vec3(0.34), smoothstep(0.012, 0.0, abs(q.x - m.x * 0.76)) * 0.6); c *= 1.0 - 0.4 * smoothstep(0.07, 0.05, q.y); }
		else if (lado) { c *= 1.0 - 0.35 * raya(q.y, 0.05, 0.010, f) * step(0.08, borde); } ru = 0.6;
	}
	else if (k == 4) {      // tejadito: hileras de tejas
		if (techo && cara.y > 0.0 || frente) { float a = abs(fract(q.x / 0.24) - 0.5) * 2.0; float h = fract((techo ? q.y : 0.0) / 0.20); c *= 0.62 + 0.55 * sqrt(max(1.0 - a * a, 0.0)); if (techo) { c *= 0.72 + 0.34 * smoothstep(0.0, 0.35, 1.0 - h); } if (frente) { vec2 o = vec2((fract(q.x / 0.24) - 0.5) * 0.24, q.y - m.y * 0.20); c *= mix(0.6, 1.25, smoothstep(0.065, 0.055, length(o))); } } else { c = vec3(0.24, 0.15, 0.09); } ru = 0.5;
	}
	else if (k == 5) { if (techo) { discard; } float v = max(max(raya(q.x, 0.13, 0.010, f), raya(q.y - 0.02, 0.36, 0.010, f)), smoothstep(0.018 + f, 0.018, borde)); if (v < mix(0.5, 0.28, clamp(f * 30.0, 0.0, 1.0))) { discard; } me = 0.3; ru = 0.4; }      // reja
	else if (k == 6) {      // ventana saliente: marco, vidrio y cortina
		if (!techo) { float mar = max(smoothstep(0.055 + f, 0.055, borde), frente ? smoothstep(0.022 + f, 0.022, abs(q.x - m.x * 0.5)) : 0.0); vec3 tela = az < 0.3 ? vec3(0.86, 0.80, 0.68) : (az < 0.55 ? vec3(0.62, 0.72, 0.80) : (az < 0.8 ? vec3(0.80, 0.62, 0.56) : vec3(0.66, 0.74, 0.60)));
			float ab = 0.16 + 0.22 * fract(az * 7.0); float u = q.x / m.x; float cor = lado ? 1.0 : step(min(u, 1.0 - u), ab); vec3 vid = mix(mix(vec3(0.10, 0.17, 0.22), vec3(0.34, 0.47, 0.56), q.y / m.y), tela * (0.62 + 0.10 * sin(q.x * 42.0)), cor * 0.85);
			float pren = step(0.45, fract(az * 13.0)) * night; e = mix(vec3(0.95, 0.68, 0.38), tela * vec3(0.9, 0.66, 0.42), cor) * pren * (1.0 - mar) * 0.9; c = mix(vid * mix(1.0, 0.25, night), c, mar); ru = mix(0.08, 0.5, mar); es = mix(0.9, 0.3, mar); }
	}
	else if (k == 7) {      // ropa tendida: un palo y cuatro o cinco prendas
		if (!frente) { discard; } float cae = m.y - q.y; float palo = step(cae, 0.035); float n = floor(q.x / 0.30); vec2 o = vec2(fract(q.x / 0.30) - 0.5, cae); float h = r1(vec2(n, az * 91.0)); float l = 0.42 + 0.42 * fract(h * 7.0); bool rem = h < 0.55;
		float an = rem ? (o.y < 0.22 ? 0.44 : 0.29) : (h < 0.75 ? 0.36 : (abs(o.x) < 0.05 && o.y > 0.25 ? 0.0 : 0.26)); float pr = step(abs(o.x), an) * step(0.03, o.y) * step(o.y, rem ? l : l * 1.05) * step(h, 0.90) * (1.0 - step(0.5, night) * step(0.15, fract(h * 29.0)));
		if (max(palo, pr) < 0.5) { discard; } float t = fract(h * 13.7); vec3 te = t < 0.34 ? vec3(0.86, 0.86, 0.84) : (t < 0.48 ? vec3(0.20, 0.34, 0.56) : (t < 0.62 ? c : (t < 0.74 ? vec3(0.74, 0.66, 0.46) : (t < 0.87 ? vec3(0.52, 0.56, 0.60) : vec3(0.78, 0.48, 0.50))))); c = mix(te * (0.88 + 0.12 * sin(q.x * 60.0)), vec3(0.62), palo); ru = 0.95;
	}
	else if (k == 8) { float a = (p.x / tam.x) * 2.0; c *= lado ? 0.72 : 0.72 + 0.34 * sqrt(max(1.0 - a * a, 0.0)); c *= 1.0 - 0.3 * raya(p.y, 1.9, 0.02, f); }      // caño de bajada
	else if (k == 9) { c = mix(vec3(0.10), vec3(0.90, 0.80, 0.62), step(0.03, borde)); e = tinte.rgb * step(0.03, borde) * 2.2 * night; }
	else if (k == 10) { c *= 0.94 + 0.10 * sin(q.x * 9.0 + az * 30.0) * sin(q.y * 7.0); c *= 1.0 - 0.25 * smoothstep(0.03, 0.0, borde); ru = 1.0; if (frente && fract(az * 5.0) < 0.5) { c *= 1.0 - 0.18 * raya(q.x + q.y, 0.24, 0.02, f); } }      // acolchado al sol
	else if (k == 11) { c *= techo ? 1.05 : 1.0 - 0.26 * raya(q.y, 0.16, 0.012, f) - 0.20 * smoothstep(0.025, 0.0, borde); }      // cajon del postigo
	else if (k == 12) {      // maceta con plantas
		float al = p.y / tam.y; float ma = 0.34; if (al > ma) { vec2 o = lado ? p.zy : p.xy; float h = 0.0; float hay = 0.0; for (int i = 0; i < 2; i++) { vec2 oo = o * (i == 0 ? 13.0 : 19.0) + float(i) * 0.37 + az * 50.0; float g = r1(floor(oo)); float an = g * 6.28; vec2 ho = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (fract(oo) - 0.5); float l = smoothstep(0.62, 0.40, length(ho * vec2(0.85, 1.5))); if (l > hay * 0.6) { h = g; } hay = max(hay, l); } if (hay < 0.25 && f < 0.02 && al > 0.80) { discard; } h = mix(0.05, h, hay); float cont = (1.0 - al) * 1.35 + 0.30 * (r1(floor(o * 15.0) + 7.0 + az * 9.0) - 0.4); if (techo && cara.y > 0.0 || cont < 0.28 || (!techo && abs(lado ? p.z / tam.z - 0.5 : p.x / tam.x) > 0.5 - 0.10 * h * step(0.8, al))) { discard; } vec3 flor = az < 0.3 ? vec3(0.80, 0.22, 0.30) : (az < 0.55 ? vec3(0.86, 0.70, 0.22) : (az < 0.75 ? vec3(0.74, 0.46, 0.78) : vec3(0.84, 0.84, 0.80))); c = mix(vec3(0.06, 0.16, 0.05), vec3(0.20, 0.36, 0.10), h) * (0.6 + 0.6 * al); c = mix(c, flor, step(0.88, h) * step(0.45, al)); } else { c *= 0.85 + 0.2 * step(ma - 0.06, al); } ru = 0.95;
	}
	else if (k == 13) { float pa = techo ? q.x : p.x + tam.x * 0.5; c = mix(c, vec3(0.80, 0.78, 0.72), step(0.5, fract(pa / 0.44)) * step(0.35, az)); if (frente && q.y < 0.05 + 0.03 * abs(sin(pa * 14.3))) { discard; } if (techo && cara.y < 0.0) { discard; } ru = 0.95; }
	else if (k == 16) {      // el cartel del negocio, del mismo rubro que lo que se ve adentro
		float n = floor(az * 32.0); if (frente) { vec3 t = texture(rotulos, (vec2(mod(n, 4.0), floor(n / 4.0)) + vec2(clamp(q.x / m.x, 0.004, 0.996), clamp(1.0 - q.y / m.y, 0.02, 0.98))) * vec2(0.25, 0.125)).rgb; c = t * 0.85; e = t * mix(0.06, 1.05, night); } else { c = vec3(0.16); } ru = 0.4;
	}
	else if (k == 14) { if (frente) { c = mix(c, vec3(0.03), smoothstep(0.012, 0.008, abs(q.y - m.y * 0.72)) * step(0.04, b2.x)); c = mix(c, vec3(0.75), step(length(q - vec2(m.x * 0.5, m.y * 0.35)), 0.015)); } ru = 0.35; me = 0.2; }
	else { c = vec3(0.58, 0.58, 0.55); if (frente) { vec2 o = q - vec2(m.x * 0.5, m.y * 0.68); c = mix(c, vec3(0.85), step(length(o), 0.09)); c = mix(c, vec3(0.08), step(max(abs(o.x), abs(o.y)), 0.035)); } ru = 0.5; }      // medidor de gas
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef ANIME
	if (k != 6 && k != 16) { c = pintar(vivo(c, 1.2), texture(pint_pared, (lado ? wp.zy : wp.xy) * 0.12 + az).r, 0.40); }
#else
	c *= 0.90 + 0.10 * r1(floor(wp.xz * 3.0 + wp.y * 2.0));
#endif
	if (cara.y < -0.5) { c *= 0.55; }
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.25, p.z / max(tam.z, 0.01)));      // contra la pared queda en sombra
	if (shib_snow > 0.01 && wn.y > 0.4) { c = mix(c, vec3(0.80, 0.86, 0.95), shib_snow * 0.9); }
	ALBEDO = c; ROUGHNESS = mix(ru, 0.3, wetness * 0.4); METALLIC = me; SPECULAR = es; AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	EMISSION = e * corriente(wp) + city_light(wp, wn) * c * 0.8 + c * vec3(0.020, 0.022, 0.034) * night;
#ifdef ANIME
	EMISSION += c * vec3(0.16, 0.11, 0.32) * 0.7 * night;
#endif
}
