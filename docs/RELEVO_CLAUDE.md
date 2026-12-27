# Relevo para Claude · Akai Yoru 2.1.6

Partí de `version-2` en `fe92b58`. El dueño pidió al final integrar también en `main` y preparar la actualización con el flujo habitual. Esa autorización es para esta entrega. La base de instalación sigue siendo la 22. Los cambios previos de mapa y Veneno ya estaban en `version-2` y no los edité. No cambié los workflows. Antes de otra entrega, comprobar [la versión](https://github.com/loretengo7-tech/linea-roja/releases/tag/v2.1.6) y [Actions](https://github.com/loretengo7-tech/linea-roja/actions).

## Qué revisar

Cada número es un PR de este repositorio. Para ver la lista exacta de archivos se puede usar `git diff --stat fe92b58..astra/<rama>`. En `docs/ESTADO.md` están las mediciones, fuentes y límites de cada cambio.

| PR y rama | Cambio | Comprobación y próximo paso |
|---|---|---|
| #1 tokyo-calles | Generador de veredas, cruces, líneas y flechas. Cambié la malla de Shibuya en las seis sendas del cruce y los accesos rojos, el asfalto y el arbolado. | Cuatro casos de test_cordon y capturas a 1920×1080. Falta hornear el barrio completo desde las fuentes y cotejar el mobiliario con OSM. No propagar sin comparar. |
| #2 tokyo-fachadas | Partí del shader de fachadas-nitidas sobre la rama vigente. Ventanas, luz por cuarto, persianas y aviso MIT de Yong Su en LICENCIAS. | Día y noche en Shibuya. Revisar otras zonas y los tres estilos en dispositivo. Sin fotos nuevas de techos. |
| #3 rendimiento | Shibuya.sight separa las fachadas de las demás mallas y evita cálculos repetidos. | En tests/dev/visibilidad, 100 posiciones pasaron de 8,849 a 6,036 ms de mediana en esta máquina. No son FPS. Solicitar el informe de Ajustes → Mundo → Último cierre inesperado del Android afectado. |
| #4 historia | escena.gd y story_run.gd ajustan el perfil de Kiku y el pulóver de Akari en mar_sola. | story_test a01:7 a31:5, 25 correctas. Ver el atardecer en el mundo completo. |
| #5 kamakura | Canal del Enoden, piedra y arco en sitios.py, pais.json y sitio_fotos.gd. | pais_test sitios:24:25 y dos vistas. Canal ornamental, sin conexión hidráulica. |
| #6 materiales | Madera, hiedra y malla cercana de expendedoras en calidad alta. | Capturas de Kioto. Falta revisar plantas de vereda, rocas y agua. |
| #7 plateau3 | medir_fotos.py estima memoria y descarga sin incluir fotos en la app. | Muestras de Kioto y Taitō. No se confirmó LOD3 de edificios en Nakamise. |
| #8 carteles | exportar_carteles.gd y revisar_carteles.py generan candidatos para inspección. | Revisé una muestra en dos barrios. Quedan centenares por mirar. No quitar decoración a partir del CSV. |
| #9 tunel | TRAZA_VOLANTE=1 registra impactos graves y salidas del auto en Fleet. | via0 pasó cuatro veces en la investigación. No se reprodujo la pérdida del auto. Conservar la prueba original. |
| #10 escuelas | Cursos sueltos en 26 librerías. Se mantiene la compra, sin tocar orden ni cantidad de propiedades. | 26 planos, 9 controles del curso y 24 de escuela. No se añadieron edificios escolares. |
| #11 telefono | LifeUI.refresh dirige el inicio al escritorio si está activa la computadora. | action_test akai pasó de 18/19 a 19/19. action_test pc --pc dio 18/18. No se probó el multijugador en red local. |

## Cómo repetir las pruebas

Usé Godot 4.7.2 en Linux. Para la interfaz y las calles usé renderizado Mobile por software. La escena gráfica completa excedió la memoria disponible. Los retratos de historia son recreaciones en Godot con las poses y cámaras registradas. Los botones de la librería se mostraron en una escena de prueba del interior a partir de las acciones del mostrador.

```bash
godot --headless --path . res://tests/check_scripts.tscn
python3 tools/estilo/variantes.py --ver
(cd tools/shibuya && python3 -m unittest test_cordon)
bash tests/run.sh
godot --headless res://tests/dev/academias.tscn
for p in academia escuela akai; do godot --headless --fixed-fps 60 res://tests/action_test.tscn -- "$p"; done
godot --headless --fixed-fps 60 res://tests/action_test.tscn -- pc --pc
for p in telefono calle semaforos tacto accesos carteles manejo viejo garaje mapa; do godot --headless --fixed-fps 60 res://tests/street_test.tscn -- "$p"; done
TRAZA_VOLANTE=1 godot --headless --fixed-fps 60 res://tests/shibuya_test.tscn -- via0
```

Hubo avisos de objetos y recursos al cerrar las escenas. No se comprobó instalación en hardware real, memoria de GPU móvil ni el cierre intermitente en Android.

## Pruebas de integración

- 399 scripts, 154 sombreadores y variantes al día. Las ocho partes de tests/run.sh sumaron 147 controles sin fallos. En street_test pasaron 101 comprobaciones en diez grupos, incluidas las cinco del mapa. En Shibuya, via0, via1 y manejo sumaron 26 correctas con la integración.
- Una pasada por versión con `godot --headless --fixed-fps 60 res://tests/tirones_test.tscn -- cruce_tokio 22`, de fe92b58 a d894e10. El monitor de proceso y física de Godot informó medianas de 19,50 y 16,49 ms, p95 de 54,07 y 46,81 ms y máximos de 71,88 y 52,88 ms. Pico residente del proceso en Linux según getrusage de 1218,9 y 1210,1 MiB. Ambas pasadas cargaron Tokio y Shibuya. Son muestras de máximos del monitor por intervalo. La caché y la carga de la máquina pueden influir. No extrapolar al teléfono.
