shader_type canvas_item;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/post.gdshader
#define ANIME
// Acabado de camara, despues del 3D y antes de la interfaz: desenfoque de movimiento, aire caliente, rayos de sol,
// nitidez (compensa la resolucion dinamica), aberracion y viñeta de lente y grano fino que ademas evita bandas en el cielo.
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
uniform float sharp = 0.0;
uniform float lens = 0.0;
uniform float vignette = 0.0;
uniform vec3 shaft = vec3(0.0);        // posicion del sol en pantalla y fuerza
uniform vec3 shaft_col : source_color = vec3(1.0, 0.8, 0.55);
// 0 sobre el auto que se sigue, 1 afuera
float fuera(vec2 uv) { vec2 e = abs(uv - car_rect.xy) / max(car_rect.zw, vec2(1e-4)); e *= e; return smoothstep(0.98, 1.12, sqrt(sqrt(dot(e * e, vec2(1.0))))); }
void fragment() {
	vec2 uv = SCREEN_UV;
	if (heat > 0.0) {
		float band = exp(-pow((uv.y - horizon - 0.012) / 0.035, 2.0));
		vec2 n = texture(noise_tex, vec2(uv.x * 3.0, uv.y * 9.0 - TIME * 0.35)).rg - 0.5;
		uv += n * band * heat * vec2(0.004, 0.009);
	}
	vec3 c = texture(screen_tex, uv).rgb;
	vec3 raw = c;
	vec2 m = uv - 0.5;
	float r2 = dot(m, m);
	if (sharp > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE * 1.1;
		vec3 a = texture(screen_tex, uv + vec2(px.x, 0.0)).rgb; vec3 b = texture(screen_tex, uv - vec2(px.x, 0.0)).rgb;
		vec3 d = texture(screen_tex, uv + vec2(0.0, px.y)).rgb; vec3 e = texture(screen_tex, uv - vec2(0.0, px.y)).rgb;
		vec3 lo = min(c, min(min(a, b), min(d, e))); vec3 hi = max(c, max(max(a, b), max(d, e)));
		c = clamp(c + (c * 4.0 - a - b - d - e) * 0.25 * sharp, lo, hi);
	}
	float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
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
		vel *= min(l, 0.015) / max(l, 1e-5);
		vel *= fuera(uv);       // El auto seguido queda nitido
		if (l > 0.0012) {
			float s = 1.0;
			for (int i = 1; i < 7; i++) {
				vec2 p = uv - vel * ((float(i) + j * 0.6) / 6.0);
				float w = fuera(p); c += texture(screen_tex, p).rgb * w; s += w;      // y no mancha lo que lo rodea
			}
			c /= s;
		}
	}
#ifndef ANIME
	if (lens > 0.0 && r2 > 0.06) {
		vec2 o = m * (r2 - 0.06) * 0.006 * lens;
		c.r += texture(screen_tex, uv - o).r - raw.r; c.b += texture(screen_tex, uv + o).b - raw.b;      // como diferencia: no deshace el desenfoque
	}
#endif
	if (shaft.z > 0.0) {          // rayos: el cielo claro que rodea al sol se arrastra hacia afuera y los edificios lo cortan
		vec2 st = (shaft.xy - uv) / 9.0; vec2 p = uv + st * (j + 0.5); float s = 0.0; float w = 1.0;
		for (int i = 0; i < 8; i++) { vec3 t = textureLod(screen_tex, p, 0.0).rgb; s += smoothstep(0.62, 1.0, dot(t, vec3(0.35, 0.45, 0.2))) * w; w *= 0.88; p += st; }
		float d = length((uv - shaft.xy) * vec2(2.17, 1.0));
		c += shaft_col * s * 0.11 * shaft.z * exp(-d * 1.5) * (1.0 - c * 0.6);
	}
#ifdef ANIME
	c *= 1.0 - vignette * 0.35 * smoothstep(0.18, 0.62, r2 * 1.25);      // dibujo limpio: sin grano ni aberracion
	c += j * 0.004;
#else
	c *= 1.0 - vignette * smoothstep(0.10, 0.62, r2 * 1.25);
	c += (j + (texture(noise_tex, FRAGCOORD.xy / 211.0 + fract(TIME * 7.3)).r - 0.5) * 0.8) * 0.010 * step(0.001, vignette);
#endif
	COLOR = vec4(c, 1.0);
}
