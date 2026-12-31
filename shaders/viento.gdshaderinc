// El viento de todos: la misma direccion y las mismas rafagas para copas, pasto, hojas, lluvia, paraguas, ropa tendida y pelo (src/world/viento.gd
// hace la misma cuenta en el procesador). Una rafaga es una mancha que viaja por el mapa: se la ve venir por la calle, arbol tras arbol.
#ifndef VIENTO_INC
#define VIENTO_INC
global uniform float viento;      // fuerza: 0.15 despejado, 1 temporal
global uniform vec4 aire;         // xy: hacia donde sopla, de largo 1; zw: metros que ya corrio (vuelve a empezar cada 1024, y la mancha se repite igual)
float rafaga(vec2 p) {
	vec2 q = (p - aire.zw) * 0.006135923;
	return clamp(0.5 + 0.34 * sin(dot(q, vec2(11.0, 5.0)) + 1.7 * sin(dot(q, vec2(-4.0, 9.0)))) + 0.24 * sin(dot(q, vec2(-7.0, 16.0)) + 1.3 * sin(dot(q, vec2(13.0, 3.0)))), 0.0, 1.0);
}
float soplo(vec2 p) { float r = rafaga(p); return viento * (0.30 + 1.20 * r * r); }
// Lo que se dobla una planta de altura y (en sus propias medidas): el pie no se mueve y arriba se vence de a poco.
float vence(float y) { y = max(y, 0.0); return y * y * 0.018 / (1.0 + y * 0.10); }
// con viento fuerte la copa cede mas que en proporcion
float recio(float s) { float q = s * (1.0 + 0.9 * s); return q / sqrt(1.0 + q * q * 0.10); }      // con un temporal deja de crecer
// v = vertice; peso = 0 tronco, 1 punta de la hoja; blando = cuanto le cuesta a la especie; tronco = 0 si esta agarrada a una pared
// carga = peso que aguantan las ramas (nieve, agua): caen y se mecen menos; una rafaga las alivia un momento
vec3 al_viento(vec3 v, float peso, float blando, float tronco, mat4 m, float carga) {
	vec3 o = m[3].xyz; float s = soplo(o.xz); float fase = o.x * 0.3 + o.z * 0.17;
	float k = peso * (0.030 + 0.006 * min(v.y, 6.0)) * blando; float baja = carga * peso * blando * (0.10 + 0.045 * min(v.y, 7.0)) * (1.0 - 0.35 * min(s, 1.0)); k *= 1.0 - 0.35 * carga;
	vec2 f = vec2(sin(TIME * 1.4 + o.x * 0.3 + v.y * 0.6), cos(TIME * 1.15 + o.z * 0.3 + v.x * 0.8)) * k * (0.55 + 1.3 * s) + sin(TIME * 5.3 + v.zx * 2.3 + fase) * k * (0.08 + 2.0 * s);
	float e = (vence(v.y) * tronco + k * 5.0) * recio(s) * (1.0 + (0.28 + 0.22 * s) * sin(TIME * 1.9 + fase + v.y * 0.15) + 0.14 * sin(TIME * 4.3 + fase * 2.0 + v.x * 0.5));
	vec3 d = vec3(aire.x, 0.0, aire.y) * mat3(m) / max(length(m[1].xyz), 1e-4);
	v.xz += f + d.xz * e; v.y -= e * e * 0.12 / max(v.y * 0.25, 0.5) + baja; v.xz *= 1.0 - baja * 0.10;
	return v;
}
// Ramas, helechos y matas se apartan de quien pasa y vuelven (src/world/fauna.gd): peso = lo mismo que con el viento; el tronco no se mueve
global uniform vec4 quien;      // donde esta y cuanto ocupa; w = 0 nadie
vec3 aparta(vec3 v, float peso, mat4 m) {
	if (quien.w <= 0.0 || peso <= 0.0) { return v; }
	vec3 w = (m * vec4(v, 1.0)).xyz; vec2 d = w.xz - quien.xz; float r = quien.w * 1.6 + 0.35; float l = length(d);
	if (l > r) { return v; }
	float h = clamp((w.y - quien.y + 0.05) / 0.40, 0.0, 1.0); float k = (1.0 - l / r) * smoothstep(0.0, 0.12, peso) * h * (1.0 - smoothstep(quien.y + 1.7, quien.y + 2.3, w.y));
	vec2 n = d / max(l, 0.22); vec3 a = vec3(n.x, 0.0, n.y) * r * 0.55; a.y = -0.55 * max(w.y - quien.y, 0.0); a.xz += vec2(sin(TIME * 17.0 + w.y * 9.0), cos(TIME * 15.0 + w.x * 7.0)) * 0.025;
	return v + (a * k * mat3(m)) / max(dot(m[0].xyz, m[0].xyz), 1e-4);
}
#endif
