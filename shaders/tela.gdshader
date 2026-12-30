shader_type spatial;
// Paño de noren que se mueve con una simulacion ya calculada (tools/estilo/tela.py -> assets/real/tela.bin). Mismo aspecto que el papel "japan".
// UV2 = lugar en la grilla de la simulacion; la tercera medida de `mov` es el tiempo.
render_mode cull_disabled;
#include "res://shaders/viento.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler3D mov : filter_linear, repeat_enable;
uniform vec2 celda = vec2(0.0357, 0.0769);      // un paso de la grilla en UV2
uniform vec2 paso = vec2(0.0547, 0.055);        // el mismo paso en metros
uniform float vuelta = 5.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float t = TIME / vuelta + fract(dot(o, vec3(0.37, 0.71, 0.53)));
	vec3 d = textureLod(mov, vec3(UV2, t), 0.0).xyz;
	float col = fract(UV2.x * 4.0); vec2 s = vec2(col > 0.8 ? -1.0 : 1.0, UV2.y > 0.95 ? -1.0 : 1.0);      // en la orilla se mide para el otro lado
	vec3 dx = (textureLod(mov, vec3(UV2 + vec2(celda.x * s.x, 0.0), t), 0.0).xyz - d) * s.x + vec3(paso.x, 0.0, 0.0);
	vec3 dy = (textureLod(mov, vec3(UV2 + vec2(0.0, celda.y * s.y), t), 0.0).xyz - d) * s.y - vec3(0.0, paso.y, 0.0);
	float so = 0.65 + 0.9 * soplo(o.xz); d *= so; dx = mix(vec3(paso.x, 0.0, 0.0), dx, so); dy = mix(-vec3(0.0, paso.y, 0.0), dy, so);
	VERTEX += d; NORMAL = normalize(cross(dy, dx));
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb * COLOR.rgb; ROUGHNESS = 0.85; SPECULAR = 0.2; BACKLIGHT = ALBEDO * 0.35;
}
