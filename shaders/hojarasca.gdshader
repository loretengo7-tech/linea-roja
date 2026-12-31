shader_type spatial;
// Hojas y petalos sueltos en el piso (src/world/hojarasca.gd). COLOR.rgb = tinte; COLOR.a = 0 hoja, 1 petalo. La forma sale de la cuenta, sin textura.
render_mode cull_disabled, shadows_disabled, specular_schlick_ggx;
global uniform float wetness;
varying float d;
varying flat float pet;
void vertex() { d = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD); pet = COLOR.a; VERTEX *= smoothstep(27.0, 19.0, d); VERTEX.y += dot(VERTEX.xz, VERTEX.xz) * 3.5; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float hoja = abs(p.x) - 0.62 * (1.0 - p.y * p.y) * (0.75 - 0.25 * p.y); float petalo = length(p * vec2(1.25, 1.0)) - 0.92 + 0.35 * smoothstep(0.35, 0.0, abs(p.x)) * step(0.0, p.y);
	if (pet > 1.5) {      // copo sobre la ropa: grumito blanco que deja pasar algo de lo de abajo
		float a = atan(p.y, p.x); if (length(p) > 0.62 + 0.30 * abs(cos(a * 3.0))) { discard; }
		ALBEDO = COLOR.rgb * (0.92 - 0.15 * length(p)); ROUGHNESS = 0.6; BACKLIGHT = vec3(0.2);
	}
	else if (mix(hoja, petalo, pet) > 0.0) { discard; }
	float nervio = (1.0 - pet) * smoothstep(0.06, 0.0, abs(p.x)) * 0.35 + (1.0 - pet) * smoothstep(0.10, 0.0, abs(fract(p.y * 3.0 + abs(p.x) * 1.5) - 0.5)) * 0.12;
	if (pet < 1.5) { vec3 tin = mix(COLOR.rgb, pow(COLOR.rgb, vec3(4.0)), pet);      // los rosas claros vienen en sRGB: sin esto salian blancos
		ALBEDO = tin * (1.0 - nervio) * mix(1.0, 0.62, wetness); ROUGHNESS = mix(0.85, 0.35, wetness); BACKLIGHT = tin * 0.25; }
}
