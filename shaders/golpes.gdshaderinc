// Golpes en el lugar donde pegaron (src/vehicle/vehicle_visual.gd): la chapa se hunde, la pintura se raya y el vidrio de cerca se astilla.
uniform vec4 golpe[6];      // lugar en el auto y radio
uniform int golpes = 0;
vec3 g_h3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5453); }
float g_ru(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(g_h3(i).x, g_h3(i + vec3(1, 0, 0)).x, f.x), mix(g_h3(i + vec3(0, 1, 0)).x, g_h3(i + vec3(1, 1, 0)).x, f.x), f.y), mix(mix(g_h3(i + vec3(0, 0, 1)).x, g_h3(i + vec3(1, 0, 1)).x, f.x), mix(g_h3(i + vec3(0, 1, 1)).x, g_h3(i + vec3(1, 1, 1)).x, f.x), f.y), f.z); }
vec3 hundir(vec3 p) {
	vec3 s = vec3(0.0);
	for (int i = 0; i < golpes; i++) {
		float k = 1.0 - smoothstep(0.0, golpe[i].w, distance(p, golpe[i].xyz)); if (k <= 0.0) continue;
		vec3 d = -normalize(vec3(golpe[i].x, 0.0, golpe[i].z) + vec3(0.0001));      // hacia adentro del auto
		s += d * k * golpe[i].w * (0.13 + 0.20 * g_ru(p * 7.0 + float(i))) + vec3(0.0, -0.05, 0.0) * k * golpe[i].w;
	}
	return s;
}
// x: raya hasta el metal, y: chapa arrugada, z: relieve
vec3 rayado(vec3 p) {
	vec3 o = vec3(0.0);
	for (int i = 0; i < golpes; i++) {
		float k = 1.0 - smoothstep(0.35, 1.25, distance(p, golpe[i].xyz) / golpe[i].w); if (k <= 0.0) continue;
		vec3 q = abs(golpe[i].x) > abs(golpe[i].z) * 0.45 ? vec3(p.z * 2.2, p.y * 105.0, p.x * 3.0) : vec3(p.x * 2.6, p.y * 88.0, p.z * 3.0);      // de costado las rayas van a lo largo
		float r = g_ru(q + float(i) * 7.0) * 0.72 + g_ru(q * vec3(3.0, 0.45, 3.0)) * 0.28;
		o.x = max(o.x, smoothstep(0.80 - 0.27 * k, 0.88 - 0.24 * k, r) * (0.55 + 0.45 * g_ru(p * 31.0)) * smoothstep(0.0, 0.25, k)); o.y = max(o.y, k);
	}
	o.z = o.y > 0.0 ? g_ru(p * 8.5) + 0.5 * g_ru(p * 19.0) : 0.0;
	return o;
}
// Vidrio astillado: rayos desde el golpe y anillos que los unen
float astillado(vec3 p) {
	float s = 0.0;
	for (int i = 0; i < golpes; i++) {
		if (golpe[i].w < 0.42) continue;
		vec3 c = golpe[i].xyz * vec3(0.72, 0.0, 0.42) + vec3(0.0, 1.12, 0.0); vec3 d = p - c; float r = length(d); if (r > golpe[i].w * 1.5) continue;
		vec2 e = abs(golpe[i].x) > abs(golpe[i].z) * 0.45 ? d.zy : d.xy; float a = atan(e.y, e.x) * 2.5 + (g_ru(d * 9.0) - 0.5) * 1.1; float an = abs(fract(a) - 0.5) * r * 2.5;
		float ani = abs(fract(r * 9.0 + g_h3(vec3(floor(a), 1.0, 2.0)).x) - 0.5) / 9.0 * step(r, golpe[i].w * 0.8);
		s = max(s, max(smoothstep(0.010, 0.003, 0.5 * r * 2.5 - an), smoothstep(0.048, 0.054, ani) * 0.7) * (1.0 - smoothstep(0.5, 1.5, r / golpe[i].w)) + 0.45 * smoothstep(0.10, 0.03, r));
	}
	return clamp(s, 0.0, 1.0);
}
