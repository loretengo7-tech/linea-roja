shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Fondo de la toma de la tecnica: lineas de velocidad que salen del centro, con el color del poder y tono de tinta.
uniform vec3 color : source_color = vec3(1.0, 0.4, 0.2);
uniform float t = 0.0;
uniform vec2 at = vec2(0.5, 0.5);
uniform float mode = 0.0;      // 0 lineas hacia el centro, 1 rafaga horizontal
float h(float n) { return fract(sin(n * 91.7) * 43758.5); }
void fragment() {
	vec2 p = (UV - at) * vec2(1.7, 1.0);
	float r = length(p);
	float a = mode < 0.5 ? atan(p.y, p.x) / 6.28318 * 90.0 : p.y * 46.0;
	float k = floor(a);
	float f = abs(fract(a) - 0.5) * 2.0;
	float s = h(k + floor(t * 11.0) * 13.0);
	float lin = smoothstep(0.55 + s * 0.4, 0.0, f) * step(0.42, s) * (mode < 0.5 ? smoothstep(0.16 + s * 0.22, 0.42 + s * 0.2, r) : 1.0);
	vec3 deep = color * vec3(0.13, 0.05, 0.09) + vec3(0.014, 0.008, 0.024);
	vec3 c = mix(deep, color * vec3(0.95, 0.60, 0.72), pow(smoothstep(0.80, 0.0, r), 1.6) * 0.95);
	c = mix(c, mix(color, vec3(1.0), 0.75), lin * 0.9);
	float dots = step(length(fract(FRAGCOORD.xy / 9.0) - 0.5), 0.34 * smoothstep(0.35, 0.9, r));      // trama de historieta en los bordes
	ALBEDO = mix(c, deep, dots * 0.6);
}
