shader_type spatial;
// Torres de la ciudad. Cubo unitario por instancia; ventanas con interior mapping y siete lenguajes de fachada.
// INSTANCE_CUSTOM = (semilla, estilo / 8, semilla 2, tono). COLOR de instancia = acento de neon.
render_mode specular_schlick_ggx;
#include "res://shaders/city_facade.gdshaderinc"
