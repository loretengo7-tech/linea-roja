shader_type sky;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/sky.gdshader
#define ANIME
// Cielo: dispersion aproximada, disco solar, nubes en tres escalas iluminadas por el sol o la luna, estrellas segun la luz del lugar,
// Via Lactea, galaxia, estrellas fugaces y luna con fases.
global uniform float sky_t;          // segundos: mueve las nubes y hace titilar las estrellas
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.07, 0.2, 0.5);
uniform vec3 horizon : source_color = vec3(0.55, 0.7, 0.85);
uniform vec3 ground_c : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 sun_c : source_color = vec3(1.0, 0.9, 0.75);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.45, 0.5, 0.58);
uniform vec3 glow_c : source_color = vec3(0.0);
uniform float energy = 1.0;
uniform float coverage : hint_range(0, 1) = 0.4;
uniform float cirrus : hint_range(0, 1) = 0.3;
uniform float sun_size = 0.9996;
uniform float haze = 0.25;
uniform float stars = 0.0;           // brillo (0 de dia o nublado)
uniform float dark = 0.25;           // 0 centro iluminado: pocas estrellas; 1 campo oscuro: todas
uniform float milky = 0.0;
uniform vec4 galaxy = vec4(0.0, 1.0, 0.0, 0.0);      // direccion entre las estrellas y brillo
uniform mat3 turn = mat3(1.0);       // giro del cielo durante la noche
uniform vec3 sun_dir = vec3(0.0);    // en cero usa la luz principal
uniform float arco = 0.0;            // arcoiris: enfrente del sol, con lluvia y sol a la vez
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform vec3 moon_sun = vec3(0.0, 1.0, 0.0);         // de donde le pega el sol a la luna: da la fase
uniform float moon_k = 0.0;
uniform float tormenta = 0.0;      // nubes de tormenta: jirones bajos y rapidos, panzas con relieve y cortinas de agua a lo lejos
uniform vec4 rayo = vec4(0.0);      // relampago: hacia donde (x, z), cual y cuanto brilla
uniform float moon_lit = 0.0;        // parte iluminada
uniform vec4 meteor_a = vec4(0.0);
uniform vec3 meteor_b = vec3(0.0);
uniform float px = 0.0016;           // radianes por pixel: ninguna estrella es mas chica que eso
uniform vec2 wind = vec2(0.0011, 0.0004);
#ifdef ANIME
// Cielos pintados (solo la mitad de arriba; la altura va con raiz): dia, atardecer y noche
uniform sampler2D pano_dia : source_color, filter_linear, repeat_enable;
uniform sampler2D pano_tarde : source_color, filter_linear, repeat_enable;
uniform sampler2D pano_noche : source_color, filter_linear, repeat_enable;
uniform sampler2D pano_tormenta : source_color, filter_linear, repeat_enable;
uniform float nube = 0.0;                        // cuanto tapa el cielo de nubes pintadas
uniform vec3 momento = vec3(1.0, 0.0, 0.0);      // cuanto hay de cada uno
uniform vec4 tinte = vec4(0.0);                  // nublado, tormenta o noche roja: se lleva el color
uniform float giro = 0.0;                        // el sol pintado del atardecer queda donde esta el sol de verdad
vec3 pintado(vec3 d) {
	float v = pow(asin(clamp(d.y, 0.0, 1.0)) / 1.5707963, 0.7407); float u = atan(d.x, d.z) / 6.2831853; vec2 g = vec2(u + sky_t * 0.000045, 1.0 - max(v, 0.004)); vec3 c = vec3(0.0);
	if (momento.x > 0.004) { c += textureLod(pano_dia, g, 0.0).rgb * momento.x; }
	if (momento.y > 0.004) { c += textureLod(pano_tarde, vec2(giro - u, g.y), 0.0).rgb * momento.y; }
	if (momento.z > 0.004) { c += textureLod(pano_noche, g, 0.0).rgb * momento.z; }
	c = mix(c, (dot(c, vec3(0.3, 0.5, 0.2)) * 1.25 + 0.34) * tinte.rgb * vec3(1.02, 1.03, 1.12), tinte.a);
	if (nube > 0.004) {      // nublado y tormenta: dos vueltas del mismo cielo, la de adelante mas rapida; con tormenta, mas hondo
		vec3 a = textureLod(pano_tormenta, vec2(u + sky_t * 0.00022, g.y), 0.0).rgb;
		float l = textureLod(pano_tormenta, vec2(0.37 - u * 2.0 - sky_t * 0.0005, g.y * 0.92 + 0.02), 0.0).g;
		a = mix(a, vec3(0.50, 0.55, 0.66), 0.42 * (1.0 - tormenta)) * (0.86 + 0.34 * l);
		a += vec3(0.42, 0.50, 0.78) * rayo.w * smoothstep(0.25, 0.65, a.g) * (0.12 + 0.88 * pow(max(dot(normalize(d.xz + 1e-5), normalize(rayo.xy + 1e-4)), 0.0), 6.0));
		a = mix(a, vec3(dot(a, vec3(0.3, 0.5, 0.2))) * vec3(0.98, 1.0, 1.04), 0.30);
		c = mix(c, a * dot(tinte.rgb, vec3(0.3, 0.5, 0.2)) * mix(2.0, 1.75, tormenta), nube);
	}
	return c;
}
#endif
const float MOON_R = 0.025;

uvec3 hash3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> uvec3(16u);
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}

// Una estrella por celda sobre las caras de un cubo. `fill`: que parte de las celdas tiene una visible.
vec3 star_field(vec3 d, float n, float fill, float full, float size, float bright) {
	vec3 a = abs(d);
	float f; vec2 u;
	if (a.x >= a.y && a.x >= a.z) { f = d.x > 0.0 ? 0.0 : 1.0; u = d.yz / a.x; }
	else if (a.y >= a.z) { f = d.y > 0.0 ? 2.0 : 3.0; u = d.xz / a.y; }
	else { f = d.z > 0.0 ? 4.0 : 5.0; u = d.xy / a.z; }
	vec2 c = floor((u * 0.5 + 0.5) * n);
	uvec3 q = hash3(uvec3(uint(c.x), uint(c.y), uint(f) + uint(n) * 7u));
	vec3 h = vec3(q & uvec3(65535u)) / 65535.0;
	if (h.x > fill) return vec3(0.0);
	vec3 k = vec3((q >> uvec3(16u)) & uvec3(65535u)) / 65535.0;
	vec2 p = (c + 0.2 + 0.6 * h.yz) / n * 2.0 - 1.0;
	vec3 s = f < 1.5 ? vec3(f < 0.5 ? 1.0 : -1.0, p) : f < 3.5 ? vec3(p.x, f < 2.5 ? 1.0 : -1.0, p.y) : vec3(p, f < 4.5 ? 1.0 : -1.0);
	vec3 o = d - normalize(s);
	float m = h.x / full;
	float real = size * mix(1.35, 0.7, m);
	float r = max(real, px * 0.85);
	float e = bright * mix(1.15, 0.10, sqrt(m)) * smoothstep(fill, fill * 0.75, h.x) * min(real * real / (r * r) * 1.6, 1.0);
	e *= 1.0 + 0.32 * sin(sky_t * (1.5 + 4.0 * k.x) + k.y * 40.0);
	vec3 tone = k.z < 0.55 ? mix(vec3(0.72, 0.82, 1.0), vec3(1.0), k.z * 1.8) : mix(vec3(1.0), vec3(1.0, 0.76, 0.52), (k.z - 0.55) * 2.0);
	return tone * e * exp(-dot(o, o) / (r * r) * 2.2);
}

vec3 night_sky(vec3 d) {
	vec3 s = turn * d;
	vec3 col = vec3(0.0);
	float band = 0.0;
	if (milky > 0.01) {
		const vec3 P = vec3(0.4364, 0.2182, 0.8729);
		const vec3 A = vec3(0.8944, 0.0, -0.4472);
		const vec3 B = vec3(-0.0976, 0.9759, -0.1952);
		float b = dot(s, P);
		float l = atan(dot(s, B), dot(s, A)) / 6.2831853;
		vec3 n1 = textureLod(cloud_tex, vec2(l * 3.0, b * 0.8), 0.0).rgb;
		vec3 n2 = textureLod(cloud_tex, vec2(l * 11.0 + 0.3, b * 2.6), 0.0).rgb;
		float w = b + (n1.g - 0.5) * 0.10;
		float core = exp(-(l - 0.19) * (l - 0.19) * 70.0);
		band = exp(-w * w * mix(34.0, 15.0, core)) * clamp(0.25 + (n1.r - 0.30) * 1.9 + (n2.r - 0.5) * 0.9, 0.0, 1.6);
		float lane = exp(-(w + (n1.r - 0.5) * 0.16) * (w + (n1.r - 0.5) * 0.16) * 420.0) * smoothstep(0.36, 0.62, n2.g + core * 0.12);
		band *= 1.0 - 0.82 * lane;
		col += (mix(vec3(0.30, 0.38, 0.66), vec3(0.85, 0.62, 0.52), clamp(core * 1.1 + (n2.b - 0.5), 0.0, 1.0)) * band * (0.17 + 0.17 * core)
			+ vec3(0.75, 0.22, 0.42) * smoothstep(0.66, 0.9, n2.r) * band * 0.14) * milky;
	}
	if (galaxy.w > 0.01) {
		vec3 t = normalize(cross(galaxy.xyz, vec3(0.31, 0.85, 0.42)));
		vec3 k = cross(t, galaxy.xyz);
		vec2 q = vec2(dot(s, t), dot(s, k)) / 0.23;
		if (dot(q, q) < 4.0 && dot(s, galaxy.xyz) > 0.0) {
			q = vec2(q.x * 0.88 + q.y * 0.47, (q.y * 0.88 - q.x * 0.47) * 2.1);
			float r = length(q);
			float arm = 0.5 + 0.5 * cos(2.0 * atan(q.y, q.x) - log(r + 0.03) * 5.2);
			vec3 n = textureLod(cloud_tex, q * 0.42, 0.0).rgb;
			float disc = exp(-r * 3.1) * (0.30 + 1.25 * arm * arm * smoothstep(0.04, 0.35, r)) * (0.55 + n.g * 0.9);
			float hot = exp(-r * r * 46.0);
			col += (mix(vec3(1.0, 0.80, 0.58), mix(vec3(0.42, 0.58, 1.0), vec3(0.95, 0.42, 0.72), smoothstep(0.55, 0.8, n.r)), smoothstep(0.05, 0.42, r)) * disc * 1.1 + vec3(1.0, 0.88, 0.70) * hot * 0.9) * galaxy.w;
		}
	}
	float f = 1.0 + band * 0.9;
	col += star_field(s, 24.0, mix(0.03, 0.34, dark), 0.40, 0.0019, 2.6);
	if (dark > 0.10) col += star_field(s, 62.0, 0.36 * smoothstep(0.08, 0.9, dark) * f, 0.70, 0.0013, 1.15);
	if (dark > 0.35) col += star_field(s, 128.0, 0.42 * smoothstep(0.33, 1.0, dark) * f, 0.85, 0.0010, 0.62);
	return col;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 s = dot(sun_dir, sun_dir) > 0.1 ? sun_dir : LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float mu = dot(d, s);
	float y = max(d.y, 0.0);
	vec3 col = mix(horizon, zenith, 1.0 - exp(-y * 3.6));
	float g = 0.76;
	float mie = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) * 0.08;
	col += sun_c * mie * haze * (0.35 + 0.65 * exp(-y * 4.0));
	col += glow_c * exp(-y * 5.5);
	float mc = dot(d, moon_dir);
	float halo = moon_k * moon_lit;
	vec3 beyond = vec3(0.0);
	if (d.y > -0.01 && !AT_CUBEMAP_PASS) {
		float disk = 0.0;
		if (moon_k > 0.0 && mc > 0.9992) {
			vec3 o = (d - moon_dir * mc) / MOON_R;
			float r = length(o);
			disk = smoothstep(1.0 + px / MOON_R, 1.0 - px / MOON_R, r);
			vec3 rt = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
			vec2 q = vec2(dot(o, rt), dot(o, cross(rt, moon_dir)));
			vec3 n = o - moon_dir * sqrt(max(1.0 - r * r, 0.0));
			vec3 t = textureLod(cloud_tex, q * 0.085 + vec2(0.62, 0.24), 0.0).rgb;
			vec3 t2 = textureLod(cloud_tex, q * 0.31 + 0.4, 0.0).rgb;
			float rock = mix(1.0, 0.64, smoothstep(0.42, 0.62, t.r + (t2.r - 0.5) * 0.35)) * (0.82 + 0.36 * t2.g);
			float day = smoothstep(-0.08, 0.22, dot(n, moon_sun));
			beyond += vec3(1.0, 0.97, 0.90) * rock * (day * 0.80 + 0.012) * disk * moon_k;
		}
		if (stars > 0.0) beyond += night_sky(d) * stars * (1.0 - disk) * smoothstep(0.0, 0.22, d.y + 0.03);
	}
	beyond += vec3(0.62, 0.70, 0.92) * halo * (0.10 * exp((mc - 1.0) * 1900.0) + 0.030 * exp((mc - 1.0) * 60.0));
	if (meteor_a.w > 0.0) {
		vec3 ba = meteor_b - meteor_a.xyz;
		vec3 pa = d - meteor_a.xyz;
		float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		vec3 o = pa - ba * h;
		float r = max(0.0014, px) * (0.35 + 0.65 * h);
		beyond += vec3(0.85, 0.94, 1.0) * h * h * 2.4 * exp(-dot(o, o) / (r * r)) * meteor_a.w;
	}
	float disc = sun_size < 1.0 ? smoothstep(sun_size, sun_size + (1.0 - sun_size) * 0.35, mu) : 0.0;
	float cover = 0.0;
#ifdef ANIME
	if (d.y >= 0.0) {
		vec3 c = pintado(d); c = mix(c, horizon, nube * smoothstep(0.075, 0.0, d.y) * 0.85); cover = max(smoothstep(0.10, 0.34, dot(c, vec3(0.33))) * momento.z, nube);
		col = c + sun_c * mie * haze * 0.35 * (1.0 - tinte.a) + beyond * (1.0 - cover);
	}
#else
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.13);
		vec2 go = wind * sky_t;
		vec2 u1 = uv * 0.15 + 0.13 + go;
		vec2 u2 = uv * 0.61 + go * 4.4;
		float base = textureLod(cloud_tex, u1, 0.0).r;
		float puff = textureLod(cloud_tex, u2, 1.6).g;
		float fine = AT_CUBEMAP_PASS ? 0.5 : textureLod(cloud_tex, uv * 1.7 + (base - 0.5) * 0.35 + go * 14.0, 1.8).g;
		float dens = base + (puff - 0.5) * 0.25 + (fine - 0.5) * 0.085;
		float th = mix(0.80, 0.22, coverage);
		float a = smoothstep(th - 0.02, th + 0.23, dens);
		// Cuanta nube hay entre este punto y la luz: da volumen, panzas grises y bordes brillantes
		vec3 li = halo > 0.02 && sun_dir.y < 0.0 ? moon_dir : s;
		vec2 su = li.xz / (length(li.xz) + 0.25);
		float t1 = textureLod(cloud_tex, u1 + su * 0.011, 0.0).r + (textureLod(cloud_tex, u2 + su * 0.030, 0.0).g - 0.5) * 0.27;
		float t2 = textureLod(cloud_tex, u1 + su * 0.036, 0.0).r;
		float thick = max(t1 - th, 0.0) * 1.5 + max(t2 - th, 0.0) * 1.1 + max(dens - th, 0.0) * 1.0;
		float light = clamp(exp(-thick * 2.7) * 1.15 + (dens - t1) * 1.6, 0.0, 1.0);
		vec3 cc = mix(cloud_dark, cloud_lit, light);
		if (tormenta > 0.01 && !AT_CUBEMAP_PASS) {
			vec2 u3 = uv * 0.34 + go * 8.0 + 0.37; vec2 u4 = uv * 0.105 + go * 1.6 + 0.71;
			float bulto = textureLod(cloud_tex, u4, 0.0).r; float cae = textureLod(cloud_tex, u4 + su * 0.022, 0.0).r;      // la panza de la nube: lomas y valles grandes
			float rel = clamp((bulto - cae) * 5.0 + (dens - t1) * 2.0 + 0.5, 0.0, 1.0);
			cc = mix(cc, mix(cloud_dark * 0.42, cloud_lit * 0.92, rel * rel * 0.75 + 0.25 * smoothstep(0.30, 0.75, bulto)), 0.85 * tormenta);
			float jiron = smoothstep(0.52, 0.80, textureLod(cloud_tex, u3, 0.0).r + (fine - 0.5) * 0.30);
			cc = mix(cc, cloud_dark * 0.50, jiron * 0.70 * tormenta); a = max(a, smoothstep(0.3, 0.9, tormenta));      // un cielo de tormenta no tiene agujeros
			cc += vec3(0.55, 0.65, 0.95) * rayo.w * smoothstep(0.35, 0.8, bulto) * (0.12 + 0.88 * pow(max(dot(normalize(d.xz), normalize(rayo.xy + 1e-4)), 0.0), 6.0)) * 0.9;      // el relampago prende la nube por dentro
		}
		cc += sun_c * pow(max(mu, 0.0), 8.0) * (1.0 - a * 0.75) * 0.9 * haze * 2.0;
		cc += vec3(0.50, 0.58, 0.80) * halo * light * (0.05 + 0.34 * pow(max(mc, 0.0), 40.0) * (1.0 - a * 0.6));
		float ci = smoothstep(0.52, 0.98, textureLod(cloud_tex, uv * vec2(0.09, 0.13) + 0.5 + go * 0.6, 0.0).b) * cirrus;
		float fade = smoothstep(0.01, 0.16, d.y);
		cover = a * fade;
		col += beyond * (1.0 - cover) * (1.0 - ci * 0.6 * fade);
		col = mix(col, cloud_lit, ci * 0.55 * fade);
		col = mix(col, cc, cover);
	} else col += beyond;
#endif
	if (tormenta > 0.01 && !AT_CUBEMAP_PASS && d.y > -0.02 && d.y < 0.30) {      // a lo lejos se ve llover: cortinas inclinadas que cuelgan de la nube
		float az = atan(d.z, d.x) * 0.31831 + d.y * 0.10 + sky_t * 0.0004;
		float cor = smoothstep(0.40, 0.66, textureLod(cloud_tex, vec2(az, 0.13), 3.0).r) * (0.75 + 0.5 * (textureLod(cloud_tex, vec2(az * 14.0, d.y * 0.25 + 0.4), 1.0).g - 0.5));
#ifdef ANIME
		vec3 agua = mix(vec3(0.27, 0.32, 0.45) * dot(tinte.rgb, vec3(0.3, 0.5, 0.2)) * 1.5, horizon, 0.25);
#else
		vec3 agua = mix(cloud_dark, horizon, 0.45) * 0.72;
#endif
		col = mix(col, agua, clamp(cor, 0.0, 1.0) * smoothstep(0.30, 0.08, d.y) * smoothstep(-0.02, 0.07, d.y) * 0.70 * tormenta);
	}
	if (arco > 0.005 && !AT_CUBEMAP_PASS && d.y > -0.02) {      // 42 grados alrededor del punto opuesto al sol, el rojo por fuera; el segundo, mas palido y al reves
		float an = degrees(acos(clamp(-mu, -1.0, 1.0)));
		float x1 = (an - 40.2) / 2.2; float x2 = (53.6 - an) / 3.2;
		vec3 e1 = clamp(1.5 - abs(vec3(x1) * 4.0 - vec3(3.3, 2.0, 0.7)), 0.0, 1.0) * smoothstep(-0.25, 0.1, x1) * smoothstep(1.3, 0.95, x1);
		vec3 e2 = clamp(1.5 - abs(vec3(x2) * 4.0 - vec3(3.3, 2.0, 0.7)), 0.0, 1.0) * smoothstep(-0.25, 0.1, x2) * smoothstep(1.3, 0.95, x2);
		col += (e1 * 0.30 + e2 * 0.09 + vec3(0.05) * smoothstep(41.0, 30.0, an)) * arco * smoothstep(-0.02, 0.10, d.y) * dot(horizon, vec3(0.4));
	}
	if (rayo.w > 0.01 && d.y > -0.02) {      // el rayo: un quebrado que baja de la nube, con ramas, y el resplandor adentro de las nubes
		vec2 r = normalize(rayo.xy); float lado = dot(d.xz, vec2(-r.y, r.x)), frente = dot(d.xz, r);
		if (frente > 0.2) {
			float x = lado / frente, h = d.y, w = 0.0, amp = 0.050, f = 9.0;
			for (int k = 0; k < 5; k++) { float q = h * f + rayo.z * (3.0 + float(k)); w += (abs(fract(q) - 0.5) - 0.25) * amp * 2.0; amp *= 0.52; f *= 2.1; }
			float tapa = smoothstep(0.42, 0.30, h);
			float tronco = 0.00045 / (0.00045 + pow(abs(x - w), 1.5) * 3.2);
			float rama = 0.0;
			for (int k = 0; k < 3; k++) { float h0 = 0.12 + 0.07 * float(k) + 0.05 * fract(rayo.z * (1.7 + float(k))); float l = (h0 - h) * (k == 1 ? -0.75 : 0.60) + w * 0.5 + (abs(fract(h * 38.0 + rayo.z) - 0.5) - 0.25) * 0.014; rama += step(h, h0) * smoothstep(h0 - 0.11, h0 - 0.02, h) * 0.00012 / (0.00012 + pow(abs(x - l - w * 0.5), 1.5) * 3.0); }
			col += vec3(0.72, 0.82, 1.0) * (tronco * 5.0 * tapa + rama * 2.0 + 0.20 * exp(-x * x * 9.0 - h * 2.6)) * rayo.w;
		}
	}
	if (!AT_CUBEMAP_PASS) {
		col += sun_c * mix(vec3(1.0, 0.72, 0.42), vec3(1.0), smoothstep(0.1, 0.7, sun_dir.y)) * (disc * mix(2.6, 14.0, smoothstep(0.1, 0.7, sun_dir.y)) + (pow(max(mu, 0.0), 700.0) * 1.6 + pow(max(mu, 0.0), 90.0) * 0.16) * float(sun_size < 1.0) * haze) * (1.0 - cover * 0.9);
	}
	if (d.y < 0.0) {
		col = mix(horizon, ground_c, smoothstep(0.0, -0.22, d.y));
	}
	COLOR = col * energy;
}
