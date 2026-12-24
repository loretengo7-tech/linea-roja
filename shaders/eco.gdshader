shader_type spatial;
render_mode unshaded, shadows_disabled;
// Eco: silueta negra con el borde rojo encendido y vetas que suben. `gone` la deshace de abajo hacia arriba.
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float hit = 0.0;
uniform vec3 rim : source_color = vec3(1.0, 0.10, 0.14);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float s = n2(vec2((wp.x + wp.z) * 7.0, wp.y * 5.0 - TIME * 1.6));
	if (gone > 0.0 && s < gone * 1.1) { discard; }
	float r = smoothstep(0.52, 0.72, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	float vein = smoothstep(0.66, 0.74, s) * 0.55;
	vec3 c = vec3(0.012, 0.006, 0.020);
	c = mix(c, rim, max(r * 0.95, vein));
	ALBEDO = mix(c * (1.0 + r * 1.2), vec3(1.0), hit) + rim * smoothstep(0.12, 0.0, s - gone * 1.1) * step(0.01, gone) * 2.0;
}
