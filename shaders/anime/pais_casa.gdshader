shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pais_casa.gdshader
#define ANIME
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
// Casas y edificios del campo y de las maquetas: una caja o una casa a dos aguas de lado 1, estirada por instancia.
// COLOR.r del vertice: 0 pared, 1 techo. INSTANCE_CUSTOM: tipo, tono (de 32), azar y alcance. Tipo: 0 casa, 0.35 zocalo, 0.5 edificio cualquiera;
// 0.45, 0.55 y 0.65 son la version de lejos de los departamentos, oficinas y locales de Edificios: mismas medidas, y el cambio es de golpe.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/vela.gdshaderinc"
uniform vec3 pared[32] : source_color; uniform vec3 tejas[32] : source_color; uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;      // PaisDetalle.TONOS
varying flat vec3 c_p; varying flat vec3 c_t;
varying vec3 lp; varying vec3 ln; varying vec3 dim; varying flat vec3 cu; varying vec3 wp;
void vertex() { dim = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * dim; ln = NORMAL; cu = INSTANCE_CUSTOM.xyz; int k = clamp(int(cu.y * 32.0), 0, 31); c_p = pared[k]; c_t = tejas[k]; float g = grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	if (cu.x > 0.4 && cu.x < 0.8 && abs(cu.x - 0.5) > 0.02 && INSTANCE_CUSTOM.w > 1000.0) { g = step(floor(INSTANCE_CUSTOM.w / 1000.0), distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)); }
	VERTEX *= g; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float azar(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5453); }
float rect(vec2 p, vec2 a, vec2 b, float f) { vec2 d = smoothstep(a - f, a + f, p) * smoothstep(b + f, b - f, p); return d.x * d.y; }
void fragment() {
	bool techo = COLOR.r > 0.5; bool alto = cu.x > 0.4 && cu.x < 0.8; vec3 c; vec3 e = vec3(0.0); float ru = 0.9; float es = 0.25; float r0 = azar(vec2(cu.z * 91.0, 3.0));
	vec2 pm = abs(ln.x) > 0.5 ? lp.zy : lp.xy; float mancha = texture(ruido, pm * vec2(0.09, 0.05) + cu.z).r; float chorro = texture(ruido, vec2(pm.x * 0.55 + cu.z, pm.y * 0.022)).r;
	if (techo) {
		c = c_t;
		if (ln.y > 0.9) {      // azotea: pretil, juntas y una caseta en sombra
			vec2 d = dim.xz * 0.5 - abs(lp.xz); c = mix(vec3(0.33, 0.35, 0.34), vec3(0.24, 0.33, 0.29), step(0.6, r0)) * (0.75 + 0.5 * texture(ruido, lp.xz * 0.05 + cu.z).r);
			c = mix(c, vec3(0.62, 0.60, 0.57), step(min(d.x, d.y), 0.3)); c *= 1.0 - 0.35 * step(0.3, min(d.x, d.y)) * smoothstep(1.4, 0.3, min(d.x, d.y));
		} else { float t = abs(lp.x) * 3.0; c *= mix(0.86 + 0.28 * step(0.3, fract(t)), 1.0, smoothstep(0.15, 0.5, fwidth(t))); c *= 0.86 + 0.28 * mancha; }
		c = mix(c, vec3(0.82, 0.88, 0.97), shib_snow * step(0.2, shib_snow) * 0.9);
	} else {
		c = c_p; bool lado = abs(ln.x) > 0.5; float u = lado ? -lp.z * sign(ln.x) : lp.x * sign(ln.z); float an = lado ? dim.z : dim.x; u += an * 0.5; float fw = max(fwidth(u), fwidth(lp.y)); vec3 claro = mix(vec3(0.62, 0.60, 0.57), c_p, 0.25);
		vec3 alu = mix(vec3(0.52, 0.53, 0.54), vec3(0.055, 0.052, 0.05), step(0.45, fract(r0 * 9.0))); float vent = 0.0; float marco = 0.0; float hh = 0.0; float som = 1.0;
		if (alto) {
			bool dep = cu.x < 0.48; bool loc = cu.x > 0.6; bool fre = ln.z > 0.5; bool atr = ln.z < -0.5; float v = lp.y - 3.5; float pi = max(floor(v / 3.0), -1.0); float y = pi < 0.0 ? lp.y : mod(v, 3.0); float tope_ = dim.y - 1.0;
			float n = lado ? (dep || loc ? 2.0 : 3.0) : (dep ? 3.0 : loc ? 3.0 : 4.0); n = an > 15.0 ? floor(an / 3.4) : n; float w = dep ? (lado ? 0.95 : fre ? 2.6 : 1.1) : loc ? (lado ? 1.4 : fre ? 2.2 : 1.2) : (lado ? 1.7 : 2.5);
			vec2 a = vec2(0.0, dep ? (lado ? 1.05 : fre ? 0.02 : 1.1) : loc ? (lado ? 1.0 : fre ? 0.75 : 1.2) : 0.95); vec2 b = vec2(w, dep ? (lado ? 2.05 : fre ? 2.17 : 2.0) : loc ? (lado ? 2.1 : fre ? 2.3 : 2.1) : 2.5);
			float cel = an / n; float q = mod(u, cel) - (cel - w) * 0.5; hh = azar(vec2(floor(u / cel) + pi * 7.0 + (lado ? 31.0 : 0.0) + (atr ? 57.0 : 0.0), cu.z * 91.0)); float hay = step(lp.y, tope_);
			if (pi < 0.0) { bool vid = fre && !dep; a = vid ? vec2(0.0, 0.0) : a; if (vid) { w = cel - 0.5; q = mod(u, cel) - 0.25; b = vec2(w, 2.7); } }
			vent = rect(vec2(q, y), a, b, fw) * hay; vec2 r = min(vec2(q, y) - a, b - vec2(q, y)); float med = abs(q - w * 0.5);
			marco = max(smoothstep(0.05 + fw, 0.05 - fw, min(min(r.x, r.y), w > 1.3 ? med + 0.01 : 9.0)), 0.0);
			if (dep && !lado && pi >= 0.0) {      // balcon: antepecho claro abajo y sombra arriba
				float ante = smoothstep(1.12 + fw, 1.12 - fw, y); float tipo = fract(r0 * 5.7); vec3 bar = !fre ? c_p : tipo < 0.34 ? mix(vec3(0.30, 0.38, 0.40), c_p, 0.12) : tipo < 0.62 ? mix(c_p, claro, 0.5) : vec3(0.17);
				som = mix(0.50, 1.0, ante); som = mix(som, 0.42, smoothstep(2.0, 2.7, y) * (1.0 - ante)); vent *= 1.0 - ante; c = mix(c, bar, ante * hay); c = mix(c, claro, smoothstep(2.78 - fw, 2.78 + fw, y)); som = mix(som, 1.0, smoothstep(2.78 - fw, 2.78 + fw, y));
			} else if (!dep && fre) { c = mix(c, claro, smoothstep(2.86 - fw, 2.86 + fw, y) * hay); if (!loc && pi >= 0.0) { c = mix(c, claro, smoothstep(0.17 + fw, 0.17 - fw, min(mod(u, cel), cel - mod(u, cel)))); } }
			if (pi < 0.0 && fre && !dep) { som = mix(som, 0.75, vent); if (loc) { vec3 let_ = mix(vec3(0.42, 0.06, 0.05), mix(vec3(0.06, 0.20, 0.30), vec3(0.60, 0.45, 0.12), step(0.5, hh)), step(0.35, hh)); float ca = rect(vec2(u, y), vec2(0.1, 2.72), vec2(an - 0.1, 3.4), fw); c = mix(c, let_, ca); e = let_ * ca * night * 1.6; } }
			if (cu.x > 0.4 && lp.y > tope_ + 0.85) { c = claro; }
		} else if (cu.x < 0.3 || cu.x > 0.8) {
			float ph = 3.1; float v = lp.y - 0.55; float pi = floor(v / ph); float n = max(1.0, floor(an / 3.4)); float cel = an / n; float w = 1.75; float q = mod(u, cel) - (cel - w) * 0.5; float y = mod(v, ph); float top = dim.y * 0.70;
			hh = azar(vec2(floor(u / cel) + pi * 7.0 + (lado ? 31.0 : 0.0), cu.z * 91.0)); vent = rect(vec2(q, y), vec2(0.0, 0.75), vec2(w, 2.05), fw) * step(0.0, v) * step((pi + 1.0) * ph - 0.6, top);
			vec2 r = min(vec2(q, y) - vec2(0.0, 0.75), vec2(w, 2.05) - vec2(q, y)); marco = smoothstep(0.05 + fw, 0.05 - fw, min(min(r.x, r.y), abs(q - w * 0.5) + 0.01));
			c = mix(c, vec3(0.13, 0.085, 0.055), smoothstep(0.12, 0.08, abs(lp.y - 0.55)) * 0.8 + smoothstep(0.08, 0.05, abs(lp.y - 3.3)) * 0.6); som = mix(0.62, 1.0, smoothstep(top, top - 0.9, lp.y));
		} else { c = claro * 0.75; }
		c *= (1.0 - 0.17 * smoothstep(0.56, 0.30, chorro) * smoothstep(0.40, 0.62, texture(ruido, pm * 0.021 + cu.z * 3.0).g)) * (0.84 + 0.30 * mancha) * mix(0.74, 1.0, smoothstep(0.0, 1.1, lp.y + mancha * 0.7 - 0.25));
		vec3 vid = mix(vec3(0.035, 0.040, 0.045), vec3(0.19, 0.185, 0.17), step(0.72, hh)); vid = mix(vid, alu, marco * 0.9);      // vidrio oscuro que refleja el cielo, o la cortina
		c = mix(c, vid, vent); ru = mix(ru, 0.07, vent * (1.0 - marco)); es = mix(es, 1.0, vent); c *= som;
		e += mix(vec3(1.0, 0.72, 0.42), vec3(0.80, 0.92, 1.0), step(0.86, hh)) * vent * (1.0 - marco) * step(0.60, fract(hh * 17.0)) * despierto(fract(hh * 41.3 + 0.27), 1.0) * night * 0.9;
	}
	c *= mix(1.0, 0.72, wetness); ALBEDO = c; ROUGHNESS = ru; SPECULAR = es; EMISSION = e * corriente(wp) + c * vec3(0.05, 0.06, 0.11) * night;
}
