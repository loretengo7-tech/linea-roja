shader_type particles;
// Las gotas nacen arriba de la camara y mueren en lo primero que tocan (GPUParticlesCollisionHeightField3D): techos, aleros, toldos o el piso.
// Donde pegan sale una salpicadura. La que ya nace debajo de un techo muere sin salpicar.
render_mode disable_velocity;
#include "res://shaders/techado.gdshaderinc"
uniform vec3 caja = vec3(15.0, 1.5, 19.0);
uniform vec3 vel = vec3(1.0, -24.0, 0.0);
uniform float tam = 1.0;        // gota fina de la llovizna o gota gorda del aguacero
uniform bool salpica = true;
uint h(uint x) { x = ((x >> 16u) ^ x) * 0x45d9f3bu; x = ((x >> 16u) ^ x) * 0x45d9f3bu; return (x >> 16u) ^ x; }
float r(inout uint s) { s = h(s); return float(s) / 4294967295.0; }
void start() {
	uint s = h(NUMBER + 17u) ^ RANDOM_SEED;
	vec3 p = (EMISSION_TRANSFORM * vec4((vec3(r(s), r(s), r(s)) * 2.0 - 1.0) * caja, 1.0)).xyz;
	vec3 v = vel * mix(0.88, 1.12, r(s)) + vec3(r(s) - 0.5, 0.0, r(s) - 0.5) * 0.9;
	float k = tam * mix(0.7, 1.35, r(s));
	vec3 up = normalize(-v);
	vec3 x = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	TRANSFORM = mat4(vec4(x * k, 0.0), vec4(up * k, 0.0), vec4(cross(x, up), 0.0), vec4(p, 1.0));
	CUSTOM = vec4(v, 0.0);
	COLOR.a = 0.0;      // recien se ve cuando paso el primer cuadro sin chocar: si no, bajo techo parpadeaban
}
void process() {
	COLOR = vec4(1.0 - min(DELTA, 0.5), 1.0, 1.0, CUSTOM.w > 0.0 ? 1.0 : 0.0);      // r: cuanto avanza en este cuadro; se dibuja donde ya se sabe que no choco (rain.gdshader)
	CUSTOM.w += DELTA;
	if (bajo_tapa(TRANSFORM[3].xyz)) { ACTIVE = false; }
	else
	if (COLLIDED) {
		if (salpica && CUSTOM.w > 0.05) {
			mat4 t = mat4(1.0);
			t[3].xyz = TRANSFORM[3].xyz + COLLISION_NORMAL * (COLLISION_DEPTH + 0.03);
			emit_subparticle(t, vec3(0.0), vec4(1.0), vec4(tam), FLAG_EMIT_POSITION | FLAG_EMIT_CUSTOM);
		}
		ACTIVE = false;
	}
	TRANSFORM[3].xyz += CUSTOM.xyz * DELTA;
}
