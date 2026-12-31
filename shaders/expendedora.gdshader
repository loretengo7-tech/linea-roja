shader_type spatial;
// Lo que da vida a una maquina expendedora: los tubos de adentro, el reflejo y la humedad del vidrio, y la luz que cae en la vereda. Solo suma luz.
// UV2.x: 0 = vidrio, 1 = piso.
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://shaders/corriente.gdshaderinc"
#include "grow.gdshaderinc"
global uniform float night;
uniform float humedad = 0.0;      // en verano el frio de adentro empaña el vidrio
varying flat float hay; varying flat float az; varying vec3 v; varying flat float piso;
float gr(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; hay = corriente(o); az = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85); piso = UV2.x;
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	v = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (piso > 0.5) { vec4 c = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.22, 0.0)); POSITION.z = c.z / c.w * POSITION.w; }      // la vereda en pendiente no la tapa
}
void fragment() {
	float tubo = az > 0.93 ? 0.45 + 0.55 * step(0.25, gr(vec2(TIME * 9.0, az * 50.0))) : 1.0;      // alguna tiene el tubo gastado
	vec3 luz = mix(vec3(0.86, 0.95, 1.0), vec3(1.0, 0.93, 0.80), step(0.6, fract(az * 7.0))); float n = hay * night * tubo;
	if (piso > 0.5) {
		vec2 p = vec2((UV.x - 0.5) * 2.0, UV.y); float a = 1.0 - smoothstep(0.12 + 0.20 * p.y, 0.62 + 0.38 * p.y, abs(p.x));
		ALBEDO = luz * n * a * (1.0 - smoothstep(0.0, 1.0, p.y)) * smoothstep(0.0, 0.10, p.y) * 0.20 * COLOR.r;
	} else {
		vec2 p = UV; float est = fract(p.y * 3.13 + 0.02);      // cada estante tiene su tubo arriba
		float b = 0.025 + 0.13 * exp(-(1.0 - est) * 5.0) + 0.12 * exp(-(1.0 - p.y) * 9.0) + 0.05 * exp(-min(p.x, 1.0 - p.x) * 14.0);
		vec3 c = luz * b * (n + 0.18 * hay * tubo * (1.0 - night));
		vec3 d = normalize(v); float u = p.x + p.y * 0.55 + d.x * 0.9; float banda = smoothstep(0.62, 0.66, u) * smoothstep(0.86, 0.82, u) + 0.6 * smoothstep(0.90, 0.92, u) * smoothstep(0.97, 0.95, u);
		c += vec3(0.75, 0.88, 1.0) * banda * (0.045 * (1.0 - night) + 0.012);
		float bruma = humedad * smoothstep(0.42, 0.0, p.y + 0.16 * gr(p * vec2(9.0, 5.0) + az * 40.0)); vec2 g = p * vec2(46.0, 40.0); float gota = step(0.74, gr(floor(g) + az * 90.0)) * smoothstep(0.42, 0.20, length(fract(g) - 0.5));
		float corre = step(0.90, gr(vec2(floor(p.x * 34.0), az * 20.0))) * smoothstep(0.35, 0.1, abs(fract(p.x * 34.0) - 0.5));
		c += vec3(0.80, 0.90, 1.0) * bruma * (0.16 + 0.20 * gota) * (1.0 - 0.8 * corre) * (0.55 * (1.0 - night) + 0.8 * n);
		ALBEDO = c;
	}
}
