shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
// Casas, tren y paso a nivel de Hoshimi-cho (tools/pueblito.py): color por vertice y pintura a mano segun el acabado.
global uniform sampler2D pint_piso : filter_linear_mipmap_anisotropic, repeat_enable;      // asfalto, losas, pasto, mosaico
uniform float recorte = 0.0;            // tren: solo se ve entre x_a y x_b (las bocas de los tuneles)
uniform vec2 entre = vec2(-1e6, 1e6);
uniform float aviso = 0.0;              // paso a nivel cerrandose: los focos titilan
uniform sampler2DArray mat_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // estilo realista: los materiales con foto de las casas
varying vec3 wp; varying vec3 wn; varying flat float kind; varying flat float seed;
uniform float tendida = 0.0;            // ropa colgada de un caño: flamea, y cuando llueve la entran
uniform float aspas = 0.0;              // aires acondicionados: parte de ellos con el ventilador en marcha
void vertex() {
	if (aspas > 0.0 && COLOR.b > COLOR.r + 0.12 && VERTEX.z > 0.06) {      // las aspas son lo unico azul de la pieza
		vec3 mo = MODEL_MATRIX[3].xyz; float az = fract(sin(dot(mo.xz, vec2(12.99, 78.23))) * 4375.85); vec2 q = VERTEX.xy - vec2(-0.141, 0.371);
		if (az < aspas && length(q) < 0.26) { float g = -TIME * (7.0 + 5.0 * fract(az * 17.0)) * corriente(mo); VERTEX.xy = vec2(-0.141, 0.371) + mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * q; }
	}
	if (tendida > 0.5 && VERTEX.z > 0.495 && VERTEX.z < 0.505 && VERTEX.y < 0.0205) {
		vec3 mo = MODEL_MATRIX[3].xyz; float az = fract(sin(dot(mo.xz, vec2(12.99, 78.23)) + mo.y) * 4375.85); float s = soplo(mo.xz); float y = max(0.02 - VERTEX.y, 0.0);
		vec3 d = (vec3(aire.x, 0.0, aire.y) * mat3(MODEL_MATRIX)) / length(MODEL_MATRIX[1].xyz);
		float g = d.z * s * 0.95 + (0.05 + 0.30 * s) * sin(TIME * 2.1 + VERTEX.x * 2.2 + az * 6.3) + (0.03 + 0.22 * s) * sin(TIME * 4.7 + VERTEX.x * 5.0 - y * 5.0 + az * 9.0) * y;
		g = clamp(g, -0.75, 1.25); VERTEX.z += sin(g) * y; VERTEX.y += (1.0 - cos(g)) * y; VERTEX.x += d.x * s * 0.35 * y;
		float junta = smoothstep(0.03 + az * 0.18, 0.10 + az * 0.18, wetness * (1.0 - shib_snow));      // la corren por el caño y desaparece adentro
		VERTEX = mix(VERTEX, vec3(1.0, 0.02, 0.0), junta); if (junta > 0.96) { VERTEX = vec3(1.0, 0.02, 0.0); }
	}
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); kind = UV2.x; vec3 o = MODEL_MATRIX[3].xyz; seed = UV2.y > 0.0 ? UV2.y : fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	// Los cables (3a3a42) miden menos que un punto del mapa de sombras: rayaban las paredes. La sombra del sol se dibuja con proyeccion ortogonal.
	if (PROJECTION_MATRIX[3][3] > 0.5 && distance(COLOR.rgb, vec3(0.2275, 0.2275, 0.2588)) < 0.006) { VERTEX = vec3(0.0, -50.0, 0.0); }
}
// grano de la foto sin su color medio: la pieza conserva el suyo
vec3 grano(vec2 u, float capa, float k) { vec3 a = texture(mat_c, vec3(u, capa)).rgb; vec3 b = textureLod(mat_c, vec3(u, capa), 9.0).rgb + 0.02; return mix(vec3(1.0), a / b, k); }
vec3 real_(vec3 c, int k, vec2 uv, vec3 pos, vec3 dir) {
	vec3 an = abs(dir); vec2 p = an.y > 0.7 ? pos.xz : an.x > an.z ? pos.zy : pos.xy;
	float s = max(c.r, max(c.g, c.b)); float marron = smoothstep(0.03, 0.12, c.r - c.b) * (1.0 - smoothstep(0.50, 0.66, c.r)) * step(c.g, c.r * 0.72);
	float sucio = 0.80 + 0.20 * smoothstep(0.0, 0.5, texture(mat_c, vec3(p * 0.11, 9.0)).g);
	if (k == 1) { c *= grano(p * 0.45, 9.0, 0.45) * sucio; }
	else if (k == 2) { c *= grano(p * 0.7, 10.0, 0.85); }
	else if (k == 3) { float o = fract(uv.x * 5.0); c *= 0.82 + 0.18 * smoothstep(0.0, 0.35, abs(o - 0.5)); c *= sucio; }
	else if (k == 4) {      // kawara: canaletas curvas, cada hilera tapa a la de abajo
		vec2 q = uv * vec2(3.7, 3.4); float h = fract(q.x); float f = fract(q.y); float cerca = 1.0 - smoothstep(0.15, 0.6, fwidth(q.x) + fwidth(q.y));
		float t = 0.55 + 0.45 * sin(h * 3.14159); t *= mix(0.55, 1.0, smoothstep(0.0, 0.16, f)); c *= mix(0.86, t * 1.15, cerca) * (0.86 + 0.28 * fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 4375.8) * cerca) * sucio;
	}
	else if (k == 5) { c *= grano(p * 0.6, 9.0, 0.6) * (0.85 + 0.3 * texture(pint_piso, p * 0.6).r); }
	else if (k >= 6 && k <= 9) { c *= grano(p * 0.5, 9.0, 0.5) * sucio; }
	else { vec2 w = an.y > 0.7 ? p : p.yx; c *= mix(mix(vec3(1.0), grano(p * 0.4, 9.0, 0.25), 0.8), grano(w * vec2(0.6, 0.6), 2.0, 0.9) * vec3(0.52, 0.60, 0.80), marron) * mix(1.0, 0.90, step(0.6, c.g)); }
	return c;
}
void fragment() {
	if (recorte > 0.5 && (wp.x < entre.x || wp.x > entre.y)) { discard; }
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float m = COLOR.a; int k = int(kind + 0.5); vec3 e = vec3(0.0);
	float lejos = 1.0 - smoothstep(0.02, 0.09, max(fwidth(UV.x), fwidth(UV.y)));
	if (mundo_real > 0.5) { c = real_(c, k, UV, wp, normalize(wn)); }
	else if (k == 1) { c = pintar(c, texture(pint_pared, UV * 0.13 + seed).r, 0.55); }
	else if (k == 2) { c = pintar(c, mix(0.5, texture(pint_pared, UV * 0.42).g, 0.4 + 0.6 * lejos), 0.9); }
	else if (k == 3) { c = pintar(c, texture(pint_pared, UV * 0.30).b, 0.8); }
	else if (k == 4) { c = pintar(c, texture(pint_pared, UV * 0.42).a, 1.25); }
	else if (k >= 5 && k <= 9) {
		vec4 g = texture(pint_piso, wp.xz * 0.21); float grande = texture(pint_piso, wp.xz * 0.027).r;
		if (k == 5) { c = pintar(c, g.r, 0.55); c *= 1.0 - 0.10 * smoothstep(0.60, 0.66, texture(pint_piso, wp.zx * 0.05 + 0.3).r); }      // parches del asfalto
		else if (k == 6) { c = pintar(c, g.g, 0.75); }
		else if (k == 7) { c = pintar(c, g.b, 1.2); }
		else if (k == 8) { c = mix(c, vec3(0.30, 0.29, 0.33), smoothstep(0.56, 0.72, g.r) * 0.7); }      // pintura gastada
		else { c = pintar(c, texture(pint_piso, wp.xz * 0.6).r, 1.0); }
		c = pintar(c, grande, 0.35);
	}
	else { c = pintar(c, texture(pint_pared, wp.xy * 0.11 + wp.zz * 0.09).r, 0.30); }
	if (m < 0.1) {      // vidrio o farolito: de dia refleja, de noche se prende (no todas las casas a la vez)
		float on = step(0.30, fract(seed * 7.0 + floor(wp.y / 2.7) * 0.37 + floor(dot(wp.xz, vec2(0.31, 0.27))) * 0.23)) * night;
		vec3 tibia = mix(vec3(1.0, 0.72, 0.36), max(c, vec3(0.25)) * 1.5, step(0.5, c.r)); c = mix(c, tibia * 0.6, on); e = tibia * on * 0.62;
	}
	else if (m < 0.35) { float t = step(0.5, fract(TIME * 1.1 + (m > 0.27 ? 0.5 : 0.0))); e = vec3(1.0, 0.10, 0.05) * aviso * t * 3.0; }
	c *= mix(1.0, 0.80 + 0.20 * smoothstep(0.0, 1.2, wp.y - 4.0), step(0.5, abs(wn.y - 1.0)));      // las paredes se ensucian hacia el piso
	if (mundo_real > 0.5) { c = vivo(c, 0.88) * 0.92; } else { c = vivo(c, 1.15); c = mix(c, tope(c), 0.6); }
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = e * corriente(wp) + city_light(wp, normalize(wn)) * c * 0.8; ROUGHNESS = 0.9;
}
