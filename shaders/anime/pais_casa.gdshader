shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pais_casa.gdshader
#define ANIME
// Casas y edificios del campo y de las maquetas: una caja o una casa a dos aguas de lado 1, estirada por instancia.
// COLOR.r del vertice: 0 pared, 1 techo. INSTANCE_CUSTOM: tipo (0 casa, 0.5 edificio), tono (de 32), azar y alcance.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
uniform vec3 pared[32] : source_color; uniform vec3 tejas[32] : source_color;      // PaisDetalle.TONOS
varying flat vec3 c_p; varying flat vec3 c_t;
varying vec3 lp; varying vec3 ln; varying vec3 dim; varying flat vec3 cu; varying vec3 wp;
void vertex() { dim = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * dim; ln = NORMAL; cu = INSTANCE_CUSTOM.xyz; int k = clamp(int(cu.y * 32.0), 0, 31); c_p = pared[k]; c_t = tejas[k]; VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float azar(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5453); }
void fragment() {
	bool techo = COLOR.r > 0.5; bool alto = cu.x > 0.3 && cu.x < 0.8; vec3 c; vec3 e = vec3(0.0); float far = -VERTEX.z;
	if (techo) {
		c = c_t;
		float t = abs(lp.x) * 3.0; c *= mix(0.86 + 0.28 * step(0.3, fract(t)), 1.0, smoothstep(0.15, 0.5, fwidth(t)));
		c = mix(c, vec3(0.82, 0.88, 0.97), shib_snow * step(0.2, shib_snow) * 0.9);
	} else {
		c = c_p;
		bool lado = abs(ln.x) > 0.5; float u = lado ? lp.z : lp.x; float an = lado ? dim.z : dim.x; float ph = 3.1; float v = lp.y - 0.55; float pi = floor(v / ph); float n = max(1.0, floor(an / (alto ? 2.6 : 3.4))); float uu = (u / an + 0.5) * n;
		vec2 q = vec2(abs(fract(uu) - 0.5) * an / n, mod(v, ph)); float top = alto ? dim.y - 0.8 : dim.y * 0.70; float fw = max(fwidth(u), fwidth(lp.y));
		float vent = smoothstep(0.88 + fw, 0.88 - fw, q.x) * smoothstep(0.75 - fw, 0.75 + fw, q.y) * smoothstep(2.15 + fw, 2.15 - fw, q.y) * step(0.0, v) * step((pi + 1.0) * ph - 0.6, top); float hh = azar(vec2(floor(uu) + pi * 7.0 + (lado ? 31.0 : 0.0), cu.z * 91.0));
		if (alto) { c = mix(c, c * 0.72, smoothstep(0.35, 0.25, q.y) * step(0.0, v) * 0.8); } else { c = mix(c, vec3(0.13, 0.085, 0.055), smoothstep(0.12, 0.08, abs(lp.y - 0.55)) * 0.8 + smoothstep(0.08, 0.05, abs(lp.y - 3.3)) * 0.6); }
		c = mix(c, mix(vec3(0.10, 0.17, 0.24), vec3(0.30, 0.42, 0.50), step(0.55, hh)), vent * 0.92);
		e = vec3(1.0, 0.66, 0.32) * vent * step(0.52, hh) * night * 1.5;
	}
	c *= mix(1.0, 0.72, wetness); ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.2; EMISSION = e + c * vec3(0.05, 0.06, 0.11) * night;
}
