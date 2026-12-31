shader_type spatial;
// Libelulas rojas (akatombo): se quedan quietas en el aire, salen disparadas a otro punto y vuelven a frenar. Todo el vuelo sale de la placa (src/world/fauna.gd).
// INSTANCE_CUSTOM = semilla, radio donde anda, segundos en cada punto, tamaño. COLOR.r = 1 ala.
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;
global uniform float viento; global uniform vec4 aire;
varying flat float ala; varying float punta; varying flat float az;
vec3 punto(float n, float s) { return fract(sin(vec3(n * 12.9 + s * 78.2, n * 39.3 + s * 11.1, n * 73.1 + s * 47.7)) * 43758.5) - 0.5; }
void vertex() {
	vec4 q = INSTANCE_CUSTOM; az = q.x; vec3 o = MODEL_MATRIX[3].xyz; float t = TIME / q.z + q.x * 50.0; float n = floor(t); float f = smoothstep(0.0, 0.22, fract(t));
	vec3 a = punto(n, q.x) * vec3(2.0, 0.55, 2.0) * q.y; vec3 b = punto(n + 1.0, q.x) * vec3(2.0, 0.55, 2.0) * q.y; vec3 p = mix(a, b, f);
	p += vec3(sin(TIME * 2.3 + q.x * 60.0), sin(TIME * 3.1 + q.x * 20.0), cos(TIME * 1.9 + q.x * 80.0)) * 0.018;
	vec3 d = normalize(vec3(b.x - a.x, 0.0, b.z - a.z) + vec3(1e-4)); vec2 va = -aire.xy; vec2 g = normalize(mix(d.xz, va, smoothstep(0.35, 0.6, fract(t)) * step(0.25, viento)) + 1e-4);      // quieta, de cara al viento
	vec3 z = vec3(-g.x, 0.0, -g.y); vec3 x = vec3(z.z, 0.0, -z.x); vec3 v = VERTEX * q.w; ala = COLOR.r; punta = COLOR.g;
	if (ala > 0.5) { v.y += abs(v.x) * sin(TIME * 90.0 + VERTEX.z * 8.0) * 0.35; }
	vec3 w = o + p + x * v.x + vec3(0.0, v.y, 0.0) + z * v.z;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	vec3 rojo = mix(vec3(0.40, 0.012, 0.008), vec3(0.48, 0.07, 0.01), step(0.7, az));
	ALBEDO = ala > 0.5 ? mix(vec3(0.85, 0.88, 0.90), vec3(0.25, 0.12, 0.08), step(0.86, punta)) : rojo * mix(1.0, 0.45, punta); ALPHA = ala > 0.5 ? mix(0.30, 0.75, step(0.86, punta)) : 1.0;
	ROUGHNESS = 0.35; SPECULAR = 0.5; BACKLIGHT = ALBEDO * 0.15;
}
