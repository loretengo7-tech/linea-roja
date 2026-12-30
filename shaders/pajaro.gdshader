shader_type spatial;
// Pajaros posados en los cables (src/world/bichos.gd): se mecen con el cable, miran para los lados y abren las alas al volar.
// INSTANCE_CUSTOM = lugar en el cable, largo del cable, semilla, volando (0 o 1). COLOR = color; COLOR.a: 1 cuerpo, 0.5 cabeza, 0 ala.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/cable.gdshaderinc"
global uniform float night;
varying vec3 tono;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; tono = COLOR.rgb;
	if (COLOR.a < 0.25) {      // alas: plegadas no se ven aparte
		float a = sin(TIME * 26.0 + q.z * 30.0) * 0.9; float x = VERTEX.x; VERTEX.x = x * cos(a); VERTEX.y += abs(x) * sin(a); VERTEX = mix(vec3(0.0, 0.07, 0.0), VERTEX, q.w);
	} else {
		float n = floor(TIME * 0.7 + q.z * 9.0); float g = (fract(sin(n * 12.9 + q.z * 78.0) * 43758.5) - 0.5) * 1.8 * (1.0 - q.w);
		if (COLOR.a < 0.75) { VERTEX.xz = mat2(vec2(cos(g), -sin(g)), vec2(sin(g), cos(g))) * (VERTEX.xz - vec2(0.0, -0.045)) + vec2(0.0, -0.045); }
	}
	vec3 d = normalize(MODEL_MATRIX[0].xyz) * sign(q.y); VERTEX += inverse(mat3(MODEL_MATRIX)) * (vaiven(q.x, abs(q.y), d) * (1.0 - q.w));
}
void fragment() { ALBEDO = tono; ROUGHNESS = 0.8; EMISSION = tono * vec3(0.03, 0.04, 0.08) * night; }
