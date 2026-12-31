// Autos con atlas (ver tools/import_pack.py). UV2.x = codigo de pieza.
#include "res://shaders/city.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool color = false;         // atlas a todo color (tools/autos_anime.py): las opticas se reconocen por lugar y tono
uniform vec2 punta = vec2(2.0, 0.6);   // medio largo y medio ancho
uniform bool moto = false;          // tools/motos.py: rugosidad y metal en su propia textura, luces marcadas por pieza
uniform sampler2D brillo : filter_linear_mipmap, repeat_disable;
varying vec3 wp; varying float lx; varying vec3 lp;
void shade(vec2 uv, float cd, vec3 paint, float pm, float pg, float brk, float lit, float turn, float dirt, float dmg, vec3 nv, vec3 vv, out vec3 a, out float ro, out float me, out float cc, out vec3 e) {
	int c = int(cd + 0.5);
	vec4 t = texture(atlas, uv);
	if (color) t.a = smoothstep(0.35, 0.75, t.a);
	float lum = t.r * t.r;
	vec3 neutral = color ? t.rgb * t.rgb * 0.80 : vec3(lum * 0.9 + 0.004);
	a = mix(neutral, paint * (0.18 + 0.82 * lum), t.a);
	me = mix(t.g * 0.9, pm * 0.75, t.a); ro = mix(clamp(1.0 - t.b, 0.12, 0.95), mix(0.62, 0.24, pg), t.a); cc = t.a * pg; e = vec3(0.0);
	if (color) {
		me = 0.0; ro = mix(0.55, 0.3, t.a);
		float k = (1.0 - t.a) * step(punta.y * 0.42, abs(lp.x)) * step(0.35, lp.y) * float(c == 0);
		float hi = max(t.r, max(t.g, t.b));
		float far_ = k * step(lp.z, -punta.x + 0.62) * smoothstep(0.55, 0.75, min(t.r, t.b)), cola = k * step(punta.x - 0.5, lp.z) * smoothstep(0.15, 0.3, t.r - max(t.g, t.b));
		e = vec3(1.0, 0.95, 0.86) * lit * 2.6 * far_ + vec3(1.0, 0.03, 0.015) * (0.8 * lit + 1.8 * brk) * cola;
		if (abs(turn) > 0.3) { e += vec3(1.0, 0.36, 0.0) * 2.4 * max(far_, cola) * step(0.0, turn > 1.5 ? 1.0 : lx * turn) * step(0.5, fract(TIME * 1.4)); }
	}
	if (moto) { vec3 q = texture(brillo, uv).rgb; me = mix(q.b, pm * 0.5, t.a); ro = mix(clamp(q.g, 0.14, 0.95), mix(0.55, 0.22, pg), t.a); e = vec3(0.0); }
	float fr = pow(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 4.0);
	if (c == 1) { a = vec3(0.012, 0.015, 0.018); ro = 0.05; me = 0.0; cc = 0.0; }
	else if (c >= 2) {
		float l = 0.25 + 0.9 * lum; cc = 1.0; ro = 0.15; me = 0.0;
		if (c == 2) { a = vec3(0.75) * l; e = vec3(1.0, 0.95, 0.86) * lit * 6.5 * l; }
		else if (c == 3 || c == 5) { a = vec3(0.42, 0.012, 0.01) * (0.45 + 0.6 * l);      // la marcha atras (5) venia salteada por triangulo y dejaba el foco como un mosaico
		 e = vec3(1.0, 0.03, 0.015) * (1.5 * lit + 6.5 * brk) * l; }
		else if (c == 4) { a = vec3(0.7, 0.24, 0.02) * l; e = vec3(1.0, 0.36, 0.0) * 7.0 * l * step(0.3, abs(turn)) * step(0.0, turn > 1.5 ? 1.0 : lx * turn) * step(0.5, fract(TIME * 1.4)); }
		else { a = vec3(0.95, 0.75, 0.25); e = vec3(1.0, 0.72, 0.22) * (0.5 + 2.2 * lit); }
	}
	if (dirt > 0.01 || dmg > 0.01) {
		float d = texture(noise_tex, lp.zy * 0.55 + lp.x * 0.2).b; float s = texture(noise_tex, lp.zy * vec2(2.7, 0.7)).g;
		float k = dirt * smoothstep(0.75 - dirt * 0.6, 1.0, d + dirt * 0.25 + 0.35 * smoothstep(0.9, 0.2, lp.y));
		a = mix(a, vec3(0.13, 0.10, 0.07), k); ro = mix(ro, 0.9, k); cc *= 1.0 - k; e *= 1.0 - 0.5 * k;
		float r = smoothstep(1.02 - dmg * 0.55, 1.08 - dmg * 0.5, s + d * 0.35) * float(c == 0) * step(0.02, dmg);      // el oxido es de los golpes, no de la tierra
		a = mix(a, vec3(0.16, 0.06, 0.03) * (0.5 + d), r); ro = mix(ro, 0.85, r); cc *= 1.0 - r;
	}
}
