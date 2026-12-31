shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/water.gdshader
#define ANIME
// Mar, lago y costa de las carreras.
render_mode specular_schlick_ggx, cull_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D n_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.01, 0.055, 0.085);
uniform vec3 shallow : source_color = vec3(0.04, 0.22, 0.22);
uniform vec3 sand : source_color = vec3(0.62, 0.52, 0.38);
#ifndef ANIME
uniform sampler2D plano : hint_default_black, filter_linear, repeat_disable;      // lo que ve la camara espejada (src/graphics/reflejo_agua.gd)
uniform float plano_k = 0.0; uniform float plano_y = 0.0;
#endif
varying vec3 wp; varying float crest; varying float lamina;
global uniform vec2 oleada;            // reloj de la ola y hasta donde sube (src/world/oleaje.gd)
// La ola que trepa por la arena y vuelve: la misma cuenta que Oleaje.sube.
float sube(vec2 p) {
	float f = oleada.x / 7.5 + sin(p.x * 0.021) * 0.30 + sin(p.y * 0.017 + 1.0) * 0.36; float s = fract(f);
	return oleada.y * (s < 0.34 ? smoothstep(0.0, 0.34, s) : 1.0 - smoothstep(0.34, 1.0, s)) * (0.68 + 0.32 * sin(floor(f) * 2.4));
}
// COLOR.r = cercania de la orilla (1 = borde), COLOR.g = cuanto se levanta la malla (0 en las mallas gruesas), COLOR.b = metros de arena por encima del agua
// Oleaje: cuatro trenes de olas. Devuelve la pendiente (xy) y la altura (z), en metros.
vec3 swell(vec2 p, float near) {
	vec3 o = vec3(0.0); float mar = 1.0 + 1.1 * rain_amount;      // con temporal el mar se levanta
	const vec2 D[4] = { vec2(0.10, -0.995), vec2(-0.42, -0.907), vec2(0.62, -0.785), vec2(0.93, -0.36) };
	const float L[4] = { 19.0, 11.3, 6.7, 3.9 }; const float A[4] = { 0.17, 0.10, 0.052, 0.028 };
	for (int i = 0; i < 4; i++) {
		float k = TAU / L[i]; float f = dot(D[i], p) * k - sqrt(9.8 * k) * TIME * 0.8 + float(i) * 1.7; float a = A[i] * mar * (i < 2 ? near : 1.0);
		float s = sin(f); o.z += a * s; o.xy += D[i] * (a * k * cos(f) * (1.0 + 0.5 * s));      // cresta mas filosa que el valle
	}
	return o;
}
float cell(vec2 p) {      // distancia al borde entre celdas que se mueven: la red de luz del fondo
	vec2 g = floor(p); vec2 f = p - g; float a = 9.0; float b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); vec2 h = fract(sin(vec2(dot(g + o, vec2(127.1, 311.7)), dot(g + o, vec2(269.5, 183.3)))) * 43758.5453);
		vec2 d = o + 0.5 + 0.42 * sin(TIME * 0.9 + TAU * h) - f; float l = dot(d, d); if (l < a) { b = a; a = l; } else if (l < b) { b = l; }
	}
	return sqrt(b) - sqrt(a);
}
global uniform vec4 luna;              // hacia donde esta y cuanto alumbra
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; crest = 0.0;
	if (COLOR.g > 0.01) { crest = swell(wp.xz, 1.0).z * COLOR.g; VERTEX.y += crest; wp.y += crest; }
	lamina = 1.0;
	if (COLOR.r > 0.70 && abs(wp.y - crest + 1.6) < 0.5) {      // solo el mar
		float u = sube(wp.xz) * smoothstep(0.70, 0.97, COLOR.r); crest += u; VERTEX.y += u; wp.y += u; lamina = u + (1.0 - COLOR.r) * 4.0 - COLOR.b;
	}
}
void fragment() {
	vec2 p = wp.xz; float shore = COLOR.r;
	float far = -VERTEX.z; float dist = clamp(far / 900.0, 0.0, 1.0);
	float edge = smoothstep(0.62, 0.98, shore);                       // donde el agua es una lamina sobre la arena
	vec3 sw = swell(p, 1.0 - 0.7 * edge) * (1.0 - smoothstep(120.0, 620.0, far));
	vec3 a = texture(n_tex, p * 0.021 + TIME * vec2(0.010, 0.006)).rgb;
	vec3 b = texture(n_tex, p.yx * 0.0067 - TIME * vec2(0.004, 0.0055)).rgb;
	vec3 c = texture(n_tex, p * 0.093 + TIME * vec2(-0.02, 0.013)).rgb;
	vec3 d = texture(n_tex, p.yx * 0.31 + TIME * vec2(0.035, -0.028)).rgb;
	float close = 1.0 - smoothstep(8.0, 60.0, far);
	vec2 n = (a.rg + b.rg * 1.4 + c.rg * 0.6 - 1.5) * mix(0.21, 0.13, dist) + (d.rg - 0.5) * 0.26 * close - sw.xy * 1.25;
#ifdef ANIME
	n = (a.rg + b.rg * 1.4 + c.rg * 0.6 - 1.5) * mix(0.42, 0.16, dist) + (d.rg - 0.5) * 0.34 * close - sw.xy * 1.25; n *= 0.42;      // superficie mas lisa: el dibujo lo hacen las pinceladas
#endif
	vec3 nb = NORMAL;
	NORMAL = normalize(nb + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz);
	vec3 arriba = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;      // una ola no puede reflejar lo que hay debajo del horizonte: salian manchas marrones
	for (int i = 0; i < 2; i++) { float baja = dot(reflect(-VIEW, NORMAL), arriba); if (baja < 0.05) { NORMAL = normalize(NORMAL + arriba * (0.05 - baja) * 0.75); } }
	float nv = clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	// Cuerpo del agua: mas claro donde es baja, mirando hacia abajo y en la cresta, que deja pasar la luz
	float lit = 1.0 - 0.85 * night;
	vec3 body = mix(deep, shallow, clamp(shore * 0.85 + 0.20 * nv, 0.0, 1.0));
	body += shallow * clamp(sw.z * 2.2 + 0.12, 0.0, 0.7) * (0.45 + 0.55 * (1.0 - nv)) * lit * (1.0 - smoothstep(60.0, 300.0, far));
#ifdef ANIME
	// Pintado: dos azules, pinceladas claras que se estiran con la ola y el horizonte aclarado
	float s1 = texture(noise_tex, vec2(p.x * 0.011, p.y * 0.034) + n * 0.05 + TIME * vec2(0.003, 0.005)).r;
	float s2 = texture(noise_tex, vec2(p.x * 0.034, p.y * 0.110) - n * 0.08 - TIME * vec2(0.004, 0.006)).b;
	float fade = 1.0 - smoothstep(90.0, 700.0, far);
	body = mix(vec3(0.012, 0.150, 0.330), vec3(0.050, 0.420, 0.520), smoothstep(0.25, 0.80, shore + 0.25 * (s1 - 0.5)));
	body = mix(body, body * 1.45 + vec3(0.0, 0.03, 0.04), smoothstep(0.52, 0.56, s1) * 0.65 * (0.35 + 0.65 * fade));
	body = mix(body, vec3(0.34, 0.72, 0.80), smoothstep(0.66, 0.69, s2) * 0.55 * fade);
	body = mix(body, vec3(0.16, 0.42, 0.62), smoothstep(0.15, 1.0, dist) * 0.75);
#endif
	// Orilla: se ve la arena con la red de luz moviendose
	if (edge > 0.01 && far < 160.0) {
		vec2 q = p + n * 1.6 + (texture(noise_tex, p * 0.09 + TIME * 0.01).rg - 0.5) * 2.2;      // torcida: derecha parecia barro rajado
		float w = 0.55 * smoothstep(0.20, 0.0, cell(q * 0.95)) + 0.45 * smoothstep(0.22, 0.0, cell(q * 1.71 + 4.0));
		vec3 bed = sand * (0.42 + 0.10 * texture(noise_tex, p * 0.11).r) * vec3(0.72, 0.95, 0.90) + vec3(0.20, 0.23, 0.18) * w * lit * close;
		body = mix(body, bed, edge * (0.35 + 0.5 * nv));
	}
	// Espuma: tres lineas que avanzan a la orilla y se deshilachan, y penachos sueltos mar adentro
	float lace = texture(noise_tex, p * 0.16 + n * 0.10 + TIME * 0.012).b; float lump = texture(noise_tex, p * 0.021 - TIME * 0.004).r;
	float roll = fract(shore * 3.4 - TIME * 0.055 + lump * 0.55); float line = smoothstep(0.62, 0.97, roll) * (1.0 - smoothstep(0.985, 1.0, roll));
	float foam = smoothstep(0.52, 0.90, shore) * line * smoothstep(0.62 - 0.40 * line, 0.72, lace + 0.25 * line);
	foam += smoothstep(0.955, 0.995, shore) * smoothstep(0.42, 0.62, lace) * 0.5;
	foam += smoothstep(0.17, 0.27, sw.z) * smoothstep(0.56, 0.68, lace) * smoothstep(0.52, 0.66, lump) * 0.55 * (1.0 - edge);
	foam += rain_amount * smoothstep(0.28, 0.66, sw.z) * smoothstep(0.38, 0.76, lace) * 0.9 * (1.0 - edge);      // borregos que rompen en las crestas
	foam += rain_amount * smoothstep(0.50, 0.85, texture(noise_tex, vec2(dot(p, vec2(0.93, 0.36)) * 0.020, dot(p, vec2(-0.36, 0.93)) * 0.075) + n * 0.05 + TIME * vec2(-0.03, 0.0)).r) * smoothstep(0.45, 0.70, lace) * 0.30 * close;      // vetas de espuma peinadas por el viento
	if (lamina < 0.12) {      // la ola sobre la arena: borde festoneado, una puntilla fina y espuma que se deshace detras
		float fes = texture(noise_tex, p * 0.33).r * 0.6 + texture(noise_tex, p * 1.1 + 0.3).b * 0.4; float bo = lamina - (fes - 0.32) * 0.085;
		if (bo < 0.0) { discard; }
		foam *= smoothstep(0.02, 0.12, lamina) * 0.6; foam += smoothstep(0.010, 0.002, bo) * 0.85 + smoothstep(0.075, 0.0, bo) * smoothstep(0.50, 0.66, texture(noise_tex, p * 0.55 + TIME * 0.02).b) * 0.7;
	}
	foam = clamp(foam, 0.0, 1.0) * (1.0 - dist);
#ifdef ANIME
	body = mix(body, mix(vec3(dot(body, vec3(0.25, 0.55, 0.20))), body, 0.42) * vec3(0.74, 0.80, 0.86), 0.9 * rain_amount);      // con temporal el agua se pone de plomo
#endif
	ALBEDO = mix(body, vec3(0.82, 0.86, 0.87), foam);
	ROUGHNESS = mix(0.05 + 0.05 * (1.0 - close) + dist * 0.18 + 0.10 * rain_amount, 0.85, foam);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	EMISSION = body * 0.05 * lit;
	if (luna.w > 0.01) {      // el camino de la luna: brilla cada pedacito de ola que queda justo en el angulo para espejarla; las olas lo rompen y lo mueven
		vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz; vec3 h = v + luna.xyz; vec2 va = normalize(v.xz + vec2(1e-4));
		vec2 fino = texture(n_tex, p * 0.83 + TIME * vec2(0.05, -0.07)).rg + texture(n_tex, p.yx * 1.9 - TIME * vec2(0.09, 0.06)).rg - 1.0;
		vec2 falta = h.xz / max(h.y, 0.02) - n * 1.3; vec2 q = vec2(dot(falta, va) * 0.42, dot(falta, vec2(-va.y, va.x)));      // a lo largo de la mirada se estira
		float base = exp(-dot(q, q) / 0.022); q += fino * mix(0.42, 0.95, close); float chispa = smoothstep(0.10, 0.0, dot(q, q) * mix(6.0, 9.0, close)) * mix(1.0, 0.8, close);
		EMISSION += vec3(0.80, 0.88, 1.0) * (base * 0.035 + chispa * (0.10 + base) * 1.1) * luna.w * (1.0 - foam);
	}
#ifndef ANIME
	if (plano_k > 0.0 && abs(wp.y - crest - plano_y) < 0.4) {      // reflejo plano: la orilla y el cielo, corridos por cada ola
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + vec2(n.x, -abs(n.y) * 1.6) * mix(0.055, 0.020, dist) * smoothstep(0.5, 12.0, far);
		float fe = 0.02 + 0.98 * pow(1.0 - clamp(dot(VIEW, normalize(mix(nb, NORMAL, 0.5))), 0.0, 1.0), 5.0); float k = plano_k * (1.0 - foam) * (1.0 - 0.5 * rain_amount);
		EMISSION += min(texture(plano, clamp(uv, 0.002, 0.998)).rgb, vec3(4.0)) * fe * k; SPECULAR *= 1.0 - 0.80 * k; ALBEDO *= 1.0 - fe * k;
	}
#endif
	if (night * city_k > 0.02) {      // la costa encendida se estira sobre el agua en columnas de color
		vec3 r = reflect((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, normalize(vec3(n.x * 0.35, 1.0, n.y * 0.35)));
		r.y = max(r.y, 0.004); vec3 e = vec3(0.0);
		if (r.z < 0.0 && wp.z > 395.0) {
			for (int i = 0; i < 2; i++) {
				float z = i == 0 ? 352.0 : 150.0; float t = (wp.z - z) / -r.z; vec2 h = vec2(wp.x + r.x * t, z); float y = r.y * t;
				vec4 f = textureLod(city_face, map_uv(h), 0.0); float c = chash(vec2(floor(h.x / 3.0), float(i)));
				e = mix(e, f.rgb * (0.35 + 1.2 * c), smoothstep(f.a * 340.0 + 14.0, f.a * 340.0 - 14.0, y) * step(0.01, f.a) * (i == 0 ? 1.0 : step(dot(e, vec3(1.0)), 0.02)));
			}
		} else if (r.z > 0.0) {
			float t = (1700.0 - wp.z) / r.z; float x = wp.x + r.x * t; float y = r.y * t; float xw = x / 42.0 + (n.x - 0.0) * 0.6; float id = floor(xw); float hh = chash(vec2(id, 4.0)); float edge = smoothstep(0.0, 0.28, fract(xw)) * smoothstep(1.0, 0.72, fract(xw));
			vec3 pc = hh < 0.3 ? vec3(1.0, 0.55, 0.16) : (hh < 0.55 ? vec3(0.05, 0.7, 1.0) : (hh < 0.8 ? vec3(1.0, 0.12, 0.5) : vec3(0.45, 0.2, 1.0)));
			e = pc * (1.0 - 0.9 * rain_amount) * smoothstep(60.0 + 190.0 * hh, 20.0, y) * step(0.35, chash(vec2(id, 9.0))) * 0.40 * edge * (0.6 + 0.8 * chash(vec2(floor(t / 9.0), id)));
		}
		float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 4.0);
		EMISSION += (e * fr * 1.5 + glow_at(wp.xz) * 0.02) * night * (1.0 - foam);
	}
}
