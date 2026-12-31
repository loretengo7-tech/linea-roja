shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Prendas de los personajes anime (tools/estilo/ropa.py): textura propia, la misma luz de dos tonos que el cuerpo y la tela suelta movida por nedo.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/tope.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D relieve : filter_linear_mipmap;
uniform vec4 tinte : source_color = vec4(0.0);      // color elegido para la prenda principal
uniform float media = 0.4;                          // brillo medio de esa prenda
uniform sampler2D corre : filter_nearest, repeat_disable;      // un renglon por cuadro: corrimiento de cada punto suelto
uniform sampler2D normales : filter_nearest, repeat_disable;
uniform bool tela = false;
instance uniform vec4 paso = vec4(0.0);             // renglon, renglon siguiente, mezcla y fuerza
instance uniform vec4 paso_b = vec4(0.0);           // lo mismo para la marcha que se va
// Inercia en vivo (prenda.gd): lo que cada parte colgada se atrasa cuando la persona frena, gira o mueve los brazos. COLOR trae cuanto cuelga cada punto.
uniform bool cuelga = false;
instance uniform vec4 inercia = vec4(0.0);          // torso y pollera: corrimiento, y giro alrededor del cuerpo
instance uniform vec4 manga_i = vec4(0.0);
instance uniform vec4 manga_d = vec4(0.0);
instance uniform vec4 recuesta = vec4(0.0);         // sentada en un auto: angulo de la cadera y donde esta (alto, fondo)
varying vec3 wp;
void suma(int i, vec4 p, inout vec3 v, inout vec3 n) {
	if (p.w < 0.004) { return; }
	v += mix(texelFetch(corre, ivec2(i, int(p.x)), 0).xyz, texelFetch(corre, ivec2(i, int(p.y)), 0).xyz, p.z) * p.w;
	n += (mix(texelFetch(normales, ivec2(i, int(p.x)), 0).xyz, texelFetch(normales, ivec2(i, int(p.y)), 0).xyz, p.z) * 2.0 - 1.0) * p.w;
}
void vertex() {
	int i = int(UV2.x * 4096.0 + 0.5) - 1;
	if (tela && i >= 0) {
		vec3 n = NORMAL * (1.0 - clamp(paso.w + paso_b.w, 0.0, 1.0));
		vec3 v0 = VERTEX, d = vec3(0.0);
		suma(i, paso, d, n);
		suma(i, paso_b, d, n);
		if (recuesta.x != 0.0) {
			float g = recuesta.x * (1.0 - smoothstep(0.06, 0.20, v0.y - recuesta.y - 0.9 * abs(v0.z - recuesta.z)));      // de la cintura para arriba el torso sigue derecho
			mat2 r = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g)));
			d.yz = r * d.yz; n.yz = r * n.yz;
		}
		VERTEX = v0 + d;
		NORMAL = normalize(n + vec3(0.0, 0.0001, 0.0));
	}
	if (cuelga) {
		float g = inercia.w * COLOR.r, s = sin(g), c = cos(g);
		VERTEX.xz = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xz;
		VERTEX += inercia.xyz * COLOR.r + manga_i.xyz * COLOR.g + manga_d.xyz * COLOR.b;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// La prenda de abajo (medias, pantalon) se dibuja unos centimetros mas atras sin moverse en la pantalla: si la pierna roza la tela de arriba, gana la de arriba.
	vec3 q = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (PROJECTION_MATRIX[3][3] > 0.5) { q.z -= UV2.y * 0.10; } else { q *= 1.0 + UV2.y * 0.10 / max(length(q), 0.2); }
	POSITION = PROJECTION_MATRIX * vec4(q, 1.0);
}
void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a < 0.5) { discard; }
	vec3 c = t.rgb;
	if (UV.x < 0.5) { c = mix(c, tinte.rgb * clamp(dot(c, vec3(0.3, 0.5, 0.2)) / max(media, 0.02), 0.15, 2.0), tinte.a); }
	c = tope(c);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec2 r = texture(relieve, UV).xy * 2.0 - 1.0;      // el dibujo del tejido y las arrugas, sin tangentes: sale de las derivadas
	vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	vec3 a = cross(dp2, n), b = cross(n, dp1); vec3 T = a * du1.x + b * du2.x, B = a * du1.y + b * du2.y;
	float g = max(dot(T, T), dot(B, B));
	NORMAL = max(dot(du1, du1), dot(du2, du2)) > 1e-12 && g > 1e-18 ? normalize(n + (T * r.x - B * r.y) * inversesqrt(g) * 0.8) : n;      // un color liso no tiene dibujo
	ALBEDO = c * mix(1.0, 0.80, wetness) * (FRONT_FACING ? 1.0 : 0.72); AO = mix(street_ao(wp), 1.0, 0.4); AO_LIGHT_AFFECT = 0.0; ROUGHNESS = 0.9;
	float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	EMISSION = c * 0.05 + (c * 0.40 + 0.04) * smoothstep(0.66, 0.70, f) * mix(0.18, 0.6, night);
	if (night > 0.02) { EMISSION += city_light(wp, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * c * 0.34; }
}
void light() {
	float nl = dot(NORMAL, LIGHT);      // mas gradual que la piel: las arrugas se leen
	float k = LIGHT_IS_DIRECTIONAL ? mix(smoothstep(-0.05, 0.12, nl), smoothstep(-0.30, 0.95, nl), 0.5) * smoothstep(0.25, 0.70, ATTENUATION) : smoothstep(-0.1, 0.4, nl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(vec3(0.44, 0.44, 0.60) * 0.55, vec3(0.96), k) : vec3(k)) * 0.31831;
}
