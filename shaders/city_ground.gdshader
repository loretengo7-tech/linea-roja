shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://shaders/city_ground.gdshaderinc"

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

}
