# Estado real del proyecto

## Probado sin teléfono

| Prueba | Resultado |
|---|---|
| Compilación de scripts | 205 archivos y 64 sombreadores, 0 errores |
| Recorrido completo: crear personaje, comprar, comer, trabajar, auto, nafta, carrera, casa, decorar, dormir, mascota, taller, guardar y volver a abrir | 71/71 |
| Reglas de la vida (banco, negocios, pareja, capital inicial, etc.) | 59/59 |
| Palanca táctil, motos con conductor, paradas y accesos | 28/28 |
| Garaje propio con los 16 autos, y partida vieja que lo recibe | 30/30 |
| Semáforos y carteles | 5/5 y 3/3 |
| Calidad automática, medidor de FPS y botón atrás de Android | 17/17 |
| Manejar por la ciudad: nada falta, aparece ni desaparece a la vista | 6/6, sobre unos 16.000 objetos revisados |
| Iconos del mapa: todos dibujados, filtros y destino | 5/5 |
| Viviendas: planos, compra, venta, muebles y terminaciones | 24/24 y 16/16 |
| Construir la casa propia: dibujar, avisos, entrar, vivir | 13/13 |
| Animaciones al usar cosas y bailes | 9/9 y 9/9 |
| Hijos: adoptar, cuidar, crecer, escuela, guardado | 18/18 |
| Pedido por teléfono: pago, viaje de la moto por la calle, entrega | 20/20 |
| Frieren: piezas del armario, bastón, guardado, y los demás personajes | 15/15 |
| 25 empleos en la calle, de inicio a cobro (cajero y piloto se prueban en el recorrido) | 79/79 |
| Lanchas, yate, helicóptero, colectivo y clases | 20/20 |
| Dos partidas conectadas: encontrarse, vivir juntos, permisos, decorar a la vez, cuenta, transferencias | 36 + 36, sin fallas |
| Dos partidas: viajar juntos, auto prestado, bailar y salida | 13 + 22, sin fallas |
| Dos partidas: ver el auto del otro, caminar de la mano, dormir los dos, contactos | 25 + 32, sin fallas |
| Dos partidas: mascotas e hijos compartidos | 18 + 26, sin fallas |
| Tele: canales, volumen, luz, GIF propios, noticiero con datos de la partida y los cinco videos de licencia libre | 42/42 |
| Dos partidas: mirar la misma tele y pasarse un GIF | 14 + 17, sin fallas |
| Actualización desde el juego: bajar, cortar y seguir, firma falsa, clave vencida, pasarla por Wi-Fi, volver atrás si no arranca | 17/17, contra un servidor de prueba |
| Primera actualización publicada (1.2.1, 62 MB): firma válida y huella igual a la del paquete publicado | Comprobado en Releases |
| Actualización con el juego de tamaño real (491 MB): el paquete de un cambio chico pesó 2 KB y la app lo tomó al reiniciar | Hecha en Linux |
| Shibuya: llegar y volver, entrar a los 122 locales, usar puestos, máquinas y juegos | 33/33, 3/3 y 21/21 |
| Shibuya: 78 departamentos y 10 casas (compra, ascensor, entrar, ventanas) | 46/46 y 21/21 |
| Shibuya: manejar, trabajos, pedido por teléfono y carrera nocturna | 10/10, 16/16 y 9/9 |
| Pista de Shibuya: nada la bloquea, y los rivales la terminan en las tres dificultades | 507 puntos sin obstáculos, 6 de 6 autos cada vez |
| Paquete de la 1.3 encima de la app 1.2 publicada: abre Shibuya y corre la carrera sin reinstalar | Hecha en Linux |
| Menús y táctil del juego de carreras | 47/47 y 29/29 |
| Reglas de carrera, guardado, física | 13/13, 7/7, 15/15 |
| Carrera completa, contrarreloj, modo libre | 19/19, 4/4, 3/3 |
| APK firmado, instalado y abierto en un Android 14 emulado, con OpenGL | Ver la última corrida de **APK de Android** en Actions |

La red se probó con dos partidas en la misma computadora, no con dos teléfonos. El toque se probó con eventos simulados y las imágenes con un renderizador por software. La versión 1.0 se jugó en un iPhone y en un Android, conectados entre sí; de ahí salieron los arreglos de esta. **La 1.3 todavía no se abrió en ningún teléfono.**

El Android emulado no muestra Vulkan de Godot (un proyecto vacío también queda en negro), así que la prueba usa OpenGL en la calidad mínima. El primer arranque compila los sombreadores con el procesador y a veces Android lo corta por lento; en ese caso la prueba lo abre de nuevo. Sirve para saber que el juego se instala, abre, carga, llega al menú y sale bien; no dice nada de Vulkan ni de velocidad.

## Rendimiento: qué cambió en la 1.1

Medido en una computadora, con la misma vista de la ciudad de día en calidad Alto:

| | Antes de rehacer la carga | Después |
|---|---|---|
| Triángulos dibujados, con sombras | 819.000 | 393.000 |
| Tandas de dibujo | 429 | 245 |
| Peor cuadro de guiones al manejar | 13 a 14 ms | cerca de 5 ms; hasta 12 ms el cuadro en que se arma un local |

Dibujar la mitad ayuda, pero **no dice cuántos FPS da un teléfono**. Para saberlo: **Ajustes → Mostrar FPS**.

## Pendiente de probar en los teléfonos

- **Rendimiento: no se midió ningún FPS.** Hay objetivo de 60 y modo de 30, pero son objetivos, no resultados.
- Aspecto con Metal y MetalFX (iPhone) y con Vulkan de cada marca (Android), temperatura, batería y memoria.
- La ciudad nocturna nueva: las capturas de control se hicieron con un renderizador por software.
- Sensación táctil, inclinación, vibración, zonas seguras y sonido.
- La actualización desde el juego en un iPhone y en un Android de verdad: hasta ahora se probó en una computadora.
- El video de la tele (Theora, decodificado por el procesador): se ve bien en las pruebas, pero no se midió cuánto consume en un teléfono.
- Shibuya entero: aspecto, fluidez y memoria. Tiene más gente y carteles que la ciudad, así que es la zona a mirar primero con **Mostrar FPS**.
- Las novedades de a dos (mano, dormir, mascotas, hijos, autos a la vista) entre un iPhone y un Android de verdad.

## Límites conocidos

- Actualizar desde el juego no cambia el motor ni los permisos del teléfono: para eso hay que instalar la app de nuevo. En iPhone con cuenta gratuita, la firma de 7 días de Apple sigue igual.
- La tele no trae One Piece ni otras series comerciales completas. Trae animé con licencia libre o de dominio público, cortos originales y lo que cada uno cargue en "Mis GIF".
- iOS no le da a Godot un selector de archivos: los GIF se pasan por la app Archivos o pegando un enlace.
- En Shibuya los locales, sus nombres y sus interiores son inventados: del barrio real salen los edificios, las calles y el relieve. Los que no tienen puerta marcada no se pueden visitar.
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
