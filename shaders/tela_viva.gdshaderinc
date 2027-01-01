// La tela de la ropa movida por nedo-blender (tools/estilo/viva.py, src/people/prenda.gd): UV2.x es el lugar de cada punto suelto en `corre` y UV2.y cuanto cuelga.
// Solo en quien se ve de cerca; en la multitud queda apagada.
uniform sampler2D corre : filter_nearest, repeat_disable;      // un renglon por cuadro
uniform sampler2D tela_n : filter_nearest, repeat_disable;
uniform bool tela = false;
instance uniform vec4 paso = vec4(0.0);             // renglon, renglon siguiente, mezcla y fuerza
instance uniform vec4 paso_b = vec4(0.0);           // lo mismo para la marcha que se va
instance uniform vec4 inercia = vec4(0.0);          // lo que se atrasa al arrancar, frenar o girar
void tela_suma(int i, vec4 p, inout vec3 v, inout vec3 n) {
	if (p.w < 0.004) { return; }
	v += mix(texelFetch(corre, ivec2(i, int(p.x)), 0).xyz, texelFetch(corre, ivec2(i, int(p.y)), 0).xyz, p.z) * p.w;
	n += (mix(texelFetch(tela_n, ivec2(i, int(p.x)), 0).xyz, texelFetch(tela_n, ivec2(i, int(p.y)), 0).xyz, p.z) * 2.0 - 1.0) * p.w;
}
void tela_mueve(vec2 u, inout vec3 v, inout vec3 no) {
	int i = int(u.x * 4096.0 + 0.5) - 1; if (!tela || i < 0) { return; }
	vec3 n = no * (1.0 - clamp(paso.w + paso_b.w, 0.0, 1.0)); tela_suma(i, paso, v, n); tela_suma(i, paso_b, v, n); no = normalize(n + vec3(0.0, 0.0001, 0.0));
	float g = inercia.w * u.y, s = sin(g), c = cos(g); v.xz = mat2(vec2(c, -s), vec2(s, c)) * v.xz; v += inercia.xyz * u.y;
}
