shader_type spatial;
// Matas de pasto alrededor de la camara (src/world/hierba.gd). COLOR.r = altura en la hoja, INSTANCE_CUSTOM = azar, sequedad. El color sale del mismo
// pasto que pinta el suelo (pais.gdshader), asi la punta se despega y el pie se funde.
render_mode cull_disabled, specular_schlick_ggx, skip_vertex_transform;
#include "res://shaders/nubes.gdshaderinc"
#include "res://shaders/viento.gdshaderinc"
global uniform float wetness; global uniform float night; global uniform float shib_snow; global uniform float helada;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 season = vec3(1.0); uniform float radio = 30.0; uniform float anime = 0.0;
uniform vec4 pisa[2];                // quien pasa: lugar y radio (a pie y el auto); el pasto se aparta y se aplasta
uniform vec4 estela[4];              // dos autos que pasan: lugar y medio largo; rumbo (xz), fuerza y medio ancho
uniform float rocio = 0.0;           // gotitas del amanecer en las puntas
varying vec3 base; varying float h; varying float az;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o.xz, CAMERA_POSITION_WORLD.xz); h = COLOR.r; az = INSTANCE_CUSTOM.x;
	float k = smoothstep(radio, radio * 0.62, d + az * 3.0); VERTEX *= vec3(mix(0.4, 1.0, k), k, mix(0.4, 1.0, k));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = texture(noise_tex, (w.xz - aire.zw) * 0.01171875).r; float s = (sin(TIME * 2.1 + az * 6.3 + w.x * 0.7) * 0.25 + (r - 0.35) * 2.2) * (0.60 + 1.5 * soplo(o.xz)) + soplo(o.xz) * 1.6;
	w.xz += aire.xy * s * h * h * 0.16; w.y -= abs(s) * h * h * 0.03;
	for (int i = 0; i < 2; i++) {
		vec2 e = o.xz - pisa[i].xz; float cerca = pisa[i].w > 0.01 ? smoothstep(pisa[i].w, pisa[i].w * 0.35, length(e)) * step(abs(o.y - pisa[i].y), 1.6) : 0.0;
		w.xz += normalize(e + vec2(1e-4)) * cerca * h * 0.22; w.y -= cerca * h * 0.72 * (w.y - o.y);
	}
	for (int i = 0; i < 4; i += 2) {      // se acuesta hacia donde va el auto, tiembla detras y vuelve
		vec4 q = estela[i + 1]; if (q.z < 0.01) { continue; }
		vec2 e = o.xz - estela[i].xz; float a = dot(e, q.xy); float l = abs(dot(e, vec2(-q.y, q.x))) - q.w; float m = estela[i].w;
		float f = q.z * smoothstep(m + 1.5, m - 1.0, a) * smoothstep(-m - 13.0, -m, a) * smoothstep(4.2, 0.3, l) * step(abs(o.y - estela[i].y), 2.5);
		float t = 0.75 + 0.35 * sin(TIME * 17.0 + az * 6.3 - a * 1.1); w.xz += (q.xy + normalize(e + vec2(1e-4)) * 0.35) * f * t * h * h * 0.24; w.y -= f * t * h * h * 0.10;
	}
	if (k < 0.01) { w = o - vec3(0.0, 5.0, 0.0); }
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0); VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(NORMAL.x * 0.45, 1.0, NORMAL.z * 0.45)), 0.0)).xyz);
	vec2 p = o.xz; vec3 real_ = mix(textureLod(grass_tex, p * 0.16, 3.0).rgb, textureLod(grass_tex, p.yx * 0.031, 2.0).rgb, 0.4) * vec3(0.30, 0.46, 0.38);
	vec3 pint = mix(vec3(0.17, 0.38, 0.07), vec3(0.34, 0.52, 0.10), smoothstep(0.38, 0.62, textureLod(noise_tex, p * 0.0041, 0.0).r));
	base = mix(real_, pint, anime) * season; base = mix(base, base * vec3(1.7, 1.25, 0.8), INSTANCE_CUSTOM.y); base *= bajo_nube(noise_tex, p);
}
void fragment() {
	vec3 c = mix(base * mix(1.0, 2.0, h) * (0.85 + 0.3 * az), vec3(0.70, 0.76, 0.86), max(shib_snow, helada * (0.35 + 0.35 * az)) * smoothstep(0.2, 0.8, h)); ALBEDO = c * mix(1.0, 0.7, wetness); ROUGHNESS = mix(0.8, 0.45, wetness); SPECULAR = 0.25; BACKLIGHT = c * 0.7 * h;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL; EMISSION = c * vec3(0.05, 0.06, 0.12) * night;
	if (rocio > 0.01) {      // cada gota brilla solo desde algunos angulos: titila al moverse la camara
		float m = pow(0.5 + 0.5 * sin(dot(VIEW, vec3(37.0, 51.0, 29.0)) + az * 240.0), 8.0);
		EMISSION += vec3(0.9, 1.0, 1.05) * rocio * step(0.45, fract(az * 57.3)) * smoothstep(0.74, 0.80, h) * smoothstep(0.94, 0.88, h) * m * smoothstep(9.0, 3.0, -VERTEX.z);
	}
}
