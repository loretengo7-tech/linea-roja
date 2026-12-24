shader_type spatial;
// Torres a mas de una cuadra: mismas ventanas y LED, sin interiores ni texturas de detalle que a esa distancia no llegan a un pixel.
#define LITE
#define FAR
render_mode specular_schlick_ggx;
#include "res://shaders/city_facade.gdshaderinc"
