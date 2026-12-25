shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
// Casas, tren y paso a nivel de Hoshimi-cho (tools/pueblito.py): color por vertice y pintura a mano segun el acabado.
global uniform sampler2D pint_piso : filter_linear_mipmap_anisotropic, repeat_enable;      // asfalto, losas, pasto, mosaico
uniform float recorte = 0.0;            // tren: solo se ve entre x_a y x_b (las bocas de los tuneles)
uniform vec2 entre = vec2(-1e6, 1e6);
uniform float aviso = 0.0;              // paso a nivel cerrandose: los focos titilan
varying vec3 wp; varying vec3 wn; varying flat float kind; varying flat float seed; 
void vertex() {
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); kind = UV2.x; vec3 o = MODEL_MATRIX[3].xyz; seed = UV2.y > 0.0 ? UV2.y : fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	// Los cables (3a3a42) miden menos que un punto del mapa de sombras: rayaban las paredes. La sombra del sol se dibuja con proyeccion ortogonal.
	if (PROJECTION_MATRIX[3][3] > 0.5 && distance(COLOR.rgb, vec3(0.2275, 0.2275, 0.2588)) < 0.006) { VERTEX = vec3(0.0, -50.0, 0.0); }
}
void fragment() {
	if (recorte > 0.5 && (wp.x < entre.x || wp.x > entre.y)) { discard; }
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float m = COLOR.a; int k = int(kind + 0.5); vec3 e = vec3(0.0);
	float lejos = 1.0 - smoothstep(0.02, 0.09, max(fwidth(UV.x), fwidth(UV.y)));
	if (k == 1) { c = pintar(c, texture(pint_pared, UV * 0.13 + seed).r, 0.55); }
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
	c = vivo(c, 1.15); c = mix(c, tope(c), 0.6);
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = e + city_light(wp, normalize(wn)) * c * 0.8; ROUGHNESS = 0.9;
}
