#include "res://shaders/corriente.gdshaderinc"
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
// Cuanto cielo se ve desde la calle (tools/shibuya/cielo.py): x = parte visible, y = cercania de una pared. Lo pone la zona que se muestra.
global uniform sampler2D sky_open : filter_linear, repeat_disable;
global uniform vec4 sky_at;        // esquina y 1 / tamaño; en cero, a cielo abierto
vec2 open_at(vec2 p) { vec2 u = (p - sky_at.xy) * sky_at.zw; vec2 c = textureLod(sky_open, clamp(u, 0.002, 0.998), 0.0).rg; vec2 in_ = step(vec2(0.001), u) * step(u, vec2(0.999)); return mix(vec2(1.0, 0.0), vec2(c.r * c.r, c.g), in_.x * in_.y); }
// Sombra ambiente de algo que esta en la calle a la altura `h` del suelo
global uniform float indoors;       // 1 bajo techo: ahi la sombra de la calle no cuenta
float street_ao(vec3 p) { return mix(mix(open_at(p.xz).x, 1.0, mix(0.60, 0.34, night)), 1.0, max(clamp(p.y * 0.012 - 0.1, 0.0, 1.0), indoors)); }
float facade_ao(vec3 p, vec3 n, float y, float tall) { return abs(n.y) > 0.35 ? 1.0 : mix(mix(open_at(p.xz + n.xz * 3.0).x, 1.0, mix(0.60, 0.30, night)), 1.0, smoothstep(0.0, max(tall * 0.8, 9.0), y)); }
float chash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float in_city(vec2 p) {
	vec2 a = step(CITY0 - 16.0, p) * step(p, vec2(716.0, 416.0));
	float air = step(312.0, p.x) * step(p.y, -212.0);
	return a.x * a.y * (1.0 - air) * city_k;
}
vec2 map_uv(vec2 p) { return (p - vec2(-760.0, -560.0)) / vec2(1520.0, 1024.0); }
vec3 glow_at(vec2 p) { return textureLod(city_glow, map_uv(p), 0.0).rgb; }
vec3 one_lamp(vec3 d, vec3 n) { float l2 = dot(d, d) + 1.0; return vec3(max(dot(n, d) * inversesqrt(l2), 0.0) / l2); }
// Barrios de Tokio: viven al este del tunel (x > 2350) y cada uno trae su propio mapa de luz (RGB = raiz de la irradiancia / 2, A = altura del suelo)
global uniform sampler2D shib_light : filter_linear, repeat_disable;
global uniform sampler2D shib_neon : filter_linear, repeat_disable;      // lo que brilla en los frentes, para los reflejos
global uniform sampler2D shib_light2 : filter_linear, repeat_disable;     // el barrio de al lado, cuando esta a la vista
global uniform vec2 shib_at2;
global uniform vec2 shib_at;       // esquina del mapa de luz del barrio cargado
global uniform vec2 shib_alt;      // alturas que cubre el canal A de ese mapa: desde, cuanto
global uniform float shib_snow;    // nieve acumulada del lugar
bool barrio(vec2 p) { return p.x > 1660.0 || p.x < -1700.0 || p.y < -1750.0; }      // fuera de Ciudad Neon manda el mapa de luz del lugar cargado (la isla de la bahia tambien trae el suyo, city_glow.gd)
vec4 shib_map(vec2 p) { vec2 u = (p - shib_at) / 1024.0; vec2 v = (p - shib_at2) / 1024.0; bool al = abs(u.y - 0.5) > 0.5 && abs(v.y - 0.5) < 0.5; vec4 c = al ? textureLod(shib_light2, clamp(v, 0.001, 0.999), 0.0) : textureLod(shib_light, clamp(u, 0.001, 0.999), 0.0); vec2 bo = abs((al ? v : u) - 0.5); vec3 e = c.rgb * c.rgb * 7.0 * (1.0 - smoothstep(0.485, 0.515, max(bo.x, bo.y))); e /= 1.0 + 0.42 * max(e.r, max(e.g, e.b)); return vec4(max(mix(vec3(dot(e, vec3(0.33))), e, 1.55), vec3(0.0)), al ? c.a * 64.0 - 24.0 : c.a * shib_alt.y + shib_alt.x); }
vec3 shib_irr(vec3 p, vec3 n) {
	if (night < 0.01) { return vec3(0.0); }
	vec4 a = shib_map(p.xz + n.xz * 2.6);
	float h = max(p.y - a.a, 0.0);
	float up = 0.62 + 0.38 * n.y;                      // las luces quedan a la altura de los ojos: piso y paredes reciben, el techo casi nada
	return resplandor(p) * a.rgb * up * (exp(-h * 0.14) * 0.50 + exp(-h * 0.026) * 0.12) * night;
}
// Irradiancia nocturna en un punto de la ciudad
vec3 city_light(vec3 p, vec3 n) {
	if (barrio(p.xz)) { return shib_irr(p, n); }
	if (night * city_k < 0.01) { return vec3(0.0); }
	// El brillo de los edificios llega de costado y de arriba: se muestrea corrido hacia donde mira la superficie
	vec2 in_q = clamp(p.xz, vec2(-690.0, -490.0), vec2(690.0, 366.0)); vec2 off = in_q - p.xz; float far = length(off);
	float side = far > 1.0 ? 0.55 + 0.45 * dot(n.xz, off / far) + 0.25 * n.y : 0.70 + 0.30 * n.y;      // afuera, la luz viene del frente de edificios
	vec3 g = glow_at(in_q + n.xz * 9.0 * step(far, 1.0)) * side * exp(-max(p.y, 0.0) * 0.012 - far * 0.010) * (far > 1.0 ? 1.8 : 1.0);
	float k = in_city(p.xz);
	g *= resplandor(p);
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
	return (vec3(1.0, 0.74, 0.48) * e * 135.0 * resplandor(p) + g * 1.15) * night;
}
// Reflejo de la calle iluminada sin trazar la pantalla: la ciudad es una grilla, asi que el rayo choca contra la linea de
// edificacion de la cuadra y ahi se lee el color y la altura del edificio que esta en ese lugar.
vec3 city_reflect(vec3 p, vec3 r) {
	if (r.y < 0.01) { return vec3(0.0); }
	if (barrio(p.xz)) {      // el barrio no es una grilla: se lee la luz de los frentes a dos distancias
		vec2 h = r.xz / max(length(r.xz), 0.05); float k = r.y / max(length(r.xz), 0.05); vec3 m = vec3(0.0); float t = 4.5;
#ifdef LITE
		const int STEPS = 2; t = 7.0;
#else
		const int STEPS = 4;
#endif
		for (int i = 0; i < STEPS; i++) {
			vec3 c = textureLod(shib_neon, clamp((p.xz + h * t - shib_at) / 1024.0, 0.001, 0.999), 0.0).rgb * corriente(p + vec3(h.x, 0.0, h.y) * t); float y = k * t;
			m += c * c * smoothstep(13.0, 3.0, y) * (0.5 + 0.5 * smoothstep(0.2, 1.6, y)); t *= 1.85;
		}
		return m * (4.0 / float(STEPS)) * night * mix(1.0, 0.75, wetness);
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
	vec2 fc = h + CITY0 + inw * 6.0;
#ifdef LITE
	vec4 f = textureLod(city_face, map_uv(fc), 0.0);
#else
	vec2 so = inw.yx * (1.2 + min(tm * 0.03, 1.6));      // el piso mojado mezcla los frentes vecinos: sin esto, cada edificio corta en seco
	vec4 f = textureLod(city_face, map_uv(fc - so), 0.0); vec4 f1 = textureLod(city_face, map_uv(fc + so), 0.0);
	f = f.a < 0.001 ? f1 * 0.6 : (f1.a < 0.001 ? f * 0.6 : (f + f1) * 0.5);
#endif
	float al = tx < tz ? h.y : h.x;
	float w = clamp(fwidth(al) * 0.35, 0.0, 1.0);
	float wy = clamp(fwidth(y) * 0.30, 0.0, 1.0);
	// Manchas de luz largas y sin borde, como en el asfalto mojado de verdad: columnas suaves con pisos apenas marcados
	float cu = al / 2.6; float cf = fract(cu); cu = floor(cu); cf = cf * cf * (3.0 - 2.0 * cf);
	float col = mix(chash(vec2(cu, 7.0)), chash(vec2(cu + 1.0, 7.0)), cf); col = mix(0.30 + 0.45 * col, 0.5, w);
	col *= 1.0 - 0.22 * (1.0 - wy) * smoothstep(0.30, 0.50, abs(fract(y / 3.2) - 0.5));
	float seg = chash(vec2(floor(al / 5.2), 3.0));
	float sn = chash(vec2(floor(al / 5.2) + 1.0, 3.0)); float sf = smoothstep(0.1, 0.9, fract(al / 5.2)); seg = mix(seg, sn, sf);
	vec3 shop = mix(vec3(1.0, 0.72, 0.44), vec3(0.72, 0.80, 0.95), smoothstep(0.45, 0.8, seg)) * (0.10 + 0.55 * seg);
	vec3 up = f.rgb * (0.18 + 1.0 * col * col) * smoothstep(f.a * 340.0 + 4.0, f.a * 340.0 - 8.0, y) * exp(-y * 0.016);
	up += f.rgb * 1.3 * smoothstep(1.2, 0.0, abs(y - 5.6));         // dintel luminoso
	return mix(up, shop, smoothstep(6.0, 3.6, y)) * step(0.001, f.a) * exp(-tm * 0.006);
}
