shader_type spatial;
// Version liviana para telefonos modestos: mismas fachadas y LED, sin interiores dentro de las ventanas.
#define LITE
render_mode specular_schlick_ggx;
#include "res://shaders/city_facade.gdshaderinc"
