shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/foliage.gdshader
#define ANIME
render_mode cull_disabled, alpha_to_coverage, specular_disabled;
#define HOJA
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec4 bloom : source_color = vec4(1.0, 1.0, 1.0, 0.0);      // color de floracion (cerezo, ginkgo) y cuanto tapa al verde
uniform float sway = 0.12;
uniform float cut = 0.42;
uniform vec3 trans : source_color = vec3(0.35, 0.42, 0.12);
varying float var;
varying float up_l;
varying vec3 street;
#ifdef ANIME
varying vec3 redondo;      // la copa se ilumina como una bola: manchas grandes de luz y sombra
#endif
void vertex() {
	up_l = VERTEX.y;
	vec3 o = MODEL_MATRIX[3].xyz;
	var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	float k = sway * clamp(VERTEX.y * 0.12, 0.0, 1.0) * (0.4 + UV.y);
	VERTEX = al_viento(VERTEX, k * 14.0, 1.0, 1.0, MODEL_MATRIX, max(shib_snow, wetness * 0.30));
	VERTEX = aparta(VERTEX, k * 14.0, MODEL_MATRIX);
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
#ifdef ANIME
	redondo = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(o.x, o.y + 3.9 * length(MODEL_MATRIX[1].xyz), o.z)) * vec3(1.0, 1.25, 1.0);
#endif
	street = vec3(0.0);
	if (night * city_k > 0.02) {      // de noche las copas reciben la farola y el color de los edificios
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 out_n = normalize(w - vec3(o.x, o.y + 3.0, o.z) + vec3(0.0, 0.01, 0.0));
		street = min(city_light(w, out_n) * 0.75 + city_light(w, vec3(0.0, 1.0, 0.0)) * 0.35, vec3(2.0));
	}
}
void fragment() {
	vec4 t = texture(tex, UV);
	// Compensa la perdida de cobertura de los mips
	float a = t.a * (1.0 + max(0.0, length(fwidth(UV * 512.0)) - 1.0) * 0.22);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = cut; ALPHA_ANTIALIASING_EDGE = cut * 0.6; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));      // hojas con el borde suavizado por el MSAA
#ifdef ANIME
	vec3 rr = normalize(redondo + vec3(0.0, 1e-4, 0.0)); float v = clamp((dot(rr, vec3(0.30, 0.86, 0.26)) * 0.5 + 0.5) * 0.62 + (dot(t.rgb, vec3(0.4, 0.5, 0.1)) - 0.30) * 0.75 + (var - 0.5) * 0.10, 0.0, 1.0);
	vec3 c0 = vec3(0.045, 0.165, 0.150); vec3 c1 = vec3(0.105, 0.300, 0.120); vec3 c2 = vec3(0.265, 0.490, 0.110); vec3 c3 = vec3(0.560, 0.720, 0.190);
	if (bloom.a > 0.2) { vec3 b = bloom.rgb; c0 = mix(c0, b * vec3(0.50, 0.28, 0.48), 0.9); c1 = mix(c1, b * vec3(0.78, 0.50, 0.66), 0.95); c2 = mix(c2, b, 0.95); c3 = mix(c3, b * 0.6 + 0.40, 0.95); }
	vec3 c = mix(c0, c1, smoothstep(0.20, 0.32, v)); c = mix(c, c2, smoothstep(0.42, 0.54, v)); c = mix(c, c3, smoothstep(0.66, 0.80, v));
	if (shib_snow > 0.01) { c = mix(c, vec3(0.80, 0.87, 0.98) * (0.72 + 0.28 * smoothstep(0.35, 0.6, v)), shib_snow * smoothstep(0.42, 0.56, v + (t.g - 0.3) * 0.5)); }
	ALBEDO = c * COLOR.rgb * mix(1.0, 0.8, wetness); EMISSION = street * c * 0.8 + c * vec3(0.10, 0.09, 0.20) * night; ROUGHNESS = 1.0; SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(rr, 0.0)).xyz);
#else
	t.rgb = mix(t.rgb, bloom.rgb * clamp(0.18 + 2.1 * dot(t.rgb, vec3(0.3, 0.5, 0.2)), 0.0, 1.15), bloom.a);
	ALBEDO = t.rgb * tint * (0.72 + 0.5 * var) * COLOR.rgb * mix(1.0, 0.7, wetness);
	EMISSION = street * ALBEDO + bloom.rgb * bloom.a * dot(t.rgb, vec3(0.8)) * night * (0.03 + (0.13 + 0.10 * var) * exp(-max(up_l - 1.8, 0.0) * 0.42));      // los arboles en flor tienen su foco al pie
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.25));
#endif
}
