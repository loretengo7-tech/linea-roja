// Calzada y veredas de la ciudad dibujadas por formula en coordenadas de mundo: carriles, sendas, flechas, tapas, charcos.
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
uniform bool walk = false;
varying vec3 wpos;
varying flat float kind;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = floor(COLOR.r * 16.0 + 0.5); }
float band(float x, float at, float hw) { float w = fwidth(x) + 0.003; return smoothstep(hw + w, hw - w, abs(x - at)); }
void city_surface(vec3 wn, out vec3 alb, out vec3 n, out float rough, out float puddle) {
	vec2 p = wpos.xz;
	vec2 q = p - CITY0;
	vec2 ax = round(q / CPITCH) * CPITCH;
	vec2 d = q - ax;                       // distancia con signo al eje de cada calle
	vec2 ad = abs(d);
#ifdef LITE
	vec4 mac = texture(noise_tex, p * 0.031); vec4 mid = mac.gbra;
#else
	vec4 mac = texture(noise_tex, p * 0.017);
	vec4 mid = texture(noise_tex, p * 0.11);
#endif
#if defined(ANIME) && defined(LITE)
	vec3 nh = vec3(0.5);      // el suelo pintado casi no usa el relieve: en Bajo ni se lee
#else
	vec3 nh = texture(nh_tex, p * 0.31).rgb;
#endif
	n = vec3(nh.x * 2.0 - 1.0, 0.0, nh.y * 2.0 - 1.0);
#ifdef ANIME
	float pt = pincel(p); mac = mix(mac, vec4(0.5), 0.75); mid = mix(mid, vec4(0.5), 0.5); n *= 0.15; nh = vec3(0.5);
#endif
	float dip = 0.0;
	if (!walk) {
#ifdef ANIME
		vec3 a = pintar(vec3(0.170, 0.172, 0.205), pt, 0.75);
#else
		vec3 a = texture(albedo_tex, p * 0.31).rgb;
#ifndef LITE
		a = mix(a, texture(albedo_tex, p.yx * 0.083 + 0.37).rgb, 0.42);
#endif
#endif
#ifndef ANIME
		a = mix(vec3(0.112, 0.110, 0.106), a, 0.66);      // el grano crudo de la foto se ve como grava
#endif
		alb = a * (0.55 + 0.6 * mac.r) * vec3(0.44, 0.45, 0.48);
		rough = 0.88 - 0.12 * nh.b;
		bool vert = ad.x < ad.y;           // tramo de calle norte-sur
		float lat = vert ? d.x : d.y;
		float al = vert ? ad.y : ad.x;     // distancia a la esquina
		float seg = vert ? q.y : q.x;
		float city = in_city(p);
		float inter = step(ad.x, 9.3) * step(ad.y, 9.3);
		float lane = step(14.8, al) * (1.0 - inter) * city;
		float worn = 0.5 + 0.5 * smoothstep(0.34, 0.55, mid.b + nh.b * 0.3);
		float w = band(abs(lat), 0.16, 0.055) * lane;
		float yel = w;
		w = max(w, band(abs(lat), 4.4, 0.06) * step(fract(seg / 8.0), 0.45) * lane);
		w = max(w, band(abs(lat), 8.55, 0.05) * lane * 0.7);
		w = max(w, band(al, 14.6, 0.22) * step(abs(lat), 8.6) * step(0.0, (vert ? -d.x * sign(d.y) : d.y * sign(d.x))) * city);
		w = max(w, step(abs(al - 11.6), 1.35) * step(fract(lat / 1.1), 0.55) * step(abs(lat), 8.7) * city * (1.0 - inter));
#ifdef ANIME
		// Asfalto pintado como en las rutas: vetas largas, huellas claras, parches rectos con su borde y grietas de tinta.
		vec2 u = vec2(lat, seg); float cerca = 1.0 - smoothstep(0.03, 0.14, fwidth(p.x) + fwidth(p.y));
		alb = mix(alb, alb * vec3(1.20, 1.17, 1.22), smoothstep(0.44, 0.60, texture(noise_tex, vec2(lat * 0.09, seg * 0.006)).g) * (1.0 - inter));
		alb *= 1.0 + 0.12 * (band(abs(lat), 1.35, 0.30) + band(abs(lat), 3.15, 0.30) + band(abs(lat), 5.6, 0.30) + band(abs(lat), 7.3, 0.30)) * (1.0 - inter);
		vec2 pe = floor(u / vec2(2.2, 6.5)); vec2 pf = u - pe * vec2(2.2, 6.5); vec2 pb = vec2(1.1, 3.25) - abs(pf - vec2(1.1, 3.25));
		float hay = step(0.92, chash(pe + ax * 0.13 + 5.0)) * (1.0 - inter) * city; float bp = min(pb.x - 0.12, pb.y - 0.4 - 1.6 * chash(pe + 2.0)); float wb = fwidth(lat) + fwidth(seg) + 0.01;
		alb = mix(alb, alb * vec3(0.76, 0.77, 0.85), hay * smoothstep(-wb, wb, bp)); alb = mix(alb, alb * 0.55, hay * cerca * smoothstep(0.05 + wb, 0.02, abs(bp)));
		alb = mix(alb, alb * 0.58, cerca * smoothstep(0.010, 0.003, abs(texture(noise_tex, p * 0.047 + 0.3).r - 0.5)) * smoothstep(0.52, 0.66, texture(noise_tex, p * 0.013).b));
		// Rombo blanco antes de la senda y flechas celestes para las bicis contra el cordon, como en Japon.
		float mano = (vert ? -d.x * sign(d.y) : d.y * sign(d.x)) >= 0.0 ? 1.0 : 0.0; vec2 rb = abs(vec2(abs(lat) - 2.3, al - 29.0)) / vec2(0.75, 2.3); float ro = rb.x + rb.y; float wr = fwidth(ro) + 0.02;
		w = max(w, smoothstep(1.0 + wr, 1.0 - wr, ro) * smoothstep(0.66 - wr, 0.66 + wr, ro) * mano * lane);
		float va = lat * (vert ? 1.0 : -1.0) > 0.0 ? 1.0 : -1.0; float ch = fract((seg * va + abs(abs(lat) - 7.75) * 1.2) / 9.0) * 9.0;
		alb = mix(alb, vec3(0.13, 0.42, 0.74), (step(ch, 0.75) + step(1.5, ch) * step(ch, 2.25)) * step(abs(abs(lat) - 7.75), 0.42) * lane * worn);
#endif
		vec3 pc = mix(vec3(0.72), vec3(0.85, 0.52, 0.08), step(0.01, yel));
		alb = mix(alb, pc * (0.7 + 0.35 * mac.g), w * worn);
		rough = mix(rough, 0.5, w);
		// Tapas de registro y parches
		vec2 mh = vec2(lat - 2.4, mod(seg, 50.0) - 21.0);
		float m = length(mh);
		float lid = smoothstep(0.42, 0.40, m) * city;
		alb = mix(alb, vec3(0.045) * (0.7 + 0.5 * step(0.5, fract(mh.x * 9.0)) * step(0.5, fract(mh.y * 9.0))), lid);
		rough = mix(rough, 0.4, lid);
#if !defined(LITE) && !defined(ANIME)
		alb *= mix(1.0, 0.78, smoothstep(0.62, 0.64, texture(noise_tex, floor(p / vec2(4.1, 6.0)) * 0.137).g));
#endif
		alb *= 0.72 + 0.28 * smoothstep(8.95, 7.6, abs(lat));     // canaleta sucia
		dip = 0.30 * smoothstep(6.2, 8.8, abs(lat)) * city;
	} else if (kind > 3.5 && kind < 6.5) {      // playones, accesos y su pintura
#ifdef ANIME
		vec3 a = pintar(vec3(0.170, 0.172, 0.205), pt, 0.75);
#else
		vec3 a = texture(albedo_tex, p * 0.31).rgb;
#ifndef LITE
		a = mix(a, texture(albedo_tex, p.yx * 0.083 + 0.37).rgb, 0.42);
#endif
#endif
		alb = a * (0.60 + 0.6 * mac.r) * vec3(0.50, 0.51, 0.53);
		alb *= 1.0 - 0.35 * smoothstep(0.62, 0.8, mid.g);        // manchas de aceite
		rough = 0.86 - 0.12 * nh.b;
		if (kind > 4.5) {
			float worn = 0.55 + 0.45 * smoothstep(0.34, 0.55, mid.b + nh.b * 0.3);
			alb = mix(alb, (kind < 5.5 ? vec3(0.72) : vec3(0.85, 0.52, 0.08)) * (0.7 + 0.35 * mac.g), worn);
			rough = 0.5;
		}
		dip = 0.12;
	} else {
		float edge = min(abs(ad.x - 9.0), abs(ad.y - 9.0));
		if (ad.x < 9.0 || ad.y < 9.0) { edge = 0.0; }
		vec2 t = p / vec2(0.9, 0.9);
		vec2 f = fract(t); vec2 fw = fwidth(t) + 0.004;
		float joint = 1.0 - min(smoothstep(0.0, 0.02 + fw.x, min(f.x, 1.0 - f.x)), smoothstep(0.0, 0.02 + fw.y, min(f.y, 1.0 - f.y)));
		float tone = chash(floor(t));
		alb = mix(vec3(0.20, 0.205, 0.215), vec3(0.27, 0.265, 0.26), tone) * (0.62 + 0.6 * mac.r) * (0.8 + 0.3 * nh.b);
#ifdef ANIME
		alb = pintar(vec3(0.30, 0.295, 0.30), texture(pint_piso, p / 5.4).g, 0.7); alb = pintar(alb, pt, 0.4);
#endif
		alb *= 1.0 - joint * 0.5;
		rough = 0.8 - 0.1 * tone;
		float kerb = smoothstep(0.34, 0.30, edge) * step(kind, 6.5);
		alb = mix(alb, vec3(0.34) * (0.6 + 0.5 * mid.r), kerb);
		float ring = step(edge, 4.6);
		if ((kind > 0.5 && kind < 1.5 && ring < 0.5) || kind > 7.5) {
#ifdef ANIME
			alb = pintar(mix(vec3(0.15, 0.33, 0.06), vec3(0.26, 0.44, 0.08), mac.g + (pt - 0.5) * 1.6), texture(pint_piso, p * 0.31).b, 0.9); rough = 0.95; joint = 0.0;
#else
			vec3 g = texture(grass_tex, p * 0.22).rgb;
			alb = mix(vec3(dot(g, vec3(0.33))), g, 1.1) * (0.7 + 0.6 * mac.g) * vec3(0.20, 0.34, 0.26); rough = 0.95; n *= 1.6; joint = 0.0;
#endif
		} else if ((kind > 1.5 && kind < 2.5 && ring < 0.5) || (kind > 6.5 && kind < 7.5)) {   // playon de hormigon
			vec2 s = fract(p / 6.0); alb = vec3(0.22) * (0.55 + 0.8 * mac.r) * (1.0 - 0.4 * step(min(s.x, s.y), 0.008)); rough = 0.75;
			alb *= 1.0 - 0.45 * smoothstep(0.62, 0.8, mid.g);
		} else if (kind > 2.5 && kind < 3.5 && ring < 0.5) {                 // plaza oscura con guias luminosas
			alb = vec3(0.055, 0.06, 0.07) * (0.7 + 0.6 * tone); rough = 0.35;
		}
		alb *= 0.82;
		dip = 0.05;
	}
	float w = max(wetness, (walk ? 0.22 : 0.40) * night);      // de noche las calles quedan regadas y espejan la ciudad
	float h = nh.b * 0.35 + mac.g * 0.75 + mid.r * 0.3 - dip;
	puddle = smoothstep(0.62, 0.42, h + (1.0 - w) * 0.8) * w;
	alb *= mix(1.0, 0.42, w);
	rough = mix(mix(rough, 0.32, w), 0.04, puddle);
	n *= mix(1.0, 0.4, w) * (1.0 - puddle);
	if (riada > 0.01 && true) {      // tifon: agua marron con olitas que empuja el viento; en la vereda solo donde es mas hondo
		float ag = anegado(p, wn.y); ag = smoothstep(walk ? 0.52 : 0.20, 0.62, ag + (h - 0.7) * 0.25); 
		vec2 co = aire.xy * TIME; vec2 o1 = texture(noise_tex, p * 0.23 - co * 0.11).rg - 0.5; vec2 o2 = texture(noise_tex, p.yx * 0.61 - co.yx * 0.23).gb - 0.5;
		alb = mix(alb, vec3(0.070, 0.058, 0.040) * (0.85 + 0.5 * mid.g), ag * 0.90); rough = mix(rough, 0.07, ag); puddle = max(puddle, ag * 0.80); n = mix(n, vec3(o1.x + o2.x * 0.6, 0.0, o1.y + o2.y * 0.6) * (0.10 + 0.22 * viento), ag);
	}
	if (rain_amount > 0.01 && puddle > 0.05) {
		vec2 g = p * 2.3; vec2 c = floor(g); float r0 = chash(c); float tt = fract(TIME * 1.4 + r0);
		vec2 dd = fract(g) - 0.5 - (vec2(r0, fract(r0 * 7.31)) - 0.5) * 0.5; float r = length(dd);
		n.xz += dd / max(r, 0.01) * sin((r - tt * 0.45) * 60.0) * exp(-abs(r - tt * 0.45) * 26.0) * (1.0 - tt) * 0.7 * puddle * rain_amount;
	}
	n = normalize(wn + vec3(n.x, 0.0, n.z) * 0.55);
}
