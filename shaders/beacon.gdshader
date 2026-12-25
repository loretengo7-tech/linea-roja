shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Columna de luz del destino: de lejos no se hace mas fina que unos pocos pixeles, de cerca se desvanece.
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.2);
uniform float fuerza = 1.0;
void vertex() {
	float d = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
	VERTEX.xz *= max(1.0, d * 0.0055);
}
void fragment() {
	float h = 1.0 - UV.y * 2.0;
	h = clamp(UV.y * 2.0, 0.0, 1.0);
	float borde = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint * h * h * (0.35 + 0.65 * borde) * (0.88 + 0.12 * sin(TIME * 3.0)) * fuerza;
}
