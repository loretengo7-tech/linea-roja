shader_type spatial;
// Generado por tools/estilo/variantes.py: no editar; la fuente es shaders/kid.gdshader
#define ANIME
// Cabeza y pelo de los chicos. La cara se proyecta de frente desde una mascara (ver tools/people/kid_face.py).
render_mode cull_disabled, specular_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D face : filter_linear_mipmap, repeat_disable;
uniform vec3 skin = vec3(0.72, 0.42, 0.29);
uniform vec3 tint = vec3(0.03, 0.014, 0.008);
uniform vec3 iris = vec3(0.1, 0.045, 0.018);
uniform vec3 half_size = vec3(0.2);
uniform float blink = 0.0;
uniform bool hair = false;
varying vec3 at;

void vertex() { at = VERTEX / half_size; }

void fragment() {
	if (hair) {
		float ring = smoothstep(0.16, 0.0, abs(at.y - 0.52 + 0.03 * sin(at.x * 23.0)));
		ALBEDO = tint * (0.72 + 0.38 * COLOR.r) + (tint * 1.3 + 0.012) * ring * 0.9;
		ROUGHNESS = 0.55;
		SPECULAR = 0.35;
	} else {
		vec3 c = skin;
		if (at.z > 0.12) {
			vec2 uv = vec2(0.5 + at.x * 0.5, 0.5 - at.y * 0.5);
			uv = clamp(uv, 0.004, 0.996);
			vec4 m = texture(face, vec2(uv.x * 0.5 + (blink > 0.5 ? 0.5 : 0.0), uv.y));
			c = mix(c, c * vec3(1.18, 0.50, 0.46), m.a);
			c = mix(c, vec3(0.86, 0.87, 0.90), m.b);
			c = mix(c, iris * (1.0 + 2.6 * smoothstep(0.50, 0.64, uv.y)), m.g);
			c = mix(c, vec3(0.012, 0.008, 0.010), m.r);
			SPECULAR = mix(0.25, 0.6, m.g);
		}
		ALBEDO = c;
		ROUGHNESS = 0.62;
		BACKLIGHT = vec3(0.10, 0.035, 0.02);
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
