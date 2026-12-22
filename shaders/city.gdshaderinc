// Luz de la ciudad compartida por piso, fachadas y objetos: farolas en posiciones periodicas (coinciden con CityBuilder) y derrame de neon.
global uniform float wetness;
global uniform float night;
global uniform float rain_amount;
const vec2 CITY0 = vec2(-700.0, -500.0);
const float CPITCH = 100.0;
const float LAMP_STEP = 33.3333;
float chash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float in_city(vec2 p) {
	vec2 a = step(CITY0 - 16.0, p) * step(p, vec2(716.0, 416.0));
	float air = step(312.0, p.x) * step(p.y, -212.0);
	return a.x * a.y * (1.0 - air);
}
vec3 neon_tint(vec2 p) {
	float h = chash(floor((p - CITY0) / 50.0));
	return h < 0.28 ? vec3(1.0, 0.10, 0.55) : (h < 0.56 ? vec3(0.05, 0.65, 1.0) : (h < 0.72 ? vec3(0.45, 0.2, 1.0) : (h < 0.86 ? vec3(1.0, 0.42, 0.1) : vec3(0.1, 0.95, 0.6))));
}
vec3 one_lamp(vec3 d, vec3 n) { float l2 = dot(d, d) + 1.0; return vec3(max(dot(n, d) * inversesqrt(l2), 0.0) / l2); }
// Irradiancia nocturna en un punto de la ciudad
vec3 city_light(vec3 p, vec3 n) {
	float k = in_city(p.xz) * night;
	if (k < 0.01) { return vec3(0.0); }
	vec2 q = p.xz - CITY0;
	vec2 ax = round(q / CPITCH) * CPITCH;
	vec2 lz = (floor(q / LAMP_STEP) + 0.5) * LAMP_STEP;
	vec2 lz2 = lz + sign(q - lz) * LAMP_STEP;
	vec3 e = vec3(0.0);
	for (int s = -1; s <= 1; s += 2) {
		float o = float(s) * 7.6;
		e += one_lamp(vec3(ax.x + o - q.x, 7.8 - p.y, lz.y - q.y), n) + one_lamp(vec3(ax.x + o - q.x, 7.8 - p.y, lz2.y - q.y), n);
		e += one_lamp(vec3(lz.x - q.x, 7.8 - p.y, ax.y + o - q.y), n) + one_lamp(vec3(lz2.x - q.x, 7.8 - p.y, ax.y + o - q.y), n);
	}
	vec2 dd = abs(q - ax);
	float face = min(abs(dd.x - 13.5), abs(dd.y - 13.5));
	vec3 neon = neon_tint(p.xz) * (0.20 * exp(-face * 0.22) + 0.05) * exp(-max(p.y, 0.0) * 0.045);
	return (vec3(1.0, 0.72, 0.46) * e * 34.0 + neon * 1.3) * k;
}
