// Vaiven de los cables: lo comparten el cable, las gotas que lleva colgadas y los pajaros que se posan, asi se mueven juntos.
// Los extremos quedan clavados al poste. t = lugar a lo largo (0 a 1), l = largo en metros, d = direccion del cable.
#include "res://shaders/viento.gdshaderinc"
vec3 vaiven(float t, float l, vec3 d) {
	float f = l * 7.31;
	float a = l * 0.0011 * (0.5 + 4.5 * viento) * sin(3.14159 * clamp(t, 0.0, 1.0));
	vec2 s = normalize(vec2(-d.z, d.x) + vec2(1e-5));
	float m = sin(TIME * 1.7 + f) + 0.45 * sin(TIME * 2.9 + f * 1.7);
	return vec3(s.x * a * m, a * 0.25 * sin(TIME * 2.3 + f * 0.6), s.y * a * m);
}
