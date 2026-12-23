// Interior de los locales a la calle: la pared del fondo sale de un atlas de 16 rubros (tools/gen_vidrieras.py).
uniform sampler2D shop_tex : source_color, filter_linear_mipmap, repeat_disable;
// u = 0..1 a lo ancho del paño, y = metros sobre el piso, kind = 0..1, mpp = metros por pixel en pantalla
vec3 shop_wall(float u, float y, float kind, float mpp) {
	float k = floor(clamp(kind, 0.0, 0.999) * 16.0); float lod = clamp(log2(max(mpp, 1e-4) * 170.0), 0.0, 5.0); float m = 0.5 * exp2(lod) / 512.0 + 0.003;
	return textureLod(shop_tex, (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(vec2(u, 1.0 - y / 3.0), vec2(m), vec2(1.0 - m))) * 0.25, lod).rgb;
}
vec3 shop_mean(float kind, float v) {      // tono medio del local, para las paredes de costado
	float k = floor(clamp(kind, 0.0, 0.999) * 16.0); return textureLod(shop_tex, (vec2(mod(k, 4.0), floor(k / 4.0)) + vec2(0.5, clamp(1.0 - v, 0.15, 0.85))) * 0.25, 7.0).rgb;
}
