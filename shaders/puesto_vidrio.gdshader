shader_type spatial;
// Parabrisas visto desde adentro: gotas que caen, resbalan y se lleva la escobilla; empañado en las esquinas. UV en metros desde el medio de la base.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/puesto_barrido.gdshaderinc"
uniform vec2 ejes = vec2(-0.52, 0.06);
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
	ALPHA = clamp(0.035 + vaho + raya + min(g.z, 1.0) * (0.18 + 0.42 * borde * borde), 0.0, 0.85);
}
