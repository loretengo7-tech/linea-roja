shader_type spatial;
// Fachadas a mas de una cuadra: mismas paredes y ventanas, sin lo que a esa distancia mide menos que un pixel.
#define LITE
#define FAR
render_mode specular_schlick_ggx;
#include "res://shaders/shib_facade.gdshaderinc"
