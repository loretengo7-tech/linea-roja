shader_type spatial;
// Lado de adentro de la carroceria (puertas, parantes y techo) para la camara interior de los autos con una sola cara.
render_mode cull_front, specular_disabled, shadows_disabled;
varying vec3 lp;
void vertex() { lp = VERTEX; NORMAL = -NORMAL; }
void fragment() {
	float techo = smoothstep(0.35, 0.8, abs(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y)) * step(0.9, lp.y);
	float panel = smoothstep(0.80, 0.82, lp.y);      // abajo tapizado oscuro, arriba marco mas claro
	ALBEDO = mix(mix(vec3(0.035, 0.037, 0.050), vec3(0.075, 0.078, 0.095), panel), vec3(0.30, 0.30, 0.33), techo);
	ROUGHNESS = 1.0;
}
