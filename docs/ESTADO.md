# Estado real del proyecto

## Probado sin iPhone

| Prueba | Resultado |
|---|---|
| Compilación de scripts | 135 archivos, 0 errores |
| Recorrido completo: crear personaje, comprar, comer, trabajar, auto, nafta, carrera, casa, decorar, dormir, mascota, taller, guardar y volver a abrir | 65/65 |
| Reglas de la vida (banco, negocios, pareja, etc.) | 54/54 |
| 10 empleos en la calle, de inicio a cobro (cajero y piloto se prueban en el recorrido) | 30/30 |
| Lanchas, yate, helicóptero, colectivo y clases | 20/20 |
| Dos partidas conectadas: encontrarse, vivir juntos, permisos, decorar a la vez, cuenta | 26 + 29, sin fallas |
| Dos partidas: viajar juntos, auto prestado, bailar y salida | 8 + 17, sin fallas |
| Menús y táctil del juego de carreras | 45/45 y 29/29 |
| Reglas de carrera, guardado, física | 13/13, 7/7, 15/15 |
| Carrera completa, contrarreloj, modo libre | 19/19, 4/4, 3/3 |
| Carreras de IA en las 7 pistas | Terminaron los 6 autos en todas |
| Obstáculos dentro de las pistas de ciudad | 0 |

La red se probó con dos partidas en la misma computadora, no con dos teléfonos. El toque se probó con eventos simulados y las imágenes con un renderizador por software. **Nadie firmó, instaló ni abrió el juego todavía en un iPhone.**

## Pendiente de probar en el iPhone

- **Rendimiento: no se midió ningún FPS.** Hay objetivo de 60 y modo de 30, pero son objetivos, no resultados.
- Aspecto con Metal, MetalFX, temperatura, batería y memoria.
- Sensación táctil, inclinación, vibración, zonas seguras y sonido.

- Dos iPhone reales en la misma red y con internet compartido.

## Límites conocidos

- El modo de a dos es solo en la misma red Wi-Fi o con internet compartido; no funciona a distancia por internet.
- Los destinos del aeropuerto son viajes con efecto en la partida, no ciudades para recorrer.
- La ropa de los 4 personajes prediseñados cambia de color, no de prenda.
- Las fotos se guardan en la carpeta del juego (app Archivos), no en Fotos.
- Sin trazado de rayos: Godot no lo ofrece en iOS.
- iOS no informa el estado térmico a Godot. El control reduce la resolución cuando bajan los cuadros, no por temperatura.
- El LC 500 no tiene interior modelado: su cámara interior usa la del capó.
- Los retrovisores no reflejan.
- Los sonidos de motor son sintetizados, no grabaciones.
- La potencia y el agarre de los rivales se equilibran con tu auto para que haya pelea; no hay aceleración artificial durante la carrera.
