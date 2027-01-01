shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_people.gdshader
#define ANIME
// Multitud liviana de Shibuya: cada persona es una instancia que se mueve, gira y camina sola en la placa.
// INSTANCE_CUSTOM: x = instante en que arranco, y = velocidad, z = giro pendiente al arrancar, w = accion + fase.
// La matriz lleva la posicion de partida, el rumbo (-Z) y la pendiente de la vereda (z.y).
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D bones : filter_linear, repeat_disable;
uniform float base = 0.0;
uniform vec2 stride = vec2(1.3, 1.7);
uniform float clock = 0.0;
uniform float reach = 110.0;
uniform vec4 push[4];            // x, z, radio, altura: el jugador, su pareja y su auto abren paso
varying vec3 wp; varying flat vec4 dye;
vec4 row(float b, float r, float y, vec2 px) { return textureLod(bones, vec2((b * 3.0 + r + 0.5) * px.x, (y + 0.5) * px.y), 0.0); }
void vertex() {
	float clip = floor(INSTANCE_CUSTOM.w); float seed = fract(INSTANCE_CUSTOM.w);
	float t = max(clock - INSTANCE_CUSTOM.x, 0.0); float sp = INSTANCE_CUSTOM.y;
	bool once = clip > 7.5 && clip < 9.5;      // 8 cae, 9 se levanta: una sola vez, sin fase propia; 10 corre
	float ph = once ? min(t * (clip < 8.5 ? 1.2 : 0.7), 0.999) : fract(seed + (sp > 0.01 ? t * sp / (clip > 10.5 ? stride.x : clip > 9.5 ? stride.y * 2.1 : clip > 0.5 ? stride.y : stride.x) : t * 0.17));
	float go = once ? sp * (1.0 - exp(-4.0 * t)) * 0.25 : sp * t;
	float y = base + clip * 25.0 + ph * 24.0; vec2 px = 1.0 / vec2(textureSize(bones, 0));
	vec4 p = vec4(VERTEX, 1.0); vec3 n = NORMAL; vec3 v = vec3(0.0); vec3 m = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float w = CUSTOM0[2 + i];
		if (w > 0.02) {
			vec4 a = row(CUSTOM0[i], 0.0, y, px); vec4 b = row(CUSTOM0[i], 1.0, y, px); vec4 c = row(CUSTOM0[i], 2.0, y, px);
			v += vec3(dot(a, p), dot(b, p), dot(c, p)) * w; m += vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)) * w;
		}
	}
	float g = INSTANCE_CUSTOM.z * (1.0 - smoothstep(0.0, 0.45, t)) + PI; float s = sin(g); float k = cos(g);      // el modelo mira a +Z
	v.xz = vec2(v.x * k + v.z * s, v.z * k - v.x * s); m.xz = vec2(m.x * k + m.z * s, m.z * k - m.x * s);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz - MODEL_MATRIX[2].xyz / sc * go;
	vec2 off = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 d = at.xz - push[i].xy; float l = length(d);
		if (l < push[i].z && abs(at.y - push[i].w) < 2.5) { off += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (push[i].z - l); }
	}
	float far = distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	v *= 1.0 - smoothstep(reach * 0.9, reach, far);
	VERTEX = v + (vec3(off.x, 0.0, off.y) * mat3(MODEL_MATRIX)) / (sc * sc) - vec3(0.0, 0.0, go / sc);
	NORMAL = m;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dye = COLOR;
}
void fragment() {
	vec4 c = texture(tex, UV);
	bool hair = UV.x > 0.6667 && UV.y > 0.5;
	if (hair && c.a < 0.45) { discard; }
	float top = hair || UV.x > 0.6667 ? 0.0 : clamp((1.0 - c.a) * 2.5, 0.0, 1.0);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, dye.rgb * clamp(0.35 + l * 2.2, 0.2, 1.6), top * dye.a);
#ifdef ANIME
	if (!hair && c.a < 0.3) { discard; }
	c.rgb = tope(c.rgb);
#endif
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float wet = wetness * (0.4 + 0.6 * clamp(wn.y + 0.4, 0.0, 1.0));
	ALBEDO = c.rgb * (1.0 - 0.22 * wet); ROUGHNESS = mix(0.78, 0.5, wet); SPECULAR = 0.3; AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	if (night > 0.02) { EMISSION = city_light(wp, wn) * (ALBEDO * 0.55 + 0.08 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0)); }
}
