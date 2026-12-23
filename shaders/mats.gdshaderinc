// Materiales compartidos por casas, locales y muebles: dos matrices de texturas (ver tools/gen_interior_textures.py).
uniform sampler2DArray mat_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray mat_n : filter_linear_mipmap, repeat_enable;       // rg relieve, b rugosidad
// Metros que cubre cada repeticion
const float REP[24] = float[](1.0, 1.9, 1.9, 1.5, 2.0, 2.0, 1.8, 0.8, 1.2, 3.0, 1.0, 0.36, 1.8, 0.64, 0.4, 0.9, 1.3, 1.2, 0.22, 0.26, 1.5, 1.6, 2.0, 0.8);
