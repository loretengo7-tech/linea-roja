shader_type spatial;
// La terminal de los aeropuertos. El color del vertice trae el tono y, en el alfa, de que esta hecho (sobre 16):
// 0 letrero del atlas, 1 pintado, 3 luz, 4 madera, 5 granito, 6 acero, 7 cielorraso, 8 alfombra, 9 franja guia, 10 cuero, 11 chapa de afuera, 12 hojas, 13 pantalla, 14 listones, 15 piedra blanca.
// Las coordenadas son las de la terminal: x a la derecha, z = -v hacia la pista. Los reflejos del piso se calculan contra el techo y los vidrios: no cuestan una pasada mas.
render_mode specular_schlick_ggx, diffuse_burley;
global uniform float night;
uniform sampler2D rotulos : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float pintado = 0.0;      // 1 en estilo anime: sombras mas planas y de color
varying vec3 lp; varying vec3 ln; varying vec3 vd; varying flat float kind;

const float VANO = 12.5;
float azar(vec2 p) { uvec2 q = uvec2(ivec2(floor(p)) + 20000); uint h = q.x * 1597334677u ^ q.y * 3812015801u; h = (h ^ (h >> 15u)) * 2246822519u; h ^= h >> 13u; return float(h & 0xffffu) / 65535.0; }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + 1.0), f.x), f.y); }
float linea(float d, float w, float a) { return 1.0 - smoothstep(w, w + a, abs(d)); }      // raya con borde suave
vec3 cielo_dia(float y) { return mix(vec3(0.93, 0.96, 1.0), vec3(0.42, 0.66, 0.95), clamp(y * 1.6, 0.0, 1.0)); }
vec3 cielo(float y) { return mix(cielo_dia(y), vec3(0.020, 0.030, 0.075), night); }

// Cielorraso: por vano, una claraboya al medio con dos lineas de luz a los lados, y listones blancos
vec3 techo(vec2 p, float a, out float brilla) {
	float v = -p.y; float x = mod(p.x + 75.0, VANO) - VANO * 0.5; float largo = step(46.5, v) * step(v, 78.5);
	float clara = (1.0 - smoothstep(1.55, 1.55 + a, abs(x))) * largo; float tubo = linea(abs(x) - 2.05, 0.09, a) * largo;
	float l = abs(fract(v * 2.5) - 0.5) * 2.0; float liston = mix(smoothstep(0.10, 0.10 + a * 5.0, l), 0.90, clamp(a * 3.0, 0.0, 1.0));
	float bl = abs(fract(v / 2.0) - 0.5) * 2.0; clara *= mix(1.0, 0.45, linea(1.0 - bl, 0.05, a)); float eje = linea(x, 0.05, a) * clara;
	vec3 c = vec3(0.80, 0.80, 0.79) * (0.72 + 0.28 * liston); brilla = max(clara, tubo);
	return mix(c, mix(cielo_dia(0.35) * 1.15, vec3(0.05, 0.07, 0.15), night) * (1.0 - 0.5 * eje), clara) + vec3(1.0, 0.95, 0.86) * tubo * mix(1.1, 2.0, night);
}

// Cartel luminoso de viaje: el monte, el sol y el mar; cada uno con sus colores
vec3 afiche(vec2 q, float h, float a) {
	vec3 alto = mix(vec3(0.95, 0.42, 0.30), vec3(0.16, 0.46, 0.82), step(0.5, h)); vec3 bajo = mix(vec3(1.0, 0.82, 0.55), vec3(0.72, 0.90, 0.98), step(0.5, h));
	if (fract(h * 7.0) > 0.6) { alto = vec3(0.10, 0.09, 0.26); bajo = vec3(0.86, 0.34, 0.48); }
	vec3 c = mix(bajo, alto, clamp(q.y * 1.1 - 0.1, 0.0, 1.0)); vec2 s = q - vec2(0.68, 0.66); s.x *= 1.5; c = mix(c, vec3(0.98, 0.94, 0.86), 1.0 - smoothstep(0.13, 0.13 + a * 2.0, length(s)));
	float m = 0.66 - pow(abs(q.x - 0.40), 0.72) * 0.86 + 0.012 * sin(q.x * 60.0); float e = smoothstep(m + a, m - a, q.y); vec3 mo = mix(vec3(0.16, 0.20, 0.42), vec3(0.95), smoothstep(0.50, 0.53, q.y + 0.03 * sin(q.x * 90.0))); c = mix(c, mo, e);
	float mar = 0.24 + 0.012 * sin(q.x * 26.0 + h * 9.0 + TIME * 0.5); vec3 ag = mix(vec3(0.07, 0.25, 0.46), vec3(0.90, 0.95, 0.97), step(0.72, fract(q.y * 17.0 + 0.35 * sin(q.x * 14.0 + TIME * 0.35)))); return mix(c, ag, smoothstep(mar + a, mar - a, q.y));
}

// Los modelos repetidos (MultiMesh) dicen en INSTANCE_CUSTOM donde estan en la terminal y cuanto giran; en la malla grande es cero.
void vertex() {
	float s = sin(INSTANCE_CUSTOM.w); float q = cos(INSTANCE_CUSTOM.w); mat3 g = mat3(vec3(q, 0, -s), vec3(0, 1, 0), vec3(s, 0, q));
	lp = g * VERTEX + INSTANCE_CUSTOM.xyz; ln = g * NORMAL; kind = floor(COLOR.a * 16.0 + 0.5); vd = g * ((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); int k = int(kind + 0.5); vec3 n = normalize(ln); vec3 v = normalize(vd); float u = lp.x; float w = -lp.z; float a = max(length(fwidth(lp)), 1e-4); float cerca = 1.0 - smoothstep(18.0, 42.0, length(vd));
	float dentro = smoothstep(43.95, 44.15, w) * smoothstep(80.6, 80.3, w) * step(abs(u), 75.3) * (k == 11 ? 0.0 : 1.0);
	float fr = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 5.0); vec3 r = reflect(-v, n); vec3 e = vec3(0.0); float ro = 0.6; float me = 0.0; float sp = 0.4; float esp = 0.0;
	if (k == 0) { c = texture(rotulos, UV).rgb; e = c * mix(0.35, 1.0, night); c *= 0.6; }
	else if (k == 1) { ro = 0.45; c *= 0.97 + 0.03 * ruido(lp.xy * 3.0 + lp.z); }
	else if (k == 3) { e = c * mix(0.95, 1.5, night); }
	else if (k == 4 || k == 14) {
		vec2 q = abs(n.y) > 0.5 ? lp.xz : vec2(abs(n.x) > 0.5 ? lp.z : lp.x, lp.y); if (k == 4) { q = UV; if (fwidth(UV.x) > fwidth(UV.y) * 0.0) { q = UV.yx; } }
		float t = floor(q.x * (k == 14 ? 8.0 : 6.0)); float g = ruido(vec2(q.x * 46.0, q.y * 1.7 + t * 7.0)); c *= 0.86 + 0.16 * mix(0.5, g, cerca) + 0.10 * (azar(vec2(t, 3.0)) - 0.5);
		if (k == 14) { float f = abs(fract(q.x * 8.0) - 0.5) * 2.0; c *= mix(0.55, 1.0, mix(smoothstep(0.14, 0.14 + a * 16.0, 1.0 - f), 0.86, clamp(a * 8.0, 0.0, 1.0))); }
		ro = 0.5;
	}
	else if (k == 5) {
		vec2 q = vec2(u, w) / 1.25; vec2 f = abs(fract(q) - 0.5); float j = linea(0.5 - max(f.x, f.y), 0.0035, a * 0.9) * clamp(0.02 / a, 0.0, 1.0);
		float eje = abs(mod(u + 75.0 + VANO * 0.5, VANO) - VANO * 0.5); float franja = max(linea(eje, 0.625, a), step(abs(w - 64.375), 0.625) * step(44.0, w));
		c *= 0.95 + 0.07 * azar(q) + 0.05 * (ruido(vec2(u, w) * 1.3) - 0.5); c = mix(c, vec3(0.20, 0.215, 0.24), franja * 0.62); c *= 1.0 - 0.13 * (ruido(vec2(u, w) * 55.0) - 0.4) * cerca; c *= 1.0 - 0.35 * j; ro = 0.22;
		if (n.y > 0.5 && dentro > 0.5) {      // el techo y el cielo de los ventanales, vistos en el piso
			float y = 11.5; vec2 h = lp.xz + r.xz / max(r.y, 0.02) * y; float ax = abs(mod(h.x + 75.0, VANO) - VANO * 0.5); float b = (1.0 - smoothstep(1.0, 3.0 + a * 2.0, ax)) * smoothstep(44.5, 48.0, -h.y) * smoothstep(80.0, 77.0, -h.y); vec3 x = mix(vec3(0.66), mix(vec3(0.95, 1.0, 1.05), vec3(0.85, 0.80, 0.72), night), b); float fuera = max(smoothstep(-44.6, -43.4, h.y), smoothstep(-79.6, -81.0, h.y)); x = mix(x * 0.62, cielo(r.y) * 0.92, fuera);
			float fl = 0.06 + 0.60 * pow(1.0 - clamp(v.y, 0.0, 1.0), 3.5); e += x * fl * mix(0.85, 1.0, b); c *= 1.0 - fl * 0.6; sp = 0.0; ro = 0.5;
		}
	}
	else if (k == 6) { me = 0.0; ro = 0.3; c = c * 0.55 + c * mix(cielo(r.y * 0.5 + 0.2), vec3(0.45, 0.42, 0.38), 0.45) * (0.45 + 0.9 * fr) * (0.9 + 0.1 * ruido(vec2(lp.x + lp.z, lp.y * 60.0))); }
	else if (k == 7) { float b; vec3 x = techo(lp.xz, a, b); e = x * mix(0.50, 1.0, b) * mix(1.0, mix(0.75, 1.0, b), night); c = x * (1.0 - b) * 0.55; ro = 0.8; }
	else if (k == 8) {      // olas seigaiha
		vec2 q = vec2(u, w) / vec2(1.30, 0.65); float fila = floor(q.y); float tono = 0.0; float aa = a * 1.2;
		for (int i = 1; i >= 0; i--) { float y = fila + float(1 - i); float x = q.x + 0.5 * mod(y, 2.0); vec2 d = vec2((fract(x) - 0.5) * 1.30, (q.y - y) * 0.65); float l = length(d); if (l < 0.66) { tono = mix(tono, 0.5 + 0.5 * cos(min(l, 0.66) * 38.0), 1.0); } }
		c = mix(c, c * 1.9 + 0.02, smoothstep(0.35, 0.75, tono) * clamp(0.10 / aa, 0.0, 1.0) * 0.55); c *= 0.9 + 0.2 * ruido(vec2(u, w) * 70.0) * cerca; ro = 0.95; sp = 0.1;
	}
	else if (k == 9) { vec2 f = fract(vec2(u, w) * 10.0) - 0.5; c *= 0.90 + 0.16 * (1.0 - smoothstep(0.24, 0.24 + a * 12.0, length(f))) * cerca; ro = 0.6; }
	else if (k == 10) { ro = 0.35; c *= 0.94 + 0.08 * ruido(lp.xz * 9.0); e = cielo(0.4) * 0.05 * (0.3 + fr * 3.0) * dentro; }
	else if (k == 11) { vec2 q = vec2(abs(n.x) > 0.5 ? w : u, lp.y) / vec2(2.5, 1.25); vec2 f = 0.5 - abs(fract(q) - 0.5); c *= (0.96 + 0.05 * azar(q)) * (1.0 - 0.28 * linea(min(f.x * 2.5, f.y * 1.25), 0.012, a)); ro = 0.4; }
	else if (k == 12) { float g = ruido(lp.xz * 14.0 + lp.y * 9.0); c *= (0.62 + 0.38 * smoothstep(-0.5, 0.9, n.y)) * (0.80 + 0.45 * g); ro = 0.9; }
	else if (k == 13) { float h = azar(vec2(c.r * 900.0, c.g * 900.0)); vec2 q = UV; c = afiche(q, h, max(fwidth(q.x), 0.001)); e = c * mix(0.75, 1.05, night); c *= 0.1; ro = 0.15; }
	else if (k == 15) { c *= 0.97 + 0.05 * ruido(lp.xy * 5.0 + lp.z * 3.0); ro = 0.25; e = cielo(r.y) * (0.03 + 0.4 * fr) * dentro; }
	// Luz de adentro: la del dia entra por los dos ventanales y las claraboyas; de noche la dan las lineas del techo
	float luz = 0.0; vec3 tinte = mix(vec3(1.0, 0.985, 0.96), vec3(1.0, 0.94, 0.85), night);
	if (dentro > 0.5 && k != 7 && k != 3 && k != 13 && k != 0) {
		float vent = exp(-(w - 44.0) * 0.13) + exp(-(80.4 - w) * 0.13); float arriba = 0.62 + 0.38 * n.y; float cara = 0.5 + 0.5 * abs(n.z); float pie = 0.80 + 0.20 * smoothstep(0.0, 0.5, lp.y);
		luz = mix(0.42 * arriba + 0.22 * vent * mix(cara, 1.0, max(n.y, 0.0)) + 0.14, 0.52 * arriba + 0.15, night) * (n.y > 0.5 ? 1.0 : pie); luz = mix(luz, floor(luz * 7.0 + 0.5) / 7.0, pintado * 0.35);
		e += c * luz * tinte * mix(vec3(1.0), vec3(0.94, 0.96, 1.06), (1.0 - clamp(luz * 1.4, 0.0, 1.0)) * pintado);
	}
	ALBEDO = c * mix(1.0, 0.42, dentro); EMISSION = e; ROUGHNESS = ro; METALLIC = me; SPECULAR = sp * mix(1.0, 0.25, dentro);
}
