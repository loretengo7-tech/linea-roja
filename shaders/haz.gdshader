shader_type spatial;
// Haces de sol entre los arboles y en la bruma (src/world/ambiente.gd). Laminas aditivas paradas a lo largo del rayo; la luz se corta con un ruido que se
// mueve despacio, como las copas. INSTANCE_CUSTOM.x = azar.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.90, 0.68);
uniform vec3 sol = vec3(0.3, 0.8, 0.2);
uniform float fuerza = 0.0;
varying float k; varying flat float az;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 v = o - CAMERA_POSITION_WORLD; vec3 lado = normalize(cross(sol, v) + vec3(1e-4)); az = INSTANCE_CUSTOM.x;
	vec3 w = o + sol * (VERTEX.y * 17.0 - 1.0) + lado * VERTEX.x * mix(0.5, 1.7, az); float d = length(v.xz);
	k = smoothstep(3.0, 10.0, d) * smoothstep(46.0, 28.0, d) * mix(0.25, 1.0, pow(max(dot(normalize(v), sol), 0.0), 1.5));      // contra el sol la bruma brilla mas
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	if (fuerza < 0.01) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); }
}
void fragment() {
	float x = UV.x * 2.0 - 1.0; float n = texture(noise_tex, vec2(UV.x * 0.35 + az * 7.0 + TIME * 0.006, az)).r; float p = texture(noise_tex, vec2(UV.x * 0.2 + az, UV.y * 0.5 + TIME * 0.02)).g;
	ALBEDO = mix(color, vec3(0.92, 0.96, 1.0), 0.45) * fuerza * k * pow(max(1.0 - x * x, 0.0), 2.0) * smoothstep(0.30, 0.62, n) * (0.55 + 0.9 * p) * smoothstep(0.0, 0.22, UV.y) * smoothstep(1.0, 0.45, UV.y) * 0.11;
}
