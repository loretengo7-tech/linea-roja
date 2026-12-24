shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/road_ssr.gdshader
#define ANIME
// Variante Alta/Ultra: reflejos en espacio de pantalla sobre asfalto mojado (trazado propio; el renderer Mobile no trae SSR).
render_mode depth_draw_always, specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/road.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform int steps = 18;

float view_z(vec2 uv, mat4 inv) {
	vec4 p = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return p.z / p.w;
}

void fragment() {
	vec3 alb; vec3 n; float r; float sp; vec3 em; float pd;
	vec3 up = NORMAL;
	vec3 bt = normalize(cross(NORMAL, TANGENT));
	vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, bt), dot(VIEW, NORMAL));
	road_surface(UV, UV2, v, alb, n, r, sp, em, pd);
	NORMAL = normalize(TANGENT * n.x * 0.6 + bt * n.y * 0.6 + up * n.z);
	float w = wetness * open_sky;
	float mask = 0.0;
	vec3 col = vec3(0.0);
	if (w > 0.05) {
		vec3 rn = normalize(mix(up, NORMAL, 0.10 + 0.22 * (1.0 - pd)));
		vec3 dir = reflect(-VIEW, rn);
		vec3 o = VERTEX + up * 0.03;
		float len = 0.35;
		float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec3 p = o + dir * len * jitter;
		vec2 uv = vec2(0.0);
		for (int i = 0; i < steps; i++) {
			vec3 last = p;
			p += dir * len;
			len *= 1.30;
			vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
			uv = c.xy / c.w * 0.5 + 0.5;
			if (c.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
			float z = view_z(uv, INV_PROJECTION_MATRIX);
			float dz = z - p.z;
			if (dz > 0.0) {
				if (dz < len * 1.6 + 0.4) {
					vec3 a = last; vec3 b = p;
					for (int k = 0; k < 5; k++) {
						vec3 m = (a + b) * 0.5;
						vec4 mc = PROJECTION_MATRIX * vec4(m, 1.0);
						uv = mc.xy / mc.w * 0.5 + 0.5;
						if (view_z(uv, INV_PROJECTION_MATRIX) > m.z) { b = m; } else { a = m; }
					}
					vec2 e = smoothstep(vec2(0.0), vec2(0.12, 0.10), uv) * smoothstep(vec2(0.0), vec2(0.12, 0.04), 1.0 - uv);
					mask = e.x * e.y;
					float lod = mix(3.6, 0.6, pd) + clamp(float(i) * 0.09, 0.0, 1.5);
					col = textureLod(screen_tex, uv, lod).rgb;
				}
				break;
			}
		}
	}
	float fres = 0.035 + 0.965 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 5.0);
	float k = mask * w * mix(0.55, 1.0, pd);
	ALBEDO = alb; ROUGHNESS = r; METALLIC = 0.0;
	SPECULAR = sp * (1.0 - k * 0.85);
	EMISSION = em + min(col, vec3(6.0)) * clamp(fres * 1.5, 0.0, 1.0) * k;
	AO = mix(0.04, 1.0, open_sky); AO_LIGHT_AFFECT = 1.0 - open_sky;
}
