# Candidatos de Sketchfab para el aeropuerto

Diez piezas sueltas, **sin ninguna terminal completa**: no apareció una con licencia libre que se viera bien.
Son candidatos sin conectar al juego. La carpeta tiene `.gdignore`: Godot no la importa ni la exporta; lo que se elija hay que copiarlo a `assets/`.

- **Licencia:** leída en la API modelo por modelo. Las diez son **CC BY 4.0** (http://creativecommons.org/licenses/by/4.0/): hay que anotar autor y enlace en `LICENCIAS.md`, y decir si se modificó.
- **Cómo se revisó:** cada glb se abrió y se dibujó en three.js; triángulos, texturas y medidas salen del archivo bajado. **No se probó en Godot ni en un teléfono.**
- **Texturas:** son las del glb que entrega Sketchfab, reducidas a 1024 px.
- **Medidas:** ancho (X) × alto (Y) × largo (Z). Cada `.jpg` es la miniatura de Sketchfab.

| Archivo | Título, autor y enlace | Licencia | Triángulos | Texturas | Medidas (m) | Qué sirve | Defectos |
|---|---|---|---|---|---|---|---|
| `mostrador_checkin.glb` | [Check-in desk - Free 3D Model](https://sketchfab.com/3d-models/check-in-desk-free-3d-model-c1d3845764334f50ad013fe109ab6eed), Horrd (`horrd`) | CC BY 4.0 | 37.688 | 2 de 1024 | 1,86 × 1,39 × 2,41 | Mostrador con balanza y cinta, monitor, teclado y silla. Se repite en fila. Un solo material | Pasa los 15 mil. Lo más pesado va en mallas aparte y se puede sacar o simplificar: teclado (`Object_28`, 10.840) y silla (`Object_22`, `24` y `26`, 9.420) |
| `cinta_valijas_curva.glb` | [Baggage carousel bend - Free 3D Model](https://sketchfab.com/3d-models/baggage-carousel-bend-free-3d-model-1719b8b1a2704f1bb11a2c70f47d6c88), Horrd (`horrd`) | CC BY 4.0 | 29.924 | 6 de 1024 | 2,60 × 0,67 × 2,38 | Curva de 90° en acero y goma; con cuatro se arma un aro | Pasa los 15 mil. Falta el tramo recto y no se mueve |
| `control_seguridad.glb` | [Airport scene security (Шереметьево)](https://sketchfab.com/3d-models/airport-scene-security-62e557032b364094b60d9491dc79ef44), leorismals2020 | CC BY 4.0 | 23.710 | ninguna | 44,5 × 6,4 × 38,2 sin escalar. **Escalar por 0,54**: el arco queda en 2,2 | Escáner de rayos X con rodillos y monitores, arco detector y postes con cinta azul | El más simple: colores lisos. Sacar el piso (`Object_4`) y las columnas (`Object_222` y `224`). 122 mallas: unirlas por material |
| `asientos_metal_x3.glb` | [Waiting Chair](https://sketchfab.com/3d-models/waiting-chair-76c028f787e049e4b6c3b8550f015f23), creative_beast | CC BY 4.0 | 28.600 | 3 de 1024 | 2,31 × 0,95 × 0,82 | Hilera de tres en acero perforado, muy de aeropuerto. Una malla y un material | Pasa los 15 mil y se repite mucho: necesita versión liviana. Algo ancha: por 0,8 queda en 1,85 |
| `asientos_azules_x4.glb` | [Airport Seats](https://sketchfab.com/3d-models/airport-seats-abf141b715274340bef239a1a9930641), Bucks (`Its_Bucks`) | CC BY 4.0 | 8.724 | 3 de 1024 | 15,0 × 20,7 × 52,5 sin escalar. **Escalar por 0,042**: 0,63 × 0,87 × 2,20 | Hilera de cuatro, azul. La mejor para repetir: una malla y un material | Centro corrido: hay que recentrarla |
| `carrito_equipaje.glb` | [Airport baggage trolley - Free 3D Model](https://sketchfab.com/3d-models/airport-baggage-trolley-free-3d-model-e8e60ed22e684d138c8daa56c0dc07ba), Horrd (`horrd`) | CC BY 4.0 | 36.244 | 3 de 1024 | 0,68 × 1,06 × 1,00 | Carrito plateado con manija azul, sin marcas | Pasa los 15 mil: aligerarlo antes de ponerlo en fila |
| `postes_con_cinta.glb` | [Queue stanchion - Free 3D Model](https://sketchfab.com/3d-models/queue-stanchion-free-3d-model-ec96a3e70ed94486b4b8a244846c3385), Horrd (`horrd`) | CC BY 4.0 | 26.172 | 3 de 1024 | 1,24 × 0,94 × 0,40 | Dos postes negros y su cinta, para armar la fila | Demasiados triángulos para lo que es: aligerar mucho o usarlo de modelo |
| `maquina_autoservicio.glb` | [Transit ticket machine - Free 3D Model](https://sketchfab.com/3d-models/transit-ticket-machine-free-3d-model-f560eea740ea43599ee96d8a9a09a1ac), Horrd (`horrd`) | CC BY 4.0 | 33.794 | 5 de 1024 | 0,96 × 1,90 × 0,67 | Máquina de acero con pantalla y teclado. Pasa por check-in propio o boletos del tren | Es de boletos, no de check-in. Pantalla apagada. Pasa los 15 mil |
| `manga_embarque.glb` | [Jetway](https://sketchfab.com/3d-models/jetway-4c5dba38480449f8982e21734d133bc9), vishnevsky.yaroslav | CC BY 4.0 | 18.236 | 3 de 1024 | 4,55 × 9,21 × 25,55 | Manga completa: cabina, túnel **con interior**, pilar, ruedas y escalera. Ya en metros, sin marcas visibles | Pasa apenas los 15 mil. El interior es liso y oscuro: pide luces |
| `tractor_y_carro_valijas.glb` | [Airport Baggage Tractor & Cart - Free Sample](https://sketchfab.com/3d-models/airport-baggage-tractor-cart-free-sample-fe59d72c444c4812a48df894803185ec), PromptKettle (`promptkettle`) | CC BY 4.0 | 183.916 | 13 de 1024 | 2,96 × 2,21 × 7,86 el conjunto | Tractor amarillo, carro con toldo, cono y calzas, en mallas separadas. Lo mejor terminado | **No usar así: 12 veces lo orientativo.** Cada rueda tiene 15 a 17 mil. Lleva pintado «HALDOR», que no sé si es marca real: taparlo en la textura |

Para empezar: `asientos_azules_x4`, `manga_embarque` y `mostrador_checkin`. A los que pasan los 15 mil, hacerles una versión liviana antes de repetirlos.

## Descartados

**Terminales enteras**

| Modelo | Por qué no |
|---|---|
| [Аэропорт внутри](https://sketchfab.com/3d-models/d99af0e26f21458bb1051ce45a9e1d4f), tnikita, CC BY, 212 mil | La única con hall, sala de embarque y mangas. Blanca y lisa, casi sin texturas, con paredes y piso que desaparecen vistos del otro lado. Solo sirve para mirar cómo reparte los espacios |
| Airport_and Interior, Pravin-9271, CC BY, 358 mil | Maqueta exterior con aviones y 513 mallas; no vi un hall que sirva |
| Airport Lounge, Sai.Siddharth.Vekan, CC BY | 4,5 millones de triángulos |
| Airport, SidewalkNZ; 5 San Burrito, amogusstrikesback2 | Parecen sacados de juegos |
| Jewel Changi, SammyTheBest; Terminal, hnanw | Solo la cáscara, sin interior, y más de 300 mil |

**Piezas**

| Modelo | Por qué no |
|---|---|
| Airport Catering Truck, rwy00 | 58 mil, y su material es de un tipo viejo que en mi visor salió todo blanco |
| Airport baggage equipment (cart) lowpoly, menX1151 | Liviano y lindo, pero la textura `.tga` y el acabado hacen pensar que salió de un juego |
| Portable Aircraft Boarding Stairs, richopera | Buena (22.724, animada): quedó afuera por el límite de diez. Primera suplente |
| Luggage Cart Painted, miyitus | 235 mil triángulos para un carrito |
| Airport Departure Board, ellisfossett504 | Una caja negra con cartel en inglés; el tablero del juego ya muestra vuelos |
| metal detector ws, eventdesignws | Sirve, pero el arco ya viene en `control_seguridad` |
| Body Scanner, B1GF3RG; Fuel Truck, abdullahjavedyo90; Airport City Bus | Marcas pegadas (SAMVision, Shell, Avis) |
| Aerobridge, killer456 | Más simple que la manga elegida y sin escala real |
| Airport Tug, flightmaster177 | Escaneo con teléfono, 215 mil |
| Sci-Fi Security X-Ray, bossdeff | Ciencia ficción |

No encontré con licencia libre: interior de estilo japonés, tramo recto de la cinta ni pantallas de vuelos buenas.
