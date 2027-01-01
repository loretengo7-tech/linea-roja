shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Linea de contorno de los personajes: la malla inflada en pantalla, vista de atras. Solo de cerca y en calidad alta.
#include "res://shaders/vuelo.gdshaderinc"
#include "res://shaders/tela_viva.gdshaderinc"
uniform vec3 tinta = vec3(0.045, 0.020, 0.035);
uniform float grosor = 1.0;
varying flat float zone;
void vertex() {
	zone = COLOR.r * 8.0; tela_mueve(UV2, VERTEX, NORMAL); VERTEX = volar(VERTEX, zone);
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	p.xyz += n * min(-p.z, 7.0) * 0.00125 * grosor * (zone > 5.5 && zone < 8.5 ? -2.0 : 1.0); p.z -= 0.0008;
	POSITION = PROJECTION_MATRIX * p;
}
void fragment() { if (zone > 5.5) { discard; } ALBEDO = tinta; }
