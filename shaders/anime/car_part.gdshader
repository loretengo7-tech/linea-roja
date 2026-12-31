shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/car_part.gdshader
#define ANIME
// Piezas de color liso (plasticos, metal, goma, negro brillante). COLOR trae color x oclusion horneada.
render_mode specular_schlick_ggx;
#define BRILLO 0.9
#include "res://shaders/toon.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0);
uniform float metallic : hint_range(0, 1) = 0.0;
uniform float roughness : hint_range(0, 1) = 0.6;
uniform float brillo = 1.0;      // en la vista de adentro baja
uniform float clear : hint_range(0, 1) = 0.0;
void fragment() {
	ALBEDO = tint * COLOR.rgb;
	float occ = clamp(max(COLOR.r, max(COLOR.g, COLOR.b)) * 8.0, 0.2, 1.0);
	METALLIC = metallic;
	ROUGHNESS = 1.0 - (1.0 - roughness) * brillo;
	SPECULAR = 0.45 * occ * brillo;
	CLEARCOAT = clear * occ * brillo;
	CLEARCOAT_ROUGHNESS = 0.05;
}
