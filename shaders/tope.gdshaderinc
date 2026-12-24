// Los blancos conservan el dibujo: sin esto el sol del mediodia los quema
vec3 tope(vec3 c) { float m = max(c.r, max(c.g, c.b)); float x = max(m - 0.26, 0.0); return m > 0.26 ? c * ((0.26 + x / (1.0 + x * 3.2)) / m) : c; }
