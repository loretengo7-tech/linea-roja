// Pelo y pollera sueltos (src/people/vuelo.gd). De lejos, una brisa; de cerca, ocho mechones simulados alrededor del cuerpo, de tres nudos cada uno,
// con peso, inercia y choques: `nudo` trae cuanto se corrio cada uno y los vertices siguen a los cuatro mas cercanos.
instance uniform vec4 vuelo = vec4(0.0);      // w: 0 quieto, 1 pelo (y mas: mas viento), -1 pollera
uniform vec3 nudo[24];
uniform vec3 nudos = vec3(0.0);               // altura de la raiz, metros entre nudos, encendido
vec3 corrido(vec3 v) {
	float n = min((nudos.x - v.y) / nudos.y, 3.15); if (n <= 0.0) { return vec3(0.0); }
	float u = fract(atan(v.x, v.z) / 6.2831853) * 8.0; int i = int(u) % 8; int j = (i + 1) % 8; float f = smoothstep(0.0, 1.0, fract(u)); int a = min(int(n), 2); float g = n - float(a);
	vec3 p = a == 0 ? vec3(0.0) : mix(nudo[i * 3 + a - 1], nudo[j * 3 + a - 1], f); return mix(p, mix(nudo[i * 3 + a], nudo[j * 3 + a], f), a == 0 ? g * g : g);
}
uniform vec4 pierna[6];                      // cadera, rodilla y tobillo de cada lado, en los ejes de la malla, y su radio
// Saca la tela de adentro de la pierna: sigue la recta que va del centro del cuerpo hacia afuera hasta salir del otro lado, y si el muslo sube, por arriba.
vec3 sobre_pierna(vec3 v, vec2 n) {
	for (int i = 0; i < 6; i++) {
		if (i % 3 == 2) { continue; }
		vec3 a = pierna[i].xyz; vec3 e = pierna[i + 1].xyz - a; float l = length(e); vec3 ej = e / max(l, 0.01); float sube = clamp(ej.x * n.x + ej.z * n.y, 0.0, 1.0);
		vec3 d = normalize(vec3(n.x, sube * 0.7, n.y)); vec3 w = v - a; float b = dot(d, ej); float c = dot(d, w); float g = dot(ej, w); float q = max(1.0 - b * b, 0.12);
		float t = clamp((g - b * c) / q, 0.0, l); float s = b * t - c; float r = mix(pierna[i].w, pierna[i + 1].w, t / max(l, 0.01)); vec3 z = w + d * s - ej * t; float m = dot(z, z);
		if (m < r * r) { float x = s + sqrt((r * r - m) / q); if (x > 0.0) { v += d * min(x, 0.40); } }
	}
	return v;
}
// El muslo, abajo de la tela, va un poco mas fino: no asoma entre dos vertices de la pollera.
vec3 abajo(vec3 v) {
	for (int i = 0; i < 6; i += 3) {
		vec3 a = pierna[i].xyz; vec3 e = pierna[i + 1].xyz - a; float t = dot(v - a, e) / max(dot(e, e), 0.001); if (t < 0.02 || t > 0.85) { continue; }
		vec3 c = a + e * t; vec3 d = v - c; if (dot(d, d) < 0.0144) { return c + d * mix(1.0, 0.76, smoothstep(0.02, 0.15, t) * smoothstep(0.85, 0.66, t)); }
	}
	return v;
}
vec3 volar(vec3 v, float zona) {
	bool vivo = nudos.z > 0.5;
	if (vuelo.w > 0.0) {
		float k = clamp((0.07 - v.y) / 0.36, 0.0, 1.0); k *= k * (1.0 - 0.60 * smoothstep(0.03, 0.09, v.z)); float f = v.y * 10.0 + v.x * 13.0 + v.z * 7.0; float s = min(vuelo.w, 4.0) * (vivo ? 0.45 : 1.0); float me = atan(v.x, v.z) * 5.0;      // cada mechon a su aire
		vec3 d = vec3((sin(TIME * 1.31 + f + sin(TIME * 0.37 + me) * 1.7) * 0.55 + sin(TIME * 2.17 + f * 1.9 - me) * 0.28) * 0.026 * s, 0.0, (sin(TIME * 0.93 + f * 0.8 + me * 0.6 + 1.0) * 0.5 - 0.40) * 0.022 * s);
		if (v.z < 0.02) { d.z = min(d.z, 0.004); } if (v.z > 0.04) { d.z = max(d.z, -0.004); }      // ni adentro del cuello ni de la cara
		if (abs(v.x) > 0.03 && d.x * v.x < 0.0) { d.x *= 0.45; }
		vec3 q = vivo ? corrido(v) : vec3(0.0); v += d * k + q;
	} else if (vuelo.w < 0.0 && zona > 0.5 && zona < 2.6 && abs(v.x) < 0.34 && v.y < 0.93 && v.y > 0.36) {
		float k = smoothstep(0.93, 0.62, v.y); k *= k; float a = atan(v.x, v.z); float s = min(-vuelo.w, 4.0) * (vivo ? 0.85 : 1.0); vec2 n = v.xz / max(length(v.xz), 0.02);
		vec3 q = vivo ? corrido(v) : vec3(0.0); float o = (0.42 + 0.40 * sin(TIME * 1.27 + a * 3.0 + v.y * 7.0) + 0.24 * sin(TIME * 2.09 - a * 2.0 + v.y * 11.0)) * 0.017 * s + sin(TIME * 2.71 - a * 5.0 + v.y * 9.0) * 0.005 * s;
		v.xz += n * o * k; v.y += o * 0.4 * k; v += q; if (vivo) { v = mix(v, sobre_pierna(v, n), smoothstep(0.90, 0.84, v.y)); }
	}
	else if (vuelo.w < 0.0 && vivo && zona > 4.5 && zona < 5.5 && v.y > 0.25 && v.y < 1.1) { v = abajo(v); }
	return v;
}
