// Objetos del mobiliario (InstanceField): crecen desde el piso al entrar en su alcance en vez de aparecer de golpe.
// INSTANCE_CUSTOM.w = alcance en metros + 1000 * distancia minima. Fuera de un InstanceField vale menos de 2 y no hace nada.
float grow(float w, mat4 model, mat4 cam) {
	if (w < 2.0) return 1.0;
	float from = floor(w / 1000.0); float end = w - from * 1000.0;
	float d = distance(model[3].xyz, cam[3].xyz);
	return (1.0 - smoothstep(end * 0.80, end * 0.97, d)) * (from > 0.0 ? smoothstep(from * 0.88, from, d) : 1.0);
}
