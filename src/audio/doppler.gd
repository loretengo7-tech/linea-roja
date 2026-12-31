class_name Doppler
extends RefCounted
## Cuanto sube o baja el tono de algo que pasa: agudo mientras viene, grave cuando se va. Se mide con la distancia al que escucha, asi sirve tambien
## para un tren, que suena en el vagon mas cercano y no en un punto fijo. Los saltos (otro tren, un traslado) no cuentan.

const SONIDO := 343.0
const RAPIDO := 110.0          ## m/s: mas que esto es un salto, no una velocidad
const NOTORIO := 1.35          ## apenas mas que el real: en un parlante chico el de verdad casi no se nota

var _d := -1.0
var _v := 0.0


func tono(d: float, dt: float) -> float:
	if dt <= 0.0: return 1.0 / (1.0 + _v / SONIDO * NOTORIO)
	var v := (d - _d) / dt if _d >= 0.0 else 0.0
	_d = d
	if absf(v) < RAPIDO: _v = lerpf(_v, v, 1.0 - exp(-dt * 6.0))
	return clampf(1.0 / (1.0 + _v / SONIDO * NOTORIO), 0.72, 1.45)
