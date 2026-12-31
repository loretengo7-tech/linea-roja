shader_type spatial;
// Aire acondicionado prendido en verano: la manguera gotea y deja el piso mojado delante del aparato (src/shibuya/goteo.gd). Todo en la placa.
// COLOR.r = 0 la mancha, 1 la gota; CUSTOM.x = semilla
// Solo oscurece: asi nunca queda mas claro que el piso, este al sol o a la sombra (blend_mul no sirve en Mobile: guarda la luz a la mitad).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float prendidos = 0.0;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying flat vec2 q; varying flat float gota;
void vertex() {
	vec3 mo = MODEL_MATRIX[3].xyz; q = vec2(fract(sin(dot(mo.xz, vec2(12.99, 78.23))) * 4375.85), INSTANCE_CUSTOM.x);      // el mismo sorteo que las aspas (pueblo.gdshader)
	 gota = COLOR.r;
	if (q.x >= prendidos) { VERTEX = vec3(0.0, -50.0, 0.0); }
	else if (gota > 0.5) {
		float T = 1.3 + 1.6 * q.y; float s = fract(TIME / T + q.y * 7.0) * T; float f = max(s - (T - 0.22), 0.0);      // cuelga y cae 20 cm
		VERTEX = (vec3(0.36, 0.21, 0.17) + VERTEX * vec3(1.0, 1.0 + min(f * 9.0, 1.2), 1.0) * min(s / (T - 0.22) + 0.3, 1.0)) - vec3(0.0, 4.9 * f * f, 0.0);
	}
}
void fragment() {
	if (gota > 0.5) { ALBEDO = vec3(0.0); ALPHA = 0.4; }
	else {
		vec2 p = UV; float n = texture(ruido, p * vec2(0.23, 0.31) + q.yy).r, m = texture(ruido, p * vec2(0.9, 0.7) - q.yy).g;      // nace en la manguera, se abre y se adelgaza hacia la calle
		float eje = 0.5 + (n - 0.5) * 0.55 * p.y; float ancho = mix(0.17, 0.34, smoothstep(0.0, 0.35, p.y)) * (1.0 - 0.75 * smoothstep(0.35, 1.0, p.y));
		float d = abs(p.x - eje) / max(ancho * (0.72 + 0.75 * m), 0.001) ; float k = smoothstep(1.0, 0.72, d) * smoothstep(0.0, 0.06, p.y) * smoothstep(1.0, 0.86, p.y + (m - 0.5) * 0.3);
		float brilla = smoothstep(0.75, 0.25, d) * smoothstep(0.75, 0.2, p.y);      // al medio hay agua, el borde solo esta humedo
		ALBEDO = vec3(0.0); ALPHA = k * mix(0.30, 0.52, brilla);
	}
}
