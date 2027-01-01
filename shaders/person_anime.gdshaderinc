// Persona de estilo anime (tools/build_vroid.py): un atlas, zonas por vertice y luz de dos tonos. La cara recibe la sombra suave para que no se manche.
#include "res://shaders/city.gdshaderinc"
#include "res://shaders/tope.gdshaderinc"
#include "res://shaders/vuelo.gdshaderinc"
#ifndef ROSTRO
#include "res://shaders/tela_viva.gdshaderinc"
#endif
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.0);
uniform vec4 bottom : source_color = vec4(0.0);
uniform vec4 shoes : source_color = vec4(0.0);
uniform vec4 hair : source_color = vec4(0.0);
uniform vec4 skin : source_color = vec4(0.0);
uniform vec4 iris : source_color = vec4(0.0);
uniform vec3 top_ref = vec3(0.3);
uniform vec3 bottom_ref = vec3(0.3);
uniform vec3 shoes_ref = vec3(0.3);
uniform vec3 hair_ref = vec3(0.3);
uniform vec3 skin_ref = vec3(0.8, 0.55, 0.42);
uniform vec3 iris_ref = vec3(0.2);
uniform bool pelo = false;
uniform float gorro = 100.0; uniform float visera = 100.0;      // con gorra o gorro puesto, el pelo que queda adentro no se dibuja: si no, asoma por los costados
uniform bool con_casco = false; uniform mat4 casco; uniform mat4 casco_inv;      // casco de moto puesto (src/people/casco.gd): del pelo al casco y de vuelta
uniform vec4 laca : source_color = vec4(0.0);        // color de la banda de brillo del pelo; la forma va en la transparencia del dibujo
uniform vec4 mechon : source_color = vec4(0.0);      // segundo color del pelo
uniform int mecha = 1;      // 1 un mechon adelante, 2 las puntas, 3 por dentro
uniform bool dormido = false;
uniform float semilla = 0.0;
uniform vec4 brillo : source_color = vec4(0.0);      // ojos encendidos al usar un poder
uniform bool sin_cara = false;      // la cara va aparte, con gestos (src/people/rostro.gd)
#ifdef ROSTRO
uniform vec2 mirada = vec2(0.0);    // hacia donde van los ojos, en metros
uniform float rubor = 0.0;
uniform float llanto = 0.0;         // 0 a 1: primero ojos vidriosos, despues lagrimas que corren
uniform float vacio = 0.0;          // apaga el brillo de los ojos
uniform float edad = 0.0;           // 0 a 1: lineas de la edad
uniform float cuero = 0.0;          // el cuero cabelludo toma el color del pelo: no se ve entre mechones
uniform vec3 ojo_en = vec3(0.034, 0.045, 0.09);      // centro del ojo derecho del dibujo, desde la articulacion de la cabeza
varying vec3 lp;
#endif
uniform float empareja = 0.0;      // cabeza de otro modelo: el cuello y el escote toman el tono parejo de esa piel (cuanto, en COLOR.g; lo pone cabeza.gd)
uniform vec4 tapado = vec4(0.0);      // desde sus propios ojos: hacia donde va el muslo y hasta donde lo cubre la pollera
uniform vec3 tapado_en = vec3(0.0);
varying float parejo; varying float dos; varying vec3 wp; varying flat float zone; varying float cara; varying vec3 sombra;
varying float alto_pelo;
#ifndef ROSTRO
// El pelo que taparia el casco se mete adentro; el largo sale por el hueco del cuello y vuelve a abrirse de a poco. Los mechones de adelante van atras.
vec3 bajo_casco(vec3 v) {
	vec3 p = (casco * vec4(v, 1.0)).xyz; float r = length(vec3(p.x / 0.121, max(p.y, 0.0) / 0.138, p.z / 0.134));
	if (p.y > -0.05) { if (r > 1.0) { p.xz /= r; p.y = p.y > 0.0 ? p.y / r : p.y; } }
	else {
		float b = -0.05 - p.y; float lim = b < 0.06 ? mix(1.0, 0.66, b / 0.06) : 0.66 + (b - 0.06) * 5.0; if (r > lim) { p.xz *= lim / r; }
		float ad = mix(0.134, 0.0, smoothstep(0.0, 0.05, b)) - max(b - 0.06, 0.0) * 0.25; p.z = min(p.z, ad);
	}
	return (casco_inv * vec4(p, 1.0)).xyz;
}
#endif
void vertex() {
	alto_pelo = VERTEX.y + max(VERTEX.z - visera, 0.0) * 0.5;
#ifdef ROSTRO
	lp = VERTEX;
	int zv = int(COLOR.r * 8.0 + 0.5);
	if (zv == 7 || (zv == 6 && UV.y > 0.875 && UV.x < 0.625)) { VERTEX.xy += mirada; }
	if (zv == 8 && UV.x > 0.75 && UV.y > 0.875) {      // las cejas se ven por encima del flequillo, como en el dibujo: se acercan a la camara por la misma linea de vista
		vec3 ojo = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; VERTEX = mix(VERTEX, ojo, min(0.045 / max(distance(VERTEX, ojo), 0.1), 0.3));
	}
#else
	if (sin_cara && ((UV.x < 0.5 && UV.y > 0.5) || (UV.y > 0.75 && !(UV.x > 0.875 && UV.y > 0.875)))) { VERTEX = vec3(0.0, 1.0, 0.0); }
#endif
	dos = 0.0;
	if (pelo && mechon.a > 0.0) {      // el origen es la articulacion de la cabeza, la cara mira a +Z
		dos = mecha == 1 ? smoothstep(0.030, 0.034, VERTEX.x) * smoothstep(0.066, 0.062, VERTEX.x) * step(0.02, VERTEX.z) : mecha == 2 ? smoothstep(0.02, -0.07, VERTEX.y) : step(NORMAL.z, 0.2) * step(VERTEX.y, 0.10) * step(length(VERTEX.xz), 0.095);
	}
#ifndef ROSTRO
	if (con_casco) { VERTEX = bajo_casco(VERTEX); }
	tela_mueve(UV2, VERTEX, NORMAL); VERTEX = volar(VERTEX, COLOR.r * 8.0);
#endif
	parejo = empareja * COLOR.g; zone = pelo ? 4.0 : COLOR.r * 8.0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifndef ROSTRO
	if (tapado.w != 0.0 && dot(VERTEX - tapado_en, tapado.xyz) < tapado.w) { VERTEX = vec3(sqrt(-abs(tapado.w) - 1.0)); }      // la camara esta en los ojos de esta persona: la piel que va debajo de la ropa no se dibuja, asi no asoma ni la traspasa
#endif
}
vec3 paint(vec3 c, vec4 t, vec3 r, float k, float f) {
	float l = dot(c, vec3(0.3, 0.5, 0.2)) / max(dot(r, vec3(0.3, 0.5, 0.2)), 0.02);
	return mix(c, t.rgb * clamp(mix(1.0, l, f), 0.12, 2.2), t.a * k);
}
void fragment() {
	if (pelo && alto_pelo > gorro) { discard; }
	vec4 t = texture(tex, UV); int z = int(zone + 0.25); vec3 c = t.rgb;
	bool borde = fract(zone + 0.25) > 0.5;      // tela de borde dibujado: se recorta por la transparencia
	if (borde) { if (t.a < 0.5) { discard; } t.a = clamp((t.a - 0.52) * 2.1, 0.0, 1.0); }
	bool ojo = !pelo && UV.y > 0.75 && UV.x > 0.5 && UV.x < 0.75 && !(UV.x > 0.625 && UV.y > 0.875);      // iris, blanco y brillo
#ifdef ROSTRO
	if (ojo && z == 6 && t.a * (1.0 - vacio) < 0.45) { discard; }
#else
	if (ojo && (dormido || fract(TIME * 0.27 + semilla * 7.0) > 0.965)) { if (z != 0) { discard; } z = 5; t.a = 1.0; c = skin_ref * 0.92; }
#endif
	if ((z == 6 || z == 8 || z == 7) && t.a < 0.45) { discard; }
	cara = !pelo && ((UV.x < 0.5 && UV.y > 0.5) || UV.y > 0.75) ? 1.0 : 0.0;
	if (z == 1) { c = paint(c, top, top_ref, t.a, 0.85); }
	else if (z == 2) { c = paint(c, bottom, bottom_ref, t.a, 0.6); }
	else if (z == 3) { c = paint(c, shoes, shoes_ref, t.a, 0.6); }
	else if (z == 4) { c = mix(paint(c, hair, hair_ref, t.a, 0.8), paint(c, vec4(mechon.rgb, 1.0), hair_ref, t.a, 0.8), pelo ? dos : 0.0); }
	else if (z == 5) { c = mix(c, clamp(c / skin_ref, vec3(0.0), vec3(1.25)) * skin.rgb, skin.a * t.a); if (parejo > 0.0) { c = mix(c, skin.rgb * clamp(dot(t.rgb / skin_ref, vec3(0.33)), 0.94, 1.03), parejo * smoothstep(0.16, 0.30, t.r) * smoothstep(1.12, 1.30, t.r / max(t.b, 0.01))); } }
	else if (z == 7) { c = paint(c, iris, iris_ref, 1.0, 0.9); }
	else if (z == 8) { c = mix(c * 0.25, hair.rgb * 0.35, hair.a * 0.7); }
	if (pelo && laca.a > 0.0) { c = mix(c, laca.rgb * 0.55 + c, (1.0 - t.a) * 0.8); }
#ifdef ROSTRO
	float mojado = 0.0;
	if (z == 5 && cuero > 0.0) {
		float alto = lp.y - ojo_en.y + max(0.0, 0.05 - lp.z) * 1.4 + abs(lp.x) * 0.25;
		c = mix(c, hair.rgb * 0.45, smoothstep(0.066, 0.076, alto) * cuero);
	}
	if (z == 5 && edad > 0.0 && lp.z > 0.0) {
		vec2 q = vec2(abs(lp.x), lp.y - ojo_en.y);
		float w = 0.0;
		vec2 b = vec2(q.x - ojo_en.x, q.y + 0.0215);      // bolsa del ojo
		w = max(w, (1.0 - smoothstep(0.0004, 0.0011, abs(b.y - b.x * b.x * 14.0))) * smoothstep(0.018, 0.010, abs(b.x)) * 0.8);
		float s = (-q.y - 0.034) / 0.030;      // de la nariz a la comisura
		w = max(w, (1.0 - smoothstep(0.0004, 0.0013, abs(q.x - 0.0135 - s * 0.0125 - sin(s * 3.1) * 0.0025))) * smoothstep(0.0, 0.2, s) * smoothstep(1.05, 0.75, s));
		for (int i = 0; i < 2; i++) {      // patas de gallo
			vec2 g = q - vec2(ojo_en.x + 0.0245, -0.004 - float(i) * 0.0065);
			w = max(w, (1.0 - smoothstep(0.0003, 0.0010, abs(g.y - g.x * (0.35 - float(i) * 0.75)))) * step(0.0, g.x) * smoothstep(0.011, 0.005, g.x));
		}
		c = mix(c, c * vec3(0.66, 0.46, 0.44), w * edad);
	}
	if (z == 5 && lp.z > 0.0) {
		vec2 q = vec2(abs(lp.x) - ojo_en.x, lp.y - ojo_en.y);
		vec2 m = (q - vec2(0.012, -0.030)) / vec2(0.021, 0.011);
		c = mix(c, c * vec3(1.02, 0.60, 0.60), rubor * (1.0 - smoothstep(0.25, 1.1, dot(m, m))) * (0.75 + 0.25 * step(0.5, fract((lp.x * 1.0 + lp.y * 0.6) * 260.0))));
		float baja = smoothstep(0.35, 1.0, llanto);      // surco: del parpado de abajo hasta la mandibula
		float s = q.x - 0.004 - (q.y + 0.012) * (q.y + 0.012) * 1.6 + sin(q.y * 90.0) * 0.0006;      // sigue la mejilla
		float largo = -0.016 - baja * 0.075;
		float surco = (1.0 - smoothstep(0.0005, 0.0013, abs(s))) * step(q.y, -0.012) * smoothstep(largo - 0.004, largo + 0.004, q.y);
		float gota = fract(TIME * 0.42 + step(0.0, lp.x) * 0.37); float gy = mix(-0.014, largo, gota * gota);
		vec2 g = (vec2(s, q.y - gy)) / vec2(0.0019, 0.0040 - min(q.y - gy, 0.0) * 0.2);
		mojado = max(surco * 0.34, (1.0 - smoothstep(0.7, 1.0, length(g))) * step(gota, 0.93)) * step(0.02, baja);
		c = mix(c, mix(c, vec3(0.80, 0.92, 1.0), 0.75), mojado);
		c = mix(c, c * vec3(1.02, 0.74, 0.74), smoothstep(0.1, 0.6, llanto) * (1.0 - smoothstep(0.35, 1.0, length(q / vec2(0.026, 0.020)))) * 0.7);      // ojos colorados
	}
	if (ojo && z != 5) {
		c *= mix(1.0, 0.62, vacio);
		float lago = smoothstep(0.0, 0.5, llanto) * (1.0 - smoothstep(-0.012, -0.007, lp.y - ojo_en.y + sin(TIME * 2.6 + lp.x * 300.0) * 0.0008));
		c = mix(c, vec3(0.86, 0.95, 1.0), lago * 0.8);
	}
#endif
	c = tope(c);
	ALBEDO = c * mix(1.0, 0.88, wetness); AO = mix(street_ao(wp), 1.0, 0.4); AO_LIGHT_AFFECT = 0.0; ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	sombra = z == 5 ? vec3(0.62, 0.40, 0.42) : vec3(0.44, 0.44, 0.60);      // la sombra de la piel tira a rosado y la de la tela a violeta
	EMISSION = c * 0.05 + (c * 0.40 + 0.04) * smoothstep(0.66, 0.70, f) * mix(0.30, 0.75, night) * (1.0 - cara) * (z == 8 ? 0.0 : 1.0);
	if (z == 7) { ALBEDO = mix(ALBEDO, brillo.rgb, brillo.a * 0.35); EMISSION += brillo.rgb * brillo.a * (0.12 + 1.8 * dot(c, vec3(0.3, 0.5, 0.2))); }
	if (z == 4) { EMISSION += (c * 0.7 + 0.05) * smoothstep(0.0, 0.03, NORMAL.y - 0.42) * smoothstep(0.60, 0.57, NORMAL.y) * smoothstep(0.35, 0.6, NORMAL.z) * 0.35; }
	if (night > 0.02) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(mix(NORMAL, VIEW, cara * 0.6), 0.0)).xyz);
		EMISSION += city_light(wp, wn) * c * 0.34;
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float k = LIGHT_IS_DIRECTIONAL ? mix(smoothstep(-0.02, 0.05, nl), smoothstep(-0.55, 0.35, nl), cara) * mix(smoothstep(0.25, 0.70, ATTENUATION), 1.0, cara * 0.60) : smoothstep(-0.1, 0.3, nl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(sombra * 0.55, vec3(0.96), k) : vec3(k)) * 0.31831;
}
