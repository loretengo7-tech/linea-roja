shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/via.gdshader
#define ANIME
// Autopista completa en un solo material: el tipo de superficie viaja en COLOR.r (x 32). UV en metros.
// 0 calzada del puente, 1 calzada de tubo, 2 baranda de hormigon, 3 pared y techo de tubo (G = altura), 4 acero blanco, 5 tira LED (GB = color),
// 6 asfalto de la isla, 7 pintura, 8 adoquin, 9 pasto, 10 hormigon, 11 frente vidriado del parador, 12 tejado
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D nh_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#ifndef ANIME
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
uniform float cycle = 0.0;            // el puente cambia de color a lo largo de la noche
varying vec3 wpos;
varying flat float kind;
varying vec3 aux;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = floor(COLOR.r * 32.0 + 0.5); aux = COLOR.gba; }
float line(float x, float at, float hw) { float w = fwidth(x) + 0.003; return smoothstep(hw + w, hw - w, abs(x - at)); }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
const vec3 WARM = vec3(1.0, 0.80, 0.56);
void fragment() {
	int k = int(kind);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 emi = vec3(0.0); vec3 alb = vec3(0.3); float rough = 0.8; float sp = 0.4; float metal = 0.0; vec3 n = wn;
	vec4 mac = texture(noise_tex, wpos.xz * 0.017 + wpos.y * 0.01);
#ifdef ANIME
	vec2 pp = abs(wn.y) > 0.6 ? wpos.xz : vec2(dot(wpos.xz, normalize(vec2(wn.z, -wn.x) + 1e-5)), wpos.y); float pt = texture(pint_piso, pp * 0.075).r * 0.72 + texture(pint_piso, pp.yx * 0.23 + 0.4).r * 0.28; mac = mix(mac, vec4(0.5), 0.75);
#endif
	bool road = k == 0 || k == 1 || k == 6 || k == 7;
	if (road) {
		vec2 p = k == 6 || k == 7 ? wpos.xz : UV;
#ifdef ANIME
		vec3 a = pintar(vec3(0.200, 0.202, 0.240), pt, 0.75); vec3 nh = vec3(0.5);
#else
		vec3 a = texture(albedo_tex, p * 0.31).rgb; vec3 nh = texture(nh_tex, p * 0.31).rgb;
#endif
		alb = a * (0.55 + 0.6 * mac.r) * vec3(0.46, 0.47, 0.50); rough = 0.86 - 0.12 * nh.b;
		float worn = 0.62 + 0.38 * smoothstep(0.30, 0.55, mac.b + nh.b * 0.3); float w = 0.0; float yel = 0.0;
		float x = UV.x; float hw = aux.x * 32.0;
		if (k == 0) {
			w = line(abs(x), hw - 0.45, 0.075) + line(abs(x), 4.55, 0.07) * step(fract(UV.y / 12.0), 0.5);
			yel = line(abs(x), 0.55, 0.06) * step(aux.z, 0.5); w += yel;      // en la bajada a un tubo no hay doble linea: es de una sola mano

		} else if (k == 1) {
			w = line(abs(x), hw - 0.35, 0.075) + (hw > 3.6 ? line(x, 0.0, 0.07) * step(fract(UV.y / 12.0), 0.5) : 0.0);
			float ar = mod(UV.y, 90.0) - 40.0; vec2 q = vec2(abs(abs(x) - hw * 0.5), ar * (aux.y > 0.5 ? 1.0 : -1.0));      // flecha del sentido en cada carril
			float sh = step(q.x, 0.09) * step(abs(q.y + 1.0), 1.4); float hd = step(q.x, (1.9 - q.y) * 0.32) * step(0.4, q.y) * step(q.y, 1.9); w += max(sh, hd) * step(3.6, hw);
		} else if (k == 7) { w = 1.0; yel = aux.y; }
		alb = mix(alb, mix(vec3(0.70), vec3(0.85, 0.50, 0.07), clamp(yel, 0.0, 1.0)) * (0.7 + 0.3 * mac.g), clamp(w, 0.0, 1.0) * worn); rough = mix(rough, 0.5, clamp(w, 0.0, 1.0));
		n = normalize(vec3(nh.x * 2.0 - 1.0, 2.2, nh.y * 2.0 - 1.0));
		float wt = k == 1 ? 0.12 : max(wetness, 0.32 * night); alb *= mix(1.0, 0.5, wt); rough = mix(rough, 0.24, wt); n = normalize(mix(n, wn, 0.5 * wt));
	} else if (k == 2 || k == 10) { alb = vec3(0.30, 0.298, 0.29) * (0.6 + 0.6 * mac.r) * (1.0 - 0.25 * step(fract(UV.x / 6.0), 0.01)); if (k == 2) { alb = mix(alb, (fract(UV.x / 4.0) < 0.5 ? vec3(0.75, 0.30, 0.03) : vec3(0.6)), step(0.90, UV.y) * step(UV.y, 1.02) * 0.6); } }
	else if (k == 4) { alb = vec3(0.66, 0.68, 0.70) * (0.8 + 0.25 * mac.r); rough = 0.42; metal = 0.1; }
	else if (k == 8) { vec2 t = wpos.xz / vec2(0.6, 0.3); t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 fw = fwidth(t); float fade = 1.0 - clamp(max(fw.x, fw.y) * 1.5, 0.0, 1.0); float jn = max(step(f.x, 0.03), step(f.y, 0.06)); alb = mix(vec3(0.20, 0.19, 0.18), vec3(0.27, 0.25, 0.23), mix(0.5, chash(floor(t)), fade)) * (1.0 - 0.4 * jn * fade) * (0.6 + 0.6 * mac.r); }
#ifdef ANIME
	else if (k == 9) { alb = pintar(mix(vec3(0.15, 0.33, 0.06), vec3(0.26, 0.44, 0.08), pt), texture(pint_piso, wpos.xz * 0.31).b, 0.9); rough = 0.95; }
#else
	else if (k == 9) { vec3 g = texture(grass_tex, wpos.xz * 0.22).rgb; alb = g * (0.7 + 0.6 * mac.g) * vec3(0.24, 0.38, 0.26); rough = 0.95; }
#endif
	else if (k == 12) { alb = vec3(0.10, 0.105, 0.12) * (0.75 + 0.25 * step(0.12, fract(UV.x / 0.6))); rough = 0.5; }
#ifdef ANIME
	if (!road && k != 9) { alb = pintar(vivo(alb, 1.2), pt, 0.7); }
#endif
	vec3 li = vec3(0.0);
	if (k == 1 || k == 3) {      // adentro del tubo no entra el sol: la luz sale entera de las tiras del techo
		float x = UV.x; float h = k == 1 ? 0.0 : aux.x * 8.0; float e;
		if (k == 1) { e = 1.25 + 0.55 * exp(-pow((abs(x) - 2.2) / 1.6, 2.0)); }
		else {
			alb = vec3(0.52, 0.53, 0.54) * (0.72 + 0.35 * mac.r);
			float tile = step(h, 3.05) * step(0.95, h); vec2 q = abs(fract(vec2(UV.y * 0.8, h * 1.6)) - 0.5); float gr = smoothstep(0.47, 0.492, max(q.x, q.y)) * clamp(1.0 - fwidth(UV.y) * 1.6, 0.0, 1.0);
			alb = mix(alb, mix(vec3(0.80, 0.80, 0.77), vec3(0.45), gr), tile); alb = mix(alb, vec3(0.30), step(h, 0.95)); e = 0.50 + 0.40 * smoothstep(0.0, 4.6, h) + 0.45 * exp(-pow((h - 4.3) / 0.9, 2.0));
			vec3 band = aux.y < 0.2 ? vec3(0.0, 0.55, 1.0) : aux.y < 0.5 ? vec3(1.0, 0.03, 0.30) : vec3(1.0, 0.24, 0.01);      // cada barrio tiene su color de guia
			emi += band * line(h, 3.22, 0.07) * 1.5; alb = mix(alb, alb * (0.5 + band), exp(-pow((h - 3.22) / 0.42, 2.0)) * 0.55);
			emi += vec3(1.0, 0.95, 0.86) * 4.2 * line(abs(UV.x), aux.z * 8.0, 0.13) * step(4.6, h) * step(fract(UV.y / 6.0), 0.72);
			float ex = mod(UV.y + 20.0, 80.0); emi += vec3(0.06, 0.95, 0.35) * 1.8 * step(ex, 1.1) * step(abs(h - 2.35), 0.22);       // carteles de salida de emergencia
		}
		emi += alb * vec3(1.0, 0.90, 0.76) * e * 0.40;
		if (k == 1) { float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 5.0); emi += vec3(1.0, 0.95, 0.86) * fr * 0.62 * exp(-pow((abs(x) - 2.6) / 0.9, 2.0)); }
		alb = vec3(0.0); sp = 0.0; rough = 1.0;
	} else if (k == 5) { vec3 c = aux.y > 0.5 ? hue(aux.x + cycle + UV.y * 0.0012) : mix(vec3(1.0, 0.95, 0.88), hue(aux.x), 0.85); emi = c * mix(0.25, 2.6, night) * mix(0.42, 1.0, smoothstep(14.0, 110.0, length(VERTEX))); alb = vec3(0.2); }
	else if (k == 11) {      // frente vidriado: se ve el salon iluminado
		vec2 g = vec2(UV.x / 2.4, UV.y); vec2 f = fract(g * vec2(1.0, 0.25)); float fr = max(step(f.x, 0.03), step(fract(UV.y / 4.0), 0.06)); float seg = chash(vec2(floor(g.x), floor(UV.y / 4.0)));
		vec3 room = mix(vec3(1.0, 0.76, 0.48), vec3(0.78, 0.88, 1.0), step(0.62, seg)) * (0.25 + 0.6 * seg) * (0.5 + 0.5 * smoothstep(0.0, 0.9, f.y)); alb = mix(vec3(0.02, 0.03, 0.035) + room * 0.2 * (1.0 - night), vec3(0.08), fr); emi = room * (1.0 - fr) * mix(0.18, 0.85, night); rough = 0.08; sp = 0.9;
	} else {
		li = city_light(wpos, n);
		if (k == 0 || k == 2 && aux.y < 0.5) {      // faroles del puente: cada 40 m, a los dos lados, sobre la baranda
			float s = k == 0 ? UV.y : UV.x; float x = k == 0 ? UV.x : aux.x * 32.0 - 16.0; float ds = (round(s / 40.0) * 40.0) - s;
			vec3 e = one_lamp(vec3(8.0 - x, 8.6, ds), vec3(0.0, 1.0, 0.0)) + one_lamp(vec3(-8.0 - x, 8.6, ds), vec3(0.0, 1.0, 0.0)); li += WARM * e * 80.0 * night;
		} else if (k >= 6) { li += WARM * aux.z * (wpos.x > ZONE_X ? 0.9 : 3.2) * night * (k == 9 ? 0.8 : 1.0); }
		else if (k == 4) { li += mix(vec3(0.9), hue(cycle + wpos.y * 0.002), 0.5) * night * (0.30 + 0.5 * smoothstep(20.0, 100.0, wpos.y)); }
		emi += li * alb;
		if (road) { float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz)), 0.0, 1.0), 5.0); emi += (li * 0.10 + WARM * 0.05 * night) * fr * (0.4 + wetness); }
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = alb; ROUGHNESS = rough; SPECULAR = sp; METALLIC = metal; EMISSION = emi;
}
