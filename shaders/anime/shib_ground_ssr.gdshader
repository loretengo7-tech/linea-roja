shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_ground_ssr.gdshader
#define ANIME
render_mode depth_draw_always, specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/shib_ground.gdshaderinc"
#include "res://shaders/ssr.gdshaderinc"
void fragment() {
	vec3 alb; vec3 n; float r; float pd;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	shib_surface(wn, alb, n, r, pd);
	vec3 up = NORMAL;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = alb; ROUGHNESS = r; METALLIC = 0.0; SPECULAR = mix(0.35, 0.5, wetness);
	vec2 so = open_at(wpos.xz); AO = mix(so.x, 1.0, mix(0.62, 0.24, night)) * (1.0 - mix(0.3, 0.5, night) * so.y * step(0.5, wn.y)); AO_LIGHT_AFFECT = 0.0;
	vec3 li = city_light(wpos, n);
	li *= 1.0 + 4.2 * smoothstep(22.0, 130.0, CAMERA_POSITION_WORLD.y - wpos.y);      // desde un piso alto las calles se ven encendidas
	EMISSION = li * alb;
	// Reflejos de la ciudad en el piso. De noche el asfalto queda siempre algo humedo, como en las avenidas recien regadas.
	vec3 mir = vec3(0.0);
	float damp = max(wetness * 0.8, 0.5 * night) * night;
	if (damp > 0.02) {
		float fr = 0.035 + 0.965 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 5.0);
		vec3 wv = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		vec3 rr = reflect(wv, normalize(mix(wn, n, 0.18 * (1.0 - pd))));
		mir = min(city_reflect(wpos, rr), vec3(0.9)) * min(fr * mix(0.55, 1.5, max(pd, wetness * 0.6)) * 1.5, 0.9) * damp;
	}
	// Reflejo aproximado de neones sobre piso humedo (aun sin trazado)
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 5.0);
	float gloss = mix(0.12, 1.0, pd) * wetness;
	EMISSION += li * fres * gloss * 0.12;
	if (wetness > 0.05) {
		vec3 rn = normalize(mix(up, NORMAL, 0.10 + 0.22 * (1.0 - pd)));
		vec4 h = trace(VERTEX + up * 0.03, reflect(-VIEW, rn), FRAGCOORD.xy, pd, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		float k = h.a * wetness * mix(0.55, 1.0, pd);
		SPECULAR *= 1.0 - k * 0.85;
		EMISSION += min(h.rgb, vec3(3.0)) * clamp(fres * 1.7, 0.0, 1.0) * k;
		mir *= 1.0 - k;      // lo que ya se ve en pantalla no se suma dos veces
	}
	EMISSION += mir;
}
