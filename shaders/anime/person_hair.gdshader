shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/person_hair.gdshader
#define ANIME
render_mode cull_disabled, alpha_to_coverage, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 hair_ref = vec3(0.03);
uniform vec3 hair = vec3(0.03);
void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_tex, 0));
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)) / max(dot(hair_ref, vec3(0.3, 0.59, 0.11)), 0.012);
	ALBEDO = clamp(hair * clamp(l, 0.3, 2.2), 0.0, 1.0);
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
