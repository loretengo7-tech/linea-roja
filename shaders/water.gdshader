shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
#include "res://shaders/city.gdshaderinc"
uniform sampler2D n_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.01, 0.055, 0.085);
uniform vec3 shallow : source_color = vec3(0.04, 0.22, 0.22);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	vec3 a = texture(n_tex, p * 0.021 + TIME * vec2(0.010, 0.006)).rgb;
	vec3 b = texture(n_tex, p.yx * 0.0067 - TIME * vec2(0.004, 0.0055)).rgb;
	vec3 c = texture(n_tex, p * 0.093 + TIME * vec2(-0.02, 0.013)).rgb;
	float dist = clamp(-VERTEX.z / 900.0, 0.0, 1.0);
	vec2 n = (a.rg + b.rg * 1.4 + c.rg * 0.6 - 1.5) * mix(0.55, 0.16, dist);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n.x, 0.0, n.y, 0.0)).xyz);
	float shore = COLOR.r;
	float wave = sin(shore * 26.0 - TIME * 0.9 + texture(noise_tex, p * 0.008).r * 9.0);
	float foam = smoothstep(0.55, 1.0, shore) * smoothstep(0.35, 0.95, wave) * smoothstep(0.42, 0.62, texture(noise_tex, p * 0.06 + TIME * 0.01).b);
	foam += smoothstep(0.80, 0.9, a.b * 0.5 + b.b * 0.5) * 0.0;
	ALBEDO = mix(mix(deep, shallow, shore * 0.8), vec3(0.85), foam);
	ROUGHNESS = mix(0.09 + dist * 0.16, 0.8, foam);
	SPECULAR = 0.55;
	METALLIC = 0.0;
	if (night * city_k > 0.02) {      // la costa encendida se estira sobre el agua en columnas de color
		vec3 r = reflect((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz, normalize(vec3(n.x * 0.35, 1.0, n.y * 0.35)));
		r.y = max(r.y, 0.004); vec3 e = vec3(0.0);
		if (r.z < 0.0 && wp.z > 395.0) {
			for (int i = 0; i < 2; i++) {
				float z = i == 0 ? 352.0 : 150.0; float t = (wp.z - z) / -r.z; vec2 h = vec2(wp.x + r.x * t, z); float y = r.y * t;
				vec4 f = textureLod(city_face, map_uv(h), 0.0); float c = chash(vec2(floor(h.x / 3.0), float(i)));
				e = mix(e, f.rgb * (0.35 + 1.2 * c), smoothstep(f.a * 340.0 + 14.0, f.a * 340.0 - 14.0, y) * step(0.01, f.a) * (i == 0 ? 1.0 : step(dot(e, vec3(1.0)), 0.02)));
			}
		} else if (r.z > 0.0) {
			float t = (1700.0 - wp.z) / r.z; float x = wp.x + r.x * t; float y = r.y * t; float xw = x / 42.0 + (n.x - 0.0) * 0.6; float id = floor(xw); float hh = chash(vec2(id, 4.0)); float edge = smoothstep(0.0, 0.28, fract(xw)) * smoothstep(1.0, 0.72, fract(xw));
			vec3 pc = hh < 0.3 ? vec3(1.0, 0.55, 0.16) : (hh < 0.55 ? vec3(0.05, 0.7, 1.0) : (hh < 0.8 ? vec3(1.0, 0.12, 0.5) : vec3(0.45, 0.2, 1.0)));
			e = pc * (1.0 - 0.9 * rain_amount) * smoothstep(60.0 + 190.0 * hh, 20.0, y) * step(0.35, chash(vec2(id, 9.0))) * 0.40 * edge * (0.6 + 0.8 * chash(vec2(floor(t / 9.0), id)));
		}
		float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 4.0);
		EMISSION = (e * fr * 1.5 + glow_at(wp.xz) * 0.02) * night * (1.0 - foam);
	}
}
