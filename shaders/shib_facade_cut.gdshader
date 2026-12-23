shader_type spatial;
// Edificio con un hueco a la altura del departamento del jugador (Shibuya.open_facade).
#define CUT
render_mode specular_schlick_ggx;
#include "res://shaders/shib_facade.gdshaderinc"
