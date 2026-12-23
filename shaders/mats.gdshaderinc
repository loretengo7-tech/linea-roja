// Materiales compartidos por casas, locales y muebles: dos matrices de texturas (ver tools/gen_interior_textures.py y tools/photo_interiors.py).
uniform sampler2DArray mat_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray mat_n : filter_linear_mipmap, repeat_enable;       // rg relieve, b rugosidad
// Metros que cubre cada repeticion
const float REP[24] = float[](2.0, 1.7, 1.7, 2.6, 2.0, 2.0, 2.0, 0.8, 1.2, 2.5, 1.4, 0.6, 1.8, 0.64, 0.4, 1.2, 2.2, 0.95, 0.27, 0.40, 1.5, 1.8, 2.4, 0.8);
