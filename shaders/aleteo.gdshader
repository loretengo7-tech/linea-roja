shader_type spatial;
// Mariposas y polillas: dos alas que baten mientras dan vueltas alrededor de su lugar (src/world/bichos.gd). Todo el vuelo sale de la placa.
// INSTANCE_CUSTOM = semilla, radio de la vuelta, velocidad, tamaño. COLOR.r = punta del ala (con signo en UV2.x el lado).
render_mode cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;
uniform vec4 susto = vec4(0.0);      // quien pasa cerca: levantan vuelo
uniform float brilla = 0.0;          // polillas: las alumbra el farol
varying vec3 tono; varying flat float az;
void vertex() {
	vec4 q = INSTANCE_CUSTOM; az = q.x; vec3 o = MODEL_MATRIX[3].xyz; float t = TIME * q.z + q.x * 100.0;
	vec3 p = vec3(sin(t) + 0.5 * sin(t * 2.3 + q.x * 9.0), 0.55 * sin(t * 1.7 + 1.0) + 0.25 * sin(t * 4.1), cos(t * 0.9) + 0.5 * cos(t * 2.7 + q.x * 5.0)) * q.y;
	float dt = 0.05; float t2 = t + dt; vec3 p2 = vec3(sin(t2) + 0.5 * sin(t2 * 2.3 + q.x * 9.0), 0.0, cos(t2 * 0.9) + 0.5 * cos(t2 * 2.7 + q.x * 5.0)) * q.y;
	float cerca = susto.w > 0.0 ? smoothstep(susto.w, 0.3, distance(o.xz, susto.xz)) : 0.0; p.y += cerca * (1.0 + 0.4 * sin(t * 3.0));
	vec3 f = normalize(vec3(p2.x - p.x, 0.0, p2.z - p.z) + vec3(1e-5)); vec3 s = vec3(f.z, 0.0, -f.x);
	float a = 0.25 + 1.0 * abs(sin(TIME * (13.0 + 6.0 * q.x) + q.x * 40.0)); vec3 v = VERTEX * q.w;
	vec3 w = o + p + f * v.z + s * v.x * cos(a) + vec3(0.0, abs(v.x) * sin(a), 0.0);
	tono = COLOR.rgb; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(-s * sin(a) * sign(v.x) + vec3(0.0, cos(a), 0.0), 0.0)).xyz);
}
void fragment() {
	vec3 c = az < 0.35 ? vec3(0.95, 0.94, 0.88) : az < 0.60 ? vec3(0.96, 0.80, 0.20) : az < 0.82 ? vec3(0.90, 0.38, 0.08) : vec3(0.22, 0.42, 0.90);
	c = mix(c, vec3(0.62, 0.55, 0.44), step(0.001, brilla)); ALBEDO = c * mix(1.0, 0.16, tono.r); ROUGHNESS = 0.8; BACKLIGHT = c * 0.5; EMISSION = ALBEDO * brilla;
}
