shader_type spatial;
// Interior del auto (src/vehicle/puesto.gd). UV2.x dice que es cada parte; COLOR.a, cuanta luz del cielo le llega.
render_mode cull_disabled;
uniform vec3 pintura : source_color = vec3(0.3);
uniform float vel = 0.0;      // m/s
uniform float rpm = 0.0;      // 0 a 1 del maximo
uniform int cambio = 1;
uniform float luces = 0.0;
uniform sampler2D atras : source_color, filter_linear, repeat_disable, hint_default_black;      // lo que hay detras del auto, solo el espejo del medio
uniform sampler2D mapa_tex : source_color, filter_linear, repeat_disable, hint_default_black;      // el minimapa del juego
uniform float hay_mapa = 0.0;
uniform float razon = 1.8;
uniform float hay_atras = 0.0;
uniform sampler2D atras_i : source_color, filter_linear, repeat_disable, hint_default_black;      // y lo de los costados, para los de afuera
uniform sampler2D atras_d : source_color, filter_linear, repeat_disable, hint_default_black;
global uniform float rain_amount;
varying flat float parte; varying flat float medio;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ru(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float caja(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
// Numero de siete palitos
float cifra(vec2 p, int n) {
	const int M[10] = int[10](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
	if (n < 0 || n > 9 || abs(p.x) > 0.75 || abs(p.y) > 1.2) return 0.0;
	int m = M[n]; float d = 9.0;
	if ((m & 1) != 0) d = min(d, caja(p - vec2(0, 1), vec2(0.38, 0.02)));
	if ((m & 2) != 0) d = min(d, caja(p - vec2(0.5, 0.5), vec2(0.02, 0.36)));
	if ((m & 4) != 0) d = min(d, caja(p - vec2(0.5, -0.5), vec2(0.02, 0.36)));
	if ((m & 8) != 0) d = min(d, caja(p + vec2(0, 1), vec2(0.38, 0.02)));
	if ((m & 16) != 0) d = min(d, caja(p + vec2(0.5, 0.5), vec2(0.02, 0.36)));
	if ((m & 32) != 0) d = min(d, caja(p - vec2(-0.5, 0.5), vec2(0.02, 0.36)));
	if ((m & 64) != 0) d = min(d, caja(p, vec2(0.38, 0.02)));
	return smoothstep(0.12, 0.05, d);
}
float numero(vec2 p, int v, int largo) {
	float s = 0.0;
	for (int k = 0; k < largo; k++) { if (k == 0 || v > 0) s += cifra(p + vec2(float(k) * 1.55, 0.0), v % 10); v /= 10; }
	return s;
}
// Reloj de aguja. p va de -1 a 1; devuelve luz
vec3 reloj(vec2 p, float k, float rojo, int pasos) {
	float r = length(p), a = atan(p.x, -p.y);      // da la vuelta como las agujas del reloj, desde abajo
	float t = fract(-a / TAU); t = (t - 0.13) / 0.74;      // 0 a 1 en el arco util
	vec3 c = vec3(0.0);
	float arco = smoothstep(0.0, 0.004, t) * smoothstep(1.0, 0.996, t);
	float fino = abs(fract(t * float(pasos) * 2.0 + 0.5) - 0.5) / (float(pasos) * 2.0) * 4.65 * r, grueso = abs(fract(t * float(pasos) + 0.5) - 0.5) / float(pasos) * 4.65 * r;
	vec3 marca = t > rojo ? vec3(1.0, 0.10, 0.05) : vec3(0.85, 0.9, 1.0);
	c += marca * arco * smoothstep(0.012, 0.004, fino) * step(0.86, r) * step(r, 0.93);
	c += marca * arco * smoothstep(0.024, 0.012, grueso) * step(0.78, r) * step(r, 0.93);
	c += marca * arco * 0.5 * smoothstep(0.012, 0.004, abs(r - 0.95));
	float g = -(0.13 + 0.74 * clamp(k, 0.0, 1.05)) * TAU;
	vec2 d = vec2(sin(g), -cos(g)); float al = dot(p, d), tr = abs(dot(p, vec2(d.y, -d.x)));
	c = mix(c, vec3(1.0, 0.16, 0.05) * 1.6, smoothstep(0.034 - al * 0.022, 0.016 - al * 0.012, tr) * step(0.05, al) * step(al, 0.86));
	c = mix(c, vec3(0.03), smoothstep(0.14, 0.12, r));
	return c;
}
void vertex() { parte = UV2.x; medio = UV2.y; }
void fragment() {
	int q = int(parte + 0.5);
	vec3 a = COLOR.rgb; float r = 0.75, m = 0.0, s = 0.35; vec3 e = vec3(0.0);
	float cerca = 1.0 - smoothstep(0.6, 1.8, -VERTEX.z);
	if (q == 0 || q == 9) { a *= 0.85 + 0.3 * mix(0.5, ru(UV * 900.0), cerca); r = 0.68; }
	else if (q == 1) {      // cuero con costura
		a *= 0.80 + 0.4 * mix(0.5, ru(UV * 420.0) * 0.6 + ru(UV * 90.0) * 0.4, cerca); r = 0.52;
	}
	else if (q == 2 || q == 8) { a *= 0.88 + 0.24 * mix(0.5, h2(floor(UV * 700.0)), cerca); r = 0.95; s = 0.1; }
	else if (q == 3) { m = 0.85; r = 0.34; a *= 0.9 + 0.2 * ru(vec2(UV.x * 8.0, UV.y * 600.0)); }
	else if (q == 4) {
		vec2 p = (UV - 0.5) * vec2(0.36, 0.145) / 0.066; r = 0.18;
		float ama = 0.55 + 0.45 * luces;
		e += reloj((p + vec2(1.50, 0.0)), rpm, 0.86, 8) + reloj((p - vec2(1.50, 0.0)), vel * 3.6 / 260.0, 2.0, 13);
		e += vec3(0.80, 0.90, 1.0) * numero((p - vec2(0.17, 0.16)) * vec2(5.5, 4.4), int(abs(vel) * 3.6 + 0.5), 3);
		vec2 pm = (p - vec2(0.0, 0.70)) * vec2(7.5, 6.5);
		e += (cambio > 0 ? vec3(1.0, 0.55, 0.12) * cifra(pm, cambio) : vec3(1.0, 0.2, 0.1) * smoothstep(0.12, 0.05, caja(pm, vec2(0.38, 0.02))));
		vec2 pc = p - vec2(0.0, -0.70);      // combustible
		e += vec3(0.25, 0.8, 0.95) * 0.7 * step(caja(pc, vec2(0.30, 0.030)), 0.0) * step(0.18, fract(pc.x * 12.0));
		e += vec3(0.10, 0.9, 0.3) * luces * smoothstep(0.03, 0.015, abs(length(p - vec2(-0.40, 0.70)) - 0.05));
		e *= ama * 0.9; a = vec3(0.006);
	}
	else if (q == 5) {      // navegador
		vec2 p = (UV - 0.5) * vec2(razon, 1.0); r = 0.15;
		vec2 g = p * 3.2 + vec2(0.0, 0.7); g = vec2(g.x / (1.45 - p.y), g.y / (1.25 - p.y * 0.6));
		vec2 c = abs(fract(g * 1.6) - 0.5); float manz = h2(floor(g * 1.6));
		vec3 mapa = mix(vec3(0.035, 0.055, 0.075), vec3(0.05, 0.085, 0.07), step(0.75, manz));
		mapa = mix(mapa, vec3(0.16, 0.19, 0.23), smoothstep(0.44, 0.46, max(c.x, c.y)));
		mapa = mix(mapa, vec3(0.10, 0.50, 0.95), smoothstep(0.06, 0.045, abs(p.x)) * step(p.y, 0.20) + smoothstep(0.05, 0.035, abs(p.y - 0.20)) * step(0.0, p.x));
		vec2 f = p + vec2(0.0, 0.22); mapa = mix(mapa, vec3(1.0), step(abs(f.x) * 1.7, 0.09 - f.y) * step(-0.05 + abs(f.x) * 0.5, f.y));
		if (hay_mapa > 0.5) mapa = texture(mapa_tex, vec2(UV.x, 1.0 - UV.y)).rgb;
		mapa = mix(mapa, vec3(0.015, 0.02, 0.03), step(0.36, p.y));
		mapa += vec3(0.7, 0.8, 0.9) * numero((p - vec2(0.28 - razon * 0.5, 0.43)) * vec2(22.0, 24.0), int(vel * 3.6 + 0.5), 3);
		e = mapa * (0.75 - 0.35 * luces); a = vec3(0.01);
	}
	else if (q == 6) { a = pintura; r = 0.28; s = 0.5; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.05; }
	else if (q == 7) { m = 1.0; r = 0.04; vec2 b = abs(UV - 0.5) * 2.0; float bo = pow(b.x, 6.0) + pow(b.y, 6.0); a = mix(a, vec3(0.01), smoothstep(0.80, 0.86, bo)); if (bo > 1.0) discard;
		vec2 mo = vec2(0.0); float ag = 0.0;
		if (medio > 1.5 && rain_amount > 0.02) {      // gotas en los espejos de afuera: unas quietas y otras que resbalan de a saltos dejando estela
			for (int c = 0; c < 2; c++) {
				vec2 gp = UV * vec2(9.0, 6.0) * (1.0 + 0.7 * float(c)); float cx = floor(gp.x); float ve = 0.25 + h2(vec2(cx, float(c) + 3.0)); float tt = TIME * 0.5 * ve + h2(vec2(cx, 9.0)) * 7.0;
				gp.y += floor(tt) * 0.61 + smoothstep(0.55, 1.0, fract(tt)) * 0.61; vec2 id = floor(gp); vec2 d = fract(gp) - 0.5 - (vec2(h2(id), h2(id + 7.0)) - 0.5) * 0.4;
				float ra = 0.13 + 0.17 * h2(id + 3.0); float k = step(h2(id + 5.0), 0.25 + 0.5 * rain_amount) * smoothstep(ra, ra * 0.7, length(d * vec2(1.0, 0.85)));
				mo += d / ra * k; ag = max(ag, k); ag = max(ag, 0.25 * smoothstep(0.05, 0.02, abs(d.x)) * step(0.0, d.y) * step(h2(id + 5.0), 0.25 + 0.5 * rain_amount));
			}
			NORMAL = normalize(NORMAL + vec3(mo * 0.7, 0.0)); r = mix(r, 0.12, ag);
		}
		if (medio > 1.5 && hay_atras > 0.5 && bo < 0.86) {
			vec2 uvm = vec2(1.0 - UV.x, 1.0 - UV.y) - mo * 0.35; e = (medio < 2.5 ? texture(atras_i, uvm).rgb : texture(atras_d, uvm).rgb) * smoothstep(0.86, 0.80, bo) * (1.0 - 0.25 * ag) / 1.4; a = vec3(0.01); m = 0.0; r = 0.2;
		}
		if (medio > 0.5 && medio < 1.5 && hay_atras > 0.5) { e = texture(atras, vec2(1.0 - UV.x, 1.0 - UV.y)).rgb * smoothstep(0.86, 0.80, bo) / 1.4; a = vec3(0.01); m = 0.0; r = 0.2; } }
	ALBEDO = a; ROUGHNESS = r; METALLIC = m; SPECULAR = s; EMISSION = e * 1.4;
	AO = q == 6 || q == 7 ? 1.0 : COLOR.a * 0.62; AO_LIGHT_AFFECT = 0.25;
}
