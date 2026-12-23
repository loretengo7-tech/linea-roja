# Estado real del proyecto

## Probado sin teléfono

| Prueba | Resultado |
|---|---|
| Compilación de scripts | 143 archivos y 42 sombreadores, 0 errores |
| Recorrido completo: crear personaje, comprar, comer, trabajar, auto, nafta, carrera, casa, decorar, dormir, mascota, taller, guardar y volver a abrir | 71/71 |
| Reglas de la vida (banco, negocios, pareja, capital inicial, etc.) | 58/58 |
| Palanca táctil, motos con conductor, paradas y accesos | 28/28 |
| Garaje propio con los 16 autos, y partida vieja que lo recibe | 30/30 |
| Semáforos: cuatro por cruce, bien ubicados y con la misma luz que obedecen los autos | 5/5 |
| Carteles: todos los locales con nombre en japonés y traducción | 3/3 |
| Calidad automática y botón atrás de Android | 13/13 |
| APK firmado, instalado y abierto en un Android 14 emulado, con OpenGL | Ver la última corrida de **APK de Android** en Actions |
| Frieren: piezas del armario, bastón que se guarda al sentarse, guardado, y los demás personajes | 15/15 |
| 10 empleos en la calle, de inicio a cobro (cajero y piloto se prueban en el recorrido) | 30/30 |
| Lanchas, yate, helicóptero, colectivo y clases | 20/20 |
| Dos partidas conectadas: encontrarse, vivir juntos, permisos, decorar a la vez, cuenta, transferencias | 36 + 36, sin fallas |
| Dos partidas: viajar juntos, auto prestado, bailar y salida | 13 + 22, sin fallas |
| Menús y táctil del juego de carreras | 45/45 y 29/29 |
| Reglas de carrera, guardado, física | 13/13, 7/7, 15/15 |
| Carrera completa, contrarreloj, modo libre | 19/19, 4/4, 3/3 |
| Carreras de IA en las 7 pistas | Terminaron los 6 autos en todas |
| Obstáculos dentro de las pistas de ciudad | 0 |

La red se probó con dos partidas en la misma computadora, no con dos teléfonos. El toque se probó con eventos simulados y las imágenes con un renderizador por software. La versión anterior se jugó en un iPhone y de ahí salieron los arreglos de la palanca, las motos, las estaciones, las paradas y los semáforos. **Esta versión todavía no se abrió en ningún teléfono.**

El Android emulado no muestra Vulkan de Godot (un proyecto vacío también queda en negro), así que la prueba usa OpenGL en la calidad mínima. Sirve para saber que el juego se instala, abre, carga, llega al menú y sale bien; no dice nada de Vulkan ni de velocidad.

## Pendiente de probar en los teléfonos

- **Rendimiento: no se midió ningún FPS.** Hay objetivo de 60 y modo de 30, pero son objetivos, no resultados.
- Aspecto con Metal y MetalFX (iPhone) y con Vulkan de cada marca (Android), temperatura, batería y memoria.
- La ciudad nocturna nueva: las capturas de control se hicieron con un renderizador por software.
- Sensación táctil, inclinación, vibración, zonas seguras y sonido.
- Un iPhone y un Android reales en la misma red y con internet compartido.

## Límites conocidos

- El modo de a dos es solo en la misma red Wi-Fi o con internet compartido; no funciona a distancia por internet.
- Los destinos del aeropuerto son viajes con efecto en la partida, no ciudades para recorrer.
- La ropa de los personajes prediseñados cambia de color, no de prenda. Frieren además tiene capa, bastón y pijama que se ponen y se sacan.
- Las fotos se guardan en la carpeta del juego (app Archivos), no en Fotos.
- Sin trazado de rayos: Godot no lo ofrece en iOS ni en Android. Los reflejos nocturnos de la ciudad son un cálculo propio, no trazado.
- iOS no informa el estado térmico a Godot. El control reduce la resolución cuando bajan los cuadros, no por temperatura.
- El LC 500 no tiene interior modelado: su cámara interior usa la del capó.
- Los retrovisores no reflejan.
- Los sonidos de motor son sintetizados, no grabaciones.
- La potencia y el agarre de los rivales se equilibran con tu auto para que haya pelea; no hay aceleración artificial durante la carrera.
