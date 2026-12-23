// Ruedas que giran y doblan dentro de una sola malla (tools/car_cabins.py): el segundo UV lleva el numero de rueda, el material los ejes.
// COLOR.a de la instancia = vuelta (0..1). INSTANCE_CUSTOM.y = luces (0 o 1) + 0.4 * angulo de las delanteras en radianes.
uniform vec4 wheel[4];
void roll(inout vec3 v, inout vec3 n, float idx, float turn, float light) {
	int k = int(idx + 0.5) - 1;
	if (k < 0) return;
	vec4 w = wheel[k]; vec3 p = v - w.xyz;
	float a = -turn * TAU; float s = sin(a); float c = cos(a);
	p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z); n.yz = vec2(c * n.y - s * n.z, s * n.y + c * n.z);
	if (w.w > 0.5) {
		a = (light - step(0.5, light)) * 2.5; s = sin(a); c = cos(a);
		p.xz = vec2(c * p.x + s * p.z, c * p.z - s * p.x); n.xz = vec2(c * n.x + s * n.z, c * n.z - s * n.x);
	}
	v = w.xyz + p;
}
