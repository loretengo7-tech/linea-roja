shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/concrete.gdshader
#define ANIME
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
global uniform float wetness;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nr_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float scale = 0.33;
uniform float joints = 1.0;
uniform float lamp_spacing = 0.0;
global uniform float night;
void fragment() {
	vec3 a = texture(albedo_tex, UV * scale).rgb;
	vec3 nr = texture(nr_tex, UV * scale).rgb;
	float j = smoothstep(0.03, 0.012, abs(fract(UV.x / 4.0 + 0.5) - 0.5) * 4.0) * joints;
	float grime = 0.75 + 0.25 * smoothstep(0.0, 0.5, UV.y);
	ALBEDO = a * tint * COLOR.rgb * grime * (1.0 - j * 0.55) * mix(1.0, 0.62, wetness);
	if (lamp_spacing > 0.0) {
		// UV.x es la distancia en pista: la luz de cada farol cae sobre muros y veredas
		float q = abs(fract(UV.x / lamp_spacing) - 0.5) * lamp_spacing;
		EMISSION = ALBEDO * vec3(1.0, 0.72, 0.42) * (0.25 + 1.9 * exp(-q * q * 0.018)) * night;
	}
	ROUGHNESS = mix(nr.b, 0.4, wetness * 0.8);
	NORMAL_MAP = vec3(nr.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.6;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
