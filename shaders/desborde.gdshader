shader_type spatial;
// Canaleta desbordada: un hilo de agua ancho que cae del alero, se rompe en gotas y salpica abajo. UV.y = 0 arriba, 1 en el piso.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform float fuerza = 0.0; uniform vec3 luz = vec3(0.8);
varying float az; varying float alto;
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	az = INSTANCE_CUSTOM.x; alto = INSTANCE_CUSTOM.y; float y = UV.y;
	VERTEX.x += (ruido(vec2(TIME * 1.3 + az * 9.0, 3.0)) - 0.5) * 0.25 * y * y;
	VERTEX.x *= 1.0 + y * 0.5;
}
void fragment() {
	float t = sqrt(UV.y);      // cae cada vez mas rapido: arriba la lamina es lisa, abajo se corta
	float v = ruido(vec2(UV.x * 9.0 + az * 31.0, t * 7.0 - TIME * 5.0)) * 0.6 + ruido(vec2(UV.x * 26.0 + az * 17.0, t * 16.0 - TIME * 9.0)) * 0.4;
	float borde = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x); float rompe = mix(0.18, 0.56, UV.y);
	float a = smoothstep(rompe, rompe + 0.22, v * (0.55 + 0.6 * borde)) * borde;
	float pie = smoothstep(0.90, 1.0, UV.y) * ruido(vec2(UV.x * 14.0, TIME * 11.0)) * borde;
	ALBEDO = luz * (0.75 + 0.5 * v); ALPHA = clamp(a * 0.55 + pie * 0.6, 0.0, 0.8) * fuerza;
}
