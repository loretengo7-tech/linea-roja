shader_type spatial;
render_mode cull_disabled, specular_disabled, alpha_to_coverage;
#define HOJA
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
// Arboles del estilo anime (tools/estilo/arboles.py): manchas de luz por la forma de cada bola de hojas y ramilletes calados.
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 sombra : source_color = vec3(0.10, 0.30, 0.34);
uniform vec3 medio : source_color = vec3(0.24, 0.52, 0.30);
uniform vec3 claro : source_color = vec3(0.50, 0.74, 0.26);
uniform vec3 punta : source_color = vec3(0.80, 0.90, 0.42);
uniform float sway = 0.05;
varying float var; varying vec3 street; varying vec3 wn; varying vec2 cp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85); cp = COLOR.rg;
	float k = sway * clamp(VERTEX.y * 0.15, 0.0, 1.2);
	VERTEX = al_viento(VERTEX, k * 14.0, 0.8 + 0.4 * var, 1.0, MODEL_MATRIX, max(shib_snow, wetness * 0.30));
	if (UV.x < 1.5) { VERTEX.y += sin(TIME * 2.3 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * k * 0.5; }      // las hojas se hamacan un poco
	VERTEX = aparta(VERTEX, k * 14.0, MODEL_MATRIX);
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); street = vec3(0.0);
	if (night * city_k > 0.02) { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; street = min(city_light(w, wn) * 0.75 + city_light(w, vec3(0.0, 1.0, 0.0)) * 0.35, vec3(2.0)); }
}
void fragment() {
	float l = 0.55; bool hoja = UV.x < 1.5;
	ALPHA = 1.0; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.26; ALPHA_TEXTURE_COORDINATE = UV * 512.0;
	if (hoja) {
		vec4 t = texture(tex, UV); l = t.r;
		ALPHA = t.a * (1.0 + max(0.0, length(fwidth(UV * 512.0)) - 1.0) * 0.25);
	}
	vec3 n = normalize(wn); vec3 c;
	if (!hoja && UV.y > 0.5) { c = mix(vec3(0.095, 0.050, 0.045), vec3(0.20, 0.115, 0.085), smoothstep(-0.1, 0.1, n.x + 0.3)); }
	else {
		float v = dot(n, vec3(0.28, 0.88, 0.24)) * 0.34 + cp.x * 0.30 + (l - 0.62) * 0.62 + (var - 0.5) * 0.08 + 0.22 - (1.0 - cp.y) * 0.30;
		c = mix(sombra, medio, smoothstep(0.16, 0.24, v)); c = mix(c, claro, smoothstep(0.40, 0.50, v)); c = mix(c, punta, smoothstep(0.70, 0.80, v));
		c = mix(c, c * vec3(0.90, 1.0, 1.10), var * 0.6);
	}
	if (shib_snow > 0.01) { c = mix(c, vec3(0.80, 0.87, 0.98), shib_snow * smoothstep(0.15, 0.45, n.y + (l - 0.6) * 0.6)); }
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = street * c * 0.8 + c * vec3(0.10, 0.09, 0.20) * night;
	ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
