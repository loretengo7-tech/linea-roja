shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/hito.gdshader
#define ANIME
// Monumentos de los barrios de Tokio en un solo material. COLOR.rgb = color, COLOR.a * 16 = tipo de superficie. UV en metros.
// 1 liso, 2 teja (UV.x a lo largo del alero), 3 luz calida, 4 madera, 5 piedra, 6 acero iluminado de noche, 7 dorado, 8 ventanal, 9 frente de edificio, 10 papel de farol, 11 cartel pintado con luz propia, 12 losas de sendero, 13 tierra pisada
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float show = 1.0;             // iluminacion especial de la torre: 0 apagada, 1 encendida
varying vec3 wpos;
varying flat float kind;
varying float tall;                   // alto sobre la base del monumento
void vertex() { tall = VERTEX.y; wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = floor(COLOR.a * 16.0 + 0.5); }
void fragment() {
	int k = int(kind);
	vec3 vn = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	vec3 alb = pow(COLOR.rgb, vec3(2.2)); vec3 emi = vec3(0.0); float rough = 0.75; float metal = 0.0; float self = 0.0;
	vec3 mac = texture(noise_tex, wpos.xz * 0.041 + wpos.y * vec2(0.013, 0.037)).rgb;
	if (k == 2) {
		float px = fwidth(UV.x) / 0.30; float far = clamp(1.0 - px * 1.6, 0.0, 1.0);
		float u = fract(UV.x / 0.30) * 6.2831; float row = fract(UV.y / 0.34);
		alb *= mix(0.78, 0.62 + 0.42 * (0.5 + 0.5 * cos(u)), far) * mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.16, row), far) * (0.75 + 0.5 * mac.g); rough = 0.45;
	} else if (k == 3) { emi = alb * mix(0.25, 3.2, night); alb *= 0.6; }
	else if (k == 4) { alb *= (0.62 + 0.55 * mac.r) * (1.0 - 0.30 * step(fract(UV.x / 0.24), 0.05) * clamp(1.0 - fwidth(UV.x) * 5.0, 0.0, 1.0)); rough = 0.7; }
	else if (k == 5) { vec2 t = UV / vec2(1.1, 0.55); t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); vec2 w = fwidth(t); float jn = (1.0 - smoothstep(0.0, 0.03 + w.y, min(f.y, 1.0 - f.y)) * smoothstep(0.0, 0.018 + w.x, min(f.x, 1.0 - f.x))) * clamp(1.0 - max(w.x, w.y) * 1.6, 0.0, 1.0); alb *= (0.60 + 0.35 * chash(floor(t)) * clamp(1.0 - max(w.x, w.y), 0.0, 1.0) + 0.3 * mac.r) * (1.0 - 0.45 * jn); rough = 0.88; }
	else if (k == 6) { rough = 0.5; self = 1.0; }
	else if (k == 7) { metal = 0.85; rough = 0.32; self = 0.35; }
	else if (k == 8 || k == 9) {
		vec2 s = k == 8 ? vec2(1.5, 3.0) : vec2(3.2, 3.6); vec2 c = floor(UV / s); vec2 f = fract(UV / s); vec2 w = fwidth(UV / s);
		float gl = smoothstep(0.05, 0.05 + w.x, f.x) * smoothstep(0.95, 0.95 - w.x, f.x) * smoothstep(k == 8 ? 0.05 : 0.22, (k == 8 ? 0.05 : 0.22) + w.y, f.y) * smoothstep(0.92, 0.92 - w.y, f.y); gl = mix(gl, 0.62, clamp(max(w.x, w.y) * 1.2 - 0.3, 0.0, 1.0));
		float on = step(0.28, chash(c + 3.7)); vec3 lt = mix(vec3(1.0, 0.80, 0.52), vec3(0.82, 0.92, 1.0), step(0.72, chash(c + 9.1)));
		emi = lt * gl * on * (0.55 + 0.45 * f.y) * mix(0.03, 1.15, night); alb = mix(alb, vec3(0.03, 0.04, 0.05), gl); rough = mix(0.7, 0.08, gl);
	} else if (k == 11) { emi = alb * mix(0.12, 0.95, night);
	} else if (k == 10) { float rib = 0.85 + 0.15 * cos(UV.y * 42.0); alb *= rib; emi = alb * mix(0.10, 1.9, night); }
	else if (k == 12) {      // losas desparejas con musgo en las juntas; el relieve sale del mismo dibujo
		if (n.y > 0.5) {
			vec2 q = wpos.xz * vec2(1.15, 1.35) + (mac.rg - 0.5) * 0.5; vec2 g = floor(q); vec2 f = q - g; float a = 9.0; float b = 9.0; vec2 ida = g; vec2 va = vec2(0.0); vec2 vb = vec2(0.0);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 r = o + 0.5 + (vec2(chash(g + o), chash(g + o + 7.3)) - 0.5) * 0.72 - f; float d = dot(r, r); if (d < a) { b = a; vb = va; a = d; va = r; ida = g + o; } else if (d < b) { b = d; vb = r; } }
			vec2 e = normalize(vb - va + 1e-4); float bd = dot(0.5 * (va + vb), e); float px = fwidth(wpos.x) + fwidth(wpos.z); float cer = clamp(1.3 - px * 9.0, 0.0, 1.0);
			float ju = (1.0 - smoothstep(0.03, 0.075 + px, bd)) * cer; float mu = texture(noise_tex, wpos.xz * 0.23).g; float gr = texture(noise_tex, wpos.xz * 0.9).r;
			alb *= (0.66 + 0.42 * chash(ida + 3.1) * mix(0.5, 1.0, cer) + 0.28 * (gr - 0.5) + 0.25 * (mac.r - 0.5)) * mix(vec3(1.06, 1.0, 0.92), vec3(0.94, 1.0, 1.05), chash(ida + 9.0));
			alb = mix(alb, mix(vec3(0.05, 0.085, 0.025), vec3(0.10, 0.09, 0.06), smoothstep(0.4, 0.6, mu)), clamp(ju * 0.9 + smoothstep(0.60, 0.72, mu) * smoothstep(0.25, 0.05, bd) * 0.7, 0.0, 1.0));
			vec3 nw = normalize(n + vec3(e.x, 0.0, e.y) * smoothstep(0.13, 0.04, bd) * 0.55 * cer + vec3(gr - 0.5, 0.0, mu - 0.5) * 0.18 * cer); vn = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		} else { alb *= 0.55 + 0.5 * mac.r; }
		rough = 0.86;
	}
	else if (k == 13) {      // tierra pisada: huellas blandas y piedritas
		float g1 = texture(noise_tex, wpos.xz * 0.17).r; float g2 = texture(noise_tex, wpos.xz * 0.83).g; float cer = clamp(1.2 - (fwidth(wpos.x) + fwidth(wpos.z)) * 12.0, 0.0, 1.0);
		vec2 q = wpos.xz * 7.0; vec2 g = floor(q); vec2 f = q - g - 0.5 - (vec2(chash(g), chash(g + 5.1)) - 0.5) * 0.5; float pi = smoothstep(0.30, 0.18, length(f) / (0.35 + 0.65 * chash(g + 2.0))) * step(0.72, chash(g + 8.0)) * cer;
		alb *= mix(vec3(0.70, 0.66, 0.60), vec3(1.0), smoothstep(0.30, 0.70, g1 * 0.6 + mac.r * 0.4)) * (0.82 + 0.36 * g2); alb = mix(alb, vec3(0.34, 0.32, 0.29) * (0.7 + 0.6 * chash(g + 1.0)), pi);
		vec3 nw = normalize(n + vec3(g2 - 0.5, 0.0, g1 - 0.5) * 0.30 * cer + vec3(f.x, 0.0, f.y) * pi * 1.4); vn = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz); rough = 0.95;
	}
	else { alb *= 0.78 + 0.35 * mac.r; }
#ifdef ANIME
	{
		vec2 pu = abs(n.y) > 0.6 ? wpos.xz : vec2(dot(wpos.xz, normalize(vec2(n.z, -n.x) + 1e-5)), wpos.y); vec4 q = texture(pint_pared, pu * 0.10);
		if (k != 3 && k != 10 && k != 11 && k != 8) { alb = pintar(vivo(alb, 1.25), q.r, 0.8); }
		if (k == 5) { vec2 t = UV / vec2(1.1, 0.55); t.x += 0.5 * step(1.0, mod(t.y, 2.0)); vec2 f = fract(t); alb *= mix(vec3(1.16, 1.0, 0.84), vec3(0.84, 0.96, 1.16), chash(floor(t) + 5.0)); alb *= 1.0 + 0.40 * (smoothstep(0.84, 0.90, f.y) * smoothstep(0.98, 0.95, f.y) + 0.6 * smoothstep(0.08, 0.05, f.x) * step(0.02, f.x)) - 0.25 * smoothstep(0.16, 0.05, f.y); }
		if (k == 2) { float row = fract(UV.y / 0.34); alb *= 1.0 + 0.55 * smoothstep(0.80, 0.90, row) - 0.25 * smoothstep(0.25, 0.0, row); alb = mix(alb, alb * vec3(0.85, 1.0, 1.25), 0.6); }
		rough = max(rough, 0.8); metal *= 0.2;
	}
#endif
	vec3 li = city_light(wpos, n);
	// Reflectores al pie: de noche los monumentos se ven encendidos desde lejos
	float up = (0.20 + 0.80 * clamp(0.55 - n.y * 0.85, 0.0, 1.0) * (0.45 + 0.55 * abs(dot(n.xz, vec2(0.42, 0.91))))) * mix(0.34, 1.0, exp(-max(tall, 0.0) * 0.075)) * (0.55 + 0.75 * mac.b);
	emi += alb * vec3(1.0, 0.80, 0.56) * night * (k == 6 ? 1.55 * show * (0.75 + 0.35 * mac.r) : (k == 3 || k == 8 || k == 9 || k >= 10 ? 0.0 : (k == 2 ? 0.05 : 0.30 + self) * up));
	ALBEDO = alb; ROUGHNESS = mix(rough, 0.25, wetness * step(0.5, n.y)); METALLIC = metal; SPECULAR = 0.4; NORMAL = vn;
	EMISSION = emi * corriente(wpos) + li * alb;
}
