shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/crowd.gdshader
#define ANIME
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
varying vec3 cc;
void vertex() {
	cc = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb * INSTANCE_CUSTOM.rgb, COLOR.a);
	float s = INSTANCE_CUSTOM.r * 37.0;
	VERTEX.y += max(0.0, sin(TIME * (3.0 + INSTANCE_CUSTOM.g * 4.0) + s)) * 0.10 * step(0.6, INSTANCE_CUSTOM.b);
}
void fragment() { ALBEDO = cc; ROUGHNESS = 0.9; }
