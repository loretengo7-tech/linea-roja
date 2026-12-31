shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/surface.gdshader
#define ANIME
// Material general de muebles, objetos y vehiculos civiles: el color sale del vertice y la trama de las texturas compartidas.
// kind: 0 liso, 1 tela, 2 madera, 3 marmol, 4 cuero
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/mats.gdshaderinc"
#include "res://shaders/grow.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float metallic = 0.0;
uniform float roughness = 0.6;
uniform float clear = 0.0;
uniform int kind = 0;
uniform float dirt = 0.0;
uniform float street = 0.0;      // 1 en el mobiliario de la calle: de noche recibe la luz de los frentes y faroles
uniform float vitrina = 0.0;     // expendedoras: los tubos alumbran lo que hay detras del vidrio
uniform float cuelga = 0.0;      // cortinas de casa: COLOR.a = hacia donde miran (dos bits) y cuanto cuelga cada punto
#include "res://shaders/hunde.gdshaderinc"
global uniform float brisa;      // cuanto entra por las ventanas abiertas
varying vec3 wp; varying float adentro;
// Relieve sin tangentes guardadas: se deducen de como cambia la UV en pantalla
vec3 bump(vec3 n, vec3 p, vec2 uv, vec2 g) {
	vec3 a = dFdx(p), b = dFdy(p); vec2 u = dFdx(uv), v = dFdy(uv);
	vec3 bp = cross(b, n), ap = cross(n, a);
	vec3 t = bp * u.x + ap * v.x, k = bp * u.y + ap * v.y;
	float q = inversesqrt(max(max(dot(t, t), dot(k, k)), 1e-9));
	return normalize(n - (t * g.x - k * g.y) * q);
}
void vertex() {
	adentro = vitrina * step(0.78, VERTEX.y) * step(VERTEX.y, 1.70) * step(0.31, VERTEX.z) * step(VERTEX.z, 0.405) * step(abs(VERTEX.x), 0.452);
	if (cuelga > 0.5 && brisa > 0.001) {      // se inflan para adentro con cada bocanada y vuelven; arriba las sostiene el barral
		float w = floor(COLOR.a * 255.0 + 0.5); float g = floor(w / 64.0) * 1.5707963; float h = mod(w, 64.0) / 63.0; vec3 mo = MODEL_MATRIX[3].xyz; float fa = dot(mo.xz, vec2(0.7, 1.3)) + g;
		float largo = dot(VERTEX.xz, vec2(cos(g), -sin(g))); float s = TIME * 0.9 + fa + largo * 0.35; float boca = 0.5 + 0.5 * sin(s) * sin(s * 0.37 + 1.0);
		float in_ = brisa * h * h * (0.07 + 0.30 * boca * boca) * (1.0 + 0.22 * sin(TIME * 2.6 + largo * 5.0 - h * 4.0)); VERTEX += vec3(sin(g), 0.0, cos(g)) * in_; VERTEX.y += in_ * in_ * 0.35;
	}
	VERTEX *= grow(INSTANCE_CUSTOM.w, MODEL_MATRIX, MAIN_CAM_INV_VIEW_MATRIX);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if ((kind == 1 || kind == 4) && hunde.w != 0.0) { vec2 no; VERTEX.y -= cede(wp, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), no); }
}
void fragment() {
	float occ = clamp(max(COLOR.r, max(COLOR.g, COLOR.b)) * 6.0, 0.15, 1.0);
	vec3 c = COLOR.rgb;
	if (tint.a > 0.0) c = mix(c, tint.rgb * clamp(dot(c, vec3(0.33)) * 1.6 + 0.15, 0.0, 1.3), tint.a);
	float r = roughness;
	if ((kind == 1 || kind == 4) && hunde.w != 0.0) {      // la luz marca el hueco aunque el almohadon tenga pocos puntos
		vec2 g; vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float k = cede(wp, nw, g);
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz * 1.6); c *= 1.0 - clamp(k * 5.0, 0.0, 0.3);
	}
	float near = clamp(1.0 + (VERTEX.z + 2.5) / 6.0, 0.0, 1.0);
	if (kind > 0) {
		float l = kind == 1 ? 18.0 : kind == 2 ? 17.0 : kind == 3 ? 4.0 : 19.0;
		vec2 u = UV / REP[int(l)];
		vec3 q = texture(mat_c, vec3(u, l)).rgb;
		vec3 m = texture(mat_n, vec3(u, l)).rgb;
#ifdef ANIME
		q = mix(textureLod(mat_c, vec3(u, l), 9.0).rgb, plano(texture(mat_c, vec3(u, l), 1.4).rgb, 5.0), 0.6); near = 0.0;
#endif
		if (kind == 1) {
			c *= q * 1.62;
			c += c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.5;
		} else if (kind == 2) {
			c *= q * 1.42;
			r += (m.b - 0.48) * 0.9;
		} else if (kind == 3) {
			c *= q * 1.12;
		} else {
			c *= q * 1.36;
			r += (m.b - 0.45) * 0.8;
		}
		if (near > 0.01) NORMAL = bump(NORMAL, VERTEX, UV, (m.rg * 2.0 - 1.0) * near * (kind == 3 ? 0.0 : 0.8));
	}
	if (dirt > 0.0) {
		float d = texture(mat_c, vec3(UV * 0.3, 9.0)).g;
		c = mix(c, vec3(0.13, 0.10, 0.07), dirt * smoothstep(0.75 - dirt * 0.6, 1.0, d + dirt * 0.3));
		r = mix(r, 0.9, dirt * 0.7);
	}
	if (adentro > 0.5) { EMISSION = c * night * 1.5 * corriente(wp); }
	else if (street > 0.0 && night > 0.02) { EMISSION = city_light(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * (c * 0.9 + metallic * 0.03); }
#ifdef ANIME
	c = (street > 0.0 ? vivo(c, 1.15) : alegre(c)) * (1.0 + 0.10 * (1.0 - metallic)) + metallic * c * 0.5 * smoothstep(0.55, 0.60, NORMAL.y * 0.5 + 0.5);      // el metal, con una banda clara arriba
	float canto = smoothstep(0.70, 0.76, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0)); EMISSION += c * canto * 0.16;
#endif
	ALBEDO = c;
#ifdef ANIME
	METALLIC = metallic * 0.25;
#else
	METALLIC = metallic;
#endif
	ROUGHNESS = clamp(r, 0.05, 1.0);
	SPECULAR = 0.45 * occ;
	AO = occ;
	AO_LIGHT_AFFECT = 0.25;
	CLEARCOAT = clear * occ;
	CLEARCOAT_ROUGHNESS = 0.06;
}
