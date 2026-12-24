shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/city_facade.gdshader
#define ANIME
// Torres de la ciudad. Cubo unitario por instancia; ventanas con interior mapping y siete lenguajes de fachada.
// INSTANCE_CUSTOM = (semilla, estilo / 8, semilla 2, tono). COLOR de instancia = acento de neon.
render_mode specular_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city_facade.gdshaderinc"
