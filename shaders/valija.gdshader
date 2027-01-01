shader_type spatial;
// Valijas con ruedas de los pasajeros: el mismo movimiento que su dueño (shib_people), con la manija justo en la mano de su dueño (COLOR = donde agarra,
// de las acciones 11 y 12 de la gente). Andando va inclinada, con las ruedas en el piso; quieto queda parada.
render_mode specular_disabled;
#include "res://shaders/city.gdshaderinc"
uniform float clock = 0.0;
uniform float reach = 110.0;
uniform vec4 push[4];
varying vec3 wp; varying flat float cual; varying float chapa;
void vertex() {
	float t = max(clock - INSTANCE_CUSTOM.x, 0.0); float sp = INSTANCE_CUSTOM.y; cual = fract(INSTANCE_CUSTOM.w * 13.7); chapa = UV2.x;
	vec3 v = VERTEX; vec3 m = NORMAL; vec3 ma = COLOR.xyz; bool anda = sp > 0.05;
	float L = anda ? 1.04 : ma.y; if (v.y > 0.80) { v.y += L - 1.04; }      // la manija se estira o se guarda hasta la mano
	float a = anda ? acos(clamp(ma.y / length(vec2(L, 0.04)), 0.0, 1.0)) + atan(0.04 / L) : 0.0; float s = sin(a); float k = cos(a);
	v = vec3(v.x, v.y * k + v.z * s, v.z * k - v.y * s); m = vec3(m.x, m.y * k + m.z * s, m.z * k - m.y * s);
	v += vec3(ma.x, 0.10 * s, ma.z + 0.06 * k + L * s);
	float g = INSTANCE_CUSTOM.z * (1.0 - smoothstep(0.0, 0.45, t)); s = sin(g); k = cos(g); v.xz = vec2(v.x * k + v.z * s, v.z * k - v.x * s); m.xz = vec2(m.x * k + m.z * s, m.z * k - m.x * s);
	float sc = length(MODEL_MATRIX[1].xyz); vec3 at = MODEL_MATRIX[3].xyz - MODEL_MATRIX[2].xyz / sc * sp * t; vec2 off = vec2(0.0);
	for (int i = 0; i < 4; i++) { vec2 d = at.xz - push[i].xy; float l = length(d); if (l < push[i].z && abs(at.y - push[i].w) < 2.5) { off += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (push[i].z - l); } }
	v *= 1.0 - smoothstep(reach * 0.85, reach * 0.95, distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz));
	VERTEX = v + (vec3(off.x, 0.0, off.y) * mat3(MODEL_MATRIX)) / (sc * sc) - vec3(0.0, 0.0, sp * t / sc); NORMAL = m;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = cual < 0.25 ? vec3(0.03, 0.035, 0.045) : cual < 0.42 ? vec3(0.04, 0.10, 0.24) : cual < 0.56 ? vec3(0.42, 0.03, 0.04) : cual < 0.70 ? vec3(0.45, 0.46, 0.48) : cual < 0.82 ? vec3(0.55, 0.38, 0.10) : cual < 0.92 ? vec3(0.08, 0.20, 0.13) : vec3(0.60, 0.32, 0.40);
	c *= chapa > 0.5 ? 0.86 + 0.14 * step(0.22, fract(UV.x * 6.0)) : 0.0; c += (1.0 - step(0.5, chapa)) * vec3(0.06);
	ALBEDO = c; ROUGHNESS = 0.45; EMISSION = city_light(wp, wn) * (c + 0.03);
}
