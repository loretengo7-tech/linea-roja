shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_front.gdshader
#define ANIME
// Frente de un local de Shibuya mientras su interior no esta armado: vidriera con profundidad, puerta, dintel y persiana si esta cerrado.
// INSTANCE_CUSTOM = rubro (0..15), abierto, semilla, sin uso. COLOR = color de la marca.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/vidriera.gdshaderinc"
varying vec3 vd; varying vec3 wp; varying vec2 p; varying flat vec4 q; varying flat vec3 tint; varying flat vec2 sz;
void vertex() {
	q = INSTANCE_CUSTOM; tint = COLOR.rgb;
	sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 x = MODEL_MATRIX[0].xyz / sz.x; vec3 z = normalize(MODEL_MATRIX[2].xyz);
	p = vec2((VERTEX.x + 0.5) * sz.x, VERTEX.y * sz.y);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 v = wp - CAMERA_POSITION_WORLD;
	vd = vec3(dot(v, x), v.y, -dot(v, z));
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float px = max(length(fwidth(p)), 0.0005); float aa = px * 0.8;
	float top = min(2.95, sz.y - 0.6); float kind = (q.x + 0.5) / 16.0;
	vec3 d = normalize(vd + vec3(1e-5)); d.z = max(d.z, 0.02);
	// Sala de 3,4 m de fondo repetida cada 5 m de frente
	float n = max(1.0, floor(sz.x / 5.0 + 0.5)); float cw = sz.x / n; float cx = mod(p.x, cw);
	vec3 o = vec3(cx, p.y, 0.0); vec3 inv = 1.0 / (d + vec3(equal(d, vec3(0.0))) * 1e-4);
	float tx = ((d.x > 0.0 ? cw : 0.0) - o.x) * inv.x; float ty = ((d.y > 0.0 ? 3.0 : 0.0) - o.y) * inv.y; float tz = 3.4 * inv.z;
	float t = min(tx, min(ty, tz)); vec3 h = o + d * t; vec3 room;
	if (t == tz) { room = shop_wall(clamp(h.x / cw, 0.0, 1.0), h.y, kind, px * 1.4); }
	else if (t == tx) { room = shop_mean(kind, h.y * 0.33) * 0.8; }
	else if (d.y < 0.0) { room = shop_mean(kind, 0.1) * (0.55 + 0.1 * step(0.5, fract(h.x * 0.8)) ); }
	else { room = vec3(0.9, 0.86, 0.78) * (0.35 + 1.4 * step(0.35, fract(h.x * 0.7)) * step(0.4, fract(h.z * 0.6))); }
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);
	// Marcos: zocalo, dintel, parantes y la puerta corrediza al medio
	float door = abs(p.x - sz.x * 0.5); float post = abs(mod(p.x - sz.x * 0.5 + 0.8, 1.6) - 0.8);
	float frame = max(1.0 - smoothstep(0.035, 0.035 + aa, abs(p.y - top)), 1.0 - smoothstep(0.03, 0.03 + aa, 0.8 - post));
	frame = max(frame, step(p.y, 0.30) * step(1.0, door)); frame = max(frame, (1.0 - smoothstep(0.02, 0.02 + aa, door)) * step(p.y, top));
	frame = max(frame, 1.0 - smoothstep(0.03, 0.03 + aa, min(p.x, sz.x - p.x)));
	float head = step(top + 0.03, p.y);
	vec3 a; vec3 e = vec3(0.0); float ro = 0.5; float me = 0.0;
	if (head > 0.5) {
		float band = smoothstep(top + 0.12 - aa, top + 0.12, p.y) * (1.0 - smoothstep(top + 0.62, top + 0.62 + aa, p.y));
		a = mix(vec3(0.16, 0.165, 0.17), tint * 0.8, band); e = tint * band * (q.y > 0.5 ? 0.9 : 0.05) * mix(0.12, 1.0, night);
	} else if (frame > 0.5) { a = vec3(0.05, 0.052, 0.056); me = 0.4; ro = 0.35; }
	else if (q.y > 0.5) {
		a = room * 0.28 * (1.0 - night * 0.6); ro = 0.05; e = room * mix(0.30, 1.05, night) * (1.0 - fr * 0.6);
	} else {      // persiana metalica
		float s = fract(p.y * 9.0); float bump = mix(smoothstep(0.0, 0.35, s) * (1.0 - smoothstep(0.75, 1.0, s)), 0.6, clamp(px * 9.0, 0.0, 1.0));
		a = mix(vec3(0.36, 0.37, 0.375), tint * 0.5 + 0.1, 0.12) * (0.55 + 0.45 * bump); me = 0.3; ro = 0.45;
	}
	ALBEDO = a; ROUGHNESS = mix(ro, 0.2, wetness * 0.3); METALLIC = me; SPECULAR = 0.5; AO = street_ao(wp); AO_LIGHT_AFFECT = 0.0;
	EMISSION = e * corriente(wp) + city_light(wp, wn) * a * 0.8;
}
