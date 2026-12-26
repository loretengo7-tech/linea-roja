shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.29, 0.11);
varying flat float cerca;      // 0 con la camara adentro: queda solo el aro del piso, sin tapar la vista
void vertex() {
	float r = max(length(MODEL_MATRIX[0].xyz), 0.01);
	cerca = smoothstep(2.4, 5.5, length((CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz).xz) / r);
}
void fragment() {
	float h = 1.0 - UV.y * 2.0;
	h = UV.y > 0.5 ? 0.0 : UV.y * 2.0;
	float s = smoothstep(0.35, 1.0, h);
	float band = 0.6 + 0.4 * sin(UV.x * 88.0 + TIME * 2.0);
	ALBEDO = tint * (s * s * 1.1 * cerca + step(0.965, h) * mix(0.35, 1.5, cerca)) * (0.65 + 0.35 * band);
	ALPHA = 1.0;
}
