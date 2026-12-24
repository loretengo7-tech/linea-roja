shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/city_facade_far.gdshader
#define ANIME
// Torres a mas de una cuadra: mismas ventanas y LED, sin interiores ni texturas de detalle que a esa distancia no llegan a un pixel.
#define LITE
#define FAR
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city_facade.gdshaderinc"
