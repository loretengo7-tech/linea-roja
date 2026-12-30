// Barrido del limpiaparabrisas: una sola cuenta para la escobilla y para las gotas que se lleva.
global uniform float rain_amount;
const float CICLO = 2.0, VAIVEN = 0.65, QUIETO = 0.06, ABRE = 1.75;
float fase() { return fract(TIME / CICLO); }
float anda() { return smoothstep(0.02, 0.05, rain_amount); }
float barrido(float f) { return f < VAIVEN ? 0.5 - 0.5 * cos(TAU * f / VAIVEN) : 0.0; }
