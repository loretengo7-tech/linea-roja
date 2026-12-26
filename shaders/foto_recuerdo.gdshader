shader_type canvas_item;
// Foto del album: a medida que quien juega olvida, el centro (donde esta ella) se lava hasta quedar una mancha clara.
uniform float olvido : hint_range(0.0, 1.0) = 0.0;

varying float alfa;

void vertex() { alfa = COLOR.a; }

void fragment() {
	float d = length((UV - vec2(0.5, 0.52)) * vec2(1.5, 1.15));
	float k = olvido * smoothstep(0.62, 0.12, d + 0.05 * sin(UV.x * 23.0) * sin(UV.y * 17.0));
	vec3 c = vec3(0.0);
	float r = 0.004 + 0.05 * k;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.4;
		c += texture(TEXTURE, UV + vec2(cos(a), sin(a) * 2.0) * r * sqrt(float(i) / 12.0) * step(0.01, k)).rgb;
	}
	c /= 12.0;
	c = mix(c, vec3(0.97, 0.92, 0.84), k * 0.82);
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.06, 1.0, 0.9), olvido * 0.35), 1.0);
	vec2 b = min(UV, 1.0 - UV) / max(fwidth(UV), vec2(0.00001));      // borde suave, por si va girada
	COLOR.a = alfa * clamp(min(b.x, b.y), 0.0, 1.0);
}
