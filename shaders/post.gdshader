shader_type canvas_item;
// Desenfoque de movimiento + aire caliente, despues del 3D y antes de la interfaz.
// La velocidad de cada pixel se estima cortando su rayo con el plano de la pista: no necesita buffer de velocidad.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform mat4 inv_view_proj;
uniform mat4 prev_view_proj;
uniform vec3 cam;
uniform float ground_y = 0.0;
uniform float strength = 0.0;
uniform float heat = 0.0;
uniform float horizon = 0.45;
uniform vec4 car_rect = vec4(0.5, 0.6, 0.0, 0.0);
void fragment() {
	vec2 uv = SCREEN_UV;
	if (heat > 0.0) {
		float band = exp(-pow((uv.y - horizon - 0.012) / 0.035, 2.0));
		vec2 n = texture(noise_tex, vec2(uv.x * 3.0, uv.y * 9.0 - TIME * 0.35)).rg - 0.5;
		uv += n * band * heat * vec2(0.004, 0.009);
	}
	vec3 c = texture(screen_tex, uv).rgb;
	if (strength > 0.0) {
		vec2 ndc = vec2(uv.x, 1.0 - uv.y) * 2.0 - 1.0;
		vec4 far = inv_view_proj * vec4(ndc, 0.01, 1.0);
		vec3 dir = normalize(far.xyz / far.w - cam);
		float t = dir.y < -0.002 ? (ground_y - cam.y) / dir.y : 1e4;
		t = clamp(t, 0.5, mix(260.0, 22.0, smoothstep(0.12, 0.62, abs(uv.x - 0.5)) * smoothstep(horizon - 0.35, horizon, uv.y)));
		vec4 q = prev_view_proj * vec4(cam + dir * t, 1.0);
		vec2 puv = q.xy / q.w * 0.5 + 0.5;
		puv.y = 1.0 - puv.y;
		vec2 vel = (uv - puv) * strength;
		float l = length(vel);
		vel *= min(l, 0.022) / max(l, 1e-5);
		vec2 e = (uv - car_rect.xy) / max(car_rect.zw, vec2(1e-4));
		vel *= smoothstep(0.75, 1.35, length(e));       // El auto seguido queda nitido
		if (l > 0.0012) {
			float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
			for (int i = 1; i < 7; i++) {
				c += texture(screen_tex, uv - vel * ((float(i) + j * 0.6) / 6.0)).rgb;
			}
			c /= 7.0;
		}
	}
	COLOR = vec4(c, 1.0);
}
