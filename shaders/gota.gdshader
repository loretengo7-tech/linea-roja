shader_type spatial;
// Gotas en los cables y en los aleros: se juntan, resbalan hacia el punto mas bajo, se sueltan con el viento y hacen una onda abajo. Todo en la placa:
// cada instancia trae el lugar en la matriz. [0] = resbalon, [1] = (lugar en el cable, largo; negativo si es un alero, semilla), [2] = (altura del piso, tamaño, 0).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/cable.gdshaderinc"
uniform float moja = 0.0;            // cuanta agua hay: con llovizna o despues de escampar caen pocas
uniform vec3 luz = vec3(0.9);
varying float fuerza;
varying flat float onda;
float az(float x) { return fract(sin(x * 91.345) * 47453.5453); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 baja = MODEL_MATRIX[0].xyz; vec3 q = MODEL_MATRIX[1].xyz; vec3 r = MODEL_MATRIX[2].xyz;
	float T = 3.2 + 4.2 * az(q.z); float c = TIME / T + q.z; float n = floor(c); float s = fract(c) * T;
	float junta = T - 1.75;          // lo que tarda en llenarse; despues cae
	float hay = step(az(q.z + n * 0.618), mix(0.12, 1.0, moja)) * smoothstep(0.02, 0.10, moja);
	vec3 p = o; float estira = 1.0; float g = clamp(s / junta, 0.0, 1.0); float radio = r.y * mix(0.35, 1.0, g);
	p += baja * g * g;
	if (q.y > 0.0) { p += vaiven(q.x, q.y, baja * sign(0.5 - q.x)); }
	float f = max(s - junta, 0.0); float cae = sqrt(max(p.y - r.x, 0.0) / 4.9);
	onda = UV2.x; fuerza = hay;
	vec3 v = normalize(CAMERA_POSITION_WORLD - p); float d = distance(CAMERA_POSITION_WORLD, p); float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	vec3 w;
	if (UV2.x < 0.5) {
		estira = mix(1.0, 1.45, smoothstep(0.8, 1.0, g)) + min(f * 7.0, 3.5);
		p.y -= 4.9 * f * f + radio * 0.8; p.xz += aire.xy * 1.6 * soplo(o.xz) * f * f;
		if (f > cae) { fuerza = 0.0; }
		float real = radio; radio = max(radio, px * 0.55); fuerza *= mix(0.45, 1.0, clamp(real / radio, 0.0, 1.0));
		w = p + normalize(vec3(v.z, 0.0, -v.x)) * VERTEX.x * radio / sqrt(estira) + vec3(0.0, VERTEX.y * radio * estira, 0.0);
	} else {
		float a = (f - cae) / 0.32; fuerza *= step(0.0, a) * step(a, 1.0) * (1.0 - a);
		p.xz += aire.xy * 1.6 * soplo(o.xz) * cae * cae;
		w = vec3(p.x, r.x + 0.025, p.z) + vec3(VERTEX.x, 0.0, VERTEX.y) * mix(0.02, 0.13, a);
	}
	fuerza *= smoothstep(26.0, 18.0, d) * smoothstep(0.25, 0.8, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	if (fuerza < 0.01) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); }
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p);
	if (onda > 0.5) {
		ALBEDO = luz; ALPHA = fuerza * 0.6 * smoothstep(0.62, 0.82, d) * smoothstep(1.0, 0.86, d);
	} else {
		// adentro de la gota el cielo se ve abajo y el piso arriba
		vec3 c = luz * mix(0.16, 0.85, smoothstep(-0.45, 0.80, p.y)); float br = smoothstep(0.26, 0.08, length(p - vec2(-0.34, -0.42)));
		c += luz * 1.5 * br;
		ALBEDO = c; ALPHA = fuerza * smoothstep(1.0, 0.80, d) * clamp(0.42 + 0.50 * d * d + br, 0.0, 1.0);      // transparente en el medio, marcada en el borde
	}
}
