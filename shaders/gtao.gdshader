shader_type spatial;
// Oclusion ambiental GTAO (Jimenez y otros, 2016): busca el horizonte a los dos lados de cada corte e integra con la normal. Se multiplica
// sobre lo ya dibujado, antes de lo transparente. Los cuatro pixeles de cada bloque miran en direcciones distintas y se promedian.
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mul, cull_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float radio = 1.3;        // metros
uniform float fuerza = 1.25;
uniform float lejos = 70.0;       // a partir de aca no se calcula
uniform int cortes = 2;
uniform int pasos = 5;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
vec3 en(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, max(texture(depth_tex, uv).r, 1e-7), 1.0); return v.xyz / v.w; }
void fragment() {
	float ao = 1.0; vec3 p = en(SCREEN_UV, INV_PROJECTION_MATRIX); float d = -p.z;
	if (texture(depth_tex, SCREEN_UV).r > 0.0 && d < lejos) {
		vec2 px = 1.0 / VIEWPORT_SIZE;
		// normal con el vecino mas parecido de cada lado: no se dobla en los bordes
		vec3 r = en(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - p; vec3 l = p - en(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		vec3 u = en(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - p; vec3 b = p - en(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		vec3 n = normalize(cross(abs(r.z) < abs(l.z) ? r : l, abs(u.z) < abs(b.z) ? u : b)); vec3 v = normalize(-p); if (dot(n, v) < 0.0) { n = -n; }
		float r_px = clamp(radio * abs(PROJECTION_MATRIX[1][1]) / d * 0.5 * VIEWPORT_SIZE.y, 4.0, 0.16 * VIEWPORT_SIZE.y);
		vec2 q = mod(floor(FRAGCOORD.xy), 2.0); float gira = (q.x + 2.0 * q.y) * 0.25; float sal = fract(gira * 2.5 + 0.35); float sum = 0.0;
		for (int c = 0; c < cortes; c++) {
			float f = (float(c) + gira) / float(cortes) * PI; vec2 o = vec2(cos(f), sin(f));
			vec3 dir = vec3(o.x, o.y * sign(INV_PROJECTION_MATRIX[1][1]), 0.0); vec3 od = dir - v * dot(dir, v); vec3 eje = normalize(cross(dir, v));
			vec3 np = n - eje * dot(n, eje); float ln = max(length(np), 1e-4); float g = sign(dot(od, np)) * acos(clamp(dot(np, v) / ln, -1.0, 1.0));
			vec2 h = vec2(-1.0);
			for (int s = 0; s < pasos; s++) {
				float t = (float(s) + sal) / float(pasos); vec2 w = o * (t * t * r_px + 1.5) * px;
				vec3 a = en(SCREEN_UV - w, INV_PROJECTION_MATRIX) - p; vec3 e = en(SCREEN_UV + w, INV_PROJECTION_MATRIX) - p; float la = length(a); float le = length(e);
				h.x = max(h.x, mix(-1.0, dot(a, v) / la, clamp(2.0 - 2.0 * la / radio, 0.0, 1.0))); h.y = max(h.y, mix(-1.0, dot(e, v) / le, clamp(2.0 - 2.0 * le / radio, 0.0, 1.0)));
			}
			float h1 = g + max(-acos(clamp(h.x, -1.0, 1.0)) - g, -PI * 0.5); float h2 = g + min(acos(clamp(h.y, -1.0, 1.0)) - g, PI * 0.5);
			sum += ln * 0.25 * ((-cos(2.0 * h1 - g) + cos(g) + 2.0 * h1 * sin(g)) + (-cos(2.0 * h2 - g) + cos(g) + 2.0 * h2 * sin(g)));
		}
		float fino = smoothstep(0.05, 0.16, min(abs(r.z), abs(l.z)));      // una hoja de pasto de un pixel no tiene hueco que oscurecer
		ao = mix(pow(clamp(sum / float(cortes), 0.05, 1.0), fuerza), 1.0, max(fino, smoothstep(lejos * 0.55, lejos, d)));
	}
	vec2 m = mod(floor(FRAGCOORD.xy), 2.0) - 0.5; float junto = 1.0 - smoothstep(0.02, 0.06, fwidth(d) / max(d, 0.1));
	ao -= dFdx(ao) * m.x * junto; ao -= dFdy(ao) * m.y * junto;
	ALBEDO = mix(vec3(0.14, 0.13, 0.17), vec3(1.0), clamp(ao, 0.0, 1.0));      // el hueco nunca queda negro
}
