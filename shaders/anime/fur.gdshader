shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/fur.gdshader
#define ANIME
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform bool use_tex = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float dirt = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 c = (use_tex ? texture(albedo_tex, UV).rgb : COLOR.rgb);
	bool dark = !use_tex && max(c.r, c.b) < 0.45;
	c = dark ? c : c * tint;
	float g = texture(noise_tex, vec2(op.x + op.y * 0.35, op.z * 0.45 + op.y) * 14.0).b;
	c *= dark ? 1.0 : 0.72 + 0.5 * g;
	c = mix(c, vec3(0.09, 0.065, 0.04), dirt * smoothstep(0.75, 0.2, g + op.y));
	ALBEDO = min(c, vec3(0.92));
	ROUGHNESS = dark ? 0.12 : 0.95;
	SPECULAR = dark ? 0.6 : 0.15;
	if (!dark) EMISSION = c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * 0.06;
}
