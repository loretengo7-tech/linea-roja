shader_type spatial;
// Reflejo de carteles, pantallas y luces en la calle mojada, para las calidades que no trazan rayos (src/world/reflejo_piso.gd). La misma malla se dibuja
// otra vez espejada bajo el piso, pero con la profundidad del piso: cae justo donde se veria el reflejo, la gente y los autos lo tapan, y no hay que leer la
// pantalla ni apagar el suavizado de bordes.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/city.gdshaderinc"
uniform int clase = 0;      // 0 carteles, 1 carteles que se mueven, 2 luces sueltas (INSTANCE_CUSTOM = color y tamaño), 3 edificios copiados a mano (el alfa del atlas dice que brilla)
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D gifs : source_color, filter_linear_mipmap;
uniform sampler2D letras : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float moja = 1.0;
uniform vec3 piso = vec3(0.0);      // altura de la calle bajo la camara y su pendiente en x y en z
const float N = 10.0; const vec2 REJA = vec2(7.0, 24.0);
varying vec3 g_; varying float va; varying flat vec3 c; varying flat vec4 luz; varying float alto; varying vec3 wp;
float adentro(vec2 p) { vec2 u = (p - sky_at.xy) * sky_at.zw; return textureLod(sky_open, clamp(u, 0.002, 0.998), 0.0).g; }      // 1 = ese punto cae en un edificio
float libre(vec2 a, vec2 b, int n) { float t = 0.0; for (int i = 0; i < n; i++) { t += smoothstep(0.93, 0.995, adentro(mix(a, b, (float(i) + 0.5) / float(n)))); } return 1.0 - smoothstep(2.0, 4.5, t * length(a - b) / float(n)); }
void vertex() {
	c = floor(COLOR.rgb * 255.0 + 0.5); luz = INSTANCE_CUSTOM; vec3 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (clase == 2) { vec3 o = MODEL_MATRIX[3].xyz; vec2 d = normalize(o.xz - cam.xz + 1e-4); float le = length(o.xz - cam.xz); p = o + vec3(-d.y, 0.0, d.x) * VERTEX.x * luz.a * (1.5 + le * 0.030) + vec3(0.0, VERTEX.y * luz.a * (5.0 + le * 0.08), 0.0); }
	vec3 q = p; float g = piso.x;
	for (int i = 0; i < 3; i++) { float h = cam.y - g; q = vec3(mix(cam.xz, p.xz, h / max(h + p.y - g, 0.05)), g).xzy; g = piso.x + dot(clamp(q.xz - cam.xz, vec2(-60.0), vec2(60.0)), piso.yz); }
	q.y = g; g_ = q; alto = p.y - g; float h = cam.y - g; float lejos = length(p.xz - cam.xz);
	va = smoothstep(0.15, 0.6, h) * step(0.05, alto) * smoothstep(110.0, 70.0, lejos);
	wp = p; if (clase != 3) { va *= libre(q.xz, p.xz, 12); }      // un edificio en el medio lo tapa; en los frentes grandes se mira pixel por pixel
	if (clase != 2) { va *= mix(1.0, corriente(p), night); }      // sin electricidad no hay cartel que reflejar (los faroles y semaforos los apaga quien arma la lista)
	vec4 e = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p.x, 2.0 * g - p.y, p.z, 1.0);
	vec4 k = PROJECTION_MATRIX * vec4((VIEW_MATRIX * vec4(q, 1.0)).xyz * (1.0 - clamp(0.10 / max(h, 0.2) + 0.012, 0.0, 0.35)), 1.0);
	if (clase != 2) { va *= smoothstep(0.0, 0.12, dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(cam - p))); }      // de espaldas no se ve
	POSITION = vec4(e.xy, k.z / k.w * e.w, e.w);
}
vec3 bucle(float k, vec2 uv, float l) {
	float f = mod(floor(TIME * 8.0), N * 2.0 - 2.0); f = f < N ? f : N * 2.0 - 2.0 - f; float n = k * N + f;
	return textureLod(gifs, (vec2(mod(n, REJA.x), floor(n / REJA.x)) + clamp(uv, vec2(0.03), vec2(0.97))) / REJA, l).rgb;
}
void fragment() {
	vec2 p = g_.xz; vec3 v = CAMERA_POSITION_WORLD - g_; float cs = v.y / max(length(v), 0.01);
	vec4 mac = texture(noise_tex, p * 0.017); vec4 mid = texture(noise_tex, p * 0.11); vec4 fin = texture(noise_tex, p * 0.9);
	float w = max(wetness, 0.34 * night); float h = mac.g * 0.75 + mid.r * 0.3 + 0.175; float ch = smoothstep(0.62, 0.42, h + (1.0 - w) * 0.8) * w;      // los mismos charcos que dibuja el piso
	float fres = 0.075 + 0.925 * pow(1.0 - clamp(cs, 0.0, 1.0), 4.0);
	vec2 mov = (fin.rg - 0.5) * mix(0.075, 0.005, ch); if (rain_amount > 0.01) { mov += (texture(noise_tex, p * 0.6 + vec2(TIME * 0.31, -TIME * 0.27)).gb - 0.5) * 0.085 * rain_amount; }
	float l = mix(4.0, 0.8 + 1.9 * rain_amount, ch); vec3 q; float e = COLOR.a * 2.0;
	if (clase == 0) { vec2 a = mov * 0.12; q = (textureLod(atlas, UV + a, l).rgb + textureLod(atlas, UV + a + vec2(0.0, 0.004 * (1.0 - ch)), l).rgb + textureLod(atlas, UV + a - vec2(0.0, 0.004 * (1.0 - ch)), l).rgb) / 3.0 * e * mix(0.06, 1.25, night); }
	else if (clase == 1) {
		if (c.g < 0.5) { q = bucle(c.r, UV + mov * 2.0, l * 0.6); }
		else if (c.g < 1.5) { q = textureLod(letras, vec2(UV.x + TIME * c.b / 255.0 * 0.2 + mov.x * 0.1, (c.r + clamp(UV.y + mov.y * 3.0, 0.04, 0.96)) / 32.0), l * 0.7).rgb; }
		else { q = bucle(mod(c.r + floor(TIME / 7.0 + c.r * 0.43) * 5.0, 16.0), UV + mov * 2.0, l * 0.6); }
		q *= e * mix(0.12, 1.15, night);
	} else if (clase == 3) {
		bool tele = e > 1.9; vec2 uv = UV + mov * 0.05; if (tele) { uv.y += mod(floor(TIME / 7.0 + floor(g_.x / 40.0) * 0.37), 4.0) * 256.0 / float(textureSize(atlas, 0).y); }
		vec4 t = textureLod(atlas, uv, l * 0.8); q = t.rgb * COLOR.rgb * max(e, step(0.02, t.a)) * t.a * mix(tele ? 0.28 : 0.04, 1.2, night);
	} else {
		vec2 u = UV * 2.0 - 1.0; u.x += mov.x * 6.0; q = luz.rgb * (exp(-u.x * u.x * 7.0) * exp(-u.y * u.y * 3.0) * 0.9 + exp(-dot(u, u) * 26.0) * 1.6) * (1.0 - smoothstep(0.80, 1.0, max(abs(u.x), abs(u.y))));
		fres = max(fres, 0.16);      // el asfalto mojado estira las luces fuertes aun mirando casi de arriba
	}
	if (clase == 3) { q *= libre(p, wp.xz, 7); }
	float roto = mix(0.15 + 1.15 * smoothstep(0.36, 0.64, fin.g * 0.55 + mid.b * 0.45), 1.0, ch);      // sobre el grano del asfalto el reflejo se parte
	ALBEDO = min(q, vec3(3.0)) * min(fres * mix(2.6, 3.2, ch), 1.1) * mix(mix(0.62, 0.34, smoothstep(0.12, 0.45, cs)), 1.0, ch) * roto * w * va * moja;
}
