shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/edificio.gdshader
#define ANIME
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
// Edificios de las afueras (src/pais/edificios.gd). COLOR.r = pieza, .gb = ancho y alto del paño / 16 m, .a = cuanto cielo ve.
// INSTANCE_CUSTOM: estilo, tono (de 32), azar del edificio y hasta donde se ve (metros, sin crecer: de lejos lo reemplaza su caja).
#include "res://shaders/city.gdshaderinc"
uniform vec3 pared[32] : source_color;
uniform sampler2DArray mat_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D letras : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
#ifndef ANIME
global uniform float mundo_real;
#endif
#include "res://shaders/vidriera.gdshaderinc"
#include "res://shaders/vela.gdshaderinc"
varying flat vec3 base; varying flat vec3 cu; varying vec3 lp; varying vec3 ln; varying vec3 wp; varying vec3 vista;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; cu = INSTANCE_CUSTOM.xyz; base = pared[clamp(int(cu.y * 32.0), 0, 31)];
	lp = VERTEX; ln = NORMAL;
	if (INSTANCE_CUSTOM.w > 2.0 && distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) >= INSTANCE_CUSTOM.w) { VERTEX = vec3(0.0, -80.0, 0.0); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vista = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;      // hacia el ojo, en el marco del edificio
}
float azar(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5453); }
float caja(vec2 p, vec2 s, float f) { vec2 d = smoothstep(vec2(-f), vec2(f), s - abs(p)); return d.x * d.y; }
void fragment() {
	int k = int(COLOR.r * 16.0); vec2 m = COLOR.gb * 16.0; vec2 uv = UV; vec2 q = uv * m; float ve = COLOR.a;
	vec3 n = normalize(ln); vec3 an = abs(n); vec2 p = an.y > 0.7 ? lp.xz : an.x > an.z ? vec2(lp.z * sign(n.x) * -1.0, lp.y) : vec2(lp.x * sign(n.z), lp.y);
	float fw = max(max(fwidth(q.x), fwidth(q.y)), 1e-4); float cerca = 1.0 - smoothstep(0.012, 0.05, fw);
	float sem = cu.z; float r0 = azar(vec2(sem * 91.0, 3.0)); float r1 = fract(UV2.x + sem * 7.31); vec3 e = vec3(0.0); vec3 c; float ru = 0.88; float me = 0.0; float es = 0.35;
	vec3 claro = mix(vec3(0.62, 0.60, 0.57), base, 0.25);
	float mancha = texture(ruido, p * vec2(0.09, 0.05) + sem).r; float chorro = texture(ruido, vec2(p.x * 0.55 + sem, p.y * 0.022)).r;
	if (k == 0) {      // azulejo, ladrillo, revoque u hormigon, segun el edificio
		c = base; float capa = r0 < 0.42 ? 7.0 : r0 < 0.60 ? 11.0 : r0 < 0.80 ? 21.0 : 9.0; vec2 esc = capa == 7.0 ? vec2(1.9, 1.1) : vec2(0.42);
		vec3 g = texture(mat_c, vec3(p * esc, capa)).rgb; vec3 g0 = textureLod(mat_c, vec3(p, capa), 9.0).rgb; c *= mix(vec3(1.0), g / (g0 + 0.02), 0.9);
		if (capa == 7.0) { c *= 0.93 + 0.14 * azar(floor(p * esc * vec2(4.0, 8.0))) * cerca; ru = 0.55; }
	}
	else if (k == 1) { c = claro * mix(0.86, 1.06, texture(mat_c, vec3(p * 0.4, 9.0)).g * 1.6); }
	else if (k == 2 && UV2.y > 0.5) {      // piso del lote: hormigon con juntas o asfalto
		c = r0 < 0.5 ? vec3(0.34, 0.335, 0.32) * mix(0.9, 1.1, texture(mat_c, vec3(lp.xz * 0.35, 9.0)).g * 1.6) : vec3(0.115, 0.115, 0.12) * (0.8 + 0.4 * texture(ruido, lp.xz * 2.3).r); vec2 l = abs(fract(lp.xz / 2.4) - 0.5); c *= 1.0 - 0.4 * step(r0, 0.5) * smoothstep(0.488, 0.495, max(l.x, l.y)) * cerca; c *= 0.80 + 0.34 * mancha; float ac = smoothstep(0.63, 0.75, texture(ruido, lp.xz * 0.16 + sem * 5.0).g); c *= 1.0 - 0.45 * ac;
	}
	else if (k == 2) { c = mix(vec3(0.33, 0.35, 0.34), vec3(0.24, 0.33, 0.29), step(0.6, r0)) * (0.75 + 0.5 * mancha); vec2 l = abs(fract(lp.xz / 3.0) - 0.5); c *= 1.0 - 0.35 * smoothstep(0.485, 0.495, max(l.x, l.y)) * cerca; c *= 0.8 + 0.2 * smoothstep(0.35, 0.6, texture(ruido, lp.xz * 0.05 + sem).g); }
	else if (k == 3 || k == 7) {
		// Marco de aluminio, y detras la pieza: se corta el rayo del ojo con una habitacion de 3 m de fondo
		vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n)); vec3 d = normalize(-vista); vec3 dl = vec3(dot(d, t), d.y, max(-dot(d, n), 0.05));
		bool local = k == 7; float alto_ = local ? max(m.y, 2.8) : 2.6; vec2 q0 = local ? q : q + vec2(0.4, UV2.y > 0.5 ? 0.0 : 0.9); vec2 sala = local ? vec2(m.x, alto_) : vec2(m.x + 0.8, alto_); float hondo = local ? 3.2 : 2.8;
		vec3 tt = vec3((dl.x > 0.0 ? sala.x - q0.x : q0.x) / max(abs(dl.x), 1e-3), (dl.y > 0.0 ? sala.y - q0.y : q0.y) / max(abs(dl.y), 1e-3), hondo / dl.z);
		float s = min(tt.x, min(tt.y, tt.z)); vec3 h = vec3(q0, 0.0) + dl * s; float prof = clamp(h.z / hondo, 0.0, 1.0);
		float luz_ = night * step(local ? 0.12 : 0.56, fract(r1 * 7.7 + sem * 3.1)) * (local ? 1.0 : despierto(fract(r1 * 23.3 + sem * 11.7), 1.0)); vec3 cuarto; vec3 calida = r1 > 0.35 ? vec3(1.0, 0.80, 0.55) : vec3(0.86, 0.95, 1.0);
		if (local && UV2.y < 0.5) {
			float es = m.x > 4.5 ? SALA.x * max(floor(m.x / SALA.x + 0.5), 1.0) / m.x : 1.0; cuarto = vitrina(vec3(mod(q.x * es, SALA.x), q.y, 0.0), dl * vec3(es, 1.0, 1.0), vec2(0.0, min(m.x * es, SALA.x)), r1, fw, 9); prof = 0.0;
			cuarto *= mix(0.30, 1.0, night) * mix(1.0, 0.75, prof); e = cuarto * night * 0.9 * step(0.12, fract(r1 * 7.7 + sem * 3.1)); luz_ = 0.0;
		} else {
			cuarto = s >= tt.y - 1e-3 ? (dl.y > 0.0 ? vec3(0.62) : vec3(0.34, 0.24, 0.16)) : mix(vec3(0.62, 0.58, 0.50), vec3(0.42, 0.46, 0.50), step(0.5, fract(r1 * 5.0)));
			if (s >= tt.z - 1e-3) { cuarto *= 1.0 - 0.6 * caja(h.xy - vec2(sala.x * (0.3 + 0.4 * r1), 0.7), vec2(0.6, 0.75), 0.02); }      // un mueble
			cuarto *= mix(1.0, 0.45, prof);
			// cortinas: un paño de cada lado o el visillo entero
			float cor = local ? 0.0 : fract(r1 * 13.0); float ab = cor > 0.80 ? 1.0 : 0.10 + 0.20 * cor; float u = min(uv.x, 1.0 - uv.x); float pli = 0.86 + 0.14 * sin(q.x * 34.0) * cerca;
			vec3 tela = mix(vec3(0.66, 0.65, 0.61), mix(vec3(0.44, 0.47, 0.42), vec3(0.48, 0.42, 0.36), step(0.5, fract(r1 * 31.0))), step(0.62, fract(r1 * 19.0))) * pli;
			float hay = local ? 0.0 : smoothstep(ab + 0.01, ab - 0.01, u) ; 
			e = mix(cuarto * calida * 1.5, tela * calida * 0.75, hay) * luz_; cuarto = mix(cuarto * 0.09, tela * 0.30, hay) * (1.0 - 0.35 * uv.y);
		}
		c = cuarto; ru = 0.05; es = 1.0; ve = mix(ve, 1.0, 0.5);
		float ma = 0.045; float hojas = local ? max(floor(m.x / 1.35 + 0.5), 1.0) : (m.x > 1.3 ? 2.0 : 1.0); float x = abs(fract(uv.x * hojas) - 0.5) * m.x / hojas;
		float borde = max(smoothstep(m.x / hojas * 0.5 - ma - fw * 0.5, m.x / hojas * 0.5 - ma + fw * 0.5, x), smoothstep(m.y * 0.5 - ma - fw * 0.5, m.y * 0.5 - ma + fw * 0.5, abs(q.y - m.y * 0.5)));
		if (!local && UV2.y < 0.5 && m.y > 1.45) { borde = max(borde, 1.0 - smoothstep(0.02, 0.02 + fw, abs(q.y - m.y * 0.3))); }
		vec3 alu = mix(vec3(0.52, 0.53, 0.54), vec3(0.055, 0.052, 0.05), step(0.45, fract(r0 * 9.0)));
		c = mix(c, alu, borde); e *= 1.0 - borde; ru = mix(ru, 0.4, borde); me = 0.0;
	}
	else if (k == 4) { c = mix(vec3(0.46, 0.47, 0.47), vec3(0.60, 0.59, 0.56), step(0.5, UV2.x)); ru = 0.5; }
	else if (k == 5) {      // muro de bloques de hormigon, con juntas y verdin
		vec2 g = p / vec2(0.40, 0.20); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 f = abs(fract(g) - 0.5); float ju = max(smoothstep(0.455, 0.485, f.x), smoothstep(0.42, 0.47, f.y)) * (1.0 - smoothstep(0.02, 0.08, fw));
		c = vec3(0.40, 0.39, 0.37) * (0.86 + 0.2 * azar(floor(g))) * mix(0.9, 1.08, texture(mat_c, vec3(p * 0.8, 9.0)).g * 1.6); c *= 1.0 - 0.45 * ju; c = mix(c, vec3(0.13, 0.15, 0.09), 0.55 * smoothstep(0.50, 0.70, mancha + 0.25 * (1.0 - smoothstep(0.0, 0.7, lp.y))));
	}
	else if (k == 9) {      // maquina expendedora: tres hileras de latas con luz, botones y boca de salida
		vec2 z = uv; vec3 mar = fract(r1 * 9.0) < 0.4 ? vec3(0.50, 0.03, 0.03) : fract(r1 * 9.0) < 0.75 ? vec3(0.62, 0.63, 0.64) : vec3(0.04, 0.12, 0.34); c = mar; float vit = caja(z - vec2(0.5, 0.68), vec2(0.43, 0.27), 0.004);
		vec2 g = vec2((z.x - 0.07) / 0.86 * 8.0, (z.y - 0.41) / 0.54 * 3.0); vec2 f = fract(g); float hh = azar(floor(g) + r1 * 17.0); vec3 lata = hh < 0.25 ? vec3(0.65, 0.05, 0.05) : hh < 0.45 ? vec3(0.05, 0.25, 0.55) : hh < 0.62 ? vec3(0.08, 0.40, 0.14) : hh < 0.8 ? vec3(0.75, 0.55, 0.10) : vec3(0.75);
		float bo = caja(f - vec2(0.5, 0.54), vec2(0.30, 0.34), 0.03); lata *= 0.55 + 0.75 * sqrt(max(1.0 - pow((f.x - 0.5) / 0.30, 2.0), 0.0)); vec3 fon = mix(vec3(0.70, 0.74, 0.78), vec3(0.35), step(f.y, 0.17)); fon = mix(fon, vec3(0.1, 0.5, 0.9), caja(f - vec2(0.5, 0.08), vec2(0.16, 0.045), 0.02));
		c = mix(c, mix(fon, lata, bo) * 0.6, vit); e = mix(fon, lata, bo) * vit * mix(0.25, 1.1, night); c = mix(c, vec3(0.02), caja(z - vec2(0.42, 0.13), vec2(0.32, 0.065), 0.004)); c = mix(c, vec3(0.03), caja(z - vec2(0.84, 0.30), vec2(0.05, 0.05), 0.003)); ru = 0.3; es = 0.6;
	}
	else if (k == 15) {      // cerco recortado
		vec2 g = p * 9.0; float h1 = texture(ruido, p * 0.9 + sem).r; float h2 = texture(ruido, p * 3.1 + sem).g; c = mix(vec3(0.010, 0.022, 0.008), vec3(0.055, 0.092, 0.028), smoothstep(0.30, 0.70, h1 * 0.5 + h2 * 0.6)); c *= mix(0.55, 1.15, smoothstep(0.0, 1.0, uv.y)); c = mix(c, vec3(0.82, 0.88, 0.97), step(0.2, shib_snow) * shib_snow * smoothstep(0.35, 0.6, h1 + 0.2 * n.y)); es = 0.15;
	}
	else if (k == 6) {      // baranda: vidrio esmerilado, barrotes o antepecho macizo
		float tipo = UV2.y > 0.5 ? 0.9 : fract(r0 * 5.7);
		if (tipo < 0.34) { c = mix(vec3(0.30, 0.38, 0.40), base, 0.12); ru = 0.25; es = 0.6; c *= 1.0 - 0.6 * smoothstep(0.46, 0.475, abs(fract(q.x / 1.2) - 0.5)); c *= mix(0.75, 1.1, uv.y); }
		else if (tipo < 0.62) { c = mix(base, claro, 0.5) * mix(0.9, 1.05, mancha); }
		else { float b = smoothstep(0.30, 0.22, abs(fract(q.x / 0.12) - 0.5)); c = mix(vec3(0.045, 0.045, 0.05), vec3(0.40, 0.40, 0.40), mix(0.45, b, 1.0 - smoothstep(0.02, 0.055, fw))); c = mix(c, vec3(0.42), step(q.y, 0.07)); }
	}
	else if (k == 8 || k == 14) {      // carteles
		float cual = floor(fract(r1 * 3.7 + sem * 11.0) * 8.0); vec2 z = vec2(uv.x, 1.0 - uv.y);
		vec2 a = k == 14 ? vec2((cual + 0.03 + z.x * 0.94) / 8.0, z.y * 0.495) : vec2((mod(cual, 2.0) + 0.01 + z.x * 0.98) * 0.5, 0.5 + (floor(cual * 0.5) + 0.02 + z.y * 0.96) * 0.125);
		c = texture(letras, a).rgb; e = c * mix(0.06, 1.5, night); c *= 0.75; ru = 0.35; es = 0.5;
	}
	else if (k == 10) { c = mix(vec3(0.20, 0.13, 0.08), mix(vec3(0.17, 0.24, 0.26), vec3(0.45, 0.44, 0.42), step(0.6, r0)), step(0.35, fract(r0 * 3.3))); c *= 1.0 - 0.5 * smoothstep(0.44, 0.47, max(abs(uv.x - 0.5), abs(uv.y - 0.5))); c = mix(c, vec3(0.7), caja(q - vec2(m.x - 0.12, 1.0), vec2(0.025, 0.09), 0.01)); ru = 0.45; }
	else if (k == 11) {      // el ventilador detras de su rejilla
		vec2 g = q - vec2(m.x * 0.40, m.y * 0.5); float r = length(g) / (min(m.x, m.y) * 0.44); float a = atan(g.y, g.x) + TIME * (3.0 + 5.0 * r1);
		c = vec3(0.60, 0.60, 0.57); float pal = 0.10 + 0.22 * smoothstep(-0.2, 0.6, sin(a * 3.0 + r * 1.6)); c = mix(c, vec3(pal), smoothstep(1.0 + fw * 4.0, 1.0, r)); c = mix(c, vec3(0.45), smoothstep(0.35, 0.15, abs(fract(r * 6.0) - 0.5)) * step(r, 1.0) * cerca * 0.8); c = mix(c, vec3(0.35), step(r, 0.16));
	}
	else if (k == 12) { c = vec3(0.62, 0.60, 0.52) * (0.85 + 0.25 * mancha); c *= 1.0 - 0.25 * smoothstep(0.04, 0.0, abs(fract(uv.y * 3.0) - 0.5)); ru = 0.6; }
	else {      // 13 toldo y ropa
		float t = floor(fract(r1 * 5.3) * 6.0); vec3 a = t < 1.0 ? vec3(0.42, 0.05, 0.04) : t < 2.0 ? vec3(0.05, 0.14, 0.27) : t < 3.0 ? vec3(0.06, 0.22, 0.12) : t < 4.0 ? vec3(0.62, 0.36, 0.08) : t < 5.0 ? vec3(0.60, 0.58, 0.52) : vec3(0.22, 0.30, 0.42);
		c = UV2.y > 0.5 ? mix(vec3(0.58), a, 0.42) * 0.85 : mix(a, vec3(0.66, 0.64, 0.58), step(0.5, fract(q.x / 0.62)) * step(0.4, r0)); c *= 0.85 + 0.3 * mancha;
	}
	if (k <= 1 || k == 6) {      // la mugre: chorreaduras desde arriba, humedad al pie
		c *= 1.0 - 0.17 * smoothstep(0.56, 0.30, chorro) * smoothstep(0.40, 0.62, texture(ruido, p * 0.021 + sem * 3.0).g); c *= 0.84 + 0.30 * mancha; c *= mix(0.74, 1.0, smoothstep(0.0, 1.1, lp.y + mancha * 0.7 - 0.25));
	}
	if (an.y > 0.7 && n.y > 0.0) { c = mix(c, vec3(0.82, 0.88, 0.97), step(0.2, shib_snow) * shib_snow * 0.92); }
	if (mundo_real < 0.5) { float g = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(g), c, 1.25) * 1.12; }
	float moja = wetness * (k == 3 || k == 7 || k == 8 || k == 14 ? 0.0 : 1.0) * smoothstep(0.5, 0.95, ve); c *= mix(1.0, 0.72, moja); ru = mix(ru, ru * 0.55, moja);
	float so = mix(0.35, 1.0, ve); ALBEDO = c; AO = so; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = ru; SPECULAR = es; METALLIC = me;
	EMISSION = e * corriente(wp) + city_light(wp, normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz)) * c * 0.8 + c * vec3(0.05, 0.06, 0.11) * night * so;
}
