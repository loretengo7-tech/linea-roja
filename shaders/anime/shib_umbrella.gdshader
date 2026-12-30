shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_umbrella.gdshader
#define ANIME
// Paraguas de la multitud: mismo movimiento que su dueno (shib_people). COLOR de la instancia = lugar de la mano y variante.
render_mode cull_disabled, depth_draw_opaque, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
uniform float clock = 0.0;
uniform float reach = 110.0;
uniform vec4 push[4];
varying vec3 wp; varying flat float kind; varying float cloth;
void vertex() {
	float t = max(clock - INSTANCE_CUSTOM.x, 0.0); float sp = INSTANCE_CUSTOM.y;
	cloth = UV2.x;
	vec3 v = VERTEX + COLOR.rgb + vec3(0.0, 0.012 * sin(t * 9.0) * step(0.01, sp), 0.0); kind = COLOR.a; vec3 m = NORMAL;
	float g = INSTANCE_CUSTOM.z * (1.0 - smoothstep(0.0, 0.45, t)); float s = sin(g); float k = cos(g);
	v.xz = vec2(v.x * k + v.z * s, v.z * k - v.x * s);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz - MODEL_MATRIX[2].xyz / sc * sp * t;
	vec2 off = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 d = at.xz - push[i].xy; float l = length(d);
		if (l < push[i].z && abs(at.y - push[i].w) < 2.5) { off += (l > 0.01 ? d / l : vec2(1.0, 0.0)) * (push[i].z - l); }
	}
	if (viento > 0.2) {      // las rafagas lo vuelcan sobre la mano y, si son fuertes, le dan vuelta el borde
		float raf = smoothstep(0.2, 1.0, viento) * clamp(0.15 + 1.0 * rafaga(at.xz) + 0.12 * sin(TIME * 2.3 + fract(INSTANCE_CUSTOM.w) * 6.3), 0.0, 1.0);
		vec3 mano = COLOR.rgb; mano.xz = vec2(mano.x * k + mano.z * s, mano.z * k - mano.x * s);
		vec3 dir = normalize(vec3(aire.x, 0.0, aire.y) * mat3(MODEL_MATRIX)); vec3 q = v - mano; float y = max(q.y, 0.0); float a = 0.42 * raf;
		q += dir * y * sin(a) - vec3(0.0, 1.0, 0.0) * (y * (1.0 - cos(a)) + dot(q, dir) * sin(a)); 
		float borde = cloth * smoothstep(0.25, 0.56, length((VERTEX).xz)); q.y += borde * (0.16 * smoothstep(0.75, 1.0, raf) + 0.02 * raf * sin(TIME * 23.0 + atan(VERTEX.z, VERTEX.x) * 5.0));
		v = mano + q;
	}
	v *= 1.0 - smoothstep(reach * 0.85, reach * 0.95, distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz));
	VERTEX = v + (vec3(off.x, 0.0, off.y) * mat3(MODEL_MATRIX)) / (sc * sc) - vec3(0.0, 0.0, sp * t / sc);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 c = kind < 0.55 ? vec3(0.62, 0.66, 0.70) : kind < 0.7 ? vec3(0.02) : kind < 0.82 ? vec3(0.35, 0.02, 0.03) : kind < 0.92 ? vec3(0.02, 0.05, 0.18) : vec3(0.5, 0.42, 0.10);
	if (cloth < 0.5) { c = vec3(0.4); }
	// El plastico deja ver a traves: trama ordenada en vez de transparencia, que en el telefono cuesta mucho mas
	if (kind < 0.55 && cloth > 0.5) {
		float rib = abs(fract(UV.x) - 0.5) * 2.0; float edge = max(smoothstep(0.9, 1.0, rib), smoothstep(1.93, 2.0, UV.y));
		ivec2 q = ivec2(FRAGCOORD.xy) & ivec2(1); float th = float((q.x ^ q.y) * 2 + q.y) * 0.25 + 0.125;
		if (0.42 + edge < th) { discard; }
	}
	ALBEDO = c; ROUGHNESS = 0.12; SPECULAR = 0.6;
	EMISSION = city_light(wp, wn) * (c + 0.05);
}
