class_name Pausa
extends RefCounted
## Reparte un armado largo entre varios cuadros. Quien arma pregunta seguido `if air and air.corto(): await air.sigue`;
## quien lo lleva pone el limite en `hasta` y emite `sigue` en cada cuadro. Sin limite, todo corre de una vez.

signal sigue
var hasta := 0x7FFFFFFFFFFFFFFF


func corto() -> bool: return Time.get_ticks_usec() > hasta
