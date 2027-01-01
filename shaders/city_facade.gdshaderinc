#include "res://shaders/city.gdshaderinc"
#include "res://shaders/city_led.gdshaderinc"
#include "res://shaders/vidriera.gdshaderinc"
#include "res://shaders/vela.gdshaderinc"
#ifndef ANIME
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
uniform sampler2D greeble_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec2 pm;
varying flat vec4 seed;
varying flat vec3 accent;
varying flat float code;
varying flat vec2 dims;
varying flat float is_roof;
varying vec3 vdir;
varying vec3 wpos;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
#ifdef ANIME
#include "res://shaders/fachada_pintada.gdshaderinc"
#endif
void vertex() {
	seed = INSTANCE_CUSTOM; accent = COLOR.rgb; code = COLOR.a;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 n = NORMAL;
	is_roof = step(0.5, abs(n.y));
	vec3 tg = abs(n.x) > 0.5 ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0);
	float w = abs(n.x) > 0.5 ? sc.z : sc.x;
	dims = vec2(w, sc.y);
	pm = vec2((dot(VERTEX, tg) + 0.5) * w, (VERTEX.y + 0.5) * sc.y);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = wpos - CAMERA_POSITION_WORLD;
	vec3 X = MODEL_MATRIX[0].xyz / sc.x; vec3 Z = MODEL_MATRIX[2].xyz / sc.z;
	vdir = vec3(dot(v, X * tg.x + Z * tg.z), v.y, -dot(v, X * n.x + Z * n.z));
}
#ifdef CUT
uniform mat4 cut_inv; uniform vec3 cut_lo; uniform vec3 cut_hi;      // hueco del departamento en el que se esta
#endif
void fragment() {
#ifdef CUT
	vec3 cq = (cut_inv * vec4(wpos, 1.0)).xyz;
	if (all(greaterThan(cq, cut_lo)) && all(lessThan(cq, cut_hi))) { discard; }
#endif
	int st = int(seed.y * 8.0 + 0.5);
#if defined(FAR) || defined(ANIME)
	vec3 con = vec3(0.44);
#else
	vec3 con = mix(vec3(0.44), texture(concrete_tex, pm * 0.17).rgb, 0.28);      // revoque parejo: la foto cruda se ve rayada
#endif
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 emi = vec3(0.0);
	vec3 alb; float rough = 0.8; float metal = 0.0; float sp = 0.35;
	if (is_roof > 0.5) {
		vec3 g = texture(greeble_tex, wpos.xz * 0.045).rgb;
		alb = con * 0.17 * (0.6 + 0.7 * g.r); rough = mix(0.9, 0.3, wetness * step(g.g, 0.5));
	} else {
		vec3 wall; vec2 cs = vec2(1.7, 3.4); vec2 lo = vec2(0.03, 0.05); vec2 hi = vec2(0.97, 0.90); float litp = 0.32; float cur = 0.0;
#ifdef FAR
		vec3 gr = vec3(0.45, 0.5, 0.06);
#else
		vec3 gr = texture(greeble_tex, pm * 0.07 + seed.x).rgb;
#endif
		if (st == 0) { wall = vec3(0.045, 0.05, 0.06); cs.x = 1.45; cur = 1.0; litp = 0.30; }
		else if (st == 1) { wall = seed.z < 0.25 ? vec3(0.42, 0.36, 0.30) : (seed.z < 0.5 ? vec3(0.34, 0.19, 0.14) : (seed.z < 0.75 ? vec3(0.23, 0.27, 0.30) : vec3(0.44, 0.43, 0.41))); cs = vec2(3.3, 3.4); lo = vec2(0.13, 0.12); hi = vec2(0.87, 0.80); litp = 0.42; }
		else if (st == 2) { wall = mix(vec3(0.13, 0.125, 0.12), vec3(0.20, 0.14, 0.11), seed.z); cs = vec2(2.5, 3.4); lo = vec2(0.24, 0.30); hi = vec2(0.76, 0.80); litp = 0.30; }
		else if (st == 3) { wall = vec3(0.028, 0.03, 0.037); cs = vec2(2.2, 3.4); lo = vec2(0.10, 0.34); hi = vec2(0.90, 0.78); litp = 0.35; cur = 0.5; }
		else if (st == 4) { wall = seed.z < 0.34 ? vec3(0.50, 0.48, 0.44) : (seed.z < 0.67 ? vec3(0.27, 0.35, 0.36) : vec3(0.46, 0.33, 0.25)); cs = vec2(3.6, 3.4); lo = vec2(0.20, 0.16); hi = vec2(0.80, 0.84); litp = 0.45; }
		else if (st == 5) { wall = vec3(0.46, 0.46, 0.45); cs = vec2(2.6, 3.4); lo = vec2(0.02, 0.22); hi = vec2(0.98, 0.86); litp = 0.36; cur = 0.3; }
		else { wall = vec3(0.09, 0.092, 0.10); cs = vec2(4.6, 5.6); lo = vec2(0.05, 0.07); hi = vec2(0.95, 0.66); litp = 0.80; }
		cs.x = dims.x / max(floor(dims.x / cs.x + 0.5), 1.0);
		vec2 g = pm / cs; vec2 id = floor(g); vec2 f = fract(g);
		bool shop = st >= 6;
		vec2 fw = fwidth(g);
		vec2 e = smoothstep(lo - fw, lo + fw, f) * smoothstep(hi + fw, hi - fw, f);
		float win = e.x * e.y;
		if (st == 4) { vec2 q = (f - 0.5) * cs; vec2 b = (hi - lo) * cs * 0.5; float rr = 0.55; float d = length(max(abs(q) - b + rr, 0.0)) - rr; win = smoothstep(0.03, -0.03, d); }
		float service = 0.0;
		if (!shop) {   // Franjas ciegas y plantas tecnicas: rompen la reticula
			float col = h3(vec3(floor(id.x / 3.0), seed.x * 31.0, 2.0));
			float fl = h3(vec3(id.y, seed.z * 17.0, 4.0));
			service = max(step(0.90, fl), step(st == 0 ? 0.92 : 0.80, col) * step(3.0, float(st) + 3.0 * step(0.5, seed.z)));
			win *= 1.0 - service;
		}
		float far = clamp(max(fw.x, fw.y) * 1.8 - 0.45, 0.0, 1.0);
		float h = h3(vec3(id, seed.x * 91.0)); float h2 = h3(vec3(id.yx + 7.0, seed.z * 53.0));
		litp = min(litp * 1.35, 0.9);
		float lit = step(1.0 - litp * (0.6 + 0.8 * seed.z), cur > 0.4 ? mix(h, h3(vec3(id.y, 3.0, seed.w * 77.0)), 0.45) : h);
		float hogar = st == 1 || st == 4 ? 1.0 : 0.35; if (!shop) { lit *= despierto(h3(vec3(id.yx + 3.0, seed.z * 71.0 + 1.0)), hogar); }
		vec3 warm = h2 < 0.45 ? vec3(1.0, 0.62, 0.30) : (h2 < 0.80 ? vec3(0.62, 0.84, 1.0) : (h2 < 0.92 ? accent * 0.9 + 0.1 : vec3(0.85, 0.35, 1.0)));
		vec2 rub = vec2(h3(vec3(floor(id.x / 2.0), seed.x * 47.0, 11.0)), h3(vec3(id.x, seed.z * 29.0, 3.0))); float mpp = max(fwidth(pm.x), fwidth(pm.y));
		float near_lamp = 1.0 - smoothstep(0.03, 0.11, max(fw.x, fw.y));      // de lejos los tubos del cielorraso titilan: se funden en el brillo medio
#ifndef FAR
		vec3 local_ = vec3(0.0);
		if (shop) { float es = SALA.x / cs.x * 0.5; vec3 dv = normalize(vdir + vec3(1e-5)); local_ = vitrina(vec3((mod(id.x, 2.0) + f.x) * cs.x * es, f.y * cs.y * 0.80, 0.0), dv * vec3(es, 0.80, 1.0), vec2(0.0, mod(id.x, 2.0) < 0.5 && id.x > floor(dims.x / cs.x + 0.5) - 1.5 ? SALA.x * 0.5 : SALA.x), rub.x, mpp, mpp > 0.045 ? 5 : 9); }
#endif
#if defined(ANIME) && !defined(FAR)
		vec3 room = shop ? local_ : cuarto_pintado((f - lo) / (hi - lo), accent, h, h2, id, (hi - lo) * cs, -1);
#elif defined(FAR)
		vec3 room = shop ? shop_mean(rub.x, f.y * 1.2) : mix(vec3(0.42, 0.38, 0.34), vec3(0.28, 0.33, 0.38), h2) * (0.45 + 0.75 * f.y);
#elif defined(LITE)
		vec3 room = mix(vec3(0.42, 0.38, 0.34), vec3(0.28, 0.33, 0.38), h2) * (0.45 + 0.75 * f.y);
		if (shop) { room = local_; }
#else
		vec3 d = normalize(vdir);
		vec3 rm = vec3(cs, shop ? 3.4 : 4.2); vec3 o = vec3(f * cs, 0.0);
		vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
		vec3 tt = (step(vec3(0.0), d) * rm - o) * inv;
		bool hy = tt.y <= tt.x && tt.y <= tt.z; bool hz = !hy && tt.z <= tt.x; float tm = hy ? tt.y : (hz ? tt.z : tt.x); vec3 hp = o + d * tm;
		vec3 room = mix(vec3(0.5, 0.46, 0.42), vec3(0.34, 0.4, 0.46), h2);
		if (hy) { room *= d.y > 0.0 ? 1.1 : 0.42; }
		room *= 0.30 + 0.90 * smoothstep(0.0, rm.y, hp.y);
		if (hy && d.y > 0.0) { room += vec3(1.7) * near_lamp * step(abs(fract(hp.x * 0.55) - 0.5), 0.07) * step(abs(fract(hp.z * 0.5) - 0.5), 0.36); }
		if (!hy) {
			vec2 wu = vec2(hz ? hp.x : hp.z + 7.0, hp.y); vec2 fu = floor(wu * vec2(2.2, 2.6)); float fh = h3(vec3(fu.x, h * 57.0, h2 * 9.0));
			if (!shop) { room *= mix(1.0, 0.18 + 0.4 * fh, step(hp.y, 0.7 + 1.3 * fh)); room += accent * 0.9 * step(0.93, fh) * step(abs(hp.y - 1.7), 0.35); }
		}
		if (shop) { room = local_; }
#endif
		float blind = step(0.66, h2) * step(1.0 - fract(h2 * 7.0) * 0.8, (f.y - lo.y) / (hi.y - lo.y)) * float(!shop);
		room = mix(room, vec3(0.55, 0.52, 0.46) * (0.7 + 0.3 * step(0.35, fract(pm.y * 9.0))), blind);
		vec3 inside = room * (shop ? mix(vec3(1.0), warm, 0.22) : warm) * lit;
		// Muro
		wall *= con * 1.6;
		if (st == 2 || st == 3 || service > 0.5) { wall *= 0.45 + 0.95 * gr.r; metal = st == 3 ? 0.55 : 0.2; rough = 0.62 - 0.25 * gr.r; emi += accent * gr.b * 0.35 * night * (1.0 - win) * (1.0 - far); }
#ifndef FAR
#ifndef ANIME
		wall *= mix(1.0, 0.55, smoothstep(0.50, 0.80, texture(noise_tex, vec2(pm.x * 0.05, pm.y * 0.016) + seed.x).b) * (st == 0 ? 0.1 : 0.35));   // chorreaduras
#endif
#endif
		wall *= 0.65 + 0.35 * smoothstep(0.0, 9.0, wpos.y);
		if (st == 1 || st == 4) {   // Losa de balcon con baranda
			float bal = step(0.4, h3(vec3(id.x, seed.x * 13.0, 9.0))) * (1.0 - service);
			float slab = smoothstep(0.045 + fw.y, 0.045 - fw.y, f.y);
			float rail = step(f.y, 0.30) * step(0.045, f.y) * (step(0.82, fract(pm.x * 7.0)) + step(0.285, f.y));
			wall = mix(wall, vec3(0.36) * con, slab * bal); win *= 1.0 - slab * bal;
			float rk = clamp(rail, 0.0, 1.0) * bal * (1.0 - far); inside *= 1.0 - rk; room *= 1.0 - rk; wall = mix(wall, vec3(0.03), rk * 0.8);
		}
		vec3 glass = mix(vec3(0.012, 0.018, 0.024), vec3(0.03, 0.045, 0.055), seed.w);
#ifdef ANIME
#ifdef FAR
		wall = tono_pared(wall, seed); glass = mix(vec3(0.10, 0.22, 0.35), vec3(0.037, 0.036, 0.105), night);
#else
		pintar_fachada(wall, glass, pm, f, cs, lo, hi, dims, service, h2, seed, 0.0);
#endif
#endif
		alb = mix(wall, glass + room * (shop ? 0.42 : 0.10) * (1.0 - night), win);
		rough = mix(mix(rough, 0.35, wetness * 0.7), 0.06, win * (1.0 - far));
		sp = mix(0.35, 0.9, win); metal = mix(metal, cur * 0.45, win);
#ifdef ANIME
		rough = 0.9; sp = 0.2; metal = 0.0; if (!shop) { inside *= vec3(1.35, 1.15, 0.90); }
#endif
		float pw = 0.25 + 1.1 * h3(vec3(id.y, id.x, 5.0)); if (shop) { pw = 0.62 + 0.25 * h2; }
		vec3 avg = mix(vec3(0.30, 0.25, 0.2), warm * 0.25, 0.4) * litp * (0.5 + seed.z) * 0.55 * (1.0 - service) * (shop ? 1.0 : mix(vela.y, vela.x, hogar));
		emi += mix(inside * win * pw, avg, far) * mix(shop ? 0.22 : 0.06, 1.0, night);
		// Iluminacion LED de la fachada (de dia queda apenas prendida la pantalla)
		float on = smoothstep(0.12, 0.55, night);
		int pk = int(code * 64.0); int pr = pk / 8; vec3 acc2 = LED_PAL[pk % 8];
		if (!shop) {
			vec3 led = led_program(pr, accent, acc2, pm, wpos.y, dims, cs, fw, seed.x);
			float dayk = pr == 4 ? 0.45 : 0.05;
			emi *= mix(1.0, pr == 4 ? 0.35 : 0.85, on);
			emi += led * mix(dayk, 0.62, on) * (1.0 + 2.5 * smoothstep(900.0, 1700.0, wpos.z));      // la otra orilla se ve a traves de mas de un kilometro de aire
			// Bañadores: suben desde cada basamento y bajan desde la corona
			float topd = dims.y - pm.y;
			vec3 wash = accent * 0.70 * exp(-pm.y * 0.09) + acc2 * 0.45 * exp(-topd * 0.14);
			emi += (alb * 0.75 + 0.012) * wash * on * (pr == 7 ? 0.25 : 1.0);
			if (dims.y > 16.0 && pr != 7) { emi += mix(accent, vec3(1.0), 0.12) * smoothstep(0.55 + fwidth(pm.y), 0.35, abs(topd - 0.7)) * 1.9 * on; }
		}
		if (st == 7) {      // cerrado: persiana baja y sin luz
			float s = fract(pm.y * 8.0); float bump = mix(smoothstep(0.0, 0.35, s) * (1.0 - smoothstep(0.75, 1.0, s)), 0.6, clamp(mpp * 8.0, 0.0, 1.0));
			alb = mix(alb, mix(vec3(0.36, 0.37, 0.375), accent * 0.4 + 0.1, 0.15) * (0.55 + 0.45 * bump), win); emi *= 0.0;
		} else if (shop) {   // Dintel luminoso continuo
			float ln = smoothstep(0.09, 0.05, abs(pm.y - 4.15)); emi += accent * ln * 2.0 * on; alb = mix(alb, accent * 0.4, ln);
			alb *= mix(1.0, 0.75 + 0.5 * step(0.5, fract(pm.y * 2.5)), step(4.3, pm.y));
		}
		if (dims.y < 40.0 || true) { emi += vec3(3.4, 0.06, 0.02) * step(dims.y - 0.7, pm.y) * step(120.0, wpos.y) * step(abs(f.x - 0.5), 0.12) * step(0.8, h) * (0.5 + 0.5 * sin(TIME * 2.0 + seed.x * 6.0)) * night; }
	}
	ALBEDO = alb; ROUGHNESS = rough; METALLIC = metal; SPECULAR = sp;
	AO = facade_ao(wpos, wn, pm.y, dims.y); AO_LIGHT_AFFECT = 0.0;
	emi *= corriente(wpos);
	// Luz de calle solo donde llega; arriba queda un velo de neon que sube desde la ciudad
	emi += city_light(wpos, wn) * alb * (is_roof > 0.5 ? 0.7 : 0.45);
#ifdef ANIME
	emi += alb * vec3(0.16, 0.11, 0.32) * (0.40 + 0.60 * step(0.2, dot(wn, normalize(vec3(0.6, 0.35, 0.5))))) * night * 0.9;
#endif
	EMISSION = emi;
}
