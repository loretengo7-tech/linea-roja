shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always;
#include "res://shaders/city_ground.gdshaderinc"
#include "res://shaders/ssr.gdshaderinc"
void fragment() {
	vec3 alb; vec3 n; float r; float pd;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	city_surface(wn, alb, n, r, pd);
	vec3 up = NORMAL;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = alb; ROUGHNESS = r; METALLIC = 0.0; SPECULAR = mix(0.35, 0.5, wetness);
	vec3 li = city_light(wpos, n);
	EMISSION = li * alb;
	// Reflejo aproximado de neones sobre piso humedo (aun sin trazado)
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 5.0);
	float gloss = mix(0.12, 1.0, pd) * wetness;
	EMISSION += li * fres * gloss * 0.55;
	if (wetness > 0.05) {
		vec3 rn = normalize(mix(up, NORMAL, 0.10 + 0.22 * (1.0 - pd)));
		vec4 h = trace(VERTEX + up * 0.03, reflect(-VIEW, rn), FRAGCOORD.xy, pd, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		float k = h.a * wetness * mix(0.55, 1.0, pd);
		SPECULAR *= 1.0 - k * 0.85;
		EMISSION += min(h.rgb, vec3(6.0)) * clamp(fres * 1.7, 0.0, 1.0) * k;
	}
}
