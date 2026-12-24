shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, alpha_to_coverage;
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec4 bloom : source_color = vec4(1.0, 1.0, 1.0, 0.0);      // color de floracion (cerezo, ginkgo) y cuanto tapa al verde
uniform float sway = 0.12;
uniform float cut = 0.42;
uniform vec3 trans : source_color = vec3(0.35, 0.42, 0.12);
varying float var;
varying float up_l;
varying vec3 street;
void vertex() {
	up_l = VERTEX.y;
	vec3 o = MODEL_MATRIX[3].xyz;
	var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	float k = sway * clamp(VERTEX.y * 0.12, 0.0, 1.0) * (0.4 + UV.y);
	VERTEX.x += sin(TIME * 1.6 + o.x * 0.3 + VERTEX.y * 0.7) * k;
	VERTEX.z += cos(TIME * 1.25 + o.z * 0.3 + VERTEX.x) * k * 0.7;
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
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
	t.rgb = mix(t.rgb, bloom.rgb * clamp(0.18 + 2.1 * dot(t.rgb, vec3(0.3, 0.5, 0.2)), 0.0, 1.15), bloom.a);
	ALBEDO = t.rgb * tint * (0.72 + 0.5 * var) * COLOR.rgb * mix(1.0, 0.7, wetness);
	EMISSION = street * ALBEDO + bloom.rgb * bloom.a * dot(t.rgb, vec3(0.8)) * night * (0.03 + (0.13 + 0.10 * var) * exp(-max(up_l - 1.8, 0.0) * 0.42));      // los arboles en flor tienen su foco al pie
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.25));
}
