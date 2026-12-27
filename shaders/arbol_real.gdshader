shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx, alpha_to_coverage;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
// Arboles del estilo realista (tools/arboles_real.py). COLOR.rgb = tinte y sombra de adentro de la copa; COLOR.a = viento; UV.x > 5 = corteza que se repite.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
const vec2 HOJA = vec2(2048.0, 1536.0);
varying vec3 street; varying float var; varying float nieve_;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; nieve_ = INSTANCE_CUSTOM.w > 2.0 ? INSTANCE_CUSTOM.x : 0.0; var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	float k = COLOR.a * (0.030 + 0.006 * min(VERTEX.y, 6.0));
	VERTEX.xz += vec2(sin(TIME * 1.4 + o.x * 0.3 + VERTEX.y * 0.6), cos(TIME * 1.15 + o.z * 0.3 + VERTEX.x * 0.8)) * k + sin(TIME * 3.7 + VERTEX.xz * 2.3) * k * 0.25;
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	street = vec3(0.0);
	if (night * city_k > 0.02) { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); street = min(city_light(w, wn) * 0.75 + city_light(w, vec3(0.0, 1.0, 0.0)) * 0.35, vec3(2.0)); }
}
void fragment() {
	vec4 t; vec3 n = NORMAL; bool corteza = UV.x > 5.0;
	if (corteza) {
		float cual = floor((UV.x - 5.0) / 20.0); vec2 q = vec2(UV.x, UV.y); vec2 u = (fract(q) * 508.0 + 2.0 + vec2(cual * 512.0, 1024.0)) / HOJA;
		t = textureGrad(tex, u, dFdx(q) * 512.0 / HOJA, dFdy(q) * 512.0 / HOJA); t.a = 1.0; ALPHA = 1.0; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.0; ALPHA_TEXTURE_COORDINATE = vec2(0.0);
	} else {
		t = texture(tex, UV); float a = t.a * (1.0 + max(0.0, length(fwidth(UV * HOJA)) - 1.0) * 0.20);
		ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.28; ALPHA_TEXTURE_COORDINATE = UV * HOJA;
	}
	vec3 c = t.rgb * pow(COLOR.rgb, vec3(corteza ? 1.0 : 1.7)) * (corteza ? 1.0 : 1.05 + 0.42 * var); bool flor = !corteza && UV.x > 0.5 && UV.x < 0.75 && UV.y < 0.334;
	if (flor) { c = mix(t.rgb, vec3(0.90, 0.72, 0.82), 0.62) * mix(1.0, COLOR.r, 0.55) * (0.95 + 0.15 * var); } else { c = mix(c, c * vec3(1.10, 1.0, 0.82), (1.0 - var) * 0.6); }
	float ni = max(shib_snow, nieve_); vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	if (!corteza && !flor) {
		// Separar las hojas interiores de las puntas iluminadas según la sombra de la copa.
		float borde = smoothstep(0.30, 0.91, COLOR.g) * smoothstep(0.08, 0.42, t.g);
		c *= mix(vec3(0.73, 0.85, 0.94), vec3(1.36, 1.21, 0.86), borde);
	}
	if (ni > 0.01) { c = mix(c, vec3(0.46, 0.56, 0.68), ni * smoothstep(0.40, 0.96, wn.y + (t.g - 0.3) * 0.52) * (corteza ? 0.36 : 0.90)); }
	ALBEDO = c * mix(1.0, 0.72, wetness); EMISSION = street * c * 0.8;
	if (!corteza) { BACKLIGHT = c * (0.55 + 0.65 * t.a) * (1.0 - ni * 0.45) * (UV.x > 0.5 && UV.x < 0.75 && UV.y < 0.334 ? vec3(0.75, 0.62, 0.62) : vec3(0.55, 0.60, 0.25)); }
	ROUGHNESS = corteza ? 0.95 : 0.72; SPECULAR = corteza ? 0.1 : 0.22; NORMAL = n;
}
