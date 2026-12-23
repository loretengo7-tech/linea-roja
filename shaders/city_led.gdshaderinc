// Iluminacion arquitectonica: cada torre corre uno de ocho programas de LED sobre sus parantes y losas.
const vec3 LED_PAL[8] = { vec3(1.0, 0.58, 0.16), vec3(0.04, 0.72, 1.0), vec3(1.0, 0.10, 0.52), vec3(1.0, 0.09, 0.05), vec3(0.10, 0.26, 1.0), vec3(1.0, 0.80, 0.55), vec3(0.46, 0.18, 1.0), vec3(0.06, 1.0, 0.58) };
uniform sampler2D ads_tex : source_color, filter_linear_mipmap, repeat_disable;
// Linea periodica con cobertura exacta: de lejos conserva la energia en vez de titilar
float pline(float x, float w, float fw) {
	float d = abs(fract(x + 0.5) - 0.5);
	return mix(smoothstep(w + fw * 0.8, max(w - fw * 0.8, 0.0), d), 2.0 * w, clamp(fw * 1.6 - 0.35, 0.0, 1.0));
}
vec3 led_program(int pr, vec3 a, vec3 b, vec2 p, float wy, vec2 dm, vec2 cs, vec2 fw, float sd) {
	float cx = floor(p.x / cs.x + 0.5);
	float col = pline(p.x / cs.x, 0.085 / cs.x, fw.x);
	float row = pline(p.y / cs.y, 0.10 / cs.y, fw.y);
	float t = TIME;
	if (pr == 0) {            // cascada: gotas de luz que bajan por los parantes
		float h = fract(sin(cx * 12.9898 + sd * 78.2) * 43758.5);
		float q = fract(wy / 44.0 + t * (0.10 + 0.05 * h) + h);
		return mix(a, b, step(0.6, h)) * col * (0.35 + 4.2 * exp(-q * 5.0)) + a * row * 0.10;
	} else if (pr == 1) {     // ola de color que sube en diagonal
		float w = 0.5 + 0.5 * sin(wy * 0.085 - t * 0.75 + p.x * 0.07 + sd * 6.0);
		return mix(a, b, w) * (col * (0.4 + 2.4 * w * w) + row * 0.55 * (1.0 - w));
	} else if (pr == 2) {     // ecualizador
		float g = floor(cx / 2.0);
		float n = 0.42 + 0.26 * sin(t * 1.3 + g * 1.7 + sd * 9.0) + 0.22 * sin(t * 2.1 - g * 0.9);
		float v = p.y / dm.y;
		return mix(a, b, v) * (col * 1.2 + row * 1.3) * (0.10 + 1.1 * smoothstep(n + 0.015, n - 0.015, v)) + b * row * 2.4 * smoothstep(0.03, 0.0, abs(v - n));
	} else if (pr == 3) {     // baño dorado por terrazas, como las casas colgantes del rio
		float z = fract(p.y / (cs.y * 3.0)) * cs.y * 3.0;
		float r3 = pline(p.y / (cs.y * 3.0), 0.11 / (cs.y * 3.0), fwidth(p.y) / (cs.y * 3.0));
		return a * (exp(-z * 0.34) * 0.42 + r3 * 3.2 + col * 0.35) + b * row * 0.22;
	} else if (pr == 4) {     // la fachada entera es una pantalla que recorre un anuncio
		float s = dm.x * 0.92; vec2 u = vec2((p.x - dm.x * 0.5) / s + 0.5, 1.0 - fract(p.y / s - t * 0.018));
		float slot = floor(t / 14.0 + sd * 8.0); float c = floor(fract(sin(slot * 7.13 + sd * 41.0) * 437.5) * 8.0);
		vec2 o = vec2(mod(c, 4.0), floor(c / 4.0));
		vec3 im = textureLod(ads_tex, (o + clamp(u, 0.006, 0.994)) / vec2(4.0, 2.0), clamp(log2(max(fwidth(p.x), fwidth(p.y)) / s * 512.0), 0.0, 6.0)).rgb;
		float dots = mix(0.45 + 0.75 * smoothstep(0.42, 0.2, length(fract(p * 2.2) - 0.5)), 0.85, clamp(fwidth(p.x) * 5.0, 0.0, 1.0));
		return im * im * 1.25 * dots * step(abs(u.x - 0.5), 0.5) * mix(0.55, 1.0, col * 4.0 > 1.0 ? 1.0 : 0.4) + a * col * 0.25;
	} else if (pr == 5) {     // contorno y corona
		float ex = min(p.x, dm.x - p.x); float e = smoothstep(0.42, 0.18, abs(ex - 0.4));
		float r5 = pline(p.y / (cs.y * 5.0), 0.10 / (cs.y * 5.0), fwidth(p.y) / (cs.y * 5.0));
		float pulse = 0.75 + 0.25 * sin(t * 0.6 + sd * 6.0);
		return mix(a, vec3(1.0), 0.15) * e * 4.2 + b * r5 * 2.2 * pulse + a * col * 0.35;
	} else if (pr == 6) {     // rombos
		float u1 = (p.x + p.y * 0.55) / 7.0; float u2 = (p.x - p.y * 0.55) / 7.0;
		float d1 = pline(u1, 0.020, fwidth(u1)); float d2 = pline(u2, 0.020, fwidth(u2));
		float w = 0.5 + 0.5 * sin(wy * 0.05 + t * 0.5 + sd * 5.0);
		return (d1 * mix(a, b, w) + d2 * mix(b, a, w)) * 2.8 + a * row * 0.16;
	}
	return a * row * 0.08;
}
