shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/shib_facade_far.gdshader
#define ANIME
// Fachadas a mas de una cuadra: mismas paredes y ventanas, sin lo que a esa distancia mide menos que un pixel.
#define LITE
#define FAR
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/shib_facade.gdshaderinc"
