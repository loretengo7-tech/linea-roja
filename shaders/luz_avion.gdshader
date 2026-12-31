shader_type spatial;
// Luces de navegacion de los aviones: roja a la izquierda, verde a la derecha, blanca en la cola, destello rojo en el lomo y dos blancos en las puntas.
// Siempre miran a la camara y de lejos no bajan de un pixel y medio. UV2 = esquina; UV = (fase, 0 fija / 1 destello doble / 2 baliza).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float night;
varying vec3 tono;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float d = distance(o, CAMERA_POSITION_WORLD);
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y); float r = max(0.55, px * 2.6);
	float t = fract(TIME * 0.85 + UV.x); float k = UV.y > 2.5 ? 1.7 * night * (0.12 + 0.88 * smoothstep(-0.35, 0.75, sin(TIME * 2.1 + UV.x * 6.283))) : UV.y < 0.5 ? 1.0 : UV.y < 1.5 ? 2.6 * (step(t, 0.05) + step(abs(t - 0.13), 0.025)) : 2.0 * smoothstep(0.16, 0.0, abs(t - 0.5));
	tono = COLOR.rgb * k * mix(0.35, 1.6, night) * smoothstep(4.0, 16.0, d);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(o, 1.0) + vec4(UV2 * r, 0.0, 0.0));
}
void fragment() { float d = length(UV2); ALBEDO = tono * (smoothstep(0.30, 0.10, d) + 0.35 * pow(max(1.0 - d, 0.0), 2.5)); }
