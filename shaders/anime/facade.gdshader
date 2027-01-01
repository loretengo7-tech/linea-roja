shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/facade.gdshader
#define ANIME
// Edificio procedural con "interior mapping": cada ventana muestra una habitacion con profundidad sin geometria extra.
// La malla es un cubo unitario escalado; INSTANCE_CUSTOM lleva 4 semillas.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
global uniform float night;
global uniform float wetness;
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#include "res://shaders/city_led.gdshaderinc"
#include "res://shaders/vidriera.gdshaderinc"
varying vec2 pm;
varying flat vec4 seed;
varying flat vec2 dims;
varying vec3 vdir;
varying flat float is_roof;
varying float wy;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() {
	seed = INSTANCE_CUSTOM;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 n = NORMAL;
	is_roof = step(0.5, abs(n.y));
	vec3 tg = abs(n.x) > 0.5 ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0);
	float w = abs(n.x) > 0.5 ? sc.z : sc.x;
	dims = vec2(w, sc.y);
	pm = vec2((dot(VERTEX, tg) + 0.5) * w, (VERTEX.y + 0.5) * sc.y);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wy = wp.y;
	vec3 v = wp - CAMERA_POSITION_WORLD;
	vdir = vec3(dot(v, MODEL_MATRIX[0].xyz / sc.x * tg.x + MODEL_MATRIX[2].xyz / sc.z * tg.z), v.y,
		-dot(v, MODEL_MATRIX[0].xyz / sc.x * n.x + MODEL_MATRIX[2].xyz / sc.z * n.z));
}
void fragment() {
	vec3 wall = mix(vec3(0.34, 0.33, 0.32), mix(vec3(0.16, 0.17, 0.19), vec3(0.36, 0.28, 0.22), step(0.6, seed.y)), step(0.4, seed.y));
	wall *= 0.6 + 0.8 * seed.z;
	vec3 con = texture(concrete_tex, pm * 0.17).rgb;
	if (is_roof > 0.5) {
		ALBEDO = con * 0.25; ROUGHNESS = 0.9;
	} else {
		bool curtain = seed.x > 0.58;             // Muro cortina de oficinas
		vec2 cs = curtain ? vec2(1.35, 3.5) : vec2(1.9 + seed.w * 0.9, 3.0);
		cs.x = dims.x / max(floor(dims.x / cs.x), 1.0);
		vec2 g = pm / cs;
		vec2 id = floor(g);
		vec2 f = fract(g);
		vec2 lo = curtain ? vec2(0.03, 0.05) : vec2(0.17, 0.26);
		vec2 hi = curtain ? vec2(0.97, 0.90) : vec2(0.83, 0.84);
		bool shop = pm.y < 4.2 && wy < 6.0;
		if (shop) { cs = vec2(cs.x * 2.0, 4.2); g = pm / cs; id = vec2(floor(g.x), -1.0); f = fract(g); lo = vec2(0.04, 0.06); hi = vec2(0.96, 0.80); }
		vec2 fw = fwidth(g);
		vec2 e = smoothstep(lo - fw, lo + fw, f) * smoothstep(hi + fw, hi - fw, f);
		float win = e.x * e.y;
		float far = clamp(max(fw.x, fw.y) * 1.8 - 0.5, 0.0, 1.0);
		float h = hash(vec3(id, seed.x * 91.0));
		float h2 = hash(vec3(id.yx + 7.0, seed.y * 53.0));
		float lit = step(1.0 - (curtain ? 0.40 : 0.27) * (0.5 + seed.z), curtain ? mix(h, hash(vec3(id.y, 3.0, seed.w * 77.0)), 0.55) : h);
		if (shop) { lit = step(0.18, h); }
		vec3 warm = mix(vec3(1.0, 0.58, 0.26), vec3(0.70, 0.86, 1.0), step(curtain ? 0.3 : 0.78, h2));
		// Interseccion del rayo con la habitacion
		vec3 d = normalize(vdir);
		vec3 rm = vec3(cs, shop ? 3.4 : 4.2);
		vec3 o = vec3(f * cs, 0.0);
		vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
		vec3 tt = (step(vec3(0.0), d) * rm - o) * inv;
		bool hy = tt.y <= tt.x && tt.y <= tt.z; bool hz = !hy && tt.z <= tt.x; float tm = hy ? tt.y : (hz ? tt.z : tt.x);
		vec3 hp = o + d * tm;
		vec3 room = mix(vec3(0.55, 0.5, 0.45), vec3(0.4, 0.45, 0.5), h2);
		if (hy) { room *= d.y > 0.0 ? 1.15 : 0.45; } else if (hz) { room *= 0.8 + 0.3 * step(0.5, hash(vec3(floor(hp.xy * 1.6), h * 31.0))); }
		room *= 0.30 + 0.90 * smoothstep(0.0, rm.y, hp.y);
		if (hy && d.y > 0.0) { room += vec3(1.6) * (1.0 - smoothstep(0.03, 0.11, max(fw.x, fw.y))) * step(abs(fract(hp.x * 0.55) - 0.5), 0.07) * step(abs(fract(hp.z * 0.5) - 0.5), 0.36); }
		if (!hy) {
			vec2 wu = vec2(hz ? hp.x : hp.z + 7.0, hp.y);
			vec2 fu = floor(wu * vec2(2.2, 2.6));
			float fh = hash(vec3(fu.x, h * 57.0, h2 * 9.0));
			room *= mix(1.0, 0.18 + 0.4 * fh, step(hp.y, 0.7 + 1.3 * fh) * float(!shop));
			if (shop) {
				float rub = hash(vec3(floor(id.x / 2.0), seed.x * 47.0, 11.0)); float mpp = max(fwidth(pm.x), fwidth(pm.y)); float es = SALA.x / cs.x * 0.5;
				room = vitrina(vec3((mod(id.x, 2.0) + f.x) * cs.x * es, f.y * cs.y * 0.88, 0.0), d * vec3(es, 0.88, 1.0), vec2(0.0, SALA.x), rub, mpp, 8);
			}
		}
		float blind = float(!shop) * step(0.62, h2) * step(1.0 - fract(h2 * 7.0) * 0.8, (f.y - lo.y) / (hi.y - lo.y));
		room = mix(room, vec3(0.6, 0.57, 0.5), blind);
		vec3 inside = room * (shop ? mix(vec3(1.0), warm, 0.22) : warm) * lit;
		vec3 glass = mix(vec3(0.02, 0.026, 0.03), vec3(0.05, 0.07, 0.075), seed.w);
		wall *= con * 1.5 * (0.8 + 0.2 * smoothstep(0.0, 6.0, pm.y));
		wall *= mix(1.0, 0.7, smoothstep(0.05, 0.0, f.y) * float(!curtain));
		ALBEDO = mix(wall, glass + room * (shop ? 0.42 : 0.10) * (1.0 - night), win);
		ROUGHNESS = mix(mix(0.85, 0.5, wetness), 0.07, win * (1.0 - far));
		SPECULAR = mix(0.3, 0.9, win);
		METALLIC = curtain ? 0.35 * win : 0.0;
		float pw = (0.25 + 1.0 * hash(vec3(id.y, id.x, 5.0))) * (shop ? 1.25 : 1.0);
		vec3 avg = vec3(0.30, 0.25, 0.2) * 0.38 * (0.5 + seed.z) * 0.5;
		EMISSION = mix(inside * win * pw, avg, far) * mix(shop ? 0.22 : 0.05, 1.0, night);
#ifdef ANIME
		if (shop) {      // locales con toldo de color y luz que no se quema
			vec3 tn = LED_PAL[int(h * 7.99)]; float toldo = smoothstep(0.80 - fw.y, 0.80 + fw.y, f.y) * smoothstep(0.98 + fw.y, 0.98 - fw.y, f.y);
			EMISSION = tope(EMISSION * 0.48 * mix(vec3(1.0), tn * 1.3 + 0.25, 0.45));
			vec3 tc = mix(tn, vec3(0.9), step(0.5, fract(pm.x * 1.1)) * 0.7 * (1.0 - far)); wall = mix(wall, tc * 0.7, toldo); ALBEDO = mix(ALBEDO, tc * 0.7, toldo); EMISSION += tc * toldo * 0.30 * night;
		}
#endif
		// Resplandor de la calle en la base de las fachadas
		EMISSION += wall * vec3(1.0, 0.55, 0.45) * exp(-pm.y / 10.0) * 1.5 * night * step(wy, 60.0) * (1.0 - win);
		// Torres iluminadas: el mismo repertorio de LED que la ciudad abierta
		float pick = hash(vec3(seed.x * 37.0, seed.y * 19.0, seed.w * 71.0));
		if (night > 0.3 && dims.y > 16.0 && pick < 0.82 && !(pm.y < 4.6 && wy < 6.0)) {
			float on = smoothstep(0.3, 0.8, night); int ca = int(hash(vec3(seed.z * 91.0, 2.0, 7.0)) * 7.99); vec3 a1 = LED_PAL[ca]; vec3 a2 = LED_PAL[(ca + 1 + int(seed.w * 5.9)) % 8];
			int pr = int(pick / 0.82 * 6.99); float topd = dims.y - pm.y;
			EMISSION *= mix(1.0, pr == 4 ? 0.35 : 0.85, on);
			EMISSION += led_program(pr, a1, a2, pm, wy, dims, cs, fw, seed.x) * 0.55 * on;
			EMISSION += (ALBEDO * 0.7 + 0.01) * (a1 * 0.6 * exp(-pm.y * 0.09) + a2 * 0.4 * exp(-topd * 0.14)) * on;
			EMISSION += mix(a1, vec3(1.0), 0.12) * smoothstep(0.55 + fwidth(pm.y), 0.35, abs(topd - 0.7)) * 1.7 * on;
		}
		// Baliza roja de altura
		EMISSION += vec3(3.0, 0.05, 0.02) * step(dims.y - 0.9, pm.y) * step(70.0, dims.y) * step(abs(f.x - 0.5), 0.1) * step(0.75, h) * (0.5 + 0.5 * sin(TIME * 2.0 + seed.x * 6.0)) * night;
	}
}
