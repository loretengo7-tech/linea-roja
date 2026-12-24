shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
// Tren con textura (tools/tren_modelo.py). COLOR.rgb tiñe; alfa de la textura 0 = vidrio. La franja amarilla toma el color de la linea.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 linea : source_color = vec3(0.45, 0.76, 0.16);
varying vec3 wp; varying vec3 wn; varying vec3 lp; varying vec3 ln; varying flat float id;
float hh(vec2 v) { return fract(sin(dot(v, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); lp = VERTEX; ln = NORMAL; id = float(INSTANCE_ID); }
void fragment() {
	vec4 t = texture(tex, UV); vec3 c = t.rgb * mix(0.62, 1.0, smoothstep(0.52, 0.62, max(t.r, max(t.g, t.b)))) * pow(COLOR.rgb, vec3(2.2));
	float am = smoothstep(0.12, 0.34, min(c.r, c.g) - c.b); c = mix(c, linea * (0.55 + 0.45 * max(c.r, c.g)), am);
	c = pintar(c, texture(pint_pared, wp.xy * 0.13 + wp.zz * 0.11).r, 0.18) * 0.74; c = tope(c);
	vec3 e = vec3(0.0); float vid = 1.0 - smoothstep(0.35, 0.65, t.a);
	if (vid > 0.01) {
		vec3 dia = mix(vec3(0.10, 0.20, 0.34), vec3(0.36, 0.60, 0.82), smoothstep(1.2, 2.5, lp.y)) + 0.22 * step(0.72, fract((lp.z + lp.y * 0.8) * 0.42));
		vec3 cuarto = vec3(0.98, 0.93, 0.80);
		if (abs(ln.x) > 0.6) {      // pasajeros a contraluz
			vec2 k = vec2(floor(lp.z / 0.55), id); vec2 g = vec2((fract(lp.z / 0.55) - 0.5) * 0.55, lp.y - 1.45 - hh(k + 3.0) * 0.14);
			float man = step(0.45, hh(k)) * max(step(length(g - vec2(0.0, 0.40)), 0.10), step(abs(g.x), 0.17) * step(g.y, 0.27));
			vec3 ropa = 0.10 + 0.45 * vec3(hh(k + 1.0), hh(k + 1.7), hh(k + 2.3)); dia = mix(dia, dia * 0.55 + ropa * 0.12, man); cuarto = mix(cuarto, ropa * 0.6, man);
		}
		c = mix(c, dia * (1.0 - night * 0.85), vid); e = cuarto * night * 0.9 * vid;
	}
	if (ln.z < -0.7 && lp.z < -9.4 && lp.y < 1.35 && lp.y > 0.75 && min(c.r, min(c.g, c.b)) > 0.55 && abs(lp.x) > 0.7) { e += vec3(1.0, 0.95, 0.82) * 2.5; }      // faros
	ALBEDO = c * mix(1.0, 0.85, wetness); EMISSION = e + city_light(wp, normalize(wn)) * c * 0.8; ROUGHNESS = 0.8;
}
