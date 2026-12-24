shader_type spatial;
// Sombra de contacto al pie de personas y autos: una mancha suave por instancia, toda la calle en una sola llamada de dibujo.
// INSTANCE_CUSTOM: x, y = medio ancho y medio largo del cuerpo, z = cuanto se difumina, w = fuerza.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, cull_disabled;
varying flat vec4 b;
varying vec2 q;
void vertex() {
	b = INSTANCE_CUSTOM;
	q = VERTEX.xz * 2.0 * (b.xy + b.z);
	vec4 v = MODELVIEW_MATRIX * vec4(q.x, 0.0, q.y, 1.0);
	v.xyz *= 1.0 - min(0.10, length(v.xyz) * 0.02) / max(length(v.xyz), 0.2);      // un poco hacia la camara: no titila contra el piso
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec2 d = max(abs(q) - b.xy + b.z * 0.35, vec2(0.0));
	float k = 1.0 - smoothstep(0.0, b.z * 1.3, length(d));
	ALBEDO = vec3(0.0); ALPHA = k * k * b.w;
}
