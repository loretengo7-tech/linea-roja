# Auditoría para Claude · Akai Yoru 2.1.6

Base comprobada en origin/version-2, d0754721476a66569af8b36a719ff867c5ed567b. Únicamente diagnóstico. No se cambió el juego, las animaciones, las partidas del usuario ni los flujos de publicación. No mezclar con los PR 12 a 14. Los nombres de capturas remiten al paquete privado entregado al dueño. No subir las imágenes al repo público sin su autorización.

## Orden de revisión

1. Historia a09 bloquea la batería de integración. Revisar también los cobros de pasajes antes de publicar.
2. Cabina y aeropuerto. El dueño ve deformaciones delante del asiento y percibe el avión y el aeropuerto vacíos. Priorizar legibilidad, ocupación y funcionamiento en teléfono.
3. Audio de lluvia, obstáculos en mapas y pruebas que la integración no alcanzó a correr.
4. Validar presupuesto de memoria y tiempos en equipos de destino antes de sumar recursos. P1 indica riesgo funcional o de entrega, P2 defecto visible o audible, P3 revisión de diseño.

## P1 · Historia y automatización

[Job 160904803889](https://github.com/loretengo7-tech/linea-roja/actions/runs/52039549057/job/160904803889) en el mismo SHA. El 27/12/2026 a las 02:28:36 UTC, historia a09 registró 42 bien y 1 mal. Paso 4 de 6, talk en p:kamikochi:200:120, puesta mar, índice de línea 19 desde cero. Akari y Sayo están a 0,07 m. tests/story_test.gd 143–170 comprueba una distancia mínima de 0,42 m salvo gestos de contacto. El fallo mide las posiciones, aunque la cámara de ojos oculte a una de ellas.

Reproducir con `godot --headless --fixed-fps 60 res://tests/story_test.tscn -- a09`, luego aislar con `a09:4`. Para verlo, usar `res://tests/dev/world.tscn -- CARPETA "ep a09 4 18,19" libre`. Ver data/life/story.json y src/open/escena.gd, _preparar, sitio y _da. La entrega de luz de Sayo al protagonista precede al fallo. _da calcula una meta a 0,92 m del destinatario sin comprobar si Akari ocupa ese punto. Hipótesis a verificar midiendo antes y después del desplazamiento. Conservar voces y texto. Exigir 10 pasadas completas, comprobar pies y encuadre y repetir a10–a32, c01–c11 y carrera.

El flujo corta en el primer error y sobrescribe historia.log en cada iteración. Quedaron omitidos empleos y vehículos, dos partidas conectadas, actualización de punta a punta y vida y recorrido completo. Registrar por capítulo, conservar logs y ejecutar bloques independientes aunque otro falle. No marcar la versión como aprobada por haber generado el instalador.

## P1 · Pasajes y dinero

Reproducido en lógica aislada de Godot con banco real del juego, saldo suficiente e interfaz cerrada. AirRide.buy desde Haneda a Chitose debitó 179,3333 unidades internas. Sin embarcar, buy a Kansai debitó otras 121,3333. En ambos casos step quedó en wait. La única opción de la puerta fue «Embarcar a Kansai». Falta comprobar la secuencia con pulsaciones reales. src/ui/life/pages_city.gd 329–340 vuelve a ofrecer Volar. src/open/air_ride.gd 63–87 cobra con Life.bank.pay antes de reemplazar ticket. El guard comprueba conducción, trabajo, _busy y ride.on, no la espera de embarque. Además alejarse más de 700 m vacía step y conserva ticket sin ofrecer usarlo. La pérdida por distancia figura en un comentario como decisión deliberada, pero el aviso de compra no la anticipa.

Probar Haneda con fondos suficientes. Comprar Chitose, reabrir el mostrador antes de embarcar, elegir Kansai, revisar saldo, movimientos y destinos accesibles. Repetir con fondos insuficientes, alejamiento, guardado y recarga. Definir una política de cambio y cancelación visible. Verificar que todo débito corresponda a un pasaje utilizable o una pérdida aceptada explícitamente.

## P2 · Avión

### Encuadre y respaldos

Se usó Godot 4.7.2 en Linux, renderer Mobile con Vulkan por software. Estudio aislado con AirRide._armar, _sentar, modelo original, luz de cabina, fondo liso y calidad 2. Posiciones locales (±1,74, 4,63, 6,9332), FOV vertical 60°, pitch −0,10 rad. frente.png y frente_der.png miran hacia la nariz, pasillo.png gira hacia el centro. El respaldo rojo angular ocupa la mayor parte de la zona central mirando al frente desde ambos lados. Se ven puntos negros y rayas en paredes, portaequipajes y asientos. No atribuir esos artefactos a una GPU concreta sin otra captura. Ver tools/avion.py 33–60, 79–89, shaders/pueblo_tex.gdshader y src/world/models.gd 410–427. Revisar simplificación de Head/Tray, huecos y normales, filtrado de la muestra blanca junto al borde del atlas, oclusión y planos coplanares por separado. No desplazar toda la cámara a ciegas.

En vista lateral el rayo central impacta el marco en ambas ventanas. Prueba independiente con TriangleMesh sobre Models.avion(["cabina"]).mesh.get_faces(), sin pasajeros ni alas. Desde la posición anterior, yaw = atan2(−0,97 × lado, 0,20). El rayo central corta en (±2,327233, 4,569841, 6,812121). En 91 × 51 rayos uniformes sobre una pantalla aproximadamente 16:9, 80,46 % toca la malla interior antes de 2 m. Es una estimación geométrica, no un recuento de píxeles. Ver air_ride.gd 230–234, 257, 417–429 y world_camera.gd 208–217. Proyectar el centro del hueco de la fila real y revisar el eje visual al inclinar y girar. La comprobación de viaje en tests/viajes_test.gd 127 en adelante no evalúa visibilidad de ventanas ni respaldos.

### Pasajeros y aeropuerto

Se crearon 7 pasajeros en el estudio y hay personas visibles al mirar al pasillo. No se pudo afirmar que falten siempre. Hay 13 filas de seis plazas, dos bloques de tres. _sentar selecciona 4/5/7/8 personas según calidad, como máximo 10,3 % de las plazas, con posiciones concentradas alrededor de la fila 6. _ubica oculta a todos desde fuera. Medir cuántos se crean, cuántos están visibles y cuántas cabezas aparecen delante de la cámara en cada calidad, tras cambiar de ventanilla, al regresar desde fuera y durante el descenso. Separar vacíos por diseño de desapariciones. Probar proxies sentados baratos en filas lejanas y caras detalladas cerca. Evitar poblar el asiento del jugador. Mantener las animaciones bajo responsabilidad de Claude.

src/pais/aeropuerto.gd 149–175 y 370–473. El hall ya tiene islas de facturación, balanzas, tablero, asientos, tres puertas, un quiosco y cinta. Hay 12 posiciones fijas. El límite efectivo es 6/8/10/12 según calidad. Nace una persona cada 6 cuadros dentro de 85 m, se liberan por encima de 130 m y se ocultan a menos de 7 m de ShibFolk.corte. Revisar el valor de corte después de una escena y los accesos laterales. Comparar el primer cuadro y el 90.

### Encargo de diseño del dueño

Usar como referencia funcional el [plano oficial de Haneda T2](https://tokyo-haneda.com/site_resource/floor/pdf/floor__pdf_floor_map_t2_en.pdf). Hacer un recorrido legible de entrada, facturación, control, puerta y embarque. Separar llegadas y recogida de equipaje. Prever escaleras mecánicas en ambos sentidos con descansillos sin obstáculos, escalera fija y ascensor alternativo. Ensayar equipaje, silla de ruedas, NPC y ambos sentidos. Añadir filas, personal de control y pasajeros con maletas, indicadores de destino y hora coherentes con el billete, panel de tren y bus, carros, taquillas, aseos, tiendas de recuerdos regionales, cafetería y máquinas. Usar pictogramas y rótulos como 出発, 到着, 保安検査場, 搭乗口, 手荷物受取所. Verificar el contraste desde altura de ojos, que no haya colisiones con puertas o señalización y que los anuncios japoneses tengan subtítulos. Sin marcas reales ni copiar planos o logos.

### P2 · Tablero y densidad de Haneda

En hall.png y puertas.png, escena Aeropuerto.armar con sitio haneda y luz de las 13, 75 cuadros previos y calidad 2. Se crearon 10 personas. La perspectiva central queda muy vacía y el dorso del tablero es liso. Esto último es coherente con Label3D.double_sided = false, no es un fallo de carga. La densidad se percibe mejor en la zona de espera que en el acceso. Revisar el recorrido real de las personas, actualmente ancladas a sitios fijos.

Defecto comprobable en src/pais/aeropuerto.gd 396–411. Se dibuja «搭乗中 A tiempo» para todos los aeropuertos salvo la isla. 搭乗中 indica embarque en curso, 定刻 indica puntualidad. La lista toma la hora al construir el edificio y fija Ciudad Neón a las 13:30. No refleja la espera del pasajero ni el paso del reloj. Mantener hora, destino, puerta y estado en un modelo común. Comprobar una espera de dos horas y el cruce de medianoche. Si es un panel ilustrativo, diferenciarlo del vuelo contratado.

## P2 · Audio

**Lluvia persistente, reproducida.** src/open/open_world.gd 894–900 llama a AudioManager.set_rain con el 25 % en interiores o conduciendo. src/audio/audio_manager.gd 182–209 vuelve antes de aplicar el nuevo volumen cuando coinciden pista y reproducción. En un proceso Godot de prueba se llamó a set_rain con 1, 0.25, 0.75 y 0, esperando 1,8 s en cada paso. La propiedad volume_db dio −7, −7, −7 y −50 con reproducción detenida en el último. Los objetivos de los dos pasos intermedios eran −19,04 y −9,50 dB. Es la ganancia del reproductor, no una medición de altavoz. Actualizar la ganancia de la pista activa sin reiniciar el bucle ni relanzar fundidos en cada cuadro. Probar exterior → tienda → vehículo → exterior y lluvia que termina mientras está entrando. Revisar también una transición A → B → A durante el fundido, porque el retorno temprano puede dejar vivo el cambio a B.

**Voces y efectos.** Se decodificaron 2.071 archivos con libsndfile en assets/audio, assets/voces y assets/tele. No se encontraron archivos totalmente mudos ni fallos de apertura. tests/voces_test.tscn contó 1.267 renglones, cero voces faltantes y cero pistas de labios ausentes o más largas. Escucha puntual de la unión del bucle de avion.ogg y de la voz abdad9bd7d.ogg de Akari, sin concluir sobre toda la mezcla. El sonido del avión dura 8 s a 32 kHz y su pico decodificado es 0,5755. El loop=false del import no prueba un corte, pues AudioManager.sound solicita una copia en bucle.

Cinco OGG de voz superan ±1 en coma flotante por una o dos muestras. No confundir con saturación audible. Medir tras el bus Voice, compresor y limitador antes de normalizar. Pasos desde 1 y líneas desde 0.

| Capítulo | Paso | Línea | Voz | Archivo | Pico |
|---|---:|---:|---|---|---:|
| a06 | 5 | 7 | farolero | f1eabfba0b | 1,0382 |
| a13 | 2 | 6 | Akari | abdad9bd7d | 1,0472 |
| a23 | 2 | 8 | Sumi | 5fdc8ead8d | 1,0332 |
| a24 | 5 | 7 | protagonista | 1a28926753 | 1,0008 |
| a25 | 4 | 11 | farolero | 71fdc536d5 | 1,0078 |

## Mapa, calles y edificios

Revisión de la medición geométrica de la base 2.1.6 realizada antes del PR 13. No contar los resultados de ese PR como si ya estuviera integrado. Se probaron segmentos verticales a cinco desplazamientos y el brazo de faroles contra suelo, edificio, réplica y cartel en 30 zonas. La tabla recoge los índices desde cero de los 66 candidatos entre 31.973 objetos. La prueba inicial de farola corta usó 4,38 m. Verificar a 4,60 m y postes a 9,50 m. Repetir con la herramienta tests/dev/auditar.tscn del PR 13 en un entorno de prueba. Las posiciones de malla y las colisiones deben coincidir. No retirar decoración por un indicio geométrico.

| Zona | Farol | Poste | Árbol de calle | Árbol de parque |
|---|---|---|---|---|
| shibuya | 103, 106 | 150 | 69, 215 | — |
| akihabara | 152, 155, 241, 245, 426 | 304 | — | — |
| tokio | 94 | 91, 93, 141, 150, 175 | 130 | — |
| osaka | — | 163, 180, 183, 185, 234, 299, 311 | — | — |
| kioto | — | 324, 374, 477 | — | — |
| sapporo | — | — | — | 149, 167, 170 |
| yokohama | — | 36, 263, 264 | — | — |
| nagoya | — | — | — | — |
| fukuoka | — | 161, 334 | — | — |
| hiroshima | — | — | — | — |
| kanazawa | — | 62, 173, 353, 473 | — | — |
| furukawa | — | 85, 116, 422, 565 | — | — |
| shirakawa | — | 18 | — | — |
| fuji | — | 212, 341, 363, 369 | — | — |
| takayama | — | 662 | — | — |
| ginzan | — | — | — | — |
| kinosaki | — | 65, 275, 276, 360, 380, 424 | — | — |
| onomichi | — | 70, 452, 454, 504 | — | — |
| otaru | — | 180 | — | — |
| kamakura | — | — | — | — |
| yotsuya | — | 79 | — | — |
| suwa | — | — | — | — |
| oze | — | — | — | — |
| miyajima | — | — | — | — |
| arashiyama | — | — | — | — |
| kamikochi | — | — | — | — |
| ine | — | — | — | — |
| magome | — | — | — | — |
| ouchi | — | 260 | — | — |
| miyama | — | 74, 85, 122 | — | — |

La captura previa de Shibuya en el farol 103 confirma la penetración del viaducto, cerca de x=70,61 y z=206,49 locales. Reproducir con tests/dev/shib.tscn, ZONA=shibuya y toma "poste,13,64,199,2,70.6,206.5,4,58". Para el resto verificar cada caso desde ambos sentidos y con cámara baja. Esta medición no comprueba cruces entre muebles, cables, copas, voladizos laterales, rutas nacionales ni accesibilidad de interiores.

### Viviendas

tests/dev/audit_homes.tscn recorrió 702 combinaciones y emitió ocho claves de baja ocupación. No informó fallos de paso ni superposiciones con sus umbrales. Son agrupaciones de casos, no ocho casas rotas. Verificar antes de añadir decoración. El umbral del test es 13 % del suelo para habitaciones de al menos 12 m² con exclusiones. Preservar recorridos y no tocar el orden de viviendas en las partidas.

- duplex/living, 48 m². showa 10 %, classic 11 %, coastal y boho 12 %.
- mansion/lounge, 20 m². washitsu, otaku y kawaii 12 %.
- modern_house/dining, 20 m². showa 7 % o 12 %, industrial 8 %, cabin y boho 9 %, nordic, cabin y washitsu también aparecen con 12 %. Revisar las dos semillas.

## Cobertura y límites para la próxima pasada

- Local, perfil de pruebas independiente. tests/run.sh pasó 147 comprobaciones en ocho bloques. En tests/dev/pantallas.tscn se aceptaron dos imágenes sanas, se descartaron las corruptas con errores esperados de decodificación y volvió el contenido inicial al retirarlas.
- Historia a09 repetida localmente con 42 aciertos y el mismo fallo a 0,07 m. Al cerrar, Godot avisó de 441 instancias y dos recursos en uso. Comparar cierre normal y salida de test antes de diagnosticar una fuga.
- Integración del SHA citado, 81 resultados sin fallos antes de a09. Incluye menú, teléfono (20), mapa (5), tele (42), 27 grupos de Shibuya, nueve de viajes, 19 de ciudades y pueblos, apertura y a01–a08. Pasar una aserción de estado no garantiza que el jugador pueda leer, pulsar o escuchar lo correcto.
- Pendiente en teléfono físico y PC con GPU. Recorrer menú, nueva partida, carga, ajustes y vuelta atrás. En teléfono revisar bordes, teclado, scroll, llamadas y mapas al cambiar orientación, pausar y retomar. Comprobar que cerrar una pantalla no ejecute la acción del mundo debajo. Probar guardado tras compra y tras aterrizar, recuperar partida sin red y reconectar durante viaje.
- Dos intentos de captura con el mundo completo, vuelo y a09, agotaron la memoria del entorno de 8 GiB con llvmpipe. El contador oom_kill pasó de 0 a 2. Sin fotos de esos dos recorridos completos. No extrapolar a Android ni atribuirlo al juego sin medir con GPU. Las imágenes de cabina y terminal son renders reales aislados. viaducto.png es una referencia anterior de la base. En Shibuya comprobar en particular poste 150 en (147,45 / −2,755 / 171,33). El CSV privado contiene el resto.
- Falta inspección visual y acústica exhaustiva. Para cada zona de la tabla recorrer accesos, cruces, bajo puentes, azoteas accesibles, interiores, bordes de agua y límites de carga de día y noche, con lluvia y en seco. Ir a pie, en coche y en ambas cámaras. Guardar zona, semilla, posición, rumbo, hora, calidad y foto por fallo. Incluir diálogos simultáneos, distancia, auriculares y altavoz. Revisar colisión invisible y objetos flotantes incluso donde la tabla no encontró cruces.

## Recursos para evaluar antes de importar

Registrar en LICENCIAS autor, URL individual, versión de licencia, fecha y cambios. Guardar prueba de la autorización de redistribuir el archivo fuente en un repositorio público. Revisar texturas incluidas, marcas y derechos de terceros. Priorizar CC0. En CC BY conservar crédito, enlace de licencia y cambios. Evitar NC, ND y licencias editoriales. Ninguna descarga o incorporación forma parte de esta auditoría.

### Cabina y terminal

Candidatos de Sketchfab listados con atribución. Revalidar ficha y disponibilidad antes de usar.

- [Cabina de agung.ihackstuff](https://sketchfab.com/3d-models/a-detail-airplane-cabin-blender-7d175b0d6c6e4075b9a3648000174f8b), unos 804 mil triángulos. Referencia de respaldos y bandejas, demasiado costosa para cargar directamente.
- [Control de seguridad de leorismals2020](https://sketchfab.com/3d-models/airport-security-scene-low-poly-93eaa668be934b0d88e308fae53dcc9b), unos 16 mil triángulos. Revisar escala de las cintas y pasos libres.
- [Maleta de Moon_Studio](https://sketchfab.com/3d-models/suitcase-16a80a9f0375413e9f752e493ff24341), unos 5800 triángulos. Simplificar ruedas y asas para multitudes.

### Texturas, naturaleza y ciudad

- [Poly Haven](https://polyhaven.com/license), recursos CC0. [Cedro japonés](https://polyhaven.com/a/japanese_cedar_bark), [zelkova](https://polyhaven.com/a/japanese_zelkova_bark) y [plátano](https://polyhaven.com/a/japanese_sycamore). Comparar escala de corteza con tronco y comprobar repetición.
- [ambientCG](https://docs.ambientcg.com/license/), [ShareTextures](https://www.sharetextures.com/p/license), [TextureCan](https://www.texturecan.com/terms/), [CGBookcase](https://www.cgbookcase.com/textures), [3DTextures](https://3dtextures.me/about/) y [CC0 Textures](https://cc0-textures.com/). Buscar asfalto, pavimento táctil, aluminio, tapizado y terrazo. Confirmar licencia por descarga y orientación de normales.
- [Quaternius](https://quaternius.com/packs/simplenature.html), [Kenney](https://kenney.nl/assets/nature-kit) y [KayKit](https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0/blob/main/LICENSE.txt). Vegetación y volúmenes urbanos ligeros para distancia. Comprobar estilo antes de acercarlos al jugador.
- [Poly Pizza](https://poly.pizza/), [3Dassets.one](https://3dassets.one/about-creators) y [OpenGameArt](https://opengameart.org/). Índices para mobiliario, puestos y equipaje. Seguir hasta la fuente original y validar cada licencia.

## Optimización propuesta y cómo medirla

1. Fijar recorrido Haneda → cabina → Chitose y otro por Shibuya con lluvia. Tres pasadas frías y tres calientes por equipo y calidad. Tomar tiempos CPU y GPU por cuadro, p50/p95/p99, pico de RAM y VRAM, llamadas de dibujo, triángulos y pausas al cargar. Presupuestos orientativos de 33,3 ms a 30 FPS y 16,7 ms a 60 FPS. Comparar capturas en el mismo encuadre y revisar temperatura tras 15 minutos.
2. Medir memoria antes, durante y después de _load_around y de liberar el aeropuerto. Revisar si conviven dos regiones y la cabina. Escalonar carga y liberación solo si se confirma el pico. Perfilar nubes y actualizaciones de objetos lejanos durante crucero.
3. Comparar la malla actual con instancias de los 26 bloques de tres asientos de tools/avion.py 85–89. Medir antes de dividir una malla ya agrupada. Agrupar por material y sector, usar MultiMesh por zona para maletas y vegetación. Mantener colisiones simples y comprobar límites de visibilidad.
4. Ensayar LOD para pasajeros, impostores distantes, sombras limitadas a lo cercano y oclusores en muros opacos de terminal. Evitar oclusores en cristal o accesos. Medir coste CPU de oclusión en móvil. Probar mipmaps con margen en atlas, compresión de texturas por plataforma y resolución menor para objetos pequeños.
5. Separar tirones de compilación de los de lectura de disco. Registrar compilaciones al entrar, al cambiar clima y al mirar por la ventana. Precargar solo variantes frecuentes. Comparar cada cambio por separado y rechazar regresiones de visibilidad, sincronía de voces o interacción.

Referencias de Godot para Claude · [rendimiento 3D](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) · [compilación](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) · [servidores](https://docs.godotengine.org/en/stable/tutorials/performance/using_servers.html) · [oclusores](https://docs.godotengine.org/en/stable/classes/class_occluderinstance3d.html).

## P3 · Herramienta de captura del menú

Prueba A/B con Godot a 1600 × 900. Ejecutar res://tests/dev/menu.tscn con argumentos tras -- de tipo RUTA main 2 sinfondo. El cuarto argumento libera m.noche. En menu_sin_fondo.png falta el fondo deliberadamente, pero hubo 52 errores al invocar is_inside_tree sobre una instancia liberada en src/ui/menu_scene.gd:64 desde src/ui/hilo_menu.gd:108. Validar la referencia antes de consultarla y repetir hasta obtener cero errores.

Control con RUTA main 2 sin cuarto argumento, menu_0.png. Sin ese error de script, 103 llamadas de dibujo, 389 MB de memoria estática y 383 MB de vídeo declarados por el motor. No sumar esas cifras como memoria física. Aviso de 41 instancias al salir. El fallo aislado corresponde a la herramienta, sin evidencia de que afecte al menú normal.

## Pedidos de realismo para Claude

Ampliación de diseño pendiente de implementación. Los pedidos del dueño están en negrita. Las reglas concretas y los ejemplos son propuestas ajustables. Mantener las partidas existentes y respetar las áreas reservadas.

### Viajes y alojamiento

- **Exigir compra anticipada de pasajes.** Publicar horarios por fecha y ruta. Mostrar hora local, precio, plazas y cierre de venta antes de cobrar. Probar inicialmente un cierre 30 minutos de juego antes de la salida. Si ya cerró, ofrecer el siguiente servicio. Distinguir cierre de venta y cierre de embarque. Conservar el pasaje si el jugador sale del aeropuerto. Resolver primero el problema de cobros descrito arriba.
- **Elegir asiento.** Plano por fila con ventanilla, centro y pasillo, ala y orientación de vuelo. Diferenciar libre, ocupado y seleccionado también con símbolos. Confirmar asiento y pago juntos. La tarjeta, la posición física de la cámara y la distribución de pasajeros deben respetar la elección. Comprobar que ningún NPC ocupe esa plaza.
- **Reservar hoteles.** Desde el teléfono elegir zona, noches y habitación. Mostrar total en yenes, horario de recepción y política de cancelación. Guardar confirmación, ubicación y llave al registrarse. Proponer hoteles de negocios cerca de estaciones, cápsulas y ryokan con genkan, tatami y futón. Permitir avisar de llegada tardía si el vuelo se demora.

**Prueba de viaje.** Para un vuelo de las 16:00 con cierre a las 15:30, probar 15:29, 15:30 y 15:31. Repetir con doble toque, último asiento y saldo insuficiente. Guardar y cargar fuera de la terminal. Confirmar un solo débito por reserva, asiento correcto y habitación disponible al llegar después de medianoche. Si hay cancelación por temporal, ofrecer cambio o devolución y avisar al hotel con autorización del jugador.

### Meteorología compartida por el mundo, la tele y el radar

**Mostrar en el noticiero cuándo va a llover de verdad en cada zona y sumar un radar de lluvia.** Usar el tiempo de la partida. Generar por región frentes con posición, dirección, intensidad y duración. Guardar su evolución y el reloj. Consultar la misma simulación desde el mundo, la TV, el teléfono y los aeropuertos. Evitar que entrar a un edificio o cargar una partida vuelva a sortear el clima.

Proponer un mapa animado con hora, ubicación, leyenda de intensidad y desplazamiento de las celdas. Separar observación pasada de proyección futura. Dar una franja estimada de inicio y fin por barrio. Incluir subtítulos y símbolos legibles sin depender del color.

**Prueba de continuidad.** Preparar un frente que entre en Shibuya a las 17:10 y llegue más tarde a Haneda. Ver el boletín a las 16:40, guardar, dormir o viajar, y contrastar el radar con las primeras gotas y el fin de la lluvia en ambas zonas. Repetir al acelerar el reloj y al cruzar medianoche.

### Lluvia y viento a nivel de calle

- **Mejorar los gráficos de lluvia.** Variar de llovizna a chaparrón. Oscurecer el pavimento progresivamente, acumular agua en depresiones y secar primero las zonas soleadas. Añadir ondas, reflejos de carteles, salpicaduras de ruedas, huellas húmedas en entradas y agua que corre hacia rejillas. Evitar lluvia bajo techos y dentro de vehículos. Probar túneles, puentes y aleros.
- **Mover las hojas con el viento.** Compartir dirección y ráfagas entre copas, ramas, hojas, lluvia inclinada, banderas y cortinas noren. Anclar troncos y variar la respuesta por especie. Ver la ráfaga recorrer una avenida en lugar de mover todos los árboles al unísono.
- **Mostrar gotas sobre los cables y verlas caer.** Acumular gotas pequeñas bajo el cable, hacer que se junten y deslicen hacia puntos bajos. Al desprenderse, desviarlas con el viento y producir una onda, una salpicadura o un sonido según dónde caigan. Mantener goteo residual después del chaparrón. Revisar contraluz diurno y neón nocturno.
- Dar identidad sonora a chapa, paraguas, follaje y cristal. Retrasar el trueno según distancia al relámpago. Resolver la atenuación interior ya diagnosticada. Hacer que peatones abran paraguas, esperen bajo marquesinas y eviten charcos grandes.

### Fauna y fenómenos naturales

**Incorporar animales.** Distribuir por hábitat, estación y hora. Probar gorriones en plazas, cuervos cerca de puntos de residuos, gatos en callejones, cigarras en verano, ranas tras la lluvia y ciervos en áreas rurales apropiadas. Darles refugios y rutas de escape. Comprobar que no aparezcan dentro de paredes, sobre vías activas o delante de la cámara. Interrumpir el canto cuando corresponda al clima.

**Incorporar desastres naturales.** Empezar con tifones e inundaciones localizadas. Vincular alertas, refugios, cierres de calles y retrasos de trenes y vuelos al estado real de la simulación. Tratar sismos por separado, sin pronosticarlos en el boletín de lluvia. Considerar réplicas y avisos costeros cuando correspondan. Identificar las alertas como ficción del juego. Ofrecer frecuencia ajustable, desactivación, subtítulos y reducción de destellos y sacudidas. Garantizar una ruta segura y recuperación de servicios sin bloquear la historia ni perder la partida.

### Orden y presupuesto de rendimiento sugeridos

1. Resolver cobros y persistencia. Compartir reloj, itinerarios y clima entre sistemas.
2. Probar una ruta completa con hotel, asiento, boletín y tormenta en Shibuya y Haneda. Registrar capturas comparables de día, de noche y después de la lluvia.
3. Añadir fauna y eventos regionales una vez comprobada la recuperación tras guardar y cargar.
4. El dueño acepta una descarga mayor para ganar detalle. Medir por separado almacenamiento, memoria y tiempo por cuadro. Reservar gotas individuales y colisiones para cables cercanos, usar brillo animado a distancia y reutilizar partículas. Simular fauna lejana por horarios. Reducir frecuencia de actualización del radar fuera de pantalla sin alterar el pronóstico. Comparar lluvia máxima, tráfico, fauna y terminal llena juntos con la misma escena seca en teléfono y PC. Conservar horarios, reservas y alertas en todas las calidades.

## Plan por fases aprobado por el dueño

Los números conservan la lista original. Las fases son un orden sugerido para Claude. Los detalles adicionales de naturaleza son propuestas de implementación. Este apartado documenta trabajo pendiente. Antes de empezar, comprobar qué llegó a la rama de destino y conservar partidas, decoración y tareas reservadas. Los horarios comerciales (13) y las expendedoras (14) ya existen según el dueño. Integrar sus estados y evitar duplicarlos.

### Fase 1 · Contacto físico y hojas al paso de un auto

**Dos fallos señalados por el dueño, por reproducir en la versión de destino.** El personaje atraviesa NPC y los vehículos atraviesan NPC. Verificar por separado peatones ambientales y de historia, a pie y en vehículo. Revisar capas, máscaras y actualizaciones de posición. Combinar anticipación de trayectorias con contacto físico. Evitar que dos personas se bloqueen en una puerta o que un empujón desplace a alguien a través de una pared. Para vehículos, comprobar el recorrido entre cuadros, frenada, reacción y recuperación. Probar marcha atrás, giros, frenadas, cruces concurridos y cambios de zona a 30 y 60 FPS. Conservar los contactos intencionales en escenas.

**Hojarasca interactiva, prioridad visual.** Acumular hojas junto a cordones, rejillas y rincones protegidos. Las ruedas desplazan las que pisan. El aire del vehículo levanta las secas a los costados y deja remolinos detrás. Variar altura y alcance con velocidad, tamaño del vehículo y viento. Las húmedas pesan más, algunas se pegan al asfalto y otras se desplazan con el agua. Al asentarse, conservar el claro que dejó la pasada. Pasar dos veces por el mismo montón, primero despacio y luego rápido, también en reversa. Comparar seco, lluvia y auto detenido. Evitar que el montón reaparezca al girar la cámara o que las hojas atraviesen paredes.

### Fase 2 · Naturaleza, materiales y luz

- **1 y 2.** Estaciones por fecha, altitud y región. Floración de sakura, verdor estival, arces de otoño y ramas desnudas en invierno. Pasto que cede bajo pasos y ruedas y recupera la forma gradualmente.
- **3 y 4.** Nieve acumulativa en tejados, ramas, autos y calzada. Huellas de zapatos y neumáticos sobre nieve, barro y arena que se borran con nuevas precipitaciones, agua o pisadas.
- **5 y 6.** Rayos de sol que cambian al moverse la copa. Niebla local en valles, bosques, lagos y pueblos al amanecer, con claros al ganar altura.
- **7 y 8.** Polen, polvo a contraluz, pétalos y hojas sueltas. Adaptación gradual de exposición al entrar y salir de túneles, sin apagar la interfaz ni quemar señales.
- **9 y 10.** Grietas, pintura descascarada, musgo y relieve de roca visibles de cerca. Ondas y salpicaduras según profundidad y velocidad al pisar, tirar objetos o cruzar con un auto.
- **45 y 46.** Posición del sol, fases lunares y constelaciones según lugar, fecha y hora. Resplandor urbano que oculta estrellas en Tokio y cielos más oscuros en zonas rurales.

**Más detalles gráficos para probar en una calle, un bosque y un arroyo**

1. Hojas translúcidas al sol con nervaduras visibles y un envés más claro cuando las voltea una ráfaga.
2. Rocío en puntas de pasto que brilla al cambiar el ángulo de cámara y desaparece antes al sol que a la sombra.
3. Ramas que se inclinan bajo el peso de nieve o agua y recuperan altura al soltar la carga.
4. Gotas grandes que siguen cayendo de los árboles después de escampar y marcan círculos bajo la copa.
5. Pétalos flotando en remolinos del arroyo, atrapados detrás de piedras o acumulados contra una rejilla.
6. Raíces que levantan baldosas y pequeños brotes entre juntas. Ajustar el suelo transitable para que el personaje no tropiece con el detalle visual.
7. Sombras de nubes que avanzan sobre laderas, edificios y arrozales a la misma velocidad que el cielo.
8. Barro que salta hacia el guardabarros según el giro de la rueda y deja un rastro cada vez más tenue al volver al asfalto.
9. Líneas secas bajo coches estacionados y aleros, visibles al mover el auto durante una lluvia.
10. Hielo fino que se derrite primero junto a rejillas cálidas, nieve sucia en bordes y charcos de deshielo.
11. Espuma contra piedras, fondo de agua menos visible al remover sedimentos y reflejos que se fragmentan al pasar una rueda.
12. Mariposas que levantan vuelo al rozar las flores y luciérnagas estacionales cerca de arroyos oscuros.

**Control de las once técnicas anteriores.** Revisar el trabajo de astra/paisaje antes de duplicarlo. Registrar para cada técnica rama, escena, dispositivo, calidad y evidencia visual. Comprobar desplazamiento por mapa de alturas, ramificación fractal, recorte alfa, texturas procedurales, PCSS, GTAO, reflexión planar, mapa de flujo, partículas, iluminación volumétrica y emisión con bloom. Distinguir prototipos locales de funciones integradas. En particular, confirmar el algoritmo de sombras y oclusión antes de etiquetarlos PCSS o GTAO.

### Fase 3 · Calles y edificios que cambian

- **11 y 12.** Interiores visibles de restaurantes, oficinas y viviendas, con profundidad al caminar frente a ellos. Luces independientes, sombras de personas, cortinas y televisores coherentes con horario y ocupación. Comprobar desde ambos lados del vidrio.
- **15.** Las obras deben terminar en construcciones reales. Pasar de preparación y cimientos a estructura, fachada, acabados y apertura. Guardar el avance por parcela. Al terminar, retirar vallas, desvíos y grúas, habilitar accesos y actualizar colisiones y rutas. Probar guardar en cada etapa, salir del barrio y volver días después.
- **16 y 17.** Bolsas y recogida municipal por día, camión y calle limpia tras su paso. Aires acondicionados, medidores, tuberías, bicicletas, cables y tapas de alcantarilla propias de cada ciudad. Verificar puertas y paso peatonal.
- **19.** Templos y santuarios con ofrendas, amuletos, omikuji y campanas según corresponda a cada lugar.

### Fase 4 · Viajes y vehículos

- **21 a 24.** Limpiaparabrisas con barrido visible sobre gotas, cristales empañados por humedad y temperatura, desempañado, suciedad acumulada de barro, polvo y sal, lavado y suspensión que responda a baches, desniveles y badenes.
- **25 y 26.** Tráfico por horarios y congestión. Ambulancias, bomberos y policía con prioridad. El tráfico cede y vuelve al carril sin invadir la vereda.
- **28 y 29.** Aeropuertos con despegues, aterrizajes, remolcadores y equipaje. Turbulencias, servicio de comida, aviso de cinturón, anuncios de cabina y cambios acústicos en ascenso y descenso. Integrar con reservas y asientos del apartado anterior.
- **30.** Peajes japoneses y áreas de servicio con estacionamiento, combustible, baños y restaurantes. Comprobar que una barrera cobre una sola vez por cruce.

### Fase 5 · Personas y vida escolar

- **31 y 33.** Rutinas con hogar, destino, trabajo y horarios. Ropa según temperatura y lluvia, incluidos impermeables, bufandas y uniformes de temporada.
- **35 y 36.** Estornudos, protegerse del sol, tiritar y secarse. Vaho al exhalar en frío que se disipa con el viento y desaparece al entrar en un ambiente cálido.
- **37 y 38.** Paseos con perros, bicicletas y compras. Clubes escolares, actividades extracurriculares, ceremonias y festivales escolares según calendario. Comprobar cruces y entradas a la hora de salida.

### Fase 6 · Sonido y acontecimientos

- **39 a 41.** Reverberación en estaciones y túneles, habitaciones amortiguadas, voces y música filtradas por paredes y puertas. Paisajes regionales con cigarras, viento costero, pasos a nivel, anuncios comerciales y altavoces municipales.
- **42 a 44.** Doppler al pasar trenes y vehículos, pasos según calzado y superficie, sonidos domésticos lejanos de vajilla, aspiradoras, televisores, duchas y puertas. Comparar desde la calle, con ventana abierta y cerrada.
- **48.** Cortes eléctricos solo en algunas tormentas. Decidir una vez por evento y zona, conservar el resultado al recargar. La mayoría de las tormentas mantiene el servicio. Restaurar por sectores ventanas, semáforos y comercios. Probar explícitamente una tormenta sin corte y otra con corte parcial.
- **50.** Noticias basadas en hechos de la partida, incluidos incidentes de tránsito, eventos escolares, resultados deportivos disponibles, retrasos y apagones. Compartir lugar, hora y estado con el mundo. Evitar anunciar sucesos inexistentes o repetir como activo uno ya resuelto.

### Entrega por fase

Comparar antes y después con igual cámara, semilla, hora y clima. Para hojas, colisiones y cambios temporales incluir secuencia o clip. Medir tiempos de cuadro y picos de memoria. Reservar la simulación individual para objetos próximos y conservar a distancia el estado de la zona. Registrar qué se comprobó, qué falló y qué sigue pendiente en cada plataforma.

## Segunda selección de realismo para Claude

23 pedidos aprobados para incorporar a las fases anteriores. Conservar estos identificadores al repartir tareas. Los efectos comparten el clima, el viento y la humedad de la partida.

### Clima · fase 2

- **61.** Unir gotas sobre los cristales y formar regueros que cambien al girar el vehículo o pasar el limpiaparabrisas.
- **62.** Variar el tamaño de las gotas con la intensidad de la lluvia.
- **63.** Mostrar vapor breve cuando empieza a llover sobre asfalto caliente.
- **64.** Hacer que las canaletas desborden durante aguaceros intensos.
- **65.** Iluminar edificios e interiores visibles por las ventanas al caer un relámpago. Respetar el ajuste de reducción de destellos.
- **66.** Mostrar arcoíris cuando coincidan sol y lluvia, según la posición del observador respecto del sol.
- **67.** Hacer rebotar el granizo en vehículos y tejados.
- **68.** Formar tormentas a partir de nubes tridimensionales en evolución, sincronizadas con el radar.
- **69.** Desprender nieve de los tejados cuando se acumule suficiente peso.
- **70.** Canalizar el viento entre edificios altos y reforzar las ráfagas en esquinas expuestas.

### Detalles del mundo · fase 3

- **71.** Hacer girar los ventiladores exteriores de los aires acondicionados cuando estén funcionando.
- **72.** Mover la ropa tendida en balcones con el viento y hacer que los vecinos la recojan cuando llueva.
- **74.** Hacer oscilar ligeramente los cables eléctricos entre postes, manteniendo los anclajes y las gotas sobre el cable.
- **77.** Permitir que las aves se posen en los cables y acompañen su movimiento.
- **78.** Reflejar anuncios luminosos y semáforos en los charcos. Verificar el cambio de color y el apagado cuando corresponda.
- **79.** Simular profundidad interior en ventanas lejanas mediante parallax mapping. Al acercarse, conservar la iluminación y la perspectiva del interior visible.

### Interacción física · fases 1, 4 y 5

- **91.** La estela de aire de los camiones mueve hierba, hojas y papeles según velocidad y distancia.
- **92.** Al cruzar un charco, salpicar y mojar veredas y peatones dentro del alcance del agua.
- **93.** Al acelerar sobre grava, despedir piedritas desde las ruedas.
- **94.** Apartar ramas y hojas de los arbustos al atravesarlos y dejar que recuperen su forma.
- **97.** Inclinar y deformar los paraguas con las ráfagas fuertes sin perder el contacto con la mano.
- **98.** Mantener un goteo decreciente de ropa y pelo al entrar mojado en un edificio.
- **100.** Hacer que botellas, latas, cajas y conos reaccionen al contacto, rueden o vuelquen y vuelvan al reposo.

**Prueba conjunta sugerida.** Recorrer una esquina de Shibuya antes, durante y después de un chaparrón. Filmar desde la vereda y desde el auto mientras pasa un camión junto a un peatón con paraguas. Contrastar el viento de fondo con la estela, el alcance del agua, el reflejo del semáforo y el goteo al entrar. Repetir en seco como control. Probar nieve y granizo en escenas separadas.

### Repositorios indicados por el dueño

Usar estos seis recursos en sus fases correspondientes. Comprobar primero qué ofrece la versión de Godot del proyecto y qué está integrado. Registrar versión, licencia, avisos, compatibilidad de exportación y resultado de una prueba pequeña en PC y móvil. Si un recurso resulta incompatible o duplica una función, dejar el motivo y la alternativa utilizada en el informe de fase.

| Recurso | Uso previsto |
|---|---|
| [Jolt Physics](https://github.com/jrouwe/JoltPhysics) | Fases 1 y 4. Comprobar el motor físico activo en Godot y probar contactos con NPC, vehículos y objetos sueltos. |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) | Fase 2. Probar un sector de bosque con desniveles, materiales y vegetación. Verificar continuidad con calles y colisiones existentes. |
| [Effekseer](https://github.com/effekseer/Effekseer) | Fases 2 y 4. Preparar salpicaduras, granizo y vapor. Validar el reproductor compatible con Godot y el coste de partículas superpuestas. |
| [Material Maker](https://github.com/RodZill4/material-maker) | Fases 2 y 3. Crear materiales procedurales de asfalto mojado, roca, nieve y vidrio. Exportar mapas reutilizables durante la producción. |
| [ozz-animation](https://github.com/guillaumeblanc/ozz-animation) | Fase 5. Evaluar compresión y reproducción de animaciones de NPC con un esqueleto de prueba. Comparar poses y consumo de memoria con el sistema actual. |
| [meshoptimizer](https://github.com/zeux/meshoptimizer) | Todas las fases. Optimizar mallas y generar niveles de detalle durante la preparación de recursos. Verificar siluetas, UV y materiales a distintas distancias. |

### Foot IK para desniveles · fase 5

El dueño pide usar Foot IK (cinemática inversa de los pies) para adaptar la pisada del protagonista y los NPC al relieve. Se especifica la técnica, sin fijar un complemento concreto. Revisar primero el rig y los ajustes de pisada existentes en Godot.

- Detectar el suelo bajo cada pie por separado, tomando en cuenta talón y punta. Ajustar la altura y la inclinación de la planta a la superficie de apoyo. En bordes de escalones, evitar que el pie se incline hacia el escalón inferior.
- Ajustar suavemente la pelvis y la flexión de las rodillas cuando un pie quede más alto que el otro. Limitar el alcance para evitar piernas estiradas de más o rodillas invertidas.
- Mantener el pie de apoyo fijo durante la pisada y liberar el que avanza. Reducir la influencia en el despegue y en el aire, recuperándola al aterrizar. Desactivar el ajuste al suelo al sentarse o viajar en un vehículo.
- Probar quieto, caminando, corriendo y girando en pendientes laterales, escaleras de subida y bajada, cordones y senderos irregulares. Grabar de frente y de perfil con un pie a cada altura. Comprobar que las suelas no floten, atraviesen el piso ni patinen y que la cámara no dé saltos. Medir el coste con varios NPC cercanos.

## Tercera selección y fallos visuales

### Prioridad de diagnóstico antes de las mejoras

El dueño informa estos fallos en muchos vehículos y zonas. Pendientes de reproducción. Los posibles orígenes son hipótesis para aislar con pruebas.

- **Ruedas.** Registrar por modelo qué se ve mal en garaje, tráfico y conducción. Filmar de lado y de frente, detenido, girando, en marcha atrás y sobre un desnivel. Comparar centros, radios, ejes de giro, contacto con el suelo y posición de la malla frente a la rueda física. Repetir a distintas distancias antes de añadir deformación o suspensión nueva.
- **Texturas de vehículos.** Hacer un inventario por modelo y pieza. Comparar el mismo vehículo cerca y lejos, de día y de noche, al aparecer y tras descargar y recargar la zona. Revisar asignación de materiales, UV, atlas, mipmaps y cambios de nivel de detalle por separado. Guardar una referencia de un modelo sin el defecto.
- **Sombras que parpadean al caminar o mover la cámara en muchas zonas.** Fijar hora y clima. Grabar desde un punto quieto, girar la cámara sin caminar y después caminar con orientación fija. Repetir en varias zonas y calidades. Registrar posición, dispositivo, renderizador y distancia a la sombra. Comparar con sombras direccionales desactivadas solo como diagnóstico. Aislar transiciones entre cascadas, sesgo de profundidad, superficies superpuestas y cambios de geometría a distancia. Repetir el recorrido tras la corrección con sombras activas y comprobar que se mantienen los contactos sin destellos ni saltos. Conservar clips comparables antes y después.

### Animación, ropa y pelo · fase 5

- **101.** Hand IK para adaptar manos a volantes, puertas, barandillas, paraguas y objetos.
- **102.** Full Body IK para coordinar columna, hombros y extremidades con el apoyo de pies ya pedido.
- **103.** Motion Matching para elegir poses según velocidad, postura y dirección. Probar frenadas, giros y arranques.
- **104.** Inercia corporal al acelerar, frenar y cambiar de dirección.
- **105.** Recuperación de equilibrio en tropiezos y terreno irregular.
- **106.** Apoyo de la mano al pasar junto a una pared al alcance.
- **107.** Adaptación de las pisadas a cada peldaño al subir y bajar, coordinada con Foot IK.
- **108.** Respiración de pecho y hombros según esfuerzo, temperatura y cansancio.
- **109.** Mirada independiente que preceda al giro de cabeza.
- **110.** Gestos contextuales como acomodarse el pelo, rascarse, estirarse, mirar la hora y ajustar la ropa.
- **111.** Movimiento de abrigos, faldas, mangas y bufandas por viento e inercia.
- **112.** Contacto entre cuerpo y prendas para evitar que se atraviesen.
- **113.** Física por mechones según longitud, peso y humedad.
- **114.** Variación de color, peso y movimiento de la ropa mojada.
- **115.** Pliegues dinámicos en codos, rodillas y espalda.
- **116.** Compresión y recuperación de sofás, colchones y almohadas.
- **117.** Movimiento de mochilas, llaveros, pendientes y correas al acelerar.
- **118.** Marcas temporales y recuperación gradual del pelo y la ropa al quitar casco o mochila.

### Suelo y agua · fase 2

- **124.** Mezclar terreno, césped, roca, barro y asfalto sin cortes visibles.
- **130.** Parallax Occlusion Mapping para dar profundidad a adoquines, cortezas, ladrillos y piedras.
- **131.** Desviar corrientes locales alrededor de piedras, pilares y troncos.
- **132.** Generar espuma según velocidad y obstáculos.
- **133.** Superponer ondas de peces, lluvia, pisadas y objetos.
- **134.** Ajustar transparencia y color a profundidad y sedimentos.
- **135.** Refractar la imagen de objetos sumergidos vistos desde la superficie.
- **136.** Conducir agua hacia desagües y acumularla cuando se obstruyan.
- **137.** Transportar hojas con la corriente hasta esquinas y rejillas.
- **138.** Hacer que las gotas recorran las superficies por gravedad y caigan desde puntos bajos.

### Ciudad · fase 3

Los espejos convexos de calle (139) ya existen según el dueño. Conservarlos. Los retrovisores del punto 155 son independientes.

- **140.** Sincronizar barreras, luces rojas y alarmas de pasos a nivel con el paso real de trenes.
- **141.** Colocar pavimento táctil japonés de guía y advertencia en estaciones, cruces y veredas.
- **142.** Diferenciar señales acústicas de semáforos peatonales según dirección del cruce.
- **143.** Estacionamientos automáticos con plataformas, barreras y cobro.
- **148.** Cableado con curvatura por gravedad, transformadores, cajas y conexiones domiciliarias.
- **149.** Mejorar las expendedoras existentes con cristales, productos visibles, condensación y luz sobre el suelo.
- **150.** Solo marcas japonesas pintadas sobre el asfalto. Comprobar orientación, escala y legibilidad desde el vehículo.

### Vehículos · fase 4

- **151.** Deformación de neumáticos según carga, presión y superficie.
- **153.** Aquaplaning según velocidad y agua acumulada.
- **154.** Suspensión independiente por rueda.
- **155.** Retrovisores funcionales que reflejen el tráfico real.
- **156.** Inercia de llaves, cinturones y objetos del tablero en curvas y frenadas.
- **157.** Faros adaptativos según giro e inclinación.
- **158.** Daños localizados según el impacto, incluidos rayones, abolladuras y cristales.
- **160.** Vapor de escape en frío y variaciones según temperatura y aceleración.

### Cámara e iluminación · fases 2 y 4

- **162.** Evitar que la cámara atraviese paredes, techos, personajes y asientos. Incluir la cabina del avión en las pruebas.
- **163.** Adaptación gradual de exposición al cambiar de iluminación.
- **164.** Profundidad de campo dinámica en diálogos y escenas cinematográficas.
- **165.** Cielo físico con dispersión atmosférica y posición solar.
- **166.** Perspectiva aérea con pérdida gradual de contraste y cambio de tono en montañas y edificios lejanos.
- **167.** Antialiasing temporal en renderizadores compatibles. Medir parpadeo y rastros en cables y follaje en movimiento.
- **168.** Filtrado anisotrópico para calles y texturas en ángulo.
- **169.** Sombras de contacto nítidas que se suavizan al alejarse del objeto que las proyecta. Validar la estabilidad en movimiento antes y después de este cambio.
- **170.** Hora azul tras la puesta de sol, con transición gradual a iluminación nocturna.

## Rutas de nieve, casas y salto · diagnóstico posterior a opt2

Pruebas aisladas en Godot 4.7.2 sin pantalla sobre astra/iphone-opt. Opt2 conserva el código de carretera, casas y Walker, pero cambia el perfil automático del iPhone. No se reprodujo la partida exacta del dueño.

### Terreno sobre la calzada

En 5543 segmentos con Pais.bioma(...).a > 0,35 al inicio, excluyendo puentes, se tomaron muestras a mitad del segmento en el centro y al 80 % de cada semiancho. La altura analítica señaló 13 candidatos con más de 5 cm. Para ellos se generó el casillero de detalle 0 con PaisMundo._armar y se lanzaron rayos sobre TriangleMesh de solido y ruta_solida al 20, 50 y 80 % del recorrido y en los mismos tres desplazamientos. Siete tienen alguna muestra con el terreno más alto que el pavimento. Máximos por índice de Pais.pts y lugar cercano.

| Lugar | Segmento y exceso aproximado |
|---|---|
| Otaru | 29378 · 23,4 cm |
| Ouchi | 26535 · 13,1 cm y 30132 · 10,4 cm |
| Shirakawa | 4720 · 7,3 cm, 23498 · 6,2 cm, 11317 · 9,7 cm y 6424 · 2,4 cm |

Revisar las diagonales de triangulación, el peralte y los empalmes. La diferencia analítica por sí sola sobreestimó algunos casos. Validar visualmente ambos sentidos, uniones de casilleros y transiciones de detalle. Esta muestra no descarta otros tramos malos, rutas desplazadas lateralmente o problemas en puentes.

### Casas con apariencia de bloque

src/pais/pais_detalle.gd, _casas y _casa. La distancia de detalle en Bajo es 62 m frente a 78 m en Medio. Algunas construcciones con b.b > 0,62 y k > 0,62 usan caja incluso de cerca. Comparar la misma casa a 10, 60 y 80 m en ambos niveles, registrar si corresponde a una vivienda rural, edificio genérico o interior jugable. Evitar subir el nivel global en iPhone para compensar.

### Obstáculos a pie

Walker real a 60 Hz, carrera recta tras 70 cuadros, obstáculo estático de 4 m de ancho y 15 cm de espesor, 50 cm delante al pulsar salto. Pasó alturas de 0,45 a 1,20 m en las muestras y avanzó solo 15 cm con obstáculos de 1,40 y 1,60 m. Sin obstáculo alcanzó unos 0,89 m, la ayuda de escalón puede contribuir al superar el borde. Probar también desde reposo y en diagonal contra el objeto real. Comparar su forma de colisión con la silueta antes de modificar impulso o animación.

## Cuarta selección y fallos de transporte

### Prioridad alta · aviones y montañas

El dueño informa que en ocasiones los aviones atraviesan montañas sin que se detecte el contacto. Pendiente de reproducción. Revisar por separado la trayectoria y las colisiones con el relieve. Incluir vuelos con el jugador y aviones que se observan desde tierra.

En tests/viajes_test.gd, la comprobación de altura libre de _avion toma la posición de la nave durante parte del crucero. Las cinco rutas aprobadas anteriormente no descartan roces de alas ni cruces durante el ascenso o la aproximación. Revisar src/open/air_ride.gd y src/pais/aeropuerto.gd.

- Recorrer cada ruta en ambos sentidos, desde el despegue hasta el aterrizaje. Registrar ruta, tiempo, coordenadas, altura del terreno y separación mínima bajo fuselaje, alas y cola, también con la nave inclinada.
- Anticipar el relieve para ajustar suavemente la trayectoria. Comprobar el volumen recorrido entre cuadros, incluso al cargar sectores y con baja frecuencia de cuadros. Distinguir el contacto normal del tren con la pista de una penetración del terreno.
- Repetir en cámara exterior y desde ambas ventanillas. Guardar un clip del punto más cercano. Verificar que la montaña visible y su superficie física coincidan al cambiar el nivel de detalle.

### Vehículos · fases 4 y 5

Reportes del dueño por reproducir en cada modelo afectado. Comparar el mismo auto detenido y en movimiento, en primera y tercera persona.

- **Bajos transparentes.** Mirar desde una cámara baja y desde una rampa. Comprobar si faltan caras, si las normales están invertidas o si el material deja ver el interior. Revisar los distintos niveles de detalle.
- **Falta la animación de entrada.** Coordinar acercamiento a la puerta, apertura, manos, flexión, piernas, asiento y cierre. Pasar el control a conducción al quedar sentado. Probar junto a una pared y en pendiente.
- **Volante inmóvil en primera persona.** Vincular su giro con la dirección efectiva y acompañarlo con las manos. Probar ambos topes, retorno al centro y marcha atrás.
- **Vista de conducción defectuosa.** El síntoma exacto queda por precisar. Verificar posición de los ojos por modelo, visibilidad de la calle, tablero y espejos, recortes al mirar alrededor y retorno a primera persona después de cambiar de cámara. Registrar qué se ve desde el asiento en iPhone.

### Detalles ambientales aprobados

**Lluvia y vegetación · fases 2 y 4**

- **177.** Gotas que se deslizan sobre los retrovisores.
- **178.** Burbujas pequeñas y breves donde las gotas golpean un charco.
- **183.** Hojas atrapadas entre el parabrisas y los limpiaparabrisas. Al ponerse en marcha el auto, las hojas deben vibrar, desplazarse o desprenderse con el aire. Las escobillas deben arrastrarlas al barrer. Probar estacionado, al acelerar y al activar el limpiaparabrisas, con hojas secas y húmedas.
- **190.** Pétalos de sakura que se depositan en bancos, hombros y vehículos.
- **193.** Hierba que se inclina al paso del tren y recupera su posición tras la estela.

**Calles y viviendas · fase 3**

- **197.** Cables secundarios desde los postes hasta las conexiones de cada vivienda.
- **201.** Goteo de los desagües de aires acondicionados en funcionamiento durante el verano.
- **204.** Cortinas interiores que se mueven con la brisa al abrir una ventana y se aquietan al cerrarla.

**Frío y costa · fases 2 y 5**

- **227.** Escarcha de madrugada en los cristales de vehículos estacionados.
- **230.** Copos que permanecen brevemente sobre la ropa y se derriten poco a poco.
- **239.** Huellas en la arena que desaparecen a medida que una ola alcanza cada pisada.

**Noche · fases 2, 3 y 4**

- **241.** Polillas e insectos que vuelan alrededor de los faroles encendidos.
- **244.** Siluetas ocasionales detrás de cortinas iluminadas.
- **245.** Luces que los vecinos apagan de forma escalonada al irse a dormir.
- **246.** Reflejo de la luna que se deforma con las ondas del agua.
- **247.** Luces de navegación y destellos intermitentes en aviones lejanos.
- **248.** Luces rojas de señalización aérea sobre antenas y edificios altos.
