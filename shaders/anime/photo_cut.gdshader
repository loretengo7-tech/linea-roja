shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/photo_cut.gdshader
#define ANIME
render_mode cull_disabled, alpha_to_coverage, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec4 c = texture(tex, UV); 
#ifdef ANIME
	c.rgb = mix(texture(tex, UV, 3.0).rgb, plano(c.rgb, 4.0), 0.75); c.rgb = alegre(c.rgb);
#endif
	ALBEDO = c.rgb; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
	ROUGHNESS = 0.6; BACKLIGHT = c.rgb * 0.35; if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
