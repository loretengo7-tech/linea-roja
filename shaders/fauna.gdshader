shader_type spatial;
// Aves grandes (garza en los arrozales, milano en el aire) y peces de arroyo: src/world/fauna.gd. Mismo sombreador, lo que se mueve sale de COLOR.a:
// 1 cuerpo, 0.75 cuello y cabeza, 0.5 patas, 0.25 ala. INSTANCE_CUSTOM = semilla, volando (0 a 1), gesto (garza: picotea; pez: rapidez), opacidad.
render_mode cull_disabled, specular_disabled;
global uniform float night;
uniform float planea = 0.0;      // milano: casi no aletea
uniform float pez = 0.0;
varying vec3 tono; varying flat float op;
vec2 gira(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
void vertex() {
	vec4 q = INSTANCE_CUSTOM; tono = COLOR.rgb; op = q.w; vec3 v = VERTEX;
	if (pez > 0.5) {      // la onda del nado crece hacia la cola
		float c = smoothstep(-0.5, 0.5, v.z); v.x += sin(TIME * (5.0 + 16.0 * q.z) + q.x * 40.0 - v.z * 5.0) * (0.02 + 0.13 * c * c) * (0.6 + 0.6 * q.z);
	} else if (COLOR.a < 0.35) {      // ala: plegada contra el cuerpo, o abierta y batiendo
		float s = sign(v.x + 1e-5); float x = abs(v.x); float ritmo = mix(8.0, 7.0, planea); float bate = mix(1.0, smoothstep(0.75, 1.0, sin(TIME * 0.5 + q.x * 30.0)), planea);
		float a = sin(TIME * ritmo + q.x * 20.0) * 0.62 * bate + 0.12 + 0.05 * sin(TIME * 1.3 + q.x * 9.0);
		vec3 abierta = vec3(s * (0.05 + x * cos(a)), v.y + x * sin(a) - x * x * 0.18 * cos(TIME * ritmo + q.x * 20.0) * bate, v.z);
		vec3 plegada = vec3(s * (0.075 + 0.015 * x), v.y - 0.02 - 0.10 * v.z - 0.03 * x, 0.05 + (v.z * 0.55) + x * 0.30);
		v = mix(plegada, abierta, q.y);
	} else if (COLOR.a < 0.60) {      // patas: paradas, o estiradas para atras
		vec3 l = v - vec3(0.0, 0.42, 0.02); l.yz = gira(l.yz, -1.45 * q.y); v = l + vec3(0.0, 0.42, 0.02);
	} else if (COLOR.a < 0.90 && planea < 0.5) {      // cuello en S: al volar se recoge, al picotear baja la cabeza al agua
		float k = clamp((v.y - 0.55) / 0.5, 0.0, 1.0); vec3 b = v - vec3(0.0, 0.52, -0.16);
		float n = floor(TIME * 0.45 + q.x * 9.0); float az = (fract(sin(n * 12.9 + q.x * 78.0) * 43758.5) - 0.5) * 1.5 * (1.0 - q.y) * (1.0 - q.z); b.xz = gira(b.xz, az * k);
		b.yz = gira(b.yz, -2.05 * q.z * (0.55 + 0.45 * k)); vec3 rec = vec3(b.x, b.y * 0.22, b.z * 1.15 - 0.10 * k); v = mix(b, rec, q.y) + vec3(0.0, 0.52, -0.16);
	}
	VERTEX = v;
}
void fragment() {
	ALBEDO = tono * mix(1.0, 0.45, night); ROUGHNESS = 0.85; BACKLIGHT = tono * 0.12; ALPHA = op;
}
