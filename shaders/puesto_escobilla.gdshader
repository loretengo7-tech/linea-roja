shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/puesto_barrido.gdshaderinc"
void vertex() {
	float a = QUIETO + ABRE * barrido(fase()) * anda();
	mat2 g = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = g * VERTEX.xy; NORMAL.xy = g * NORMAL.xy;
}
void fragment() { ALBEDO = vec3(0.012); ROUGHNESS = 0.6; }
