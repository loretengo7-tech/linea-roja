shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
#define HOJA
#define CAMPO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
// Arbol de lejos: dos triangulos que giran hacia la camara con el arbol de cerca ya pintado (tools/estilo/lejos.gd).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float claro = 1.0;      // los realistas, horneados sin sombra propia, van mas oscuros
varying float var; varying float ni; varying vec3 rn;
void vertex() {
	ni = max(shib_snow, INSTANCE_CUSTOM.x); vec3 o = MODEL_MATRIX[3].xyz; var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	vec3 v = MAIN_CAM_INV_VIEW_MATRIX[3].xyz - o; vec3 d = normalize(cross(vec3(0.0, 1.0, 0.0), v) + vec3(1e-5, 0.0, 0.0));
	float s = length(MODEL_MATRIX[1].xyz) * grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); float lado = var > 0.5 ? 1.0 : -1.0;
	vec3 w = (d * VERTEX.x * lado + vec3(0.0, VERTEX.y, 0.0)) * s; rn = normalize(d * VERTEX.x * lado + vec3(0.0, abs(VERTEX.x) * 1.4 + 2.0, 0.0) + normalize(v) * 1.5);
	w.xz += aire.xy * vence(VERTEX.y) * s * recio(soplo(o.xz)) * (1.0 + 0.40 * sin(TIME * 1.9 + o.x * 0.3 + o.z * 0.17));      // se vence con la misma rafaga que el de cerca
	VERTEX = (transpose(mat3(MODEL_MATRIX)) * w) / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 1e-6);
}
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 4375.8); }
float grano(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f *= f * (3.0 - 2.0 * f); return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec4 t = texture(tex, UV); if (t.a < mix(0.42, 0.20, smoothstep(0.6, 2.5, length(fwidth(UV * vec2(1024.0, 512.0)))))) { discard; }
	vec3 c = t.rgb * claro * (0.92 + 0.16 * var); c = mix(c, c * vec3(0.90, 1.0, 1.10), var * 0.6);
	if (claro < 1.0 && UV.x > 0.5 && UV.x < 0.75 && UV.y > 0.1667 && UV.y < 0.3333 && t.b > t.g) { c *= vec3(0.80, 0.65, 0.72); }      // el cerezo
	if (ni > 0.01) {      // cargado de nieve: el follaje se apaga y las puntas quedan blancas, mas arriba que abajo
		float l = dot(t.rgb, vec3(0.3, 0.6, 0.1)); vec2 q = UV * vec2(330.0, 165.0) + var * 9.0; float gr = grano(q) * 0.6 + grano(q * 2.3) * 0.4;
		c = mix(c, vec3(l) * vec3(0.52, 0.62, 0.64), ni * 0.80);
		c = mix(c, vec3(0.62, 0.69, 0.80), ni * 0.88 * smoothstep(0.05, 0.30, l + (gr - 0.5) * 0.16));
	}
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = c * vec3(0.10, 0.09, 0.20) * night; ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(rn, 0.0)).xyz);
}
