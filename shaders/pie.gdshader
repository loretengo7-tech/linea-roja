shader_type spatial;
// Sombra de contacto bajo cada persona de la multitud: una mancha suave que camina con ella (misma cuenta que shib_people.gdshader). Sin esto, de noche o
// nublado parecian flotar.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
global uniform float night;
uniform float clock = 0.0;
uniform vec4 push[4];
varying float va; varying flat float paso;
void vertex() {
	float t = max(clock - INSTANCE_CUSTOM.x, 0.0); float sc = length(MODEL_MATRIX[1].xyz); float clip = floor(INSTANCE_CUSTOM.w);
	bool cae = clip > 7.5 && clip < 9.5; vec3 at = MODEL_MATRIX[3].xyz - MODEL_MATRIX[2].xyz / sc * (cae ? INSTANCE_CUSTOM.y * (1.0 - exp(-4.0 * t)) * 0.25 : INSTANCE_CUSTOM.y * t);
	for (int i = 0; i < 4; i++) { vec2 d = at.xz - push[i].xy; float l = length(d); if (l < push[i].z && abs(at.y - push[i].w) < 2.5) { at.xz += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (push[i].z - l); } }
	vec3 q = at + MODEL_MATRIX[0].xyz / sc * VERTEX.x * (cae ? 1.9 : 1.0) + MODEL_MATRIX[2].xyz / sc * VERTEX.z * (cae ? 1.9 : 1.0) + vec3(0.0, 0.03, 0.0);
	vec3 e = MAIN_CAM_INV_VIEW_MATRIX[3].xyz; float lejos = distance(e, at); q += (e - q) / max(lejos, 0.5) * (0.12 + lejos * 0.014);      // un pelo hacia la camara: no se raya con el piso
	va = 1.0 - smoothstep(38.0, 52.0, lejos);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = exp(-r * r * 3.2) * (1.0 - smoothstep(0.8, 1.0, r));
	float c = exp(-dot(u * vec2(2.4, 1.7), u * vec2(2.4, 1.7)) * 2.5);      // el nucleo, justo bajo las suelas
	ALBEDO = vec3(0.008, 0.008, 0.014); ALPHA = clamp(a * 0.42 + c * 0.38, 0.0, 0.85) * va;
}
