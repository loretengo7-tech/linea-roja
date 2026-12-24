shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/interior.gdshader
#define ANIME
// Paredes, pisos, cielorrasos y fachadas de viviendas y locales. La textura se proyecta segun la cara, el color del vertice tine
// y CUSTOM0 trae la distancia a cada borde de la cara para oscurecer las esquinas donde se juntan los planos.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/mats.gdshaderinc"
uniform float inside = 1.0;          // 0 visto desde la calle: adentro llega poca luz del cielo
varying flat float layer;
varying flat float room;
varying vec2 tuv;
varying vec4 edge;
varying vec3 vt;
varying vec3 vb;
void vertex() {
	layer = UV.x;
	edge = CUSTOM0;
	room = UV2.x;
	vec3 t = abs(NORMAL.y) > 0.999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	vec3 b = abs(NORMAL.y) > 0.999 ? vec3(0.0, 0.0, -1.0) : cross(NORMAL, t);
	tuv = vec2(dot(VERTEX, t), -dot(VERTEX, b));
	if (UV.y > 0.5) { tuv = vec2(-tuv.y, tuv.x); vec3 k = t; t = -b; b = k; }
	tuv /= REP[int(layer + 0.5)];
	vt = (MODEL_NORMAL_MATRIX * t);
	vb = (MODEL_NORMAL_MATRIX * b);
	vt = (VIEW_MATRIX * vec4(vt, 0.0)).xyz;
	vb = (VIEW_MATRIX * vec4(vb, 0.0)).xyz;
}
void fragment() {
	float l = floor(layer + 0.5);
	vec3 c = texture(mat_c, vec3(tuv, l)).rgb;
#ifdef ANIME
	vec3 NORMAL_ORIG = NORMAL;
#endif
	vec3 m = texture(mat_n, vec3(tuv, l)).rgb;
	vec2 g = m.rg * 2.0 - 1.0;
	NORMAL = normalize(vt * g.x + vb * g.y + NORMAL * sqrt(max(1.0 - dot(g, g), 0.05)));
#ifdef ANIME
	vec3 lejos = textureLod(mat_c, vec3(tuv, l), 9.0).rgb;      // color medio del material: el dibujo queda, el grano no
	c = mix(lejos, plano(texture(mat_c, vec3(tuv, l), 1.4).rgb, 5.0), 0.62) * vec3(1.02, 1.0, 1.0);
	c = pintar(c, texture(pint_pared, tuv * REP[int(l)] * 0.31).r, 0.28); c = alegre(c);
	NORMAL = normalize(NORMAL_ORIG);
#endif
	vec4 e = 1.0 - vec4(0.40, 0.40, 0.46, 0.34) * exp(-max(edge, vec4(0.0)) * vec4(5.5, 5.5, 6.5, 5.0));
	float ao = e.x * e.y * e.z * e.w;
	ALBEDO = c * COLOR.rgb * mix(1.0, ao, 0.30);
	ROUGHNESS = m.b;
	SPECULAR = 0.42 * ao;
	AO = ao * mix(1.0, mix(0.32, 1.0, inside), room);
	AO_LIGHT_AFFECT = 0.45;
}
