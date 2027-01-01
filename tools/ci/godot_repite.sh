#!/usr/bin/env bash
# Godot para las pruebas. El dibujante de mentira de la 4.7.2 (--headless) no protege la lista de mallas entre hilos y a veces se cierra con señal 11
# al soltar modelos (servers/rendering/dummy/storage/mesh_storage.h; corregido en la version siguiente). El dibujante de verdad si la protege.
# Solo ante ese cierre se repite, hasta tres veces, y queda avisado. Una prueba que termina mal NO se repite. Sacar al pasar de la 4.7.
for v in 1 2 3; do
	godot-motor "$@"; r=$?
	case "$r" in 134 | 139) ;; *) exit $r ;; esac
	echo "::warning::Godot se cerro solo (salida $r, intento $v): $*"
done
exit $r
