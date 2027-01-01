shader_type spatial;
// Copo de nieve: un puntito suave de cara a la camara. Muy cerca se desvanece y debajo de un techo grande no se dibuja.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/techado.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.97, 0.98, 1.0, 0.95);
uniform float cuanto = 1.0;
varying float a;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz) * float(!bajo_tapa(o));
	vec3 v = (VIEW_MATRIX * vec4(o, 1.0)).xyz; a = smoothstep(0.6, 2.0, length(v)) * cuanto;
	POSITION = PROJECTION_MATRIX * vec4(v + vec3(VERTEX.xy * s, 0.0), 1.0);
}
void fragment() { vec4 c = texture(tex, UV) * col; ALBEDO = c.rgb; ALPHA = c.a * a * COLOR.a; }
