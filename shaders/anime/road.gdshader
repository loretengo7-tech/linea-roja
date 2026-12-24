shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/road.gdshader
#define ANIME
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/road.gdshaderinc"
void fragment() {
	vec3 alb; vec3 n; float r; float sp; vec3 em; float pd;
	vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, normalize(cross(NORMAL, TANGENT))), dot(VIEW, NORMAL));
	road_surface(UV, UV2, v, alb, n, r, sp, em, pd);
	ALBEDO = alb; ROUGHNESS = r; SPECULAR = sp; EMISSION = em; METALLIC = 0.0;
	NORMAL = normalize(TANGENT * n.x * 0.6 + normalize(cross(NORMAL, TANGENT)) * n.y * 0.6 + NORMAL * n.z);
	AO = mix(0.04, 1.0, open_sky); AO_LIGHT_AFFECT = 1.0 - open_sky;
}
