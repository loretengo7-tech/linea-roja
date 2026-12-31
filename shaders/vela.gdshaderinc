// Las ventanas se apagan de a una cuando la gente se va a dormir y se prenden de a poco a la mañana. `vela` la pone WorldSky segun la hora.
#ifndef VELA_INC
#define VELA_INC
global uniform vec2 vela;      // parte de las luces que sigue prendida: x viviendas, y oficinas
float despierto(float azar, float casa) { return step(azar, mix(vela.y, vela.x, casa) + 0.001); }
#endif
