shader_type spatial;
// Agua dulce: arroyos que corren y pantanos quietos (src/pais/pais_mundo.gd). UV = metros a lo ancho y a lo largo;
// COLOR.r = espuma por la pendiente, COLOR.g = 1 en la orilla, COLOR.b = 1 agua quieta.
render_mode specular_schlick_ggx, cull_disabled, shadows_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = -VERTEX.z; float cerca = 1.0 - smoothstep(30.0, 140.0, far); float quieta = COLOR.b; vec2 p = wp.xz;
	float v = 0.55 + COLOR.r * 1.6; vec2 q = vec2(UV.x * 0.22, UV.y * 0.055 + TIME * -0.055 * v);
	float a = texture(noise_tex, q).r; float b = texture(noise_tex, vec2(UV.x * 0.41 + 0.3, UV.y * 0.11 - TIME * 0.11 * v) + a * 0.10).b;
	float c = texture(noise_tex, p * 0.045 + TIME * vec2(0.004, 0.003)).r; float d = texture(noise_tex, p.yx * 0.11 - TIME * vec2(0.006, 0.004)).b;
	vec3 rio = mix(vec3(0.035, 0.23, 0.25), vec3(0.13, 0.47, 0.46), smoothstep(0.30, 0.70, a + COLOR.g * 0.30)); rio = mix(rio, vec3(0.48, 0.80, 0.82), smoothstep(0.60, 0.66, b) * 0.55 * cerca);
	float esp = clamp(smoothstep(0.78 - COLOR.r * 0.38, 0.84 - COLOR.r * 0.30, b + COLOR.g * 0.10), 0.0, 1.0) * (0.35 + 0.65 * COLOR.r);
	vec3 lag = mix(vec3(0.030, 0.095, 0.060), vec3(0.085, 0.19, 0.11), smoothstep(0.35, 0.65, c)); lag = mix(lag, vec3(0.24, 0.42, 0.40), smoothstep(0.60, 0.68, d) * 0.45 * cerca); lag = mix(lag, vec3(0.20, 0.34, 0.05), smoothstep(0.62, 0.67, c) * smoothstep(0.45, 0.6, d) * 0.8);
	vec3 col = mix(rio, lag, quieta); esp *= 1.0 - quieta;
	vec2 n = mix(vec2(a - 0.5, b - 0.5), vec2(c - 0.5, d - 0.5) * 0.5, quieta) * 0.55 * cerca; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz);
	float nv = clamp(dot(VIEW, NORMAL), 0.0, 1.0);
	ALBEDO = mix(col, vec3(0.86, 0.92, 0.93), esp) * mix(1.0, 0.55, night); EMISSION = mix(vec3(0.20, 0.34, 0.42), vec3(0.01, 0.02, 0.05), night) * pow(1.0 - nv, 4.0) * 0.6;
	ROUGHNESS = mix(0.10, 0.8, esp); SPECULAR = 0.5; ALPHA = mix(mix(0.60, 0.92, 1.0 - nv * 0.7), 0.95, max(esp, quieta * 0.45));
}
