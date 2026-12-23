shader_type spatial;
// Enjambre de drones: cada instancia lee su lugar en la figura actual y en la siguiente y viaja entre las dos.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D shapes : filter_nearest, repeat_disable;
uniform int count = 5;
uniform float power = 0.0;
uniform float hold = 16.0;
varying flat vec3 col;
void vertex() {
	float t = TIME / hold; int a = int(mod(floor(t), float(count))); int b = (a + 1) % count;
	float h = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5);
	float u = smoothstep(0.0, 1.0, clamp((fract(t) - 0.68 - h * 0.08) / 0.22, 0.0, 1.0));
	vec4 p = texelFetch(shapes, ivec2(INSTANCE_ID, a), 0); vec4 q = texelFetch(shapes, ivec2(INSTANCE_ID, b), 0);
	vec3 o = vec3(mix(p.xy, q.xy, u), sin(u * PI) * (h - 0.5) * 0.7);
	o.xy += vec2(sin(TIME * 0.9 + h * 40.0), cos(TIME * 0.7 + h * 30.0)) * 0.004;
	vec3 ca = texelFetch(shapes, ivec2(INSTANCE_ID, count + a), 0).rgb; vec3 cb = texelFetch(shapes, ivec2(INSTANCE_ID, count + b), 0).rgb;
	col = mix(ca, cb, u) * (0.75 + 0.25 * sin(TIME * 2.0 + h * 50.0));
	vec3 w = (MODEL_MATRIX * vec4(o * 85.0, 1.0)).xyz;
	vec4 v = VIEW_MATRIX * vec4(w, 1.0); float d = length(v.xyz);
	v.xy += VERTEX.xy * (1.5 + d * 0.0035);
	POSITION = PROJECTION_MATRIX * v;
	if (power < 0.02) { POSITION = vec4(0.0, 0.0, -2.0, 1.0); }
}
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = (col * pow(max(1.0 - r, 0.0), 2.0) * 1.3 + vec3(1.0) * smoothstep(0.30, 0.1, r)) * power; }
