// Escarcha y nieve sobre los autos estacionados: la helada de la madrugada (WorldSky.helada) y la nieve del lugar (shib_snow). Los que andan van limpios.
#ifndef ESCARCHA_INC
#define ESCARCHA_INC
global uniform float helada;
float esc_r(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f *= f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
// x: escarcha, y: nieve, z: grano fino. `en` en el auto, `o` donde esta el auto, `arriba` cuanto mira al cielo
vec3 escarcha(vec3 en, vec2 o, float arriba, float nieve) {
	if (helada < 0.01 && nieve < 0.01) { return vec3(0.0); }
	vec2 q = vec2(en.x + en.z * 0.7, en.y + en.z * 0.35); float man = esc_r(q * 5.0 + o) * 0.6 + esc_r(q * 13.0) * 0.4;
	float grano = esc_r(vec2(q.x * 90.0 + q.y * 25.0, q.y * 30.0)) * 0.6 + esc_r(q.yx * vec2(110.0, 38.0)) * 0.4;
	float es = helada * smoothstep(0.75 - helada * 0.55, 1.15 - helada * 0.40, man + 0.35 * (grano - 0.5) + 0.35 * max(arriba, 0.0));
	return vec3(es, nieve * smoothstep(0.42, 0.62, arriba + (man - 0.5) * 0.25), grano);
}
#endif
