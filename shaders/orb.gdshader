shader_type spatial;
// Esfera de energia de dibujo animado: nucleo claro o burbuja con borde, y bandas que giran.
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float core = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float a = atan(lp.z, lp.x); float t = TIME * 2.4;
	float band = smoothstep(0.72, 0.95, sin(a * 3.0 + lp.y * 5.0 + t)) * 0.45 + smoothstep(0.8, 0.98, sin(a * 2.0 - lp.y * 7.0 - t * 1.4)) * 0.35;
	float edge = smoothstep(0.45, 0.95, rim);
	vec3 c = mix(color.rgb * (edge * 1.1 + band * 0.55 + 0.05), mix(vec3(1.0), color.rgb, smoothstep(0.15, 0.75, rim)) * (1.15 - 0.6 * smoothstep(0.7, 1.0, rim)) + color.rgb * band, core);
	ALBEDO = c * color.a;
}
