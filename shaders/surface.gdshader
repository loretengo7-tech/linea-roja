shader_type spatial;
// Material general de muebles, objetos y vehiculos civiles: el color sale del vertice y el detalle es procedural.
// kind: 0 liso, 1 tela, 2 madera, 3 marmol, 4 cuero
render_mode specular_schlick_ggx, diffuse_burley;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float metallic = 0.0;
uniform float roughness = 0.6;
uniform float clear = 0.0;
uniform int kind = 0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float dirt = 0.0;
void fragment() {
	float occ = clamp(max(COLOR.r, max(COLOR.g, COLOR.b)) * 6.0, 0.15, 1.0);
	vec3 c = COLOR.rgb;
	if (tint.a > 0.0) c = mix(c, tint.rgb * clamp(dot(c, vec3(0.33)) * 1.6 + 0.15, 0.0, 1.3), tint.a);
	float r = roughness;
	float near = clamp(1.0 + (VERTEX.z + 3.0) / 9.0, 0.0, 1.0);
	if (kind == 1) {
		vec2 w = UV * 420.0;
		float th = sin(w.x) * sin(w.y);
		float fuzz = texture(noise_tex, UV * 6.0).b;
		c *= 0.88 + 0.1 * th * near + 0.22 * (fuzz - 0.4);
		c += c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.5;
	} else if (kind == 2) {
		float g = texture(noise_tex, UV * vec2(0.35, 5.0)).b;
		float g2 = texture(noise_tex, UV * vec2(1.3, 22.0)).b;
		c *= 0.68 + 0.42 * g + 0.22 * g2;
		r = roughness + 0.12 * (g2 - 0.5);
	} else if (kind == 3) {
		vec2 u = UV * 0.42;
		float a = texture(noise_tex, u).b + 0.5 * texture(noise_tex, u * 2.7 + 0.3).b;
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(a - 0.72));
		float vein2 = 1.0 - smoothstep(0.0, 0.018, abs(a - 0.86));
		c = mix(c * (0.9 + 0.14 * a), c * vec3(0.42, 0.40, 0.38), vein * 0.45 + vein2 * 0.35);
	} else if (kind == 4) {
		float g = texture(noise_tex, UV * 9.0).b;
		c *= 0.86 + 0.24 * g;
		r = roughness + 0.2 * (g - 0.5);
	}
	if (dirt > 0.0) {
		float d = texture(noise_tex, UV * 0.8).b;
		c = mix(c, vec3(0.13, 0.10, 0.07), dirt * smoothstep(0.75 - dirt * 0.6, 1.0, d + dirt * 0.3));
		r = mix(r, 0.9, dirt * 0.7);
	}
	ALBEDO = c;
	METALLIC = metallic;
	ROUGHNESS = r;
	SPECULAR = 0.45 * occ;
	AO = occ;
	AO_LIGHT_AFFECT = 0.25;
	CLEARCOAT = clear * occ;
	CLEARCOAT_ROUGHNESS = 0.06;
}
