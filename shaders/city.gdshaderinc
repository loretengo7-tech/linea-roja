// Luz de la ciudad compartida por piso, fachadas y objetos: farolas en posiciones periodicas (coinciden con CityBuilder)
// y el brillo de los edificios horneado por CityGlow.
global uniform float wetness;
global uniform float night;
global uniform float rain_amount;
global uniform float city_k;       // 1 solo cuando la escena es la ciudad
global uniform sampler2D city_glow : filter_linear, repeat_disable;
global uniform sampler2D city_face : filter_nearest, repeat_disable;
const vec2 CITY0 = vec2(-700.0, -500.0);
const float CPITCH = 100.0;
const float LAMP_STEP = 33.3333;
float chash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float in_city(vec2 p) {
	vec2 a = step(CITY0 - 16.0, p) * step(p, vec2(716.0, 416.0));
	float air = step(312.0, p.x) * step(p.y, -212.0);
	return a.x * a.y * (1.0 - air) * city_k;
}
vec2 map_uv(vec2 p) { return (p - vec2(-760.0, -560.0)) / vec2(1520.0, 1024.0); }
vec3 glow_at(vec2 p) { return textureLod(city_glow, map_uv(p), 0.0).rgb; }
vec3 one_lamp(vec3 d, vec3 n) { float l2 = dot(d, d) + 1.0; return vec3(max(dot(n, d) * inversesqrt(l2), 0.0) / l2); }
// Barrios de Tokio: viven al este del tunel (x > ZONE_X) y cada uno trae su propio mapa de luz (RGB = raiz de la irradiancia / 2, A = altura del suelo)
global uniform sampler2D shib_light : filter_linear, repeat_disable;
global uniform vec2 shib_at;       // esquina del mapa de luz del barrio cargado
const float ZONE_X = 2350.0;
vec4 shib_map(vec2 p) { vec4 c = textureLod(shib_light, clamp((p - shib_at) / 1024.0, 0.001, 0.999), 0.0); vec3 e = c.rgb * c.rgb * 7.0; e /= 1.0 + 0.55 * max(e.r, max(e.g, e.b)); return vec4(max(mix(vec3(dot(e, vec3(0.33))), e, 1.55), vec3(0.0)), c.a * 64.0 - 24.0); }
vec3 shib_irr(vec3 p, vec3 n) {
	if (night < 0.01) { return vec3(0.0); }
	vec4 a = shib_map(p.xz + n.xz * 2.6);
	float h = max(p.y - a.a, 0.0);
	float up = 0.62 + 0.38 * n.y;                      // las luces quedan a la altura de los ojos: piso y paredes reciben, el techo casi nada
	return a.rgb * up * (exp(-h * 0.14) * 0.50 + exp(-h * 0.026) * 0.14) * night;
}
// Irradiancia nocturna en un punto de la ciudad
vec3 city_light(vec3 p, vec3 n) {
	if (p.x > ZONE_X) { return shib_irr(p, n); }
	if (night * city_k < 0.01) { return vec3(0.0); }
	// El brillo de los edificios llega de costado y de arriba: se muestrea corrido hacia donde mira la superficie
	vec2 in_q = clamp(p.xz, vec2(-690.0, -490.0), vec2(690.0, 366.0)); vec2 off = in_q - p.xz; float far = length(off);
	float side = far > 1.0 ? 0.55 + 0.45 * dot(n.xz, off / far) + 0.25 * n.y : 0.70 + 0.30 * n.y;      // afuera, la luz viene del frente de edificios
	vec3 g = glow_at(in_q + n.xz * 9.0 * step(far, 1.0)) * side * exp(-max(p.y, 0.0) * 0.012 - far * 0.010) * (far > 1.0 ? 1.8 : 1.0);
	float k = in_city(p.xz);
	if (k < 0.5 || p.y > 24.0) { return g * night; }
	vec2 q = p.xz - CITY0;
	vec2 ax = round(q / CPITCH) * CPITCH;
	vec2 lz = (floor(q / LAMP_STEP) + 0.5) * LAMP_STEP;
	vec3 e = vec3(0.0);
	for (int s = -1; s <= 1; s += 2) {
		float o = float(s) * 7.6;
		e += one_lamp(vec3(ax.x + o - q.x, 7.6 - p.y, lz.y - q.y), n);
		e += one_lamp(vec3(lz.x - q.x, 7.6 - p.y, ax.y + o - q.y), n);
	}
	return (vec3(1.0, 0.74, 0.48) * e * 92.0 + g) * night;
}
// Reflejo de la calle iluminada sin trazar la pantalla: la ciudad es una grilla, asi que el rayo choca contra la linea de
// edificacion de la cuadra y ahi se lee el color y la altura del edificio que esta en ese lugar.
vec3 city_reflect(vec3 p, vec3 r) {
	if (r.y < 0.01) { return vec3(0.0); }
	if (p.x > ZONE_X) {      // el barrio no es una grilla: se lee la luz de los frentes a dos distancias
		vec4 a = shib_map(p.xz + r.xz * 7.0); vec4 b = shib_map(p.xz + r.xz * 17.0);
		float ya = p.y + r.y * 7.0 - a.a; float yb = p.y + r.y * 17.0 - b.a;
		vec3 m = (a.rgb * smoothstep(9.0, 1.0, ya) * 0.12 + b.rgb * smoothstep(16.0, 2.0, yb) * 0.11) * night; return m * mix(1.0, 0.42, wetness);      // mojado refleja en franjas, no parejo
	}
	vec2 q = p.xz - CITY0;
	vec2 d = q - round(q / CPITCH) * CPITCH;
	vec2 sg = vec2(r.x < 0.0 ? -1.0 : 1.0, r.z < 0.0 ? -1.0 : 1.0);
	vec2 inv = 1.0 / max(abs(r.xz), vec2(1e-4));
	const float L = 14.2;
	vec2 to = L - d * sg;                         // hasta el frente de la cuadra propia
	to += step(to, vec2(0.05)) * CPITCH;         // ya lo paso: el de la cuadra siguiente
	vec2 t = to * inv;
	vec2 hx = vec2(q.x + r.x * t.x, q.y + r.z * t.x);
	vec2 hz = vec2(q.x + r.x * t.y, q.y + r.z * t.y);
	float gx = abs(hx.y - round(hx.y / CPITCH) * CPITCH);      // cayo en la bocacalle y no en una pared
	float gz = abs(hz.x - round(hz.x / CPITCH) * CPITCH);
	float tx = gx < L ? 1e4 : t.x; float tz = gz < L ? 1e4 : t.y;
	float tm = min(tx, tz);
	if (tm > 900.0) { return glow_at(p.xz + r.xz * 60.0) * 0.10; }
	vec2 h = q + r.xz * tm;
	float y = p.y + r.y * tm;
	vec2 inw = tx < tz ? vec2(sg.x, 0.0) : vec2(0.0, sg.y);
	vec4 f = textureLod(city_face, map_uv(h + CITY0 + inw * 6.0), 0.0);
	float al = tx < tz ? h.y : h.x;
	float w = clamp(fwidth(al) * 0.35, 0.0, 1.0);
	float col = mix(chash(vec2(floor(al / 1.7), f.a * 61.0)), 0.5, w);
	float seg = chash(vec2(floor(al / 5.2), 3.0));
	float sn = chash(vec2(floor(al / 5.2) + 1.0, 3.0)); float sf = smoothstep(0.1, 0.9, fract(al / 5.2)); seg = mix(seg, sn, sf);
	vec3 shop = mix(vec3(1.0, 0.72, 0.44), vec3(0.72, 0.80, 0.95), smoothstep(0.45, 0.8, seg)) * (0.10 + 0.55 * seg);
	vec3 up = f.rgb * (0.18 + 1.0 * col * col) * smoothstep(f.a * 340.0 + 4.0, f.a * 340.0 - 8.0, y);
	up += f.rgb * 1.3 * smoothstep(1.2, 0.0, abs(y - 5.6));         // dintel luminoso
	return mix(up, shop, smoothstep(6.0, 3.6, y)) * step(0.001, f.a) * exp(-tm * 0.006);
}
