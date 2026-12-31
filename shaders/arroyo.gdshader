shader_type spatial;
// Agua dulce, con mapa de flujo: arroyos que corren y pantanos quietos (src/pais/pais_mundo.gd). UV = metros a lo ancho y a lo largo;
// COLOR.r = espuma por la pendiente, COLOR.g = 1 en la orilla, COLOR.b = 1 agua quieta.
render_mode specular_schlick_ggx, cull_disabled, shadows_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 flota = vec4(0.95, 0.66, 0.74, 0.5);      // lo que baja con la corriente: petalos en primavera, hojas en otoño; w = cuanto
global uniform vec4 pisa_agua;      // donde se pisa: x, z, cuanto barro y hasta donde (src/world/fauna.gd)
uniform vec4 piedras[8];             // las que estan metidas en el agua cerca de quien mira (src/world/arroyo.gd): x, z, radio, hacia donde corre
uniform int cuantas = 0;
uniform float crecida = 0.0;         // 1 = marron y cargada, despues de una lluvia fuerte
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = -VERTEX.z; float cerca = 1.0 - smoothstep(30.0, 140.0, far); float quieta = COLOR.b; vec2 p = wp.xz;
	// Mapa de flujo: cada punto tiene su corriente (rapida al medio, lenta y con remolinos en la orilla). Dos fases que se turnan llevan el
	// dibujo un trecho corto y vuelven: asi las zonas de distinta velocidad no lo estiran.
	float orilla = smoothstep(0.35, 1.0, COLOR.g); vec2 re = texture(noise_tex, p * 0.062).rg - 0.5;
	vec2 flujo = vec2(re.x * 2.6 * (0.35 + orilla), (0.9 + COLOR.r * 3.2) * mix(1.0, 0.18, orilla) + re.y * 2.2 * orilla);
	float f0 = fract(TIME * 0.42 + re.y * 0.8); float f1 = fract(f0 + 0.5); float mz = abs(1.0 - 2.0 * f0); vec2 u0 = UV - flujo * (f0 - 0.5) * 2.4; vec2 u1 = UV - flujo * (f1 - 0.5) * 2.4 + 7.3;
	float choca = 0.0; float calma = 0.0; vec2 empuja = vec2(0.0);
	if (cerca > 0.02 && quieta < 0.5) {
		for (int i = 0; i < cuantas; i++) {      // la corriente se abre, hace colchon del lado de arriba, una V para abajo y atras queda un remanso
			vec4 q = piedras[i]; vec2 e = p - q.xy; float l2 = dot(e, e); float r = q.z; if (l2 > r * r * 64.0) { continue; }
			vec2 dr = vec2(cos(q.w), sin(q.w)); float al = dot(e, dr); float ac = dot(e, vec2(-dr.y, dr.x)); float l = sqrt(l2); float lado = ac < 0.0 ? -1.0 : 1.0;
			float k = clamp(r * r / max(l2, r * r * 0.6), 0.0, 1.0); empuja += vec2(lado * k * smoothstep(-2.5, 0.0, al / r) * step(al, r * 2.0), -k * (al < 0.0 ? 0.8 : 1.1));
			float va = al / r; float ancho = r * (0.85 + max(va, 0.0) * 0.30); float hilo = 1.0 - smoothstep(0.0, r * (0.26 + 0.05 * max(va, 0.0)), abs(abs(ac) - ancho));
			choca += (1.0 - smoothstep(r * 0.95, r * 1.45, l)) * smoothstep(0.7, -0.4, va) + hilo * step(0.0, va) * (1.0 - smoothstep(1.0, 6.5, va)) * 0.85;
			choca += (1.0 - smoothstep(r * 0.92, r * 1.12, l)) * 0.7;
			calma += (1.0 - smoothstep(ancho * 0.6, ancho, abs(ac))) * smoothstep(0.2, 0.9, va) * (1.0 - smoothstep(1.6, 4.5, va));
		}
		flujo += empuja * vec2(1.3, flujo.y * 0.75);
	}
	const vec2 E1 = vec2(0.22, 0.055); const vec2 E2 = vec2(0.41, 0.11);
	float a = mix(texture(noise_tex, u0 * E1).r, texture(noise_tex, u1 * E1).r, mz); float b = mix(texture(noise_tex, u0 * E2 + vec2(0.3, a * 0.1)).b, texture(noise_tex, u1 * E2 + vec2(0.3, a * 0.1)).b, mz);
	float c = texture(noise_tex, p * 0.045 + TIME * vec2(0.004, 0.003)).r; float d = texture(noise_tex, p.yx * 0.11 - TIME * vec2(0.006, 0.004)).b;
	vec3 rio = mix(vec3(0.035, 0.23, 0.25), vec3(0.13, 0.47, 0.46), smoothstep(0.30, 0.70, a + COLOR.g * 0.30)); rio = mix(rio, vec3(0.48, 0.80, 0.82), smoothstep(0.60, 0.66, b) * 0.55 * cerca);
	float esp = clamp(smoothstep(0.78 - COLOR.r * 0.38, 0.84 - COLOR.r * 0.30, b + COLOR.g * 0.10), 0.0, 1.0) * (0.35 + 0.65 * COLOR.r);
	if (choca > 0.02) {      // blanca y rota en grumos que la corriente arrastra, no un velo
		float fi = mix(texture(noise_tex, u0 * 0.93).g, texture(noise_tex, u1 * 0.93).g, mz) * 0.45 + b * 0.35 + a * 0.20; float um = mix(0.74, 0.35, clamp(choca, 0.0, 1.0));
		esp = max(esp, smoothstep(um, um + 0.07, fi) * (0.75 + 0.25 * COLOR.r));
	}
	esp *= 1.0 - 0.6 * clamp(calma, 0.0, 1.0);
	float cre = crecida * (0.88 + 0.35 * (a - 0.5)); rio = mix(rio, mix(vec3(0.20, 0.125, 0.050), vec3(0.42, 0.285, 0.135), smoothstep(0.30, 0.70, a)), clamp(cre, 0.0, 0.92)); esp = clamp(esp * (1.0 + crecida * 0.6), 0.0, 1.0);
	vec3 lag = mix(vec3(0.030, 0.095, 0.060), vec3(0.085, 0.19, 0.11), smoothstep(0.35, 0.65, c)); lag = mix(lag, vec3(0.24, 0.42, 0.40), smoothstep(0.60, 0.68, d) * 0.45 * cerca); lag = mix(lag, vec3(0.20, 0.34, 0.05), smoothstep(0.62, 0.67, c) * smoothstep(0.45, 0.6, d) * 0.8);
	vec3 col = mix(rio, lag, quieta); esp *= 1.0 - quieta;
	vec2 n = mix(vec2(a - 0.5, b - 0.5), vec2(c - 0.5, d - 0.5) * 0.5, quieta) * 0.55 * cerca; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz);
	float turbio = 0.0; float aro = 0.0;
	if (rain_amount > 0.03 && cerca > 0.02) {      // aros de cada gota: uno por celda, que nace, se abre y se apaga
		vec2 g = p * 2.6; vec2 ce = floor(g); vec2 az = fract(sin(vec2(dot(ce, vec2(41.3, 289.1)), dot(ce, vec2(163.7, 77.9)))) * 24634.63); float ed = fract(TIME * 1.15 + az.x * 7.0);
		vec2 e = fract(g) - 0.5 - (az - 0.5) * 0.4; float l = length(e); float vale = step(az.y, 0.25 + rain_amount * 0.75) * (1.0 - ed) * (1.0 - smoothstep(12.0, 40.0, far));
		float on = 1.0 - smoothstep(0.0, 0.055, abs(l - ed * 0.34)); aro = on * vale; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(e.x, 0.0, e.y, 0.0)).xyz / max(l, 0.05) * on * vale * 0.35);
	}
	if (pisa_agua.z > 0.0) {      // aros que se abren desde las piernas y el barro que se levanta del fondo
		vec2 e = p - pisa_agua.xy; float l = length(e); float ra = pisa_agua.w * 1.5; float va = pisa_agua.z * smoothstep(ra, ra * 0.25, l) * (0.45 + 0.9 * smoothstep(0.35, 0.65, a)) * smoothstep(0.05, 0.25, l) * cerca;
		float fa = l * 17.0 - TIME * 9.0 + (a - 0.5) * 4.0; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(e.x, 0.0, e.y, 0.0)).xyz / max(l, 0.05) * cos(fa) * 0.30 * va);
		aro = max(aro, smoothstep(0.62, 0.95, sin(fa)) * va); turbio = pisa_agua.z * smoothstep(pisa_agua.w * 1.35, pisa_agua.w * 0.2, l + (b - 0.5) * 1.1);
		col = mix(col, vec3(0.20, 0.145, 0.075), turbio * 0.80);
	}
	float nv = clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	ALBEDO = mix(col, vec3(0.86, 0.92, 0.93), esp) * mix(1.0, 0.55, night); EMISSION = mix(vec3(0.20, 0.34, 0.42), vec3(0.01, 0.02, 0.05), night) * pow(1.0 - nv, 4.0) * 0.6;
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.80, 0.82) * mix(1.0, 0.45, night), aro * 0.38);
	if (cerca > 0.02 && flota.w > 0.01) {      // van con el agua y se juntan contra la orilla, donde casi no corre
		float va = TIME * mix(0.85, 0.12, orilla) * (1.0 - quieta); vec2 g = vec2(UV.x + re.x * 0.8, UV.y - va) * 3.1; vec2 ce = floor(g); vec2 az = fract(sin(vec2(dot(ce, vec2(127.1, 311.7)), dot(ce, vec2(269.5, 183.3)))) * 43758.5);
		float gi = az.x * 6.28 + TIME * 0.35 * (az.y - 0.5); vec2 q = fract(g) - 0.5 - (az - 0.5) * 0.5; q = vec2(q.x * cos(gi) - q.y * sin(gi), q.x * sin(gi) + q.y * cos(gi));
		float pe = smoothstep(0.125, 0.095, length(q * vec2(1.0, 1.7) + vec2(0.0, q.x * q.x * 2.0))) * step(1.0 - flota.w * (0.16 + 0.5 * orilla), az.y) * cerca;
		ALBEDO = mix(ALBEDO, flota.rgb * (0.75 + 0.35 * az.x) * mix(1.0, 0.4, night), pe); esp = max(esp, pe);
	}
	EMISSION *= 1.0 - 0.7 * crecida; ROUGHNESS = mix(mix(0.10, 0.55, crecida), 0.8, esp); SPECULAR = mix(0.5, 0.14, crecida * (1.0 - quieta)); ALPHA = mix(mix(0.60, 0.92, 1.0 - nv * 0.7) * mix(1.0, 0.50, smoothstep(0.55, 1.0, COLOR.g) * (1.0 - quieta)), 0.95, max(max(esp, max(turbio, crecida * 0.95) * 0.9), quieta * 0.45));
	float ll = clamp(rain_amount * 1.4, 0.0, 1.0);      // con lluvia el cielo es gris y la superficie esta picada: refleja mucho menos
	ALBEDO *= 1.0 - 0.38 * ll; EMISSION *= 1.0 - 0.7 * ll; ROUGHNESS = max(ROUGHNESS, 0.42 * ll); SPECULAR *= 1.0 - 0.72 * ll;
}
