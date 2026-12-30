// Sombra de las nubes sobre el campo: manchas grandes que avanzan con el mismo reloj que las nubes del cielo.
global uniform float sombra_nubes;      // cuanto se nota: solo con sol y nubes sueltas
global uniform float sky_t;
float bajo_nube(sampler2D ruido, vec2 p) {
	if (sombra_nubes < 0.01) { return 1.0; }
	vec2 u = p * 0.00125 + sky_t * vec2(0.0022, 0.0008);
	float n = textureLod(ruido, u, 0.0).r + (textureLod(ruido, u * 3.7 + 0.31, 0.0).g - 0.5) * 0.28;
	return 1.0 - sombra_nubes * 0.46 * smoothstep(0.50, 0.66, n);
}
