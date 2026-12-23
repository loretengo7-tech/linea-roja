shader_type spatial;
// Torre con un hueco a la altura del departamento del jugador (CityBuilder.open_facade). Solo la usa ese grupo de torres.
#define CUT
render_mode specular_schlick_ggx;
#include "res://shaders/city_facade.gdshaderinc"
