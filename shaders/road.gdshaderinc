// Asfalto: UV = (lateral en metros, distancia en metros); UV2 = (semiancho, linea de carrera).
global uniform float wetness;
global uniform float night;
global uniform float rain_amount;
#ifndef ANIME
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D nh_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform int line_style = 0;          // 0 ruta, 1 ciudad, 2 autodromo
uniform vec3 center_color : source_color = vec3(0.9, 0.62, 0.12);
uniform float lamp_spacing = 0.0;
uniform vec3 lamp_color = vec3(1.0, 0.72, 0.42);
uniform float tunnel_period = 8.0;
varying vec3 wpos;
varying float open_sky;

float line_mask(float x, float at, float hw) {
	float w = fwidth(x) + 0.004;
	return smoothstep(hw + w, hw - w, abs(x - at));
}

// Luz analitica de una luminaria en coordenadas de pista (difusa + reflejo estirado sobre el agua)
vec3 lamp(vec3 d, vec3 n, vec3 v, float rough, vec3 alb, float wetk, vec3 col, float power) {
	float l2 = dot(d, d);
	vec3 l = d * inversesqrt(l2);
	float ndl = max(dot(n, l), 0.0);
	float att = power / l2;
	vec3 h = normalize(l + v);
	float ndh = max(dot(n, h), 0.0);
	float a = max(rough * rough, 0.02);
	float g = a / (ndh * ndh * (a * a - 1.0) + 1.0);
	float spec = g * g * 0.08;
	return col * att * ndl * (alb + spec * (0.35 + wetk));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	open_sky = COLOR.r;
}

void road_surface(vec2 uv, vec2 uv2, vec3 view_ts, out vec3 alb, out vec3 nrm, out float rough, out float spec, out vec3 emit, out float puddle) {
	float hw = uv2.x;
	vec2 p = uv;
	vec4 macro = texture(noise_tex, p * vec2(0.021, 0.0113));
	vec4 mid = texture(noise_tex, p * vec2(0.13, 0.071));
#ifdef ANIME
	vec3 nh = vec3(0.5); macro = mix(macro, vec4(0.5), 0.6); mid = mix(mid, vec4(0.5), 0.4);
	alb = pintar(vec3(0.105, 0.107, 0.128) * tint, texture(pint_piso, p * 0.075).r * 0.72 + texture(pint_piso, p.yx * 0.23 + 0.4).r * 0.28, 0.75);
#else
	vec3 a = texture(albedo_tex, p * 0.31).rgb;
	vec3 nh = texture(nh_tex, p * 0.31).rgb;
	// Segunda escala para romper la repeticion
	a = mix(a, texture(albedo_tex, p.yx * 0.083 + 0.37).rgb, 0.42);
	alb = a * a * tint * (0.62 + 0.75 * macro.r) * 0.95;
#endif
	rough = 0.88 - 0.12 * nh.b;
	// Goma acumulada: dos huellas alrededor de la linea de carrera
	float off = abs(uv.x - uv2.y);
	float groove = exp(-pow((off - 0.8) / 0.42, 2.0)) * (line_style == 2 ? 0.5 : 0.26) * (0.5 + mid.g);
	alb *= 1.0 - groove;
	rough -= groove * 0.25;
	// Parches y juntas de reparacion
	float patch_k = smoothstep(0.62, 0.64, texture(noise_tex, floor(p / vec2(3.1, 9.0)) * 0.137).g);
	alb *= mix(1.0, 0.82, patch_k * (line_style == 2 ? 0.0 : 1.0));
	// Pintura
	float worn = 0.55 + 0.45 * smoothstep(0.38, 0.55, mid.b + nh.b * 0.3);
	float white = line_mask(abs(uv.x), hw - 0.32, line_style == 2 ? 0.09 : 0.075);
	float mid_l = 0.0;
	if (line_style == 0) {
		mid_l = max(line_mask(abs(uv.x), 0.14, 0.06), 0.0);
	} else if (line_style == 1) {
		float dash = step(fract(uv.y / 10.0), 0.5);
		white = max(white, line_mask(abs(uv.x), hw / 3.0, 0.07) * dash);
	}
	vec3 paint_c = mix(vec3(0.78), center_color, step(white, mid_l) * step(0.01, mid_l));
	float paint_m = max(white, mid_l) * worn;
	alb = mix(alb, paint_c * (0.75 + 0.3 * macro.g), paint_m);
	rough = mix(rough, 0.55, paint_m);
	vec3 n = vec3(nh.rg * 2.0 - 1.0, 0.0);
	// Agua: primero oscurece, despues llena los huecos y forma charcos
	float w = wetness * open_sky;
	float height = nh.b * 0.35 + macro.g * 0.75 + mid.r * 0.3 - 0.25 * smoothstep(hw * 0.55, hw, abs(uv.x)) + groove * -0.25;
	puddle = smoothstep(0.60, 0.40, height + (1.0 - w) * 0.8) * w;
	alb *= mix(1.0, 0.42, w * (1.0 - paint_m * 0.5));
	rough = mix(rough, 0.34, w);
	rough = mix(rough, 0.045, puddle);
	n *= mix(1.0, 0.45, w) * (1.0 - puddle);
	if (rain_amount > 0.01 && puddle > 0.05) {
		// Anillos de las gotas
		vec2 q = p * 2.3;
		vec2 c = floor(q);
		float rnd = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
		float tt = fract(TIME * 1.4 + rnd);
		vec2 d = fract(q) - 0.5 - (vec2(rnd, fract(rnd * 7.31)) - 0.5) * 0.5;
		float r = length(d);
		float ring = sin((r - tt * 0.45) * 60.0) * exp(-abs(r - tt * 0.45) * 26.0) * (1.0 - tt);
		n.xy += d / max(r, 0.01) * ring * 0.7 * puddle * rain_amount;
	}
	n.z = 1.0;
	nrm = normalize(n);
	spec = mix(0.32, 0.5, w);
	emit = vec3(0.0);
	vec3 nt = vec3(nrm.x * 0.5, nrm.y * 0.5, 1.0);
	nt = normalize(nt);
	if (lamp_spacing > 0.0 && night > 0.01 && open_sky > 0.5) {
		float s = uv.y - lamp_spacing * 0.5;
		float k = floor(s / lamp_spacing);
		for (int i = -1; i <= 2; i++) {
			float id = k + float(i);
			float side = mod(id, 2.0) < 0.5 ? 1.0 : -1.0;
			vec3 d = vec3(side * (hw - 0.4) - uv.x, id * lamp_spacing - s, 8.0);
			emit += lamp(d, nt, view_ts, rough, alb, w, lamp_color, 420.0) * night;
		}
	}
	if (open_sky < 0.5) {
		// Tunel: tiras de luz en el techo
		float sy = uv.y - tunnel_period * floor(uv.y / tunnel_period + 0.5);
		for (int i = -1; i <= 1; i += 2) {
			vec3 d = vec3(float(i) * hw * 0.68 - uv.x, clamp(-sy, -9.0, 9.0) * 0.35, 5.6);
			emit += lamp(d, nt, view_ts, rough, alb, 0.25, vec3(1.0, 0.80, 0.55), 70.0);
		}
	}
}
