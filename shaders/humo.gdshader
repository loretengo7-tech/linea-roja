shader_type spatial;
// Humo, polvo y vapor en bocanadas. Se funde antes de tocar el piso (sin eso cada bocanada terminaba en una linea recta contra el suelo), arriba
// recibe mas luz que abajo y se borra al acercarse a la camara. INSTANCE_CUSTOM: x = giro, z = cual de los dibujos de la hoja.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform sampler2D dibujo : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tinte : source_color = vec4(1.0);
uniform float hojas = 1.0;            // cuadros por lado de la hoja
uniform vec2 cerca = vec2(0.8, 3.2);
instance uniform float suelo = -10000.0;      // altura del piso donde sale
varying float arriba; varying float alto; varying vec4 c;
void vertex() {
	float s = sin(INSTANCE_CUSTOM.x); float k = cos(INSTANCE_CUSTOM.x); vec2 p = vec2(VERTEX.x * k - VERTEX.y * s, VERTEX.x * s + VERTEX.y * k);
	float t = length(MODEL_MATRIX[0].xyz);
	vec3 w = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y) * t;
	arriba = p.y / max(length(VERTEX.xy), 0.0001); alto = w.y - suelo; c = COLOR;
	float n = floor(INSTANCE_CUSTOM.z * hojas * hojas - 0.001); n = clamp(n, 0.0, hojas * hojas - 1.0);
	UV = (UV + vec2(mod(n, hojas), floor(n / hojas))) / hojas;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 d = texture(dibujo, UV) * c * tinte;
	ALBEDO = d.rgb * (1.0 + 0.22 * arriba);
	ALPHA = d.a * smoothstep(0.0, 0.55, alto) * smoothstep(cerca.x, cerca.y, -VERTEX.z);
}
