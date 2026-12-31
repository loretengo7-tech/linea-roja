shader_type spatial;
// Pisadas y marcas de rueda (src/world/huellas.gd). El hueco sale de la cuenta: borde levantado con luz y fondo hundido en sombra.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform float ahora = 0.0;
varying flat vec4 q;
float ov(vec2 p, vec2 c, vec2 r) { return length((p - c) / r) - 1.0; }
void vertex() { q = INSTANCE_CUSTOM; }
float hueco(vec2 p, bool rueda) {      // 1 en el fondo, 0 afuera
	if (rueda) {
		float d = smoothstep(0.98, 0.80, abs(p.x)); float dib = abs(fract(p.y * 2.5 + abs(p.x) * 0.9) - 0.5);
		return d * (0.72 + 0.28 * smoothstep(0.16, 0.24, dib));
	}
	float d = min(ov(p, vec2(0.05, -0.42), vec2(0.62, 0.52)), min(ov(p, vec2(0.0, 0.58), vec2(0.46, 0.34)), ov(p, vec2(0.12, 0.12), vec2(0.36, 0.42))));
	float su = step(0.35, fract(p.y * 5.5)) * 0.22;
	return smoothstep(0.10, -0.22, d) * (0.78 + su);
}
void fragment() {
	int que = int(q.x + 0.5); bool pegado = que > 7; que = que % 8; bool rueda = que > 3; int piso = que % 4;
	vec2 p = UV * 2.0 - 1.0; p.x *= sign(q.z); float vida = piso == 3 ? 26.0 : piso == 0 ? 190.0 : 120.0;
	float edad = (ahora - q.y) / vida; float k = abs(q.z) * smoothstep(1.0, 0.55, edad);
	if (k <= 0.004) { discard; }
	float h = hueco(p, rueda), e = 0.09; float hx = hueco(p + vec2(e, 0.0), rueda) - h, hy = rueda ? hueco(p + vec2(0.0, e), rueda) - h : hueco(p + vec2(0.0, e * 0.4), rueda) - h;
	vec3 c = piso == 0 ? vec3(0.17, 0.24, 0.37) : piso == 1 ? vec3(0.026, 0.016, 0.008) : piso == 2 ? vec3(0.014, 0.009, 0.006) : vec3(0.02, 0.021, 0.024);
	float a = h * (piso == 3 ? 0.42 : piso == 0 ? 0.70 : 0.62);
	if (pegado) { c = vec3(0.135, 0.092, 0.058); a = h * 0.75 * (0.55 + 0.45 * step(0.35, fract(sin(dot(floor(UV * vec2(5.0, 9.0)) + q.w * 9.0, vec2(12.9, 78.2))) * 4375.8))); hx *= 0.2; hy *= 0.2; }      // barro que la rueda o la suela dejaron sobre el asfalto
	float borde = pegado || piso == 3 ? 0.0 : clamp(abs(hx) + abs(hy), 0.0, 1.0) * (1.0 - h);      // lo que se corrio al costado
	c = mix(c, piso == 0 ? vec3(0.74, 0.80, 0.90) : piso == 1 ? vec3(0.42, 0.30, 0.18) : c * 3.2, borde);
	if (piso != 3) { NORMAL = normalize(NORMAL + (TANGENT * hx + BINORMAL * -hy) * 1.6); }
	ALBEDO = c; ROUGHNESS = piso == 3 ? 0.12 : 0.95; SPECULAR = piso == 3 ? 0.5 : 0.1;
	ALPHA = clamp((a + borde * 0.35) * k, 0.0, 1.0);
}
