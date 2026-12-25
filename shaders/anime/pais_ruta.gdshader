shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/pais_ruta.gdshader
#define ANIME
// Rutas del pais: UV en metros (x = al costado del eje, y = a lo largo). COLOR.r = 1 en el hormigon de los puentes.
render_mode specular_disabled;
#define PISO
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/city.gdshaderinc"
#ifndef ANIME
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float raya(float x, float at, float hw) { float w = fwidth(x) + 0.004; return smoothstep(hw + w, hw - w, abs(x - at)); }
void fragment() {
	vec2 p = wp.xz; vec3 m = texture(noise_tex, p * 0.013).rgb; vec3 m2 = texture(noise_tex, p * 0.09).rgb;
#ifdef ANIME
	float pt = texture(pint_piso, p * 0.13).r; vec3 a = pintar(vec3(0.150, 0.152, 0.180), pt, 0.75); vec3 h = pintar(vec3(0.52, 0.51, 0.50), pt, 0.6);
#else
	vec3 a = texture(asphalt_tex, p * 0.31).rgb * 0.40 * (0.5 + 0.8 * m.r); vec3 h = vec3(0.42, 0.41, 0.40) * (0.8 + 0.4 * m2.r);
#endif
	float x = UV.x; float ln = max(raya(abs(x), 4.05, 0.075), raya(x, 0.0, 0.075) * step(fract(UV.y / 10.0), 0.5));
	a *= 1.0 - 0.10 * (raya(abs(x), 1.2, 0.35) + raya(abs(x), 2.8, 0.35));      // huellas
	a = mix(a, vec3(0.74, 0.73, 0.70), ln * (0.55 + 0.45 * smoothstep(0.30, 0.45, m2.r)));
	a = mix(a, vec3(0.36, 0.33, 0.29) * (0.7 + 0.6 * m2.g), smoothstep(4.30, 4.58, abs(x) + (m2.b - 0.5) * 0.3));
	vec3 c = mix(a, h, step(0.5, COLOR.r));
	float ch = smoothstep(0.46, 0.62, m.g) * wetness; c *= mix(1.0, 0.55, wetness);
	ALBEDO = c; ROUGHNESS = mix(0.88, 0.12, ch); SPECULAR = mix(0.25, 0.5, wetness); EMISSION = c * vec3(0.05, 0.06, 0.12) * night;
}
