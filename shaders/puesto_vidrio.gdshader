shader_type spatial;
// Parabrisas visto desde adentro: gotas que caen, resbalan y se lleva la escobilla; empañado en las esquinas. UV en metros desde el medio de la base.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/puesto_barrido.gdshaderinc"
uniform vec2 ejes = vec2(-0.52, 0.06);
uniform vec3 grieta = vec3(0.0);      // lugar en el vidrio y cuanto se astillo
uniform float hojas = 0.0;      // cuantas quedaron contra el vidrio (0 a 1)
uniform float aire = 0.0;      // cuanto las fue soltando el viento de la marcha (0 a 1)
uniform float barre = 0.0;      // cuanto las fue corriendo la escobilla (0 a 1)
uniform float marcha = 0.0;      // m/s: las hace temblar
uniform vec3 seca : source_color = vec3(0.52, 0.20, 0.05);
varying float luz;
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }
vec2 hh(vec2 p) { return vec2(h1(p), h1(p + 19.7)); }
// Segundos desde que paso la escobilla que sale de ese eje; grande si no llega
float pasada(vec2 p, float f) {
	float r = length(p); if (r < 0.10 || r > 0.53 || p.y < 0.0) return 60.0;
	float s = (atan(p.y, p.x) - QUIETO) / ABRE; if (s < 0.0 || s > 1.0) return 60.0;
	float t = acos(1.0 - 2.0 * s) / TAU * VAIVEN;
	return min(fract(f - t), fract(f - (VAIVEN - t))) * CICLO;
}
vec3 gotas(vec2 uv, float paso, float tam, float llena, float baja) {      // xy: hacia donde se inclina, z: cuanto tapa
	vec2 g = uv / paso; g.y += baja * (0.5 + h1(vec2(floor(g.x), 3.0)));
	vec2 c = floor(g); vec2 h = hh(c); vec2 d = fract(g) - 0.5 - (h - 0.5) * 0.5;
	d.y *= 0.82; float r = tam * (0.35 + 0.65 * h1(c + 7.0));
	float l = length(d) / r; float k = smoothstep(1.0, 0.75, l) * step(h1(c + 3.0) + 0.001, llena);
	return vec3(d / r, 1.0) * k;
}
// Hojas trabadas al pie del vidrio: color y cuanto tapan. Secas tiemblan y se van con el aire; mojadas se pegan y las corre la goma.
vec4 hoja(vec2 uv) {
	vec4 o = vec4(0.0);
	for (int i = 0; i < 9; i++) {
		vec2 h = hh(vec2(float(i) * 3.7, 11.0)); if (h1(vec2(float(i), 5.0)) > hojas) continue;
		float pega = 1.0 - 0.45 * clamp(rain_amount * 2.0, 0.0, 1.0);
		float va = max(0.0, aire * pega * 1.6 - 0.25 - 0.9 * h1(vec2(float(i), 8.0))); float bx = barre * step(0.25, h.y);
		vec2 c = vec2((h.x - 0.5) * 1.15, 0.018 + 0.10 * h.y * h.y) + vec2((h.x - 0.5) * va * 1.2 - bx * 0.9, va * 1.7 + 0.12 * sin(bx * 3.1));
		float g = h.x * 6.28 + va * 9.0 + sin(TIME * (17.0 + 9.0 * h.y)) * 0.10 * smoothstep(3.0, 14.0, marcha) * pega;
		vec2 d = uv - c; if (dot(d, d) > 0.004) continue;
		d = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * d / (0.030 + 0.014 * h.y);
		float ancho = 0.46 * (1.0 - d.x * d.x) * (1.0 + 0.18 * sin(d.x * 21.0)); float k = smoothstep(0.05, -0.02, abs(d.y) - ancho) * step(abs(d.x), 1.0);
		k = max(k, step(abs(d.y), 0.035) * step(d.x, 1.5) * step(0.8, d.x));
		float nervio = smoothstep(0.05, 0.02, abs(d.y)) + 0.5 * smoothstep(0.10, 0.04, abs(fract((d.x - abs(d.y) * 0.8) * 4.0) - 0.5));
		vec3 col = seca * (0.55 + 0.9 * h1(vec2(float(i), 2.0))) * (1.0 - 0.35 * nervio); o = mix(o, vec4(col, 1.0), k);
	}
	return o;
}
void fragment() {
	float lluvia = clamp(rain_amount, 0.0, 1.0);
	float f = fase(); float hace = mix(60.0, min(pasada(UV - vec2(ejes.x, 0.0), f), pasada(UV - vec2(ejes.y, 0.0), f)), anda());
	float junta = clamp(hace * (0.35 + 1.4 * lluvia), 0.0, 1.0) * smoothstep(0.0, 0.06, lluvia);
	float t = floor(TIME * 1.5);
	vec3 g = gotas(UV, 0.011, 0.40, junta * 0.42, 0.0) + gotas(UV + 0.37, 0.021, 0.40, junta * 0.45, 0.0) + gotas(UV * vec2(1.0, 0.45) + 0.11, 0.024, 0.34, junta * 0.35 * step(5.0, hace), TIME * 1.6);
	float vaho = smoothstep(0.05, 0.5, lluvia) * smoothstep(0.38, 0.95, abs(UV.x) + max(0.0, 0.16 - UV.y) * 1.3) * 0.30;
	float raya = smoothstep(0.05, 0.0, hace) * lluvia * 0.25;      // agua que arrastra la goma
	vec3 n = normalize(vec3(g.xy * 0.75, 1.0));
	NORMAL = normalize(mix(NORMAL, normalize(vec3(n.xy, 0.55)), clamp(g.z, 0.0, 1.0)));
	float borde = clamp(length(g.xy), 0.0, 1.0) * min(g.z, 1.0);
	ALBEDO = mix(vec3(0.02), vec3(0.55), clamp(vaho * 2.0 + borde * -g.y * 0.5, 0.0, 1.0)); ROUGHNESS = mix(0.06, 0.9, clamp(vaho * 3.0, 0.0, 1.0) * (1.0 - min(g.z, 1.0))); SPECULAR = 0.5;
	float roto = 0.0;
	if (grieta.z > 0.01) {
		vec2 e = UV - grieta.xy; float r = length(e); float a = atan(e.y, e.x) * 2.7 + (h1(floor(e * 40.0)) - 0.5) * 0.10 + sin(r * 31.0) * 0.12; float an = (0.5 - abs(fract(a) - 0.5)) * r / 2.7 * 1.0;
		float an2 = abs(fract(r * 11.0 + h1(vec2(floor(a), 4.0))) - 0.5) / 11.0; float hasta = 0.18 + 0.75 * grieta.z;
		roto = (smoothstep(0.0022, 0.0006, an) + 0.7 * smoothstep(0.0020, 0.0006, 0.0454 - an2) * step(r, hasta * 0.6)) * (1.0 - smoothstep(hasta * 0.6, hasta, r)) + 0.6 * smoothstep(0.035, 0.010, r);
		roto = clamp(roto, 0.0, 1.0); ALBEDO = mix(ALBEDO, vec3(0.70, 0.74, 0.76), roto); ROUGHNESS = mix(ROUGHNESS, 0.6, roto);
	}
	vec4 ho = hojas > 0.01 ? hoja(UV) : vec4(0.0);
	ALPHA = clamp(0.035 + vaho + raya + min(g.z, 1.0) * (0.18 + 0.42 * borde * borde), 0.0, 0.85);
	ALPHA = max(ALPHA, roto * 0.8);
	if (ho.a > 0.0) { ALBEDO = mix(ALBEDO, ho.rgb, ho.a); ROUGHNESS = mix(ROUGHNESS, 0.8, ho.a); ALPHA = max(ALPHA, ho.a); }
}
