shader_type sky;
// Cielo: dispersion aproximada, disco solar, nubes a dos capas iluminadas por el sol, estrellas y luna.
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.07, 0.2, 0.5);
uniform vec3 horizon : source_color = vec3(0.55, 0.7, 0.85);
uniform vec3 ground_c : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 sun_c : source_color = vec3(1.0, 0.9, 0.75);
uniform vec3 cloud_lit : source_color = vec3(1.0);
uniform vec3 cloud_dark : source_color = vec3(0.45, 0.5, 0.58);
uniform vec3 glow_c : source_color = vec3(0.0);
uniform float energy = 1.0;
uniform float coverage : hint_range(0, 1) = 0.4;
uniform float cirrus : hint_range(0, 1) = 0.3;
uniform float sun_size = 0.9996;
uniform float haze = 0.25;
uniform float stars = 0.0;
void sky() {
	vec3 d = EYEDIR;
	vec3 s = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float mu = dot(d, s);
	float y = max(d.y, 0.0);
	vec3 col = mix(horizon, zenith, 1.0 - exp(-y * 3.6));
	float g = 0.76;
	float mie = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) * 0.08;
	col += sun_c * mie * haze * (0.35 + 0.65 * exp(-y * 4.0));
	col += glow_c * exp(-y * 5.5);
	if (stars > 0.0 && d.y > 0.0) {
		vec3 q = floor(d * 190.0);
		float h = fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		vec3 f = fract(d * 190.0) - 0.5;
		col += vec3(0.8, 0.88, 1.0) * step(0.9965, h) * smoothstep(0.42, 0.0, length(f)) * stars * smoothstep(0.02, 0.3, d.y) * fract(h * 713.0);
	}
	float disc = smoothstep(sun_size, sun_size + (1.0 - sun_size) * 0.35, mu);
	float cover = 0.0;
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.13);
		vec3 c1 = textureLod(cloud_tex, uv * 0.045 + 0.13, 0.0).rgb;
		vec3 c2 = textureLod(cloud_tex, uv * 0.19, 0.0).rgb;
		float dens = c1.r + (c2.r - 0.5) * 0.30 + (c2.g - 0.5) * 0.09;
		float th = mix(0.74, 0.26, coverage);
		float a = smoothstep(th, th + 0.24, dens);
		// Densidad hacia el sol: da volumen y bordes brillantes
		vec2 su = normalize(s.xz + 0.0001) * 0.030;
		float toward = textureLod(cloud_tex, uv * 0.045 + 0.13 + su, 0.0).r + (textureLod(cloud_tex, uv * 0.19 + su * 2.0, 0.0).r - 0.5) * 0.30;
		float light = clamp(0.62 + (dens - toward) * 3.6 - (dens - th) * 0.9, 0.0, 1.0);
		vec3 cc = mix(cloud_dark, cloud_lit, light);
		cc += sun_c * pow(max(mu, 0.0), 8.0) * (1.0 - a * 0.75) * 0.9 * haze * 2.0;
		float ci = smoothstep(0.5, 0.95, textureLod(cloud_tex, uv * vec2(0.025, 0.06) + 0.5, 0.0).b) * cirrus;
		float fade = smoothstep(0.01, 0.16, d.y);
		col = mix(col, cloud_lit, ci * 0.55 * fade);
		col = mix(col, cc, a * fade);
		cover = a * fade;
	}
	if (!AT_CUBEMAP_PASS) {
		col += sun_c * disc * 14.0 * (1.0 - cover);
	}
	if (d.y < 0.0) {
		col = mix(horizon, ground_c, smoothstep(0.0, -0.22, d.y));
	}
	COLOR = col * energy;
}
