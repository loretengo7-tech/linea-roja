shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// Vidrio de espejo: muestra lo que ve la camara reflejada (ver mirrors.gd). La imagen ya viene sin corregir (HDR lineal).
uniform sampler2D view : hint_default_black, filter_linear, repeat_disable;
uniform float on = 0.0;
void fragment() {
	vec3 c = texture(view, UV).rgb * vec3(0.93, 0.96, 0.97);
	float d = UV.x * 0.8 + UV.y;                      // brillo en diagonal, como se dibujan los espejos
	float g = smoothstep(0.42, 0.44, d) * (1.0 - smoothstep(0.56, 0.58, d)) + smoothstep(0.62, 0.635, d) * (1.0 - smoothstep(0.67, 0.685, d));
	ALBEDO = c + g * 0.035;
	ALPHA = on;
}
