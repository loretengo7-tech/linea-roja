shader_type spatial;
render_mode cull_disabled, specular_disabled;
#define HOJA
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
// Todo lo que crece en el bosque (tools/bosque.py): una sola hoja de textura. COLOR.rgb tiñe; COLOR.a = cuanto lo mueve el viento.
uniform bool jardin = false;
uniform float real = 0.0;      // 1 = estilo realista: colores de campo y luz pareja en lugar de la copa pintada
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rocas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;      // UV.x de 2 a 3: piedras de rio
uniform sampler2D rocas_n : hint_normal, filter_linear_mipmap, repeat_disable;
varying vec3 street; varying vec3 wn; varying float var; varying vec3 op; varying float nieve_;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; op = VERTEX; nieve_ = INSTANCE_CUSTOM.w > 2.0 ? INSTANCE_CUSTOM.x : 0.0; var = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.85);
	VERTEX = al_viento(VERTEX, COLOR.a, 1.1, jardin ? 0.0 : 1.0, MODEL_MATRIX, max(shib_snow, wetness * 0.30));
	VERTEX = aparta(VERTEX, COLOR.a, MODEL_MATRIX);
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); street = vec3(0.0);
	if (night * city_k > 0.02) { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; street = min(city_light(w, wn) * 0.75 + city_light(w, vec3(0.0, 1.0, 0.0)) * 0.35, vec3(2.0)); }
}
void fragment() {
	if (UV.x > 1.5) {      // piedra: foto y relieve, musgo arriba, mas oscura y brillante mojada o al pie del agua
		vec2 u = UV - vec2(2.0, 0.0); vec3 c = texture(rocas, u).rgb; vec3 m = texture(rocas_n, u).rgb * 2.0 - 1.0; vec3 n = normalize(wn);
		vec3 px_ = dFdx(VERTEX), py_ = dFdy(VERTEX); vec2 ux = dFdx(u), uy = dFdy(u); vec3 r1 = cross(py_, NORMAL), r2 = cross(NORMAL, px_);
		vec3 ta = r1 * ux.x + r2 * uy.x, bi = r1 * ux.y + r2 * uy.y; float iv = inversesqrt(max(max(dot(ta, ta), dot(bi, bi)), 1e-20));
		vec3 nv = normalize(mat3(ta * iv, bi * iv, NORMAL) * vec3(m.xy * 1.1, max(m.z, 0.2)));
		n = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
		c = mix(vec3(dot(c, vec3(0.33))), c, 0.30) * mix(vec3(0.58, 0.61, 0.64), vec3(0.80, 0.76, 0.69), var);
		if (real < 0.5) { float g = dot(c, vec3(0.33)); c = mix(c, c / max(g, 0.02) * (floor(g * 7.0 + 0.5) / 7.0 + 0.02), 0.55); }      // pintada: la foto queda en pocos tonos
		float mu = smoothstep(0.45, 0.85, n.y + (c.g - 0.35) * 0.9 + (var - 0.5) * 0.5) * 0.55; c = mix(c, vec3(0.085, 0.135, 0.040) * (0.6 + 1.6 * c.g), mu);
		float pie = smoothstep(0.30, 0.10, op.y); c *= 1.0 - 0.45 * pie;
		float ni = max(shib_snow, nieve_); if (ni > 0.01) { c = mix(c, vec3(0.78, 0.85, 0.96), ni * smoothstep(0.35, 0.75, n.y + (c.g - 0.3) * 0.3)); }
		ALBEDO = c * mix(1.0, 0.66, wetness); EMISSION = street * c * 0.8 + c * vec3(0.10, 0.09, 0.20) * night;
		ROUGHNESS = mix(0.92, 0.45, max(wetness * 0.8, pie * 0.5)); SPECULAR = 0.3; NORMAL = nv;
	} else {
	vec4 t = texture(tex, UV); if (t.a < mix(0.45, 0.25, smoothstep(0.6, 3.0, length(fwidth(UV * 2048.0))))) { discard; }
	vec3 n = normalize(wn); vec3 c = t.rgb * pow(COLOR.rgb, vec3(2.2));
	c *= 0.90 + 0.20 * var; c = mix(c, c * vec3(0.92, 1.0, 1.10), var * 0.5);
	float luz = dot(n, vec3(0.28, 0.88, 0.24)); float copa = smoothstep(1.6, 3.0, op.y) * step(0.02, COLOR.a);
	vec3 q = op * vec3(1.9, 2.3, 1.9) + var * 9.0; float bola = sin(q.x + sin(q.z * 1.3)) * sin(q.y + q.z * 0.6) * 0.5;      // ramilletes: unos salen a la luz y otros quedan adentro
	float v = luz * 0.52 + bola * 0.46 + (dot(t.rgb, vec3(0.3, 0.55, 0.15)) - 0.28) * 2.4;
	vec3 som = c * vec3(0.30, 0.50, 0.72); vec3 cla = c * vec3(1.35, 1.22, 0.86);
	vec3 pin = mix(som, c * 0.82, smoothstep(-0.34, -0.10, v)); pin = mix(pin, cla, smoothstep(0.24, 0.52, v));
	c = mix(c * mix(0.80, 1.12, smoothstep(-0.35, 0.65, luz)), pin, copa);      // copa pintada en tres tonos, sombra fria abajo
	if (real > 0.5) { c = t.rgb * pow(COLOR.rgb, vec3(2.2)) * (0.8 + 0.3 * var); float g = dot(c, vec3(0.3, 0.55, 0.15)); c = mix(vec3(g), c, 0.72) * vec3(0.52, 0.48, 0.42) * mix(0.55, 1.0, smoothstep(-0.2, 0.8, luz)); } else { c = tope(c); }
	if (jardin && real > 0.5) {
		// Sombra en la base y reflejos fríos en las puntas de la hiedra.
		float borde = smoothstep(0.17, 0.55, t.g);
		c *= mix(vec3(0.43, 0.67, 0.72), vec3(1.08, 1.30, 1.21), borde);
		c *= 0.57 + 0.43 * smoothstep(0.0, 0.68, op.y);
	}
	float ni = max(shib_snow, nieve_);
	if (ni > 0.01) { c = mix(c, vec3(0.80, 0.87, 0.98), ni * smoothstep(0.35, 0.85, n.y + (t.g - 0.4) * 0.3)); }
	ALBEDO = c * mix(1.0, 0.8, wetness); EMISSION = street * c * 0.8 + c * vec3(0.10, 0.09, 0.20) * night;
	ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
}
