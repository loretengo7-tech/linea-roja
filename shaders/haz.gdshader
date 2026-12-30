shader_type spatial;
// Haz de luz de los faros en el aire: con lluvia, niebla o nieve se ve el cono, como en la calle. Un cono abierto y aditivo; las gotas que lo cruzan
// son un ruido que baja. INSTANCE_CUSTOM.x = fuerza. Se apaga al acercarse la camara, para no taparle la vista a quien maneja.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
global uniform float rain_amount;
varying float a; varying float fu; varying vec2 g; varying vec3 lado;
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	a = UV.y; g = vec2(UV.x * 26.0, UV.y * 9.0);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 e = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 eje = -normalize(MODEL_MATRIX[2].xyz); vec3 v = e - MODEL_MATRIX[3].xyz;
	float cerca = smoothstep(1.5, 5.0, distance(w, e)); float lejos = 1.0 - smoothstep(55.0, 85.0, length(v));
	float frente = 0.55 + 0.75 * pow(max(dot(normalize(v), eje), 0.0), 2.0);      // de frente deslumbra mas que de atras
	fu = INSTANCE_CUSTOM.x * cerca * lejos * frente;
}
void fragment() {
	float borde = pow(abs(dot(normalize(NORMAL), VIEW)), 1.8);      // el canto del cono se funde: no se le ve la forma
	float gota = h21(floor(vec2(g.x, g.y + TIME * 14.0)));
	float caida = pow(1.0 - a, 2.2) * smoothstep(0.0, 0.04, a);
	ALBEDO = vec3(1.0, 0.96, 0.88) * fu * borde * caida * mix(1.0, 0.75 + 0.7 * gota, rain_amount);
}
