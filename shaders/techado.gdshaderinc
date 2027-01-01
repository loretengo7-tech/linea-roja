// Lugar techado grande (la terminal de un aeropuerto): ahi adentro no se dibuja lluvia ni nieve, pase lo que pase con el mapa de alturas.
// Lo llena WorldSky.tapar(). `tapa_inv` lleva del mundo a la caja; `tapa_med` es media caja (x = 0: no hay ninguna).
uniform mat4 tapa_inv = mat4(1.0);
uniform vec3 tapa_med = vec3(0.0);
bool bajo_tapa(vec3 w) { return tapa_med.x > 0.0 && all(lessThan(abs((tapa_inv * vec4(w, 1.0)).xyz), tapa_med)); }
