# Estado real del proyecto

## Mancha en el escote de Akari y fondos de la Colección Luna Roja (2/1/2027)

- Con el suéter de hombro caído, la sombra dura del pliegue de la axila asomaba como una mancha en el escote. `tools/estilo/akari_axila.py` suaviza esas normales en `ropa/f_tejido.glb` y aclara la sombra pintada en `f_akai.png`. La forma no cambia.
- `tests/dev/pack.tscn` saca fondos y videos del muelle del menú con distintos personajes, lunas y faroles (`-- carpeta archivo.json`, con `--fixed-fps 24`).
- Comprobado en capturas del menú, de frente y de costado, con luna blanca y roja. Sin comprobar: en el teléfono y en las escenas de la historia.

## Taller para mirar una sola cosa, pensado para Xogot (2/1/2027)
- `tests/dev/taller.tscn`: un auto, un personaje o un aeropuerto por vez, sin cargar el mundo; botones para cambiar tema, hora y clima. No va en el juego instalado.
- Comprobado: los tres temas cargan y cambian (3 bien, 0 mal) y se vieron dibujados en la computadora. Pico de 679 MB sin dibujar.
- `tests/dev/hornea_vista.tscn -- carpeta autos|personajes|aeropuerto|shibuya`: guarda lo que el juego arma por código como escena fija, para verla en el editor sin Play. Es una copia para mirar: cambiarla no cambia el juego. Las cuatro se abrieron en el editor de Godot 4.7.2 en la computadora.
- Sin comprobar: en Xogot y en un iPhone. El juego entero en Xogot se cierra en un iPhone 12 (causa sin confirmar, se sospecha memoria).

## Locales con fondo, casas distintas, líneas de la calle, aeropuerto nuevo y valijas (1/1/2027)

Segunda tanda de fallas vistas por el dueño en un iPhone.

- **Locales que no se visitan** (`shaders/vidriera.gdshaderinc`, `tools/vitrinas.gd` y `.py`): detrás del vidrio había una foto plana. Ahora hay 32 interiores hechos con los muebles de los locales que sí se visitan, guardados con color y distancia: al caminar, cada cosa se corre según lo lejos que está. El letrero (`tools/shibuya/rotulos.py`, nombres inventados) coincide con lo que se ve adentro. De muy de costado la gente del interior todavía se ve algo cortada.
- **Casas repetidas** (`shaders/shib_facade.gdshaderinc`, `src/world/relieves.gd`, `tools/shibuya/relieves.py`): 12 tipos de casa y 10 de ventana, con balcones, aleros, rejas, aires acondicionados, toldos y plantas que salen de la pared. Las piezas están en `assets/<barrio>/relieve.bin` (18 MB entre los 30) y se dibujan solo de cerca: 0, 34, 48 o 64 m según la calidad.
- **Líneas de la calle** (`tools/shibuya/lineas.py` y `.gd`): la raya blanca se metía en la boca de cada pasaje y hacía escalones. En los 30 barrios se cortó en las bocas y se alisó, hasta 40 cm. Son 5 MB (`lineas.bin`): solo los vértices que cambian, escritos sobre la malla al cargar.
- **Terminal de los aeropuertos** (`src/pais/terminal_edificio.gd`, `shaders/terminal.gdshader`): nueva, igual en los cinco. Techo blanco con claraboyas, cerchas, piso de granito con reflejos calculados, mostradores, máquinas para hacer el trámite, dos pisos de locales, sala de espera, puertas, marquesina y grullas de papel. Los puntos donde se compra, se embarca y se sube no se movieron. No apareció una terminal entera con licencia libre que se viera bien: el edificio es diseño propio. Los mostradores, los asientos, los carritos, las mangas y el tractor son modelos CC BY de Sketchfab, aligerados (`tools/pais/aeropuerto_piezas.py`; los originales están en la rama `claude/aeropuerto-sketchfab`).
- **Nieve y lluvia adentro de la terminal** (`WorldSky.tapas`, `shaders/techado.gdshaderinc`): ya no entran.
- **Valijas** (`src/shibuya/shib_folk.gd`, `tests/dev/bake_people.gd`): quien lleva una la agarra de la manija.
- **Vuelos** (`src/open/cabina.gd`, `air_ride.gd`): en Sendai-Haneda la turbulencia no llegaba a aparecer, y con temporal el avión se seguía sacudiendo ya apoyado en la pista.
- **Ropa** (`src/people/prenda.gd`): al cambiar de ropa quedaba preguntando por una malla que ya no estaba (680 errores en `caida_test`, de antes).
- **Actualización** (`tools/ci/aligera.py`): los modelos que no cambiaron ya no viajan de nuevo y las mallas van mejor comprimidas. Los juegos instalados rechazan paquetes de más de 1.500 MiB: el flujo ahora lo controla, y desde esta versión el tope es 2.000.
- **Ambulancias** (`src/open/urgencia.gd`, `traffic.gd`): los autos del carril derecho ya no se le van encima y en las curvas vuelve a su mano si viene alguien. **Sigue pendiente:** cada tanto roza o atraviesa a uno que está doblando, y una vez quedó 12 s trabada. `shibuya_test sirena`, ahora con varias salidas, pasa 5 de cada 8 veces; antes del arreglo, ninguna.
- **Comprobado:** corridas todas las pruebas del repositorio una por una (revisión de guiones, casos generales, calle, barrios, lugares del país, viajes, historia completa a01-a32 y c01-c11, trabajos y pistas). El paquete de la actualización se armó y se instaló encima de la base 22 de PC: llega al menú sin errores. En ese ensayo el paso de aligerado bajó de 1.713 a 1.518 MB (con texturas en calidad baja; con las de verdad se estima menos). Capturas de Yotsuya, Kamakura y de la terminal en los tres estilos, de día y de noche.
- **La 2.1.7 publicada salió con 5 autos sin volante aparte** (BMW M4, LC500, Veneno, LaFerrari, AMG GT3: el volante no gira y nadie lo agarra) y 143 imágenes con los ajustes viejos. Godot no reimporta si solo cambia el `.import`, y la caché de Actions guardaba lo anterior. `tools/ci/importados.py` lo corrige y el flujo de actualización ahora corre `autos_test` antes de publicar.
- **Fallas conocidas de las pruebas:** Godot sin pantalla a veces se cierra solo al soltar modelos (`barre.gd:55`): en la 4.7.2 el dibujante de mentira no protege la lista de mallas entre hilos; el de verdad sí, y está corregido para la próxima versión de Godot. `tools/ci/godot_repite.sh` repite solo ante ese cierre.
- **Sin comprobar:** FPS, memoria y la instalación de la actualización en un teléfono. Lo que más puede pesar en FPS son los interiores con fondo y el relieve de las casas; si hace falta, baja con la calidad de gráficos.

## Pared invisible, casas encimadas, autos rotos, espejos de la calle y casco (1/1/2027)

Cinco fallas vistas por el dueño en un iPhone con la 2.1.6, estilo animé.

- **Pared invisible en las salidas de las ciudades** (`src/pais/pais_mundo.gd`): las caras de la vereda que sigue a la avenida estaban dadas vuelta. Desde la nieve no se veía nada y desde la calle aparecía una pared. Además terminaba a pique, con un escalón de unos 43 cm contra el que se frenaba el auto. Ahora se ve y baja en rampa. Pasaba en todas las ciudades.
- **Casas encimadas** (`src/pais/pais_detalle.gd`): junto a los cruces quedaban en diagonal y sus muros entraban en la casa de al lado; otras quedaban adentro de edificios de la ciudad que sobresalen de su borde. Ahora miran derecho a su calle y ningún lote pisa a otro. Entre 8 y 20 de cada 100 lotes pegados a una ciudad quedan vacíos, según la ciudad. `assets/pais/asomados.bin` (395 KB) dice qué terreno ocupan esos edificios: si cambian las mallas de un lugar hay que correr `tools/pais/asomados.gd`.
- **Autos del tránsito con el capó y las puertas rotas** (`tools/autos_calle.py`): 13 modelos estaban demasiado simplificados. Se rehicieron desde el auto original; también giran las ruedas, que estaban quietas. Cada uno pasa de unos 4.700 a 12.500 triángulos de cerca y el archivo de 12,7 a 17,7 MB.
- **Espejos de las esquinas** (`src/open/espejo_calle.gd`): el más cercano, a menos de 13 m, refleja la calle de verdad; de a uno por vez y con la opción «Espejos que reflejan». De lejos queda el reflejo pintado. Usa el mismo formato que la pantalla: con otro, la primera vez preparaba de nuevo todos los materiales (52 s contra 3 s en la computadora sin placa de video). La espalda, que faltaba, está cerrada.
- **Casco de moto** (`src/people/casco.gd`): nuevo, centrado en la cabeza, con visera; el pelo va adentro y el largo sale por la nuca.
- **Comprobado:** guiones y sombreadores sin errores; `tests/campo_test.tscn` (nueva) 7 bien, 0 mal: 2.470 casas en cinco ciudades sin encimarse y la vereda visible en los 2.108 puntos medidos; `run.sh` completo; autos 388/0, ciudad, cerros, parador, golpes, borde, rinde, viento, lugares de Sapporo y Otaru, túnel (`via0`) y manejo, todo 0 mal. Capturas de Sapporo y Otaru en animé; espejo y casco también en mixto y realista.
- **Ya estaba de antes:** `naturaleza_test` da 1 mal: 22 motos no tienen dónde juntar hojas. Sus mallas no se tocaron.
- **Sin comprobar:** todo esto en un teléfono, y sobre todo cuánto cuestan en FPS el reflejo y los autos más detallados. El peso del IPA sube unos 5 MB y ya estaba por encima de 1.500.

## Herramientas del tráiler en el repositorio (1/1/2027)

- `tests/dev/montaje/`: guion, tomas por lugar, montaje y una guía (`LEEME.md`) para volver a hacer el tráiler de 48 s o armar otro. No entra en el juego exportado.
- La compilación de prueba 53104923170 terminó y subió el IPA: 1.579 MB, 79 MB por encima de 1.500. Falta bajarlos antes de publicar.
- **Comprobado:** con las tomas ya filmadas, el montaje da el mismo tráiler (48,2 s).
- **Sin comprobar:** volver a filmar todo desde cero con los pasos de la guía; el IPA en un teléfono.

## La compilacion de prueba crea su borrador al principio (1/1/2027)

- La corrida 53098060284 compiló y verificó el IPA (1,5 GB, `.pck` de 2545 MB contra 2622) pero GitHub devolvió 403 al crear el borrador y el archivo se perdió. No se sabe la causa: la corrida anterior, con el mismo permiso y también con cambios en `.github`, pudo. Ahora no apunta a un commit y se crea antes de compilar; en la corrida 53104923170 ese paso ya anduvo.
- **Sin comprobar:** la subida final, hasta que termine la próxima corrida.

## Vestidor del telefono en dos columnas (1/1/2027)

- La figura queda fija a la izquierda y las prendas, cortes y colores corren a la derecha: antes la figura tapaba la lista en un teléfono horizontal. Al elegir, la lista queda donde estaba.
- **Comprobado:** capturas de ropa, corte y Akari; ropero sin fallas; los faros de las 23 motos vistos en captura.
- **Sin comprobar:** deslizar la lista con el dedo en un teléfono.

## Solo Ella y Él, también en partidas viejas (1/1/2027)

- Una partida guardada con uno de los personajes completos que ya no se eligen (`assets/heroes`) pasa a Ella o Él al cargarla; nombre, edad, plata, ropa comprada y avance quedan igual. Esos archivos y los tres conjuntos de prueba de Akari siguen en el repositorio pero no se exportan: unos 27 MB menos de descarga.
- **Comprobado:** conversión de tres partidas (dos con personaje viejo, una normal que no cambia).
- **Sin comprobar:** cargar una partida vieja de verdad desde un teléfono.

## Radio del vehiculo y faros de las motos (1/1/2027)

- **Radio** (`src/audio/radio.gd`): cuatro emisoras (Lluvia, Neón, Sakura y Asfalto) con 16 temas libres, 19 MB nuevos en `assets/audio/radio`. Botón «Radio» al manejar (tecla N en PC) y en Ajustes, Sonido. Siguen al aire aunque nadie las escuche; bajan cuando alguien habla y callan con la música de la historia, sin motor o al bajarse. El archivo se trae en otro hilo.
- **Faros de las 23 motos:** el brillo salía hasta medio metro delante de la moto porque la posición se sacaba del largo. Medido en cada modelo; ahora es un solo destello pegado al faro. `tools/motos.py` todavía calcula la posición vieja: si se rehace una moto hay que volver a medirla.
- **Tráiler:** filmado entero con `tests/dev/filmador.tscn` y la apertura. El filmador ahora ladea el auto con la calle.
- **Comprobado:** música 0 mal (archivos, duración, avance, historia, motor), autos 388/0, guiones 540 sin errores, pantalla de manejo vista en captura, brillo visto en la Yoru 1000.
- **Sin comprobar:** la radio y su volumen contra el motor en un teléfono; el brillo de las otras 22 motos, mirado solo por medida.

## Paquete de iPhone mas liviano (1/1/2027)

- La primera compilacion de prueba (53089654771) salio bien pero pesaba 1,73 GB; el limite es 1,5 GB. Cambios, sin sacar nada:
  - Mangas, fotos de Mado, miniaturas y pantallas de carga ya venian comprimidos y se guardaban de nuevo sin perdida: 98 MB menos en total. Diferencia media de 1 sobre 255.
  - Tela suelta guardada con precision de un cuarto de milimetro: de 36 a 23 MB.
  - `tools/recomprime.py`: mallas de las ciudades y modelos importados en bloques de 1 MB en vez de 4 KB. Mismo contenido byte por byte; Kioto 20,8 -> 16,5 MB, modelos 190 -> 125 MB. Cargar Kioto paso de 138 a 128 ms. Lo corre `ios.yml` solo en la compilacion de prueba: desde `main` todavia no, para no cambiar las actualizaciones publicadas.
- **Comprobado:** ropero, autos, red y a01 sin fallas con los modelos recomprimidos.
- **Sin comprobar:** el peso final del IPA y el tiempo de carga en un telefono.

## Luna blanca hasta que se pone roja, y filmador del tráiler (1/1/2027)

- **Apertura:** en el muelle, la luz de la luna era roja desde el principio y teñía de rosa el pelo de Akari. Ahora es blanca azulada y se vuelve roja junto con la luna. El menú sigue igual (ahí la luna ya está roja).
- **Herramientas:** `tests/dev/filmador.tscn` filma cuadro por cuadro a los protagonistas caminando, corriendo o manejando por una calle de cualquier lugar; `trailer.tscn` acepta `YO=prota_m|prota_f`.
- **Comprobado:** tomas del muelle antes y después; casos del menú sin fallas.
- **Sin comprobar:** en un teléfono.

## Memoria de texturas e historia completa con los protagonistas nuevos (1/1/2027)

- **Memoria:** 83 texturas de personajes, peinados, conjuntos, casas de pueblo, avión y festival iban sin comprimir. Ahora van comprimidas para placa (ASTC en teléfonos). Todas juntas pasan de 313 a 98 MB de datos; en una partida hay cargada solo una parte, así que el ahorro real depende de lo que se vea.
- **Procesador** (máquina de pruebas libre, manejando por Shibuya): los guiones tardan 2,8 ms por cuadro de media y 7,4 ms en el peor de 720. Los picos de 15 a 30 ms que aparecían antes eran de correr varias pruebas a la vez.
- **Redes:** la selfie de Hoshi usa su aspecto de siempre; antes salía con la cara de la protagonista.
- **Comprobado:** los 32 episodios principales, de a01 a a32, con los protagonistas nuevos, sin fallas ni errores de guion; casos generales (menu, touch, rules, save, flow, trial, free, physics) sin fallas. Caras, cuatro conjuntos, Akari y una calle de Kioto mirados con las texturas comprimidas.
- **Sin comprobar:** memoria y cuadros por segundo en un teléfono. Los capítulos c01 a c11 no se corrieron con los protagonistas nuevos.

## Ella y Él, los dos protagonistas, y toda su ropa con tela suelta (1 de enero de 2027)

- **Quién se juega:** solo los dos modelos del dueño, `prota_f` (cuerpo `f_hoshi`) y `prota_m` (cuerpo `m_ren`, armado con `tools/build_vroid.py` y `tools/estilo/ren_vrm.py`). El nombre lo escribe cada uno. Ren, el hermano de Akari, pasa a usar el aspecto que tenía el jugador, con los ojos dorados y las mismas voces. La corredora Hoshi tiene otro aspecto.
- **Ropa y corte cuando quieras:** en el teléfono, aplicación de la historia, para quien juega y para Akari. Ahí mismo se pasa de Ella a Él sin perder la partida. Las partidas viejas no cambian solas.
- **Tela suelta:** `tools/estilo/viva.py` mueve con nedo-blender (afuera del juego; no va en el repositorio) los 22 conjuntos de fábrica y del prota y las 4 prendas de hombre de la tienda, en las cinco marchas (quieto, paseo, caminar, trotar, correr). `shaders/tela_viva.gdshaderinc` y `src/people/prenda.gd` la reproducen solo en quien se ve de cerca y no es de la multitud. Sentado, manejando o saltando la tela vuelve al cuerpo. Las polleras siguen con su física en vivo.
- **Sentados:** las manos se apoyan en el muslo (`src/people/separa.gd`); antes se hundían en el pantalón ancho.
- **Error arreglado, tránsito:** un vehículo que entraba a un barrio podía quedar marcado como moto sin serlo y daba un error por cuadro (3.232 en una corrida de `story_test a01`), y una moto podía llegar sin conductor. `shib_traffic.gd` y `pais_zona.gd`.
- **Menú y carga:** figuras nuevas de Él, Ella, Ren y Akari.
- **iPhone:** `ios.yml` corrido a mano desde otra rama deja el IPA en un borrador que solo ve el dueño, con otro identificador. Desde `main` sigue igual.
- **Comprobado:** `ropero` 148/0, `autos` 388/0, `red` 79/0, `apertura` 10 personajes, `story_test` a01 55/0, a02 66/0, a05 54/0, a09 43/0, a17 53/0, a31 41/0; `check_scripts` sin errores; capturas de los dos caminando, corriendo y sentados con la mayoría de los conjuntos.
- **Sin comprobar:** el costo en un teléfono; el resto de los capítulos con los protas nuevos; la tela en saltos y peleas.

## Redes sociales con fotos y página para comprar autos y motos

- **Mado** (窓), la red de fotos, app nueva en el teléfono y en la computadora: va con el celular parado (`AkaiPhone.app(u, true)`): historias, foto a lo ancho, barra abajo, explorar en cuadrícula, perfiles, «me gusta» con dos toques, comentarios, «Ir ahí» (marca el lugar en el mapa) y subir las fotos propias. Usa las mismas cuentas y los mismos seguidos que Tanzaku.
- **Lo berreta, a propósito:** avisos de «oferta relámpago» entre las fotos que llevan a un vehículo real de Rueda Libre a su precio de siempre (el «antes» es inventado y lo dice), y una ruleta con un giro por día que paga hasta ¥1.500; el auto no sale nunca y las bases lo dicen.
- **50 fotos sacadas adentro del juego** (`assets/red`, con `tests/dev/fotografo.tscn`), como las sacaría una persona con el celular: a la altura de los ojos, torcidas, selfies con el brazo estirado, el plato, la moto. Las de gente de la historia aparecen recién después de conocerla.
- **Foto viva** (`src/open/foto_viva.gd`): al abrir Mado en la calle, alguien cercano puede haber sacado una foto en ese momento y quien juega sale de fondo. Un solo cuadro, una cada cinco horas del juego como mucho; se guardan cinco.
- **Tanzaku**: las publicaciones con foto nunca la mostraban porque `assets/red` no existía. Ahora sí.
- **Rueda Libre**: los autos y las motos de la concesionaria con su foto, avisos de usados de la gente (cambian cada dos días, se puede pedir rebaja una vez), y vender los propios esperando ofertas. Lo comprado queda estacionado cerca.
- **Gorras y gorros**: el pelo asomaba por adentro en toda la gente de estilo animé; ahora se recorta (`gorro` en `person_anime.gdshaderinc`) y la gorra, que quedaba unos 9 cm por encima del cráneo, va calzada según el alto de cada cabeza.
- Tanzaku, Mado y Rueda Libre están en la primera página del teléfono; Propiedades, Mascotas y Hoteles pasaron a la segunda.
- **Cómo se comprobó:** `red_test` 78 bien, 0 mal antes de sumar la comprobación de la computadora, que se corrió aparte; `action_test akai` 19/0, `check_scripts` 537 guiones y 186 sombreadores sin error, menú 45/0, guardado 7/0, reglas 13/0, estilo 89/0, ropero 105/0, misiones, mochila, gestos y vida sin fallas. Se miraron las capturas de las pantallas, y la foto viva en una calle de Osaka.
- **Sin comprobar:** en un teléfono, cuánto tarda el cuadro de la foto viva en iPhone. La foto de la página no cambia con el color elegido. Los estilos mixto y realista no se miraron. Algunos autos y una furgoneta conservan el modelo que ya tenían, con sus defectos.

### Hoshi: personaje nuevo, y ropa y peinado que se cambian desde el teléfono

- **Hoshi** (nombre provisorio): modelo propio del dueño, con su cara, su pelo degradé con estrellitas, su musculosa YORU y su jean ancho. El VRM no está en el repositorio. Conversión: clase `Estrella` en `tools/build_vroid.py` (vuelve a separar las láminas por partes) y `tools/estilo/hoshi_vrm.py` (pelo con sus 15 cadenas de huesos). 44 gestos. Entera: unos 45.000 triángulos de cerca, 9.000 de lejos.
- **Dónde está:** carrera nueva «Mano a mano con Hoshi» (Playa Coral → Akihabara, en una Yoru 1000) y cuenta propia en Tanzaku con seis publicaciones. Sin voz ni diálogos todavía. No entra en los episodios ni se puede jugar con ella.
- **Ropa y peinado** (Teléfono → Historia): vale para Akari y para Hoshi, con la persona girando al lado. Todos los conjuntos, los cortes de pelo y los mismos colores del creador; «Lo suyo» vuelve a lo original. Las partidas que ya tenían ropa elegida siguen igual. Falta sumar a Ren cuando llegue su modelo (`ROPERO` en `pages_phone.gd`).
- **Medias y ropa de todos:** se borraron las rayitas color piel que se colaban en las costuras (`tools/estilo/costuras.py`, 20 láminas).
- El cartel de las carreras de ciudad a ciudad ya no exige tres premios.
- **Comprobado:** `ropero` (nueva) 105 bien y 0 mal; `story_test carrera:estrellas` 6 y 0; menú 45, touch 41, rules 13, save 7, estilo 89, sin fallas; 530 guiones sin errores; capturas de las ropas, los cortes, los gestos y la página del teléfono.
- **Sin comprobar:** nada en un teléfono; la captura de la carrera en el mundo entero (esta máquina se quedó sin memoria: se vio a Hoshi en la moto en una escena aparte); el estilo mixto (en el realista es una mujer realista cualquiera, como pasa con Akari); la carrera completa jugada a mano; cada corte con cada ropa, mirado uno por uno. Quedan puntitos sueltos en algunas medias.

### Motos: 22 modelos nuevos, para quien juega y para el tránsito

- 22 motos de Sketchfab (CC BY, en `LICENCIAS.md`): deportivas y de pista, naked, clásicas y chicas. Marcas inventadas; se borraron logos, auspiciantes y patentes de los modelos. Se compran en la concesionaria; ocho también salen usadas. `tools/motos_leer.py` y `tools/motos.py`.
- Agarre nuevo (`src/vehicle/al_manubrio.gd`): cadera en el asiento, cuerpo inclinado lo que pide el manubrio, manos cerradas en los puños, pies en los apoyapiés. La horquilla gira con la rueda sobre su eje inclinado y las manos la siguen. Primera persona en moto, con el cuerpo y el tablero.
- Tránsito: cinco modelos por partida, con conductor de casco y pantalón. Usan la misma malla que la de quien juega (sin lo que no se ve) y la aligera Godot de lejos. Se acuestan en las curvas. El repartidor va en una Suzume 50 y Zen corre con una Kappa 6R. La Raya 650 conserva su ficha y su precio, con otro modelo.
- **Comprobado:** `autos` 388 bien y 0 mal (manos a menos de 1,5 cm del puño, derecho y doblando, en todas); `street` calle, delivery y manejo; `run.sh` completo; guiones sin errores; capturas en la calle.
- **Sin comprobar:** nada en un teléfono; memoria y FPS con varias motos cerca; las motos en los estilos anime y realista; manejar cada una. Los espejos y tableros son del modelo, no marcan nada. Los relojes y faros de algunas no se encienden. `vehicles/` pasa de 86 a 177 MB en el repositorio (instalado no se midió).

## Manejar en primera persona: cabina, manos, asiento y mirada

- Los cinco autos importados (Veneno, LaFerrari, AMG GT3, BMW M4, Lexus) tienen puesto de manejo medido (`src/vehicle/cabina_propia.gd`): se ve la calle, andan los relojes, el mapa del tablero y los tres espejos. El volante se separa del modelo al importar (`tools/volante_aparte.gd`) y gira. Los archivos .glb no se tocaron.
- **Manos** (`al_volante.gd`): cada dedo cierra hasta tocar el aro y la mano gira con él, sin soltarlo, en todos los autos.
- **Sentada de verdad:** la butaca de cada auto está medida; cadera y muslos apoyan, las rodillas pasan el borde y los pies bajan a los pedales. La pollera acompaña. Desde adentro no se dibuja la piel que va tapada por la ropa: no asoma ni traspasa. Los autos propios ahora tienen butaca, piso y pedales del lado de quien maneja (antes era un hueco negro).
- **Cabeza** (`src/camera/cabeza_conductor.gd`): se va adelante al frenar, afuera en la curva y rebota según el piso (asfalto, vereda, tierra, pasto…); el volante también tiembla. Se apaga en Ajustes, «Movimiento de cabeza al manejar».
- **Mirar alrededor:** deslizar en cualquier parte sin botones; con mouse o mando también. Vuelve sola a los 2 s de soltar si el auto anda.
- Espejos: el resplandor daba errores y gastaba de más en vistas tan chicas; ahora no lo usan. Butacas del Veneno: tenían de color una imagen que es de relieve (se veían azules y violetas).
- **Comprobado:** `autos` 250 bien, 0 mal (manos y butaca en todos los autos, reacción de la cabeza); `shibuya manejo` 11 bien (incluye un dedo deslizando con toda la interfaz encima); `check_scripts` sin errores. Visto en imágenes: los cinco importados y uno propio, mirando al frente, abajo y a los costados, con Akari y con Ren; un auto en cada estilo; el Veneno manejando en la ciudad con el mapa y los espejos andando.
- **Sin comprobar:** el dedo deslizando en un teléfono de verdad, si el movimiento marea, los FPS con espejos y mapa prendidos. Lluvia y limpiaparabrisas en el vidrio de los importados.

## 31/12 — Cierre de la tanda

- `noticias_test` sola pasa. Visto el relámpago sobre el cielo de tormenta pintado, y las letras 救急 / 消防 de las camionetas.
- `gestos_test`: `estornuda` usa el límite de los gestos que tocan la cara, como `tapa_boca`.
- **Queda sin hacer:** estacionamiento de plataformas; revisar si las dos capas de la pollera se cruzan (va con los personajes).

## 31/12 — Estacionamientos por hora que cobran, y menos trabajo por cuadro manejando

- **Estacionamiento por hora** (`src/open/playa_hora.gd`): en los 240 de Osaka, Yokohama, Nagoya, Hiroshima, Sapporo y Fukuoka se deja el auto entre las rayas, sube la placa amarilla que traba la rueda y al volver se cobra una sola vez (¥300 cada media hora, con tope por día). Queda guardado con el auto. Es el sistema japonés de placas, no de barrera ni de plataformas.
- **Rendimiento:** manejando entre la multitud se miraba a toda la gente en cada cuadro para saber si el auto tocaba a alguien; ahora, solo a los que están cerca. Esa parte bajó de 530 a 109 µs por cuadro, y los cuadros que pasaban de 0,7 ms, de 96 a 3 en 10 s. `open_world.gd` entero, en auto por Shibuya: de unos 1.600 a unos 1.200 µs.
- Toda la tanda de fin de año (autos, pies, cielo, urgencias) medida contra la versión de antes, en la misma máquina: a pie, 1.107 → 985 µs; en auto, sin cambio antes de este arreglo. **Son números de la máquina de pruebas, sin placa de video: en un teléfono no se midió nada.**
- **Comprobado:** `shibuya_test hora` 11 bien (nueva), los casos generales de `run.sh` sin fallas, y las demás pruebas de barrio, país, calle, autos y naturaleza. `noticias_test` pasó de su límite de tiempo con la máquina cargada (13,5 ms); se repite sola.

## 31/12 — Cielo de tormenta pintado (estilo animé)

- Con lluvia, tormenta o nublado el cielo animé tenía las nubes de buen tiempo teñidas de gris. Ahora tiene su propio cielo a pinceladas (`cielo_tormenta.webp`, de una foto CC0; se rehace con `tools/estilo/cielo_tormenta.py`), en dos capas que corren a distinta velocidad, con cortinas de lluvia a lo lejos y relámpagos que prenden la nube. También en las carreras.
- La luna ya no se ve a través de la tormenta, el horizonte se funde con la bruma y el mar animé se pone de plomo con temporal.
- **Comprobado:** dibujado de día, al atardecer y de noche, en Shibuya y en la playa de Kamakura. `shibuya_test via0` 12 bien, `pais_test auto` 0 mal. **Sin comprobar:** el relámpago dibujado sobre este cielo, y el costo en un teléfono.

## 31/12 — Ambulancias y bomberos en el tránsito; baldosas con relieve; gestos sin saltos

- **Urgencias** (`src/open/urgencia.gd`): cada 4 a 9 minutos pasa una ambulancia o una camioneta de bomberos con sirena y luces. No espera el semáforo (lo cruza despacio), va por el medio, y los demás se corren a la izquierda y aflojan. Si viene atrás de quien maneja, avisa.
- **Baldosas y ladrillos de la vereda**: cada pieza tiene el canto gastado y quedó apenas torcida (solo de cerca, estilos realista y mixto, no en Bajo). Es una cuenta, no una textura más.
- **Gestos:** la mano ya no pega un salto al volver de atrás del cuerpo: lo rodea (`Cuerpo.Cuidado`). Era el pendiente de «se inclina».
- **Comprobado:** `shibuya_test sirena` 7 bien (nuevo), `gestos_test` entero sin problemas, guiones y sombreadores sin error. Vistas dibujadas la vereda de Shibuya y las dos camionetas.

## 31/12 — PR 12, 13, 14 y 17 revisados: qué se tomó y qué no

- **PR 12 (movimiento):** tomadas las poses de salto (recoge las piernas, los brazos empujan) y la reacción del cuerpo al chocar. No se tomó el viento relativo: ya lo hace `Vuelo`.
- **PR 14 (paisaje):** tomado casi entero: techos de paja con fibras, hojas con puntas iluminadas, veta en las machiya, nieve que ya no sale quemada, estratos en la roca. No se tomó su canal: el actual es posterior.
- **PR 17 (nieve y accesos):** tomados el salto que se adapta a un obstáculo alcanzable, las casas que respetan los caminos y los volúmenes lejanos que no invaden la ruta. No se tomaron los frentes de edificio (hay modelos completos desde entonces) ni los rebajes de terreno: están medidos sobre una altura que después cambió.
- **PR 13 (faroles):** no se tomó: corre postes en posiciones medidas antes de los arreglos de calles que vinieron después, y esos arreglos ya despejan los accesos.
- **Comprobado:** borde 20, cerros 130, caída 13, parador campo 13, guiones sin error. Shirakawa mirado antes y después en estilo realista.

## 31/12 — Pies en cuestas y escaleras, tropiezo, paradores revisados

- **Pies** (`src/people/pies.gd`): el alto del piso se sigue en el mundo y no respecto del cuerpo; el pie apoyado queda clavado mientras se sube. Caminando en una cuesta de 16° el pie se hundía hasta 47 mm y ahora 4. En escaleras, si la punta ya está sobre el peldaño de arriba, el pie entero sube a esa altura.
- **Tropiezo**: además de inclinarse, el torso se va para adelante, la cabeza se levanta y los brazos buscan equilibrio. Mirado dibujado.
- **Revisado sin cambios**: los 12 paradores vistos dibujados; la pose «se inclina» ya no salta (medido cuadro por cuadro en las transiciones); la puerta de Residencias Jinnan (Shibuya) anda de frente, de costado y corriendo: solo frena a quien viene muy cruzado contra la esquina del edificio vecino.
- **Comprobado:** `pies_test` 10 bien (suma caminar en cuesta y escalera), `caida_test` 13 bien.

## 31/12 — Autos: golpes, manos al volante, espejos; piedras de río; PR 20

- **Golpes que se ven** (`shaders/golpes.gdshaderinc`): cada choque fuerte hunde la chapa donde pegó, la raya hasta el metal y astilla el parabrisas si fue de frente. Hasta 6 por auto, guardados en la partida (`golpes` en el auto); en el taller se van.
- **Manos al volante** (`src/vehicle/al_volante.gd`): quien maneja agarra el aro con los dedos cerrados y acompaña el giro, visto de afuera y desde adentro (se ven los brazos y la ropa). Los cuerpos más bajos levantan el asiento: antes Akari quedaba hundida y solo asomaba el pelo. Al chocar, el cuerpo sigue por inercia (del PR 12).
- **Espejos de afuera** que reflejan de verdad en Ultra, con gotas si llueve; hojas en el parabrisas según la estación y si había árboles, que se vuelan al andar; gomas que se aplastan. Dos autos venían abiertos por abajo (Ryu Mk4 y Koto Kei): cerrados.
- **Piedras de río** (`tools/rocas.py`, modelo de norgeotloic, CC BY 4.0) en el lugar de las angulosas, en arroyos, bosque y playa, con musgo, nieve y mojado. El agua del arroyo ya no brilla de más con lluvia.
- **PR 20 sumado** (calles de Kanazawa): puestos, locales y casas idénticos.
- **Comprobado:** `autos_test` 112 bien (nuevo), golpes 9, manejo 7, usar 9, naturaleza 18, playa 27, fauna 23, casos generales sin fallas, guiones sin error. Mirado dibujado en los estilos realista y animé.
- **Sin comprobar:** cuánto cuestan los espejos de afuera en un teléfono (por eso solo en Ultra).

## Arroyos: la corriente rodea las piedras, lluvia y crecida (31/12)

- **Qué cambió** (puntos 131 a 134 de la auditoría): las ocho piedras más cercanas metidas en el agua desvían la corriente, juntan espuma del lado de arriba, dejan una estela en V y un remanso atrás (`shaders/arroyo.gdshader`, `src/world/arroyo.gd`). Con lluvia se ve el aro de cada gota. Después de una lluvia fuerte el agua se pone marrón, opaca y más espumosa, y tarda en aclararse. En la orilla es más transparente.
- El 135 (ver doblado lo que está bajo el agua) no se hace: obliga a copiar la pantalla en cada cuadro y en un iPhone 12 es caro. 136 a 138 (desagües tapados, hojas que se juntan, gotas que corren) ya estaban.
- **Cómo se comprobó:** `fauna_test` 23 bien, 0 mal (las piedras que desvían el agua son exactamente las que se ven); `pais_test auto` 0 mal; 519 guiones sin error. Visto dibujado con sol, con lluvia y crecida, y en estilo animé.
- **Sin comprobar:** el costo en un teléfono.

## Paradores de ruta con una estación de servicio de verdad (31/12)

- **Qué cambió:** hay doce paradores (michi no eki) al costado de las rutas del país (`assets/pais/paradores.json`, elegidos por `tools/pais/paradores.gd`). El terreno se empareja solo y hay carteles azules 400 m antes. La estación es un modelo de Sketchfab («Gas station», Elbolilloduro, CC BY 4.0, anotado en `LICENCIAS.md` y en los créditos): techo con cuatro surtidores, tienda y baños que se recorren por dentro, y cartel de precios. La primera versión, hecha a mano con cajas, se sacó.
- `tools/pais/estacion.py` lo prepara: saca el paisaje, abre las puertas, redibuja los carteles en japonés, borronea los envases (tenían restos de marcas) y deja todo en un solo material (`shaders/estacion.gdshader`). Pesa 3,6 MB de malla y 0,9 MB de fotos; en memoria de video, unos 20 MB que se sueltan cuando no queda ninguno cerca.
- Se carga combustible, se compra, se pide comida, se usa el baño, las máquinas y el mapa de la zona.
- Frente a un parador ya no caen postes, barandas, paradas, rejas de arroz ni casas (`Paradores.frente`): antes había casas en dos de los doce.
- **Cómo se comprobó:** `parador_test` 277 bien, 0 mal; `parador_test -- campo` 13 bien, 0 mal (y falla si se le saca el arreglo); `pais_test auto` 0 mal; cerros 130 y naturaleza 18, 0 mal; 518 guiones sin error. Visto dibujado de día, de noche y en estilo animé, dentro del país en los paradores 2, 4 y 7.
- **Sin comprobar:** en un teléfono (FPS y memoria), y dibujados los otros nueve.

- **Mano en la pared y sofás que se hunden (auditoría 106 y 116).** Caminando despacio pegado a una pared lisa, la mano de ese lado la va rozando (`src/people/mano.gd`; no lo hace corriendo, cargando algo, agachado, de la mano ni en primera persona; en Bajo no está). Los sofás, sillones y colchones de tela o cuero ceden donde uno se sienta y vuelven con un rebote (`src/world/hundido.gd`, `shaders/hunde.gdshaderinc`); los que son foto (`ph_…`) no se doblan. De paso: en 17 de 23 asientos blandos las piernas quedaban hasta 20 cm adentro del mueble; se corrieron los lugares de `Doing.SEATS` y ahora ninguna. **Comprobado:** dibujado con `apoyos_ver` y `sentada_ver`; `street_test usar` 9/0, `usar2` 9/0, `hijos` 18/0, viento 33/0, pies 7/0. **Sin comprobar:** teléfono; colchón y acostado, dibujados; paredes con relieve dentro del juego entero.

### Lo que se borra de a poco ya no puede quedar colgado
- Una sola vez, al volver en avión, `Barre` quiso borrar algo que otro hilo estaba usando y lo perdía de la lista. Ahora queda anotado y se prueba de nuevo.
- **Comprobado:** `viajes_test avion` 0 mal. El aviso no se pudo repetir a propósito, así que no está probado que esa fuera toda la causa.

### Tropiezos al esprintar
- Esprintando, un cordón o un desnivel suelto a veces (35 %) hace perder el equilibrio: el cuerpo se va 20° para adelante y se endereza. No quita el control ni pasa en escaleras ni en primera persona.
- **Comprobado:** corriendo por Ciudad Neón, 2 tropiezos en 10 carreras; `caida_test`, `pies_test` y `mochila_test` sin fallas. `viajes_test tren` y `taxi2` 0 mal. **Sin comprobar:** cómo se ve dibujado.

### Fiesta escolar vista en un pueblo real
- Los puestos dejan a la vista la entrada y el cartel. `FIESTA=cultura ZONA=ouchi` en `tests/dev/shib` la muestra.
- **Comprobado:** captura en Ōuchi-juku y `fiesta_test` 17 bien. Playa y obras revisadas también en animé y realista. **Sin comprobar:** los otros tres pueblos con escuela y la ciudad, dibujados.

### Expendedoras encendidas también en animé
- La luz de adentro y la de la vereda estaban salteadas en ese estilo. Obras revisadas en animé y realista: se ven bien.
- **Comprobado:** capturas de noche en Takayama. **Sin comprobar:** teléfono.

### Optimización: sombras de contacto de la multitud
- Cada persona de la multitud tiene su lugar fijo en la malla y se mueve la mitad por cuadro (`ContactShadows._multitud`). Los autos y conocidos siguen al día en todos los cuadros.
- **Medido** (`tests/dev/cpu -- 8 18 barrio_pie`, misma máquina): sombras de 240 a 178 µs; guiones de 3,01 a 2,82 ms por cuadro. Antes de todo lo agregado esta noche eran 2,69 ms: lo nuevo cuesta unos 0,13 ms.
- **Comprobado:** la sombra más corrida quedó a 2,6 cm de su persona (1772 muestras). **Sin comprobar:** en un teléfono.

### Optimización: subir y bajar del avión sin congelarse
- El campo alrededor de la pista se armaba de un saque. Ahora se arma en otros hilos detrás del fundido (`OpenWorld.pais_listo`), con el juego en pausa.
- **Medido** con `tests/dev/viaje_medido` (Haneda → Shin-Chitose, misma máquina, sin placa de video): el peor cuadro al embarcar bajó de 1023 a 76 ms y al bajar de 736 a 55 ms; el fundido dura hasta 5 s más en esa máquina. Con otro programa corriendo a la vez dio 131 y 151 ms. `viajes_test avion` 0 mal.
- **Sin comprobar:** el tiempo del fundido en un teléfono. Quedan picos de 30 a 90 ms en vuelo cuando el terreno cambia de detalle.
- `piso_test` 30 bien, `action_test escuela` 24 bien, `life_test` 59/59, `audit_homes` 702 combinaciones sin problemas.
- `piso_test` mostró errores de «RID» en `ShibZone._collect` al cargar en varios hilos sin pantalla. Puede ser la misma causa de la caída única vista al aterrizar; no está confirmado ni se vio con pantalla.

### Fiestas de la escuela por calendario
- Fechas japonesas en `LifeCampus.FIESTAS`: graduación (21 de marzo), ingreso (9 de abril), festival deportivo (7 de junio y 13 de octubre) y festival cultural (4 de noviembre). Aviso el día antes y ese mismo día; no hay clases ni faltas.
- En la puerta de cualquier escuela, de 7 a 17 (`src/open/fiesta_escolar.gd`): tela roja y blanca, cartel, arco de flores, banderines, pista y toldos, o tres puestos de comida. De 9 a 15 los chicos posan, corren, alientan o comen. Se puede sacar la foto del curso, correr los 100 metros o comprar yakisoba, wataame y takoyaki.
- **Comprobado:** `fiesta_test` 0 mal y capturas en `tests/dev/fiesta_ver` (patio liso). **Sin comprobar:** verlo dibujado frente a cada escuela real; las de los pueblos tienen patio chico y puede quedar algo encima de una maceta.

### Vuelos con turbulencia y servicio a bordo
- `src/open/cabina.gd`: pozos de aire (más fuertes con lluvia o tifón), cartel de cinturones que se enciende con su campanita, y alguien que pasa con el carrito: frena en tu fila y se puede pedir té, jugo o un onigiri. Con turbulencia el carrito se detiene.
- **Comprobado:** `viajes_test avion` 0 mal en ida y vuelta (turbulencia 0,63; pasa el carrito y sirve; sin saltos) y capturas de la cabina (`tests/dev/cabina_ver`). **Sin comprobar:** que la sacudida no moleste en un teléfono; un vuelo con tifón.

### Cortinas con brisa, pasto que peina el tren y mochilas con peso
- **Cortinas de casa:** se inflan cuando las ventanas están abiertas (de día, sin lluvia ni frío; en verano hasta más tarde) y se aquietan al cerrar. Variable global nueva `brisa`; `Viento.ventanas` decide. De paso, **el paño derecho salía negro** desde siempre (tenía la sombra horneada al revés): corregido en `Models._cortina`.
- **Tren:** el pasto de al lado de la vía se acuesta a su paso y vuelve, igual que con los autos pero más fuerte.
- **Mochilas** (`src/people/mochila.gd`): rebotan con cada paso, se despegan al frenar y nunca entran en la espalda. Solo a menos de 22 m.
- **Comprobado:** captura del departamento con brisa; `mochila_test` 4/0 (se abre 2,5 grados, 22 mm de recorrido); `viento_test` 33/0. **Sin comprobar:** el pasto junto al tren no se miró dibujado; teléfono.

### El camino de la luna sobre el mar
- `shaders/water.gdshader` (y su versión animé) con la variable global nueva `luna`: brilla cada pedacito de ola que queda en el ángulo justo para espejarla, así que el reflejo se rompe y se mueve con el oleaje. Depende de la fase y se apaga con nubes.
- **Comprobado:** capturas con luna llena en el estilo mixto y en el animé; `viento_test` 33/0. **Sin comprobar:** costo en teléfono (dos lecturas de textura más, solo de noche con luna).
- **Cierre suelto:** la prueba del viaje en avión se cerró una vez (señal 11) al armar el terreno de llegada; repetida seis veces no volvió a pasar. Sin causa confirmada: puede ser propio de correr sin pantalla.

### Aires acondicionados que gotean en verano
- `src/shibuya/goteo.gd` y `shaders/goteo.gdshader`: los aparatos de los pasillos que están prendidos en verano cuelgan una gota y dejan mojado el piso de adelante. Un solo dibujo por barrio; fuera del verano no se dibuja.
- **Comprobado:** capturas en Takayama y Shibuya, al sol y a la sombra. **Sin comprobar:** en teléfono.

### Trenes y aviones que cambian de tono al pasar
- `src/audio/doppler.gd`: el tren que cruza y el avión que despega o llega suenan agudos cuando vienen y graves cuando se van. Usa la distancia a quien escucha, así sirve para un tren entero.
- **Comprobado:** `noticias_test` 13/0 (a 25 m/s: 1,11 al venir y 0,91 al irse). **Sin comprobar:** escucharlo.
- **GPS sin tironcito:** con un destino marcado, la ruta se buscaba entera cada 1,2 s (hasta 9 ms en esta máquina). Ahora, si se va por el camino, se le recorta lo andado; se busca de nuevo al apartarse 14 m y, por las dudas, cada ocho veces. `rinde_test` 11/0.

### Casas mejor amuebladas
- **Comedores con sillas:** ninguno de los 104 comedores (13 estilos por plano) tenía sillas. La silla entra un poco debajo de la mesa y el control de «no encimar» las rechazaba todas. Ahora cada mesa tiene por lo menos dos.
- **Ambientes grandes que se veían vacíos:** dúplex, mansión y casa moderna suman muebles de su mismo estilo: contra la pared si hay lugar y, si es todo vidrio, sillones que miran afuera con mesita, lámpara o planta. No cambia el orden de las viviendas.
- **Comprobado:** `audit_homes`: 702 combinaciones, 0 problemas (antes 8): se pasa por todas las puertas y nada se encima. Mirado en fotos en dúplex, casa moderna y mansión.
- **Sin comprobar:** en una partida vieja, las casas que ya guardaron sus muebles quedan como estaban.

### La terminal del aeropuerto se mueve
- **Escaleras mecánicas** (`src/pais/terminal_mov.gd`): una sube y otra baja, con escalones que se mueven y llevan de verdad a quien se para encima. Llegan a un balcón nuevo que mira al hall y, por un puente con baranda, a la terraza de los aviones, que antes solo tenía la escalera de afuera (sigue estando).
- **Control de seguridad** a los dos lados del tablero: arco, máquina de rayos, bandejas y personal. No traba el paso.
- **Cinta de valijas:** ahora gira. Hay gente esperando y uno a tres pasajeros que suben, miran la pista y vuelven.
- **Muros de los costados:** quedaba una cuña abierta entre el muro y el techo por la que se veía el cielo; se cerró.
- Vale para todos los aeropuertos, porque comparten la terminal. No cambió ningún punto de compra ni de embarque.
- **Comprobado:** `tests/dev/terminal_ver.tscn`: un cuerpo quieto llega arriba en 15,1 s y abajo en 15,6 s, y caminando por el puente se llega a la terraza. `ciudad_test` 21/0. Mirado en fotos de Haneda.
- **Sin comprobar:** con el personaje del jugador y su cámara, los otros aeropuertos, los estilos animé y realista, un teléfono. Falta ascensor y separar las llegadas.

### El mal tiempo cruza el país
- **Frentes que viajan** (`src/life/frentes.gd`): la lluvia entra por el oeste. Lo que moja Fukuoka llega a Osaka unas horas después, después a Tokio y al final a Sapporo. Sale del mismo pronóstico de siempre, leído antes o después según el lugar: no se sortea de nuevo ni se guarda nada en la partida. En Shibuya no cambia nada. Tifones y alertas siguen siendo a la misma hora para todos.
- **Todo dice lo mismo:** cielo, aviso del teléfono, radar, tablero de los aeropuertos y tele usan el tiempo del lugar donde estás. El teléfono y la tele suman cómo está en las grandes ciudades.
- **Comprobado:** `noticias_test` 12/0 (71 avisos en Osaka, Sapporo y Tokio: la lluvia empieza y termina cuando se dijo), `detalles_test` 152/0, `viento_test` 33/0, `red_test`.
- **Sin comprobar:** cómo se ve el cambio al viajar en auto de una región a otra.

### Sombras que titilaban
- **El reloj ya no las hace bailar:** el sol giraba un poquito cuatro veces por segundo y cada giro volvía a dibujar todos los bordes. Ahora la dirección de la luz queda quieta y pasa de a 0,35 grados; el cielo y el color siguen de corrido (`WorldSky._quieta`).
- **Postes y barandas:** el borde blando según la distancia partía sus sombras en rayitas que se movían al caminar. Se cambió por un filtro parejo un poco más ancho; en calidad alta usa el filtro medio.
- **Comprobado:** `tests/dev/sombras.tscn` mide el ida y vuelta entre cuadros. Cámara quieta: 0,0074 antes, 0,0002 después. Las rayitas se ven continuas en las fotos de antes y después. Al girar y avanzar el número casi no cambia (0,061 → 0,063 y 0,028 → 0,026): ahí manda el borde de los objetos, no la sombra. Mirado en Shibuya de mañana y de tarde.
- **Sin comprobar:** en un teléfono, ni cuánto cuesta el filtro medio en calidad alta. Los estilos animé y realista.

## La ciudad con días: obras, basura, expendedoras, aires, tifón y noticias

- **Obras que terminan** (`src/shibuya/obras.gd`, `assets/calle/obras.json`): en 8 lugares hay 2 o 3 terrenos vacíos donde se pone el cerco, se hacen los cimientos, se levanta la estructura de madera, se tapa con andamios y queda una casa. Cada etapa dura unos días de juego y sale de la fecha: no se guarda nada. En horario de trabajo se oyen martillos (sonido propio, `tools/sonidos_barrio.py`). Los terrenos los busca `tests/dev/obras_busca.tscn`.
- **Expendedoras** (`shaders/expendedora.gdshader`): de noche estaban apagadas. Ahora tienen tubos, las botellas se ven iluminadas, el vidrio refleja, en verano se empaña, y la luz cae en la vereda. Con un corte se apagan.
- **Aires acondicionados**: gira el ventilador; cuántos andan depende de la estación.
- **Basura**: lunes, miércoles y viernes a las 9 pasa la recolección y las bolsas desaparecen hasta la noche.
- **Tifón**: los negocios bajan la persiana, menos los de 24 horas; un episodio de la historia en marcha los encuentra abiertos.
- **Corte de luz**: ahora también apaga las luces y la tele de adentro de las casas.
- **Noticias con hechos de la partida** (`src/life/cronica.gd`): apagones, trenes con demora, vuelos cancelados, obras, resultados de carreras y persecuciones, en Canal 9 y en Akai Noticias. Lo que ya terminó deja de anunciarse.
- **Nieve**: donde se pisa, el borde queda gris y con barro, y de día moja el piso.
- Comprobado: `obras_test` (nuevo, 12 bien), `noticias_test` (nuevo, 9), `ciudad_test` (21), `viento_test` (33), `red_test` (37), `check_scripts` sin errores. Los 24 terrenos se miraron uno por uno en capturas (estilo mixto).
- Sin comprobar: en un teléfono, el sonido de la obra escuchado por alguien, y los estilos animé y realista.

## Los pies apoyan en las cuestas y en los escalones

- `src/people/pies.gd`: busca el piso debajo de cada pie, dobla la rodilla que haga falta, baja la cadera hasta el pie más bajo y acuesta la suela según la pendiente. En lo plano no toca nada.
- Lo usan el protagonista, quien lo acompaña y los vecinos de la playa y de los perros. En Bajo está apagado; más allá de 14 m tampoco trabaja.
- Comprobado con `pies_test` (nuevo, 7 bien, 0 mal): de costado en una cuesta de 16°, de 27 mm de error a 2; en una escalera, de 162 mm a 2; caminando la rodilla no salta. También `caida`, `naturaleza`, `playa` y `shibuya manejo`.
- La multitud liviana no lo tiene (no lleva esqueleto).

## Lo que hace la gente cuando no hace nada

- `src/open/ocio.gd`: a los nueve segundos de estar quieto, el protagonista hace gestos según el día: tirita, se frota las manos o estornuda con frío (o con la ropa mojada); se abanica o se seca la frente en verano; se hace visera con la mano si pega el sol; bosteza de noche; mira la muñeca, el cielo o se estira. Al llegar a un reparo después de mojarse se sacude el agua. Al caminar lo deja enseguida.
- Los mismos gestos los hacen quienes acompañan, quienes esperan para cruzar y la gente de la playa. En Bajo, los demás no.
- Seis animaciones nuevas en `PoseDrama`, dibujadas acá: `estornuda`, `tapa_sol`, `sacude_agua`, `frota_manos`, `abanica`, `seca_frente`.
- Comprobado: `gestos_test` con las siete, sin manos adentro del cuerpo ni saltos; `detalles_test`; capturas de frente y de costado (`tests/dev/gestos_ver.tscn`).

## Sonido del barrio: eco, la melodía de las cinco, campanas y casas

- **Eco según el lugar** (`src/audio/eco.gd`): mide techo y paredes con cinco rayos dos veces por segundo. Un andén o un túnel retumban, una pieza casi nada, a cielo abierto se apaga el efecto. Antes el túnel solo tenía eco en las carreras; en el mundo abierto no.
- **17:00** (16:30 en invierno): suena por el altavoz municipal una melodía propia. **6:00 y 18:00**: campana del templo en los lugares que tienen uno. No suena si se durmió o se cargó la partida.
- Desde la vereda se oyen platos, cuchillo, aspiradora, televisor, ducha y puertas corredizas, saliendo de una pared de verdad. En primavera y verano, con la ventana abierta, más claros; en un corte de luz no hay televisor ni aspiradora.
- Furin en verano cuando corre aire; mar de fondo en la playa de Kamakura; en los pueblos, bosque en vez de ciudad. En el túnel ya no se oye la lluvia.
- Todo hecho por síntesis (`tools/sonidos_barrio.py`), 0,3 MB.
- Comprobado: `detalles_test` 146 bien, 0 mal. **Nadie lo escuchó todavía**: los volúmenes están puestos por cálculo.

## Gente en la playa y vecinos que pasean al perro

- Kamakura: la multitud ahora también camina por la arena, por dos paseos a lo largo de la playa. Los puntos de peatones de antes conservan su número.
- De día y con buen tiempo hay gente sentada bajo las sombrillas, mirando el mar, sacando fotos, y chicos vestidos que juegan en la orilla con un adulto al lado.
- En todos los barrios, a la mañana y a la tardecita, algunos vecinos pasean al perro con la correa (uno a tres según la calidad; ninguno en Bajo ni con lluvia). No cruzan la calle.
- El pasto ya no asoma por encima de la arena.
- Comprobado: `playa_test -- gente` 15 bien, 0 mal; capturas en estilo mixto. Sin medir en un teléfono.

## Playa de Kamakura

- **Qué cambió:** el muro que separaba el barrio del mar ahora es una playa de unos 30 m de ancho a lo largo de casi toda la costa (unos 800 m). La arena baja hasta el agua, hay oleaje, la ola moja la arena y borra las pisadas, se camina hasta el agua y se nada. Los dos arroyos salen al mar por la arena. Rocas en las puntas, troncos, sombrillas y tablas de surf.
- **Dónde:** `src/shibuya/playa.gd` (cuentas y adornos), `tools/shibuya/playa.tscn` (hornea `assets/kamakura/playa.res`), `shaders/arena*.gdshader*`. Se engancha desde `shib_zone.gd`: no se tocaron las calles, `mallas.res`, `despejado.res`, `plano.json` ni `shibuya.gd`. Locales, casas y departamentos, iguales.
- **Ojo:** si se rehacen `mallas.res` o `despejado.res` de Kamakura hay que volver a correr `godot --headless --path . res://tools/shibuya/playa.tscn`, o la costa queda con el suelo anterior.
- **Comprobado:** `playa_test` 18 bien, 0 mal, con el mundo entero (bajar caminando del parque al agua en seis lugares, piso sin huecos, nadar); `shibuya_test manejo` 7/0; `naturaleza` 18/0; guiones y sombreadores sin errores. Mirada en los tres estilos y con el mar del país al lado.
- **Sin comprobar:** FPS y memoria en un teléfono. De lejos, con el barrio sin cargar, el país sigue mostrando la bahía como un prado verde (ya era así: es la maqueta de `pais_mundo.gd`). Nadie toma sol ni se baña todavía.

## Animales del campo y plantas que se apartan

- **Animales** (`src/world/fauna.gd`, `shaders/fauna.gdshader`, `shaders/libelula.gdshader`; mallas propias hechas por código): garzas blancas en arrozales y orillas, que picotean y levantan vuelo si alguien se acerca (13 m a pie, más lejos en auto); milanos que planean en círculos a más de 30 m; libélulas rojas en otoño y en las tardes de fines de verano; cardúmenes en los arroyos tranquilos, que se escapan. Se guardan con lluvia fuerte, nieve o de noche. En Bajo no hay.
- **Plantas:** helechos, matas y ramas bajas se abren alrededor de quien pasa, a pie o en auto, y vuelven (`aparta` en `viento.gdshaderinc`, variable global `quien`). Vale para los cuatro sombreadores de plantas.
- **Arroyos:** al pisarlos salen aros y se levanta barro que se aclara al salir (variable global `pisa_agua`).
- **Comprobado:** `fauna_test` 18 bien (nuevo, en el flujo de pruebas), viento 32, cerros 130, golpes 9, naturaleza 18, Shibuya manejo 7, viajes en tren 0 mal con la partida entera. Capturas en el arrozal y en un arroyo del mapa, y de las plantas en los tres estilos. Costo en el procesador sin dibujar: unos 12 microsegundos por cuadro en la máquina de pruebas.
- **Sin comprobar:** FPS en un teléfono y la partida completa dibujada. Libélulas y milanos se miraron en la escena chica, no en el mapa. En animé las matas son bolas cerradas y, parado justo en el medio, quedan aplastadas como un almohadón.
- **Kamakura:** adentro del barrio el mar termina en un muro, no hay arena; por eso ahí no va la ola que sube. Haría falta una playa en la malla (`tools/shibuya/malla.py`).

## Detalles de naturaleza: la ola que borra pisadas, pétalos y copos que se posan, pasto que se acuesta

- **Orilla del mar:** el agua sube por la arena y vuelve cada 7,5 s, con el borde festoneado y espuma fina (`src/world/oleaje.gd`, `shaders/water.gdshader`; la cuenta es la misma en los dos). Con temporal sube más. Las pisadas y ruedas que quedan debajo se borran. La red de luz del fondo ya no parece barro rajado, no crece pasto donde llega la ola y las pisadas en arena se ven más. `pais_mundo.gd` guarda en el azul del agua cuánto sobresale la arena.
- **Pétalos y hojas sobre las cosas:** se juntan en bancos y macetas, y en el techo, el capó y los vidrios de los autos estacionados bajo un árbol (`hojarasca.gd`; puntos de cada modelo en `assets/calle/posadero.json`, hechos con `tools/calle/posadero.tscn`). Si el auto se va, caen. Los pétalos ahora son rosados: salían casi blancos.
- **Sobre la persona:** hasta 7 pétalos u hojas al pasar bajo un árbol, y copos cuando nieva y no hay techo, en el pelo, los hombros y la ropa (`src/people/posado.gd`). Los copos se derriten, más rápido si no hace frío, y corriendo se cae todo.
- **Pasto:** un auto o camión rápido lo acuesta al pasar y vuelve solo. Con el tren no se hizo: todas las vías son elevadas y abajo no hay pasto.
- **Ya estaba:** polillas en los faroles, pétalos en los arroyos y la luna que se rompe en el agua (mirada en captura).
- **Comprobado:** `naturaleza_test` 18 bien, viento 32, ciudad 19, golpes 9, cerros 130, Shibuya manejo 7, viajes en tren 0 mal, estilo 88, vida 59, guiones y sombreadores sin error. Capturas de la playa (mixto y animé), del auto, el banco, Akari y Ren, y del pasto.
- **Sin comprobar:** FPS en un teléfono; la partida completa dibujada; la ola en las playas dentro de los barrios (Kamakura usa el agua del piso, sin ola). En animé la arena de la escena de prueba sale muy clara.

## 31/12 · Vida de la ciudad: ventanas, siluetas, luces de altura, cruces que suenan y aeropuerto (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

Puntos de la auditoría: 142, 244, 245, 248 y «Tablero y densidad de Haneda».

- **Ventanas que se apagan de a una** (`WorldSky.vela`, `shaders/vela.gdshaderinc`, global `vela`): las casas se van a dormir entre las 22 y la 1:30 y vuelven a prenderse desde las 5; las oficinas se vacían desde las 19. Vale para barrios, Ciudad Neón, casas y edificios del campo. Los negocios siguen con su horario.
- **Siluetas** (`shib_facade.gdshaderinc`): en una de cada cinco ventanas de vivienda prendidas hay cortina, y de a ratos alguien pasa por detrás.
- **Luces rojas de altura** (`src/world/balizas.gd`, `tools/calle/balizas.gd`, `assets/calle/balizas.json`): en las esquinas de los techos de 60 m o más. Si se rehornean los edificios de un barrio hay que volver a correr la herramienta.
- **Cruces que suenan** (`src/shibuya/cruce_sonoro.gd`): «kakkō» hacia el este u oeste y «piyo» hacia el norte o sur; las dos puntas se contestan, solo con el hombrecito en verde y de 7 a 21. Sonidos propios (`tools/gen_audio_campo.py`).
- **Aeropuertos** (`aeropuerto.gd`): el tablero muestra los vuelos que de verdad se venden, con hora actual y estado (a tiempo, embarcando, demorado, cancelado), y se lee de los dos lados. Hasta 48 pasajeros caminan entre la entrada, los mostradores, las puertas y las valijas; muchos con valija de ruedas. Bajo techo nadie corre ni abre el paraguas.
- **Prueba nueva**: `tests/ciudad_test.tscn`. Para verlo: `tests/dev/aeropuerto.tscn`.
- **Comprobado**: `check_scripts` 472 sin errores; `ciudad` 19, `viento` 32, `cerros` 130, `shibuya_test manejo` 7, `viajes_test avion` y `tren` 0 mal, `life_test` 59. Capturas miradas: terminal de Haneda por los dos lados del tablero, Shibuya de noche a las 20:30 y a las 3, en animé a las 22:30, y una vivienda de prueba con silueta.
- **Arreglo de paso**: `Barre` podía soltar un lugar con campo de flores mientras otro hilo todavía lo calculaba (salió una vez como «Attempted to free a locked object» en `viajes_test avion`). Ahora espera (`PaisSitio.ocupado`).
- **Sin comprobar**: en un teléfono (la gente del aeropuerto y las ventanas suman trabajo); los sonidos no se escucharon; no hay escaleras mecánicas ni planta de llegadas aparte.

## 31/12 · Clima, segunda tanda: tifones, calles anegadas, gente que busca reparo, ramas con peso y barro (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

Puntos de la auditoría: 188 (tifones e inundaciones; los sismos no), 220, 225 y parte de la ropa según el tiempo.

- **Tifones** (`Life.tifon`, `Life.proximo_tifon`, `LifeEvents._tifon`): salen de la semilla de la partida, a lo sumo uno cada diez días, nunca antes del día 3 ni en invierno. Duran 11 horas, con ojo en el medio. Avisan 24, 12 y 3 horas antes, en el teléfono, la tele y el mapa de lluvia. Ajuste nuevo **Tifones: Nunca / A veces / Seguido**, que aclara que las alertas son del juego. En modo libre se elige a mano en la pantalla de clima. **No siguen la temporada real**: la partida arranca en marzo y nadie llegaría a verlos.
- **Calles anegadas** (`src/world/riada.gd`, `shaders/riada.gdshaderinc`): agua marrón en los tramos llanos de barrios y de Ciudad Neón. Frena al auto y las ruedas levantan agua sucia. No tapa las rutas del país (`pais_ruta`, `pais`), que son de Astra.
- **Viajes**: con tifón se cancelan los vuelos y te pasan al primero que sale después, sin pagar de nuevo; los trenes tienen hasta 80 minutos de demora.
- **Gente**: sin paraguas, corre; si hay un alero cerca, espera ahí. Con viento de tifón cierran el paraguas y la calle se vacía. En Kioto hay pocos aleros al alcance de las veredas y se refugian pocos.
- **Ropa según el tiempo** (`ShibFolk._incomodo`): con frío hay menos manga corta y con calor menos camperas. Elige entre los modelos que hay; no hay ropa nueva.
- **Ramas** (`al_viento`, parámetro `carga`): bajan con nieve y un poco con agua, y se mecen menos.
- **Barro** (`huellas.gd`, `vehicle_fx.gd`): con el piso mojado la rueda levanta barro en tierra y pasto, y deja una marca en el asfalto que se va borrando. También las suelas.
- **Escarcha** también en marzo.
- **Corrección**: la nieve que cae de los techos ya estaba hecha (`aleros.gd`).
- **Para verlo**: `tests/dev/shib.tscn` acepta al final `,parte a oscuras,semilla,tifon`; `NIEVE=1` en `tests/dev/viento.tscn`.
- **Comprobado**: `check_scripts` 468 sin errores; `viento` 32 (once nuevas: calendario, ojo, aviso, ajuste en Nunca, zonas anegadas, cambio de vuelo), `golpes` 9, `caida` 13, `borde` 20, `shibuya_test manejo` 7 y `via0` 12, `viajes_test avion` y `tren` 0 mal, `story_test a01` 55, `life_test` 59. Gente medida sin dibujar: en Shibuya pasa de 320 a 55 con el tifón y vuelve después. Capturas miradas: Shibuya con tifón (realista y animé), árbol con nieve y marcas de barro.
- **Sin comprobar**: en un teléfono; los sonidos; las salpicaduras de barro y de agua sucia no se vieron dibujadas; en animé el cielo de tifón queda claro, con nubes blancas; los negocios no cierran y no hay refugios.

## 30/12 (noche) · Clima: viento de verdad, cortes de luz, charcos, truenos, escarcha y cielo de tormenta (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

Puntos de la auditoría: 48, 68, 70, 72, 92, 178, 180, 182, 205, 227.

- **Un solo viento para todo** (`shaders/viento.gdshaderinc` y `src/world/viento.gd`, la misma cuenta en los dos lados): ráfagas que cruzan la calle y mueven árboles, arbustos, pasto, cables, paraguas, noren, ropa tendida, pelo, hojas sueltas, polen, lluvia y nieve. Entre edificios se encauza por la calle. El silbido acompaña las ráfagas.
- **Cortes de luz** (`src/world/corriente.gd`, `shaders/corriente.gdshaderinc`, `Life.corte`): 3 de cada 10 tormentas dejan sectores de la zona a oscuras; la luz vuelve de a poco, por sectores. Apaga ventanas, carteles, pantallas, faroles, semáforos, la luz en el piso y sus reflejos. Es igual para todos con la misma partida. **No** apaga el interior de las casas ni `facade.gdshader` y `city_led`; con el semáforo apagado los autos siguen respetando su turno.
- **Charcos** (`src/world/chapuzon.gd`): un auto rápido que pisa uno salpica la vereda, moja al jugador a pie y frena a los peatones. Con lluvia fuerte hay burbujas que corren y revientan.
- **Truenos**: el rayo cae a una distancia (0,15 a 7 km) y el trueno tarda lo que tarda el sonido; lejos llega más bajo y grave, y el destello es más débil.
- **Escarcha** (`shaders/escarcha.gdshaderinc`, `WorldSky.helada`): madrugadas despejadas de invierno, en vidrios, techo y capó de los autos **estacionados** y en el pasto; se derrite a media mañana. En los lugares nevados esos autos ahora juntan nieve.
- **Cielo de tormenta** (estilos realista y mixto): nubes con panza y relieve, jirones bajos, cortinas de lluvia a lo lejos, y el relámpago prende la nube por dentro. El estilo animé conserva su cielo pintado.
- **Dos errores encontrados de paso**: las variables globales de sombreador nuevas no llegaban a una app ya instalada que se actualiza (se agregan al arrancar, `Estilo.GLOBALES`), y la policía daba error con la gente en estilo realista.
- **Para verlo**: `tests/dev/viento.tscn -- carpeta clima [cuadros]`; `tests/dev/shib.tscn` acepta al final `,parte a oscuras,semilla`; en `tests/dev/world.tscn`, el paso `corte <parte> <semilla>`.
- **Comprobado**: `check_scripts` 466 sin errores; `viento` 21 (nueva, sumada a `pruebas.yml`), `caida` 13, `borde` 20, `golpes` 9, `shibuya_test manejo` 7 y `via0` 12, `life_test` 59: 0 fallas. Capturas miradas: Shibuya con y sin luz, charcos, cielo, autos con escarcha y nieve, y el viento en árboles y ropa.
- `story_test a01`: 55 de 55 en 4 de 5 corridas. En la otra, hecha mientras se reimportaban recursos, el paso 6 no ofreció hablar con Akari; no se repitió ni se encontró la causa.
- **Sin comprobar**: en un teléfono (FPS); los sonidos no se escucharon; la salpicadura sobre peatones se probó por cuenta, no se vio dibujada; el mundo entero con tormenta no se llegó a dibujar acá (falta memoria en la máquina), solo el barrio.

## 30/12 (noche) · Akari: el suéter entero con nedo, top debajo, y solo Nagi para elegir (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

- **Por qué no se notaba nedo**: solo se simulaban la pollera y el ruedo; el torso y las mangas iban pegados a los huesos. Ahora se simula todo el suéter en las cinco marchas (`tools/estilo/sueter_vivo.py`) y la pollera tiene más vuelo hacia los costados, sin levantarse.
- **No tocaba el hombro ni el brazo**: el cuello flotaba a 2-4 cm de la piel. Ahora apoya en todo el contorno (1,1 cm de media) y la tela descansa sobre hombros y brazos; en la axila hace puente. Las posturas sentadas también se repasan contra el cuerpo (`despega`).
- **Top corto negro** con breteles y volado (`tools/estilo/top_akari.py`): capa propia entre el cuerpo y el suéter. El volado se mueve con nedo y el suéter choca contra el top.
- **Inercia en vivo** (`src/people/prenda.gd`, `person_ropa.gdshader`): al arrancar, frenar, girar o mover los brazos, el ruedo y cada manga se atrasan y vuelven. Solo para ropa que trae `COLOR` en la malla (por ahora `f_tejido`), y no para la multitud.
- **Creador**: solo Nagi, ella o él, con pelo y ropa a elección (pedido del dueño). Los demás siguen en la ciudad y la historia, y las partidas viejas conservan el suyo. Falta el modelo nuevo de Nagi.
- `f_tejido.bin` pasa de unos 5 a 14 MB (3988 puntos sueltos; el tope es 4095).
- Para verlo: `tests/dev/tela_viva.tscn -- carpeta akari 2 [posturas]`, con `CERCA=0.35` para el cuello.
- **Comprobado**: `check_scripts` 0 errores, `borde` 20, `caida` 13, `story_test a01` 55, `save` 7, `golpes` 9 y `action` 15: 0 fallas. `gestos_test` con Akari 35 de 36: sigue el salto de la mano en `se_inclina`, que ya estaba antes de este cambio. Creador: 40 vueltas de «Al azar» y todas las pestañas.
- **Sin comprobar**: en un teléfono (FPS y memoria). Queda un pliegue en punta junto a la axila izquierda, y al trotar algún dedo puede rozar el suéter.

## 30/12 (noche) · Akari: gestos por capas y caminata sin vaivén (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

- **Qué había**: la cara de Akari sale del VRM (offline; no hay importador de VRM en el juego) con 24 formas, casi todas con los dos lados pegados. Los huesos de pelo van con `SpringBoneSimulator3D` (`melena.gd`).
- **Formas nuevas** (`tools/estilo/gestos_extra.py`, 44 en total, solo en `cara_f_akai.glb`): cejas, sonrisa y ojos por lado, ojo grande, párpado de abajo, puchero, labios apretados y cachetes. Las otras caras usan la más parecida (`Actua.PARECIDA`).
- **`src/people/actua.gd` (`Actua`)**: coreografías; cada canal (forma de la cara, cabeza, ojos, pecho, cada hombro, peso, aire) es un resorte con su hora, velocidad y rebote. Se suma encima de `Rostro` y `Cuerpo`, que conservan su uso. Primera secuencia: `feliz_enojo` (contenta → puchero → sorpresa → mentón arriba → enojo → reposo).
- **`Rostro`**: los ánimos ya no cambian con una sola interpolación (cejas, ojos y boca salen a destiempo); el parpadeo baja rápido y sube despacio; microsacadas; parpadea al mirar lejos. Las cejas se ven por encima del flequillo (`person_anime.gdshaderinc`).
- **Vaivén al caminar**: los pies pisaban casi en una línea y los muslos se cruzaban. Ahora cada pie va por su carril (`CARRIL` en `tools/anim/marcha.gd`) y la cadera casi no se ladea.
- **Para verlo**: `tests/dev/ensayo.tscn -- carpeta feliz_enojo 2`, `tests/dev/formas.tscn` (todas las formas). El dueño pidió que no quede ninguna pantalla de esto en el menú.
- **Comprobado**: `check_scripts` 460 guiones sin errores; `gestos_test` con Ren 36 de 36, con Akari 35 de 36 (`se_inclina`: salto de la mano al llegar desde la pose anterior; suelta pasa bien). **Sin comprobar**: en un teléfono; las demás coreografías no están escritas.

## 30/12 (noche) · Akari: caminata y corrida a su medida, y pelo que no vuela al caminar

- **Marchas nuevas** (`tools/anim/marcha.gd` → `assets/people/marcha_f.res`): mezcla dos capturas reales que ya estaban en el juego (Rocketbox, MIT) hasta dar justo 1,55 / 4,3 / 6,2 m/s, respeta el orden de los momentos del ciclo de antes y ancla el pie apoyado. Antes la caminata iba acelerada 1,43 veces y el trote en cámara lenta (0,73). Pie apoyado que patina, medido en Akari: caminando 32 → 7 cm/s, corriendo 76 → 75, a fondo 143 → 44 (a 6,2 m/s).
- Por ahora **solo las usa el conjunto `f_tejido`** (`Human._propia`): la pollera se volvió a calcular con nedo sobre estas marchas (`f_tejido.bin`; `huesos_ropa.gd` las guarda con el nombre de las viejas). Con otra ropa Akari camina como antes.
- **Dura y oscilando vista de atrás** (pedido): `Separa` le abría los dos brazos 16° fijos (quedaban a unos 20-28°) para que la manga no tocara el suéter; la cadera estaba clavada en el centro; la cabeza subía y bajaba 7 cm por paso, y la captura pisaba distinto con cada lado. Ahora `marcha.gd` promedia cada momento con su espejo (`_parejo`), ya no corre la cadera de lado a lado, baja el rebote a unos 3 cm y deja a los hombros ir al revés de la cadera; `Separa` abre 11° y devuelve el antebrazo 8° (`cierra`, solo `f_tejido`). La pollera se volvió a calcular encima.
- **Pelo** (`melena.gd`): las colitas eran blandas, los topes eran del cuerpo y no del suéter ancho, y se hundían en la espalda y en la manga: asomaba un pedazo distinto en cada paso y parecía ir de lado a lado. Ahora son más firmes y pesadas y tienen topes a la medida del suéter (`TOPES_ANCHO`). Punta de lado a lado: caminando 1,5 cm, trotando 4, a fondo 5. Se mide con `tests/dev/vaiven.tscn` (también cuánto entra en la manga: 1,3 cm como mucho, en 21 de 380 cuadros caminando).
- Mirado cuadro por cuadro de costado y de atrás (`tests/dev/marcha.tscn`): la pierna no asoma por la pollera. Pruebas: guiones, caida, golpes, borde con Akari, street, a01. `action` dio 1 mal la primera vez («el chocado se corre 0,2 m») y 15 bien, 0 mal en las dos siguientes: intermitente, sin investigar.
- Se descartó 100STYLE (CC BY 4.0): grabado en 3 × 4 metros, dobla todo el tiempo y corre a 1,2 m/s.
- **Sin comprobar:** en un teléfono; corriendo todavía patina algo; las demás personas siguen con las marchas viejas; los de la multitud no llevan tela simulada.
- **Pedido para después:** viento que mueva árboles, ramas, hojas y flores juntos (en la auditoría, «Lluvia y viento a nivel de calle»), y pollera de dos capas con cinturón y colgantes.

## 30/12 (noche) · Colgarse de bordes, trepar y pasar vallas (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

- **Bordes** (`src/open/borde.gd`): saltar contra un muro, un alero o una máquina se agarra solo del borde. Colgado: palanca al costado se corre, saltar o empujar adelante sube, agacharse suelta, atrás y saltar se impulsa. Un muro de 0,7 a 1,9 m se sube directo; una valla de hasta 1,25 m con piso del otro lado se pasa apoyando una mano; agachado en el filo se descuelga.
- No hay nada marcado en el mapa: busca con rayos contra lo que choca. No se agarra de postes, ni adentro de casas y túneles, ni con paquetes, bebé o alguien de la mano. Colgado gasta aguante (menos en modo libre) y sin aguante se cae.
- **Manos** (`src/people/agarre.gd`): llegan al filo con cualquier cuerpo; se mide el alcance de cada uno. Posturas propias en `pose_trepa.gd`.
- **Caída de más de unos 4,5 m**: se desploma con física y se levanta.
- Comprobado: `tests/borde_test.tscn` (en `pruebas.yml`) 20 bien, también con akari, suzu y ren (suzu, antes del último ajuste de altura); `tests/dev/bordes_ver.tscn` en 14 bordes de Kioto (14 subidas) y 14 de Shibuya (0 trabados; 9 subidas o pasadas, antes de permitir filos angostos). Fotos en Kioto. También `caida`, `golpes`, `vallas`, `action`, `route` (75), `street_test` tacto y calle, `shibuya_test` manejo y locales0, `detalles`, `story_test` a01 y `run.sh`: 0 fallas.
- **Sin comprobar**: en teléfono; con ropa larga (yukata, vestidos); en partida de a dos el otro ve la postura pero no el ajuste de manos.
- **Cerros que tapan** (se probó y no se dejó): en 4 rutas ahorraba entre 0 y 16 % de dibujos y costaba de 0,3 a 1 ms de procesador. En los barrios sigue el de los edificios (-42 % en Shibuya).
- **Caminar y correr, fuentes vistas**: hoy se usa Universal Animation Library (CC0). Candidata: 100STYLE (CC BY 4.0, Zenodo 8127870, 1,4 GB, captura real de cien maneras de andar). LAFAN1 de Ubisoft no sirve (no permite derivados). Motion matching de Remi123 es MIT pero viene sin animaciones.

## 30/12 (noche) · Aviones y cerros, y optimización segunda tanda (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)

**Aviones que atravesaban montañas**
- Reproducido con el trazado de `main`: chitose>sendai, fukuokaap>sendai, sendai>chitose y sendai>fukuokaap se metían 30 a 44 m en un cerro junto a la pista. En esta rama ya salían por el otro lado de la pista; ahora además el trazado mira bajo las puntas de las alas y las sierras de Ciudad Neón, y deja 100 m sobre los cerros lejos de la pista.
- El avión que se ve desde tierra tocaba una ladera con el ala en Fukuoka: sube y baja más empinado (`Aeropuerto.vuelo_de_tierra`). Espera mientras el jugador despega o aterriza por esa pista.
- Prueba nueva `tests/cerros_test.tscn` (en `pruebas.yml`): 30 rutas y los 5 aeropuertos, con alas, cola, inclinación y las mallas gruesas del terreno: 130 bien, 0 mal. Reemplaza a `tests/dev/vuelos_ver`.

**Tirones** (peor cuadro en ms, sin pantalla, misma computadora; `tests/dev/viaje_medido.tscn`, y con `-- lluvia` por Shibuya)
| Tramo | Antes | Ahora |
|---|---|---|
| Despegue de Haneda | 79 | 18 |
| Crucero | 71 | 26 |
| Descenso a Chitose | 72 | 24 |
| Llegar a Haneda | 99 | 55 |

- Carteles con letras: cada uno lleva unos 2,5 ms y un aeropuerto tiene cuarenta. Se escribe uno por cuadro (`Barre.letra`), también las señales de ruta.
- Lo que queda atrás se borra de a poco (`src/core/barre.gd`), no miles de piezas juntas.
- Modelos, texturas y sombreadores de los lugares se piden antes en otro hilo (`src/core/adelanto.gd`); los campos de flores se calculan en otro hilo y aparecen una fracción de segundo después (mismas matas: 8.432 y 5.200).
- El GPS no se recalcula volando y su red se arma durante la carga.
- Memoria del viaje: de 766 MB en la ciudad a 1.149 MB de máximo al llegar a Sapporo, y vuelve a 1.040. Casi igual que antes (entre 5 y 20 MB más durante el viaje).
- **Queda**: 550 ms al embarcar y al bajar (con la pantalla en negro) y picos de 35 a 50 ms al cargar un barrio de Tokio yendo rápido.
- Pruebas, 0 fallas: `check_scripts` (448), los 8 casos de `run.sh`, `rinde`, `detalles` (132), `cultura`, `shibuya_test` viaje, via0, manejo y torres0, `viajes_test` avion, avion2, avion3, pasajes, taxi2 y tren, `pais_test` base, bocas:0:3 y lugares:0:3, `lugares_test` osaka,kioto,sapporo y `story_test` a01.
- **Sin comprobar**: nada en un teléfono; estos tiempos no incluyen la placa de video ni la compilación de sombreadores. Despegue de Sendai y hall vistos en capturas.

## 30/12 (noche) · Optimización de la auditoría, primera tanda

Medido en la computadora de pruebas, antes y después en la misma máquina. **Nada medido en un teléfono.**

- **Los edificios tapan lo que hay detrás** (`src/world/oclusores.gd`, `tools/oclusores.gd` → `assets/<barrio>/oclusores.res`, 30 lugares, 6,5 MB): muebles de calle, gente, autos y carteles detrás de una pared ya no se dibujan. En calidad Baja, seis calles de Shibuya: 2040 → 1184 dibujos; cinco de Kioto: 2024 → 1053. Las fotos con y sin son iguales salvo hojas y gente que se mueven (`tests/dev/oclusion.tscn`).
- La búsqueda de lo tapado ya estaba prendida sin ninguna pared puesta y gastaba unos 0,5 ms de procesador por cuadro para nada. Ahora se prende solo en la calle de un lugar con paredes: en ruta, Ciudad Neón, túneles e interiores queda apagada. En la calle sigue costando esos 0,4 a 0,6 ms; lo que gana es placa y menos dibujos.
- **Guiones por cuadro** (`tests/dev/cpu.tscn -- 8 13 barrio_pie`): 4,21 → 2,92 ms de promedio y el cuadro más lento de 14,9 a 8,7 ms. Se recorrían los 1352 locales, 703 viviendas y 300 peatones completos varias veces; ahora van por cuadros de 64 m. El camino del GPS no se recalcula si uno no se movió 3 m.
- **PR 16 de Astra, revisado y sumado**: menos trabajo de terreno y nubes en vuelo, y ciudades que se arman antes de llegar. Su prueba da igual en 301 posiciones; de 13846 cambios de nube quedan 782.
- **Aviso de poca memoria** (iPhone avisa; en Android se mira lo que queda libre, menos de 260 MB): guarda la partida, suelta los barrios leídos por las dudas y achica imagen y sombras hasta cerrar el juego. No cambia de nivel. La nota del Centinela se escribe aparte y se renombra, así no queda cortada.
- **De `iphone-estabilidad` y `iphone-opt3` no se sumó** bajar el iPhone 12 a Bajo y 30 FPS para todos: se ve peor y no hay medida que lo pida. Tampoco sus cambios de publicación.
- **PR 19 de Astra (Onomichi), revisado y sumado**: `bocas:17:18` 0 tapados y `calles` de 17 a 3 fallos, repetido acá. Queda un talud de piedra que arranca de golpe junto a la curva de (-9507, -4434).
- Después de hornear, despejar o correr `ejes` hay que correr `tools/oclusores.gd`: la pieza que no coincide no se usa y `tests/rinde_test.tscn` lo marca.
- **Sin comprobar**: FPS, calor y memoria en teléfono; otros estilos de mundo y calidades más altas con las paredes que tapan; el recorrido Haneda → cabina → Chitose que pide la auditoría.

## 30/12 (noche) · Golpes, caídas y colisiones con física

- **Caer con física** (`src/people/caida.gd`, Jolt): once piezas con articulaciones que chocan contra piso, paredes, autos y cosas sueltas; codos y rodillas doblan para un solo lado. Al quedar quieta, la persona se levanta desde donde quedó. Lo usan la gente de Ciudad Neón, la policía, quien juega y la multitud de los barrios. Hasta 4 a la vez y a menos de 40 m; más allá, la animación de siempre.
- **Multitud de los barrios**: antes un auto la corría para el costado y no pasaba nada. Ahora despacio le abren paso; de 20 km/h para arriba, quien está adelante sale corriendo y a quien el auto alcanza lo tira, con la misma multa y reputación que en Ciudad Neón. La persona de la placa se cambia por el mismo personaje completo mientras cae (3 a la vez, desde calidad Media) y después vuelve.
- **Menores**: los de uniforme escolar de la multitud ya no son blanco de autos, golpes ni poderes, y los chicos nunca caen.
- **Quien juega**: un auto en marcha lo tira y lo lastima; antes lo empujaba. La policía y los conductores que se bajan tampoco se atraviesan caminando.
- **Cosas de la vereda**: se suman macetas, tanukis y máquinas de cápsulas a lo que se vuelca; chocan entre sí y una explosión las hace volar.
- **Temblor de cámara** cuando a uno lo atropellan o hay una explosión cerca: ruido suave, se va solo.
- **Koinobori**: las carpas siguen mangas de tela simuladas con nedo-blender fuera del juego (`tools/estilo/carpas.py` → `assets/real/carpas.bin`, 77 KB). Antes estaban rígidas.
- **Repositorios**: Jolt y meshoptimizer (los trae Godot; los niveles de detalle ya se aplican a todo el mobiliario de calle por `Lod.of`), nedo, Mesh2Motion, MakeHuman y Handcraft quedan usados. Terrain3D, Effekseer y ozz siguen afuera por lo que dice la tabla de más abajo; Material Maker es herramienta opcional.
- **Pruebas nuevas**: `tests/caida_test.tscn` y `tests/golpes_test.tscn` (Shibuya, con auto), sumadas a `pruebas.yml`.
- **Sin comprobar**: FPS y memoria en teléfono, otros estilos de mundo, y partidas de a dos (lo que cae con física no se manda: el otro ve la animación). El primer golpe de cada ropa carga ese personaje (5 a 25 ms en esta máquina).

## 30/12 (noche) · Akari nueva en la historia, manos de tres falanges, llanto y ropa que se cambia

- **Manos**: el modelo de Akari tiene las tres falanges de cada dedo (52 huesos) y `src/people/dedos.gd` las cierra una por una según lo que hace el cuerpo, con la muñeca suelta. Las manos ya no se meten en las polleras anchas (`separa.gd`).
- **Animaciones nuevas** (46, Mesh2Motion, CC0): llorar en el piso, arrodillarse, temblar, estar agotada, discutir, escuchar, rezar, bailar, caminar herida o contenta. `assets/people/expresiones_*`; se rehacen con `tools/anim/universal.gd` y el argumento `expresiones`.
- **La tela se apoya al sentarse**: el suéter y la pollera traen 38 posturas (sentada, de rodillas, en el piso, manejando).
- **Akari en la historia**: `cast.akari` usa su modelo. No se tocó ningún diálogo con voz. En la crónica «La lista nueva» el relato dice «vestido blanco», así que ahí lleva el vestido claro (`viste` en `story.json`).
- **Cambio de ropa**: `a_cara` le pone la cabeza propia a cualquier conjunto (`src/people/cabeza.gd`), con el cuerpo en el tono de su piel. Se elige en el teléfono, Historia, «Ropa de Akari»; se guarda en `story.ropa` y las partidas viejas siguen igual.
- **Cuello**: con la cabeza cambiada, el cuello y el escote toman el tono parejo de su piel solo donde hay piel (`empareja` en `person_anime.gdshaderinc`); la remera pintada queda. En la campera sobra una chapita del collar pintado.
- `story_test a30` pasa entero. BOOTH: 12 prendas CC0 elegidas, sin bajar (piden iniciar sesión).
- **Yukata**: de la rodilla para abajo la tela sigue a cada pantorrilla; antes, arrodillada, quedaba como un tubo con el pie afuera. Los GLB se corrigieron en el lugar y `build_vroid.py` quedó con la misma cuenta.
- Actuación nueva: a30 (cae de rodillas; el plano se abre porque de cerca se veía solo la nuca; vista en el juego) y a32 (tiembla; vista solo en estudio).
- Comprobado: `check_scripts` 437 guiones y 176 sombreadores sin error, `estilo` 88/0, `save` 7/0; vistos seis conjuntos parados, caminando y de rodillas, y el cuello de cerca en tres.
- **Sin comprobar**: FPS en teléfono, pelea y bici con la ropa nueva, los otros conjuntos de cerca, animaciones nuevas en varones y los otros estilos de mundo.

## 30/12 (noche) · Akari con el modelo propio del dueño y manos vivas (sin conectar a la historia)

- **Modelo:** el VRM del dueño entero (cuerpo, cara con sus gestos y pelo con sus colores): `tools/build_vroid.py` → `f_akai`, `cara_f_akai`; `tools/estilo/akari_vrm.py` → `pelo_akai`. El VRM original no se guarda acá. La marca `propio` en el `.json` evita que el juego le tiña piel, ojos y pelo. Cambios mínimos: cuello menos naranja, calza negra hasta medio muslo y medias sin logo.
- **Ropa** (`f_tejido`, rehecha): suéter acanalado con ruedo en diagonal, hombro caído y un conejo remendado dibujado a mano, y pollera cruzada a cuadros con moño y cintas. Diseño propio; reemplaza al suéter del gato y la pollera roja.
- **Tela:** nedo, cinco marchas: 0 puntos de la pollera y el ruedo dentro del cuerpo.
- **Manos** (`src/people/dedos.gd`, datos de Handcraft, MIT, con `tools/estilo/manos.py`): con las manos libres los dedos se mueven solos. Vale para todas las personas de estilo animé que no son de relleno. Con objetos, armas, volante u otras animaciones no actúa. Hay 14 gestos; se piden con `gesto` («Two», «Point», «Circle»…).
- Comprobado: capturas y video quieta, caminando, trotando, corriendo, saludando y con gestos; `run.sh estilo` 88/0, `save` 7/0, `check_scripts` sin errores, variantes al día.
- **Falta:** sentada, manejando, peleando, las manos en los otros personajes de cerca, poses con las manos (cintura, V arriba) y FPS en el teléfono.

## 30/12 (noche) · Akari: suéter tejido, cara nueva y tela con nedo (sin conectar a la historia)

- **Conjunto `f_tejido`** (geometría y dibujos propios): suéter grande acanalado que Blender deja caer sobre el cuerpo (`tools/estilo/sueter_akari.py`) y pollera tableada (`tejido_akari.py`). Lo que tapa el suéter se saca del cuerpo.
- **Tela:** nedo simula una funda lisa y la pollera y el borde del suéter copian ese movimiento, así no se cruzan entre sí. Después se limita el estiramiento y se corrige el choque: 1 punto de 86.520 queda dentro del cuerpo, sumando las cinco marchas. `ropa.py` puede calcular una marcha por núcleo con `JUNTAS=1` (sin probar).
- **Cara** (`akari_cara.py` → `f_akari_piel.png`): piel pareja, rubor, pestañas negras, iris con profundidad, lunar y escote limpio. Gestos nuevos en `rostro.gd`: traviesa, altiva, tierna, puchero y carcajada, con inclinación de cabeza.
- **Pelo:** mechones anchos, flequillo en bloques con cadenas propias y brillo pintado (`laca`).
- Comprobado: video caminando, trotando, corriendo, saludando y con gestos; `run.sh estilo` 88/0, `save` 7/0, `check_scripts` sin errores, variantes al día.
- **Falta:** sentada, manejando, peleando y FPS en el teléfono. La cara y el pelo se van a reemplazar por los del VRM que mande el dueño.

## 30/12 (noche) · Akari por partes: pelo, cuerpo y pollera (sin conectar a la historia)

- **Pelo** (`tools/estilo/pelo_akari.py`, con Blender): mechones separados según el dibujo del dueño, 7.446 triángulos de cerca y 2.460 de lejos. Rebota con nueve cadenas de huesos (`src/people/melena.gd`); a más de 18 m no se simula y la multitud lo lleva rígido.
- **Cuerpo** (`tools/estilo/cuerpo_akari.py` → `ropa/f_silueta`): `f_marina` con hombros, cintura, cadera, muslos y gemelos. Mismos huesos y animaciones. `src/people/separa.gd` abre los brazos cuando cuelgan para que las manos no se hundan en la pierna.
- **Pollera** tableada de geometría propia (22 tablas), escocés propio y dos cinturones; la campera se corrió para quedar por fuera. Hebilla en X y gargantilla.
- Comprobado: capturas quieta, caminando y trotando; `run.sh estilo` y `check_scripts`.
- **Mal todavía:** trotando el muslo sale por delante de la pollera (falta calcular la tela con nedo) y algunas puntas del pelo se hunden en la espalda. Campera y remera siguen siendo las viejas repintadas. Sin mirar: sentada, manejando, peleas, y los FPS en teléfono.
- Referencias del dueño: solo se tomaron ideas y proporciones; no entró ningún modelo ajeno.

## 30/12 (noche) · Akari original con campera negra y roja (en pausa)

- El dueño descartó `f_akari` (el brazo se hundía al correr). En su lugar: cuerpo `f_marina` del juego con textura propia `f_marina_akari.png` (`tools/estilo/akari_tela.py`), que se usa con `"a_tex": "f_marina_akari"`. Accesorio nuevo `hebilla` (X roja del pelo).
- **No está conectada a la historia.** Visto en capturas: quieta, caminando y corriendo, con los brazos bien.
- **Falta:** mancha violeta en el hombro (relleno de la estrellita), la gargantilla no se ve, ver la hebilla dibujada (se corrigió el orden del código y no se volvió a mirar) y recién ahí pasarla a `story.json`.

## 30/12 (noche) · prototipo de Akari con el modelo del dueño

- El dueño descartó el vestido blanco (`f_elfa`), el pelo rubio y el pelo de su propio modelo. Quiere a Akari como en su dibujo, de estilo animé detallado. `f_elfa` queda como prototipo sin usar.
- `tools/estilo/ropa_propia.py` arma `f_akari`: cuerpo y ropa de `assets/heroes/akari.glb`, sin su pelo ni su cabeza, con la cabeza del juego (parpadea y tiene gestos) y un pelo largo del juego. Rehace el escote y la espalda de la campera, que el modelo no tenía, y suma gargantilla, hebilla en X y lunar.
- **No está conectado**: no aparece en la tienda ni en la historia. Se agregó un color de ojos al final de `Look.EYES`, que sí sale en el creador.
- Comprobado con capturas: quieta y caminando. **Mal:** al correr, la espalda de la campera se estira hacia el brazo, porque las mangas vienen soldadas al cuerpo. **Sin hacer:** tela de nedo en esta ropa, flequillo como el del dibujo. **Sin comprobar:** peleas, moto, teléfono.
- Lo que lo arregla de raíz: el modelo por partes (cuerpo con top y pollera, campera sola, pelo solo).

## 30/12 (tarde) · ropa con modelo propio y tela de nedo (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
Visto en capturas de computadora, en estilo animé. **Nada medido en un teléfono.**
- **Ocho conjuntos nuevos** en la tienda (cuatro de mujer, cuatro de hombre), con prendas de la comunidad de MakeHuman (`tools/estilo/ropa.py`, créditos en `LICENCIAS.md`). Se ven solo en estilo animé.
- **Tela suelta calculada con nedo-blender** en los cuatro de mujer: quieta, paseando, caminando, trotando y corriendo. Se calcula fuera del juego y se guarda en `assets/anime/ropa/*.bin`; nedo (GPL-3) no está en el repositorio. La usan `prenda.gd` y `person_ropa.gdshader`. Sentada, manejando o peleando la tela va pegada al cuerpo.
- **Que la pierna no atraviese la tela**: `asienta` repasa cada cuadro. Medido como la parte de la pierna que asoma, en el peor cuadro: corriendo con el vestido de verano bajó de 26 % a menos de 3 %; en los otros queda entre 0 y 8 %, y casi todo lo tapa el sombreador. La simulación de ese vestido corriendo se había disparado: esa marcha va pegada al cuerpo.
- **Prototipo, NO está en la tienda**: `f_elfa`, vestido blanco del corazón que pidió el dueño para Akari (`tools/estilo/ropa_akari.py`). Escote cerrado y pollera más larga que en el original. Espera su visto bueno. Es de una sola pieza ajustada: no lleva nedo.
- El modelo nuevo de Akari (`assets/heroes/akari.*`) sigue sin conectar. Se probó ponerle ese vestido y no quedó bien: el pelo viene pegado a la campera y al separarlo se rompe. Haría falta el modelo con pelo, cuerpo y ropa por separado.
- Pruebas, 0 fallas: `check_scripts` (433), los 8 casos de `run.sh`, `suite estilo` (76; nadie la corría, ahora está en `run.sh`) y `story_test a01` (55).
- **Sin comprobar**: rendimiento y memoria en teléfono, estos conjuntos en todas las poses (peleas, bailes, duchas) y sobre moto, y que los conjuntos animé anteriores no se atraviesen.

## 31/12 (mañana) · gráficos de cerca, clima que se nota y hotel (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
Visto en capturas de computadora, salvo lo que se aclara. **Nada medido en un teléfono y ningún sonido escuchado.**
- **Cerezos, arces y sauces nuevos** (`tools/estilo/fractal.gd`, `sauce.py`): eran planchas aplastadas y cintas de un solo verde. Reemplazan a los de `arboles.scn` con el mismo nombre; los lejanos se volvieron a hornear. Solo en «Mundo real» y mixto; el estilo pintado sigue igual.
- **Agua**: canales y ríos de barrio con rizos finos y fondo que se adivina (parte `k == 12` de `shib_ground.gdshaderinc`); el mar ya no tiene manchas marrones y con temporal se levanta y rompe en espuma (`water.gdshader`).
- **Césped de verdad en los barrios** (`hierba.gd`, datos en `assets/<barrio>/pasto.bin`, 17 MB en total, hechos con `tools/shibuya/pasto.gd`). **Si se cambian las mallas del suelo hay que volver a correr esa herramienta.** Desde calidad Media.
- **Calle mojada** con reflejos de carteles y luces; sombra de apoyo bajo la gente; paraguas que se dan vuelta, canaletas que desbordan y nieve que se desliza de los techos (`reflejo_piso.gd`, `aleros.gd`). La nieve de los techos no se llegó a ver cayendo.
- **Faros**: haz largo y otro ancho y suave, visibles en lluvia, niebla y nieve (`haces.gd`). **Fondo desenfocado** en los planos cortos de la historia desde Alto: visto en una escena de prueba; dentro de un capítulo solo se corrió la prueba, porque dibujar el mundo entero en Alto se queda sin memoria en esta máquina (también sin este cambio).
- **Cosas que se vuelcan**: bolsas, bicis, bonsáis y figuras se caen al chocarlas y vuelven a su lugar al alejarse (`volcables.gd`). Comprobado con prueba, no visto. La ropa se empapa y gotea bajo techo: igual.
- **Subir al auto**: rodea el coche, abre y se sienta. **Teléfono**: Hoteles (reserva por fecha, noches y cuarto) y Clima con radar; el pronóstico, las noticias y la lluvia real ahora coinciden.
- **Errores corregidos**: el tren cobraba dos veces con un doble toque; el teléfono decía «Otoño» en marzo (las estaciones estaban al revés, también en cinco mensajes de la red); vuelos que cruzaban cerros al despegar.
- **De Astra, revisado y sumado** (PR 18): tramo 653 y accesos de Akihabara.
- Pruebas, 0 fallas: `check_scripts` (429), `detalles_test` (130), `run.sh` (los 8 casos), `pais_test` base y bocas:0:3, `shibuya_test` via0, manejo y viaje, `viajes_test` avion, avion2, avion3, tren y tren2, `story_test` a01.
- **Sin comprobar**: rendimiento y memoria en teléfono, sonidos, estos cambios de noche en todos los barrios, los capítulos de la historia salvo a01.

## 31/12 (madrugada) · detalles de la auditoría, segunda tanda (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
Visto en capturas de computadora, salvo lo que se aclara. **Nada medido en un teléfono y ningún sonido escuchado: están generados y se comprobó que cargan.**
- **Volante a la derecha** en los 38 autos con cabina propia (`tools/volante_derecha.py` espeja cabina, conductor y puerta). Los importados con interior propio siguen a la izquierda.
- **Espejo interior de verdad** en Ultra con «espejos» prendido; en las demás calidades sigue siendo un vidrio. Omamori colgado que se hamaca, faros que acompañan la curva.
- **Huellas de zapatos y ruedas** en nieve, arena y tierra, y pisadas mojadas al entrar a un interior (`huellas.gd`, `huella.gdshader`; escena `tests/dev/huellas_ver.tscn`).
- Rueda en charco: cortina de agua a los costados y, arriba de 75 km/h, el auto patina un instante. Piedritas en caminos sueltos. No se vieron en captura.
- A pie ya no se atraviesa a los peatones de la ciudad y los barrios de calle (los del gentío dibujado por la placa ya se corrían solos).
- **Sonido**: cigarras, higurashi, grillos, ranas, uguisu y milano según estación, hora y lugar; lluvia sobre la chapa del auto; desde adentro lo de afuera llega apagado (`campo_sonoro.gd`, `tools/gen_audio_campo.py`, todo sintetizado acá).
- Niebla en los valles al amanecer y después de llover. Ajuste «Menos destellos» para relámpagos y golpes.
- **Avión**: antes de pagar se elige salida (seis por día, la venta cierra 30 minutos antes) y asiento en un plano; el asiento elegido es el que se ocupa y el reloj avanza hasta la salida. Si el vuelo se fue, se sale en el siguiente sin pagar de nuevo.
- Árboles lejanos con nieve: se veían a cuadritos (grano cuadrado en `arbol_lejos.gdshader`), ahora con ruido suave.
- Pruebas: `check_scripts` (422, 0 errores), los 8 casos de `run.sh`, `pais_test` base y lugares:0:3, `shibuya_test` manejo y viaje, `viajes_test` pasajes, avion y avion2, y la nueva `detalles_test` (71): 0 fallas.

## 30/12 (noche) · edificios, interior de los autos y cielo (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
Visto en capturas de computadora, estilo realista. **Nada medido en un teléfono.**
- **Edificios del campo y los suburbios**: eran cajas con ventanas pintadas. De cerca ahora son 12 modelos con balcones, ventanas hundidas con cuarto y cortinas, aires, tanques y locales (`edificios.gd`, `edificio.gdshader`), con su terreno: muros, cercos vivos, cocheras y máquinas. Lejos sigue la caja, con las mismas ventanas para que no se note el cambio.
- **Autos**: se veía a través del piso y de la carrocería; los asientos y paneles de adentro asomaban en 34 modelos (`tools/ajustar_cabinas.py` los mete); el faro trasero era un mosaico; el óxido salía en autos sanos.
- **Cámara interior** nueva para los 38 autos sin interior propio (`puesto.gd`): tablero con agujas que marcan, volante que gira, espejos, techo, capó con la forma y el color del auto, gotas en el parabrisas y escobillas que las barren. El espejo refleja el cielo, no el tránsito.
- La cámara de atrás ya no se mete en paredes ni en el terreno.
- **Cielo**: sol más chico y con resplandor, la luna nueva ya no lo tapa, noche de ciudad menos violeta, relámpagos con rayo que alumbran los edificios, el ojo tarda en acostumbrarse al salir de un interior o un túnel.
- Árboles lejanos con nieve en los lugares nevados.
- Pruebas: `check_scripts`, los 8 casos de `run.sh`, `pais_test` base, gps y lugares:0:3, `shibuya_test` via0, manejo y viaje: 0 fallas (corridas antes de los relámpagos y la nieve de los árboles).

## 30/12 · gráficos, seis repositorios y rutas (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
Visto en capturas de computadora (Vulkan por software, renderizador Mobile). **Nada medido en un teléfono**: ni FPS, ni memoria, ni calor.

**Las 11 técnicas pedidas**
| Técnica | Dónde está | Desde qué calidad |
|---|---|---|
| Desplazamiento | relieve por paralaje en roca y ladera (`roca.gdshaderinc`, `pais.gdshader`), acantilados con malla deformada (`acantilado.gd`) | Alto (malla: siempre) |
| Árboles fractales | `tools/estilo/fractal.gd` → `assets/real/fractal.scn`: cerezo, zelkova y dos pelados de invierno, solo con árboles realistas | todas |
| Recorte alfa | hojas de los árboles fractales, pasto (`hierba.gdshader`), hojarasca | Medio |
| Texturas procedurales | roca, musgo, estratos, gotas, hojas y alas: salen de cuentas, sin imagen | todas |
| Sombras suaves (PCSS) | tamaño angular del sol en Godot, más ancho con nubes (`world_sky.gd`); no en el estilo pintado | Alto |
| Oclusión (GTAO) | `gtao.gdshader` + `oclusion.gd`, media resolución; solo estilo realista | Ultra (se apaga en Ajustes) |
| Reflexión planar | `reflejo_agua.gd`: una segunda cámara sobre lagos y mar; solo estilo realista | Ultra |
| Mapa de flujo | `arroyo.gdshader`, `cascada.gdshader`: el agua sigue el cauce y rodea las piedras | todas |
| Partículas | lluvia que choca, rocío de cascadas, polen, hojas, luciérnagas, vaho, granizo | Medio |
| Luz volumétrica | haces entre los árboles (`haz.gdshader`): planos con ruido, no niebla volumétrica (Mobile no la tiene) | Medio |
| Emisión + bloom | faroles, luces de avión, luciérnagas; el bloom ya existía | según Ajustes |

**De la auditoría, hecho ahora**
- Gotas en cables, en aleros de templos y en copas de árboles: se juntan, resbalan, caen y dejan una onda; siguen un rato después de escampar (`cables.gd`, `gota.gdshader`).
- Cables que se mecen con el viento sin soltarse del poste; gorriones posados que se mueven con el cable y se vuelan si uno se acerca (`bichos.gd`).
- Mariposas, polillas en los faroles, pasto que cede al paso de personas y autos, rocío al amanecer, sombras de nubes, arcoíris, hora azul.
- Hojarasca al pie de los árboles según la estación: las ruedas y los pies la corren (`hojarasca.gd`). Solo en los barrios.
- Aliento y escape con frío, vapor del asfalto cuando empieza a llover, granizo que rebota en tormentas de primavera (`vaho.gd`).
- Pétalos u hojas en los arroyos según la estación; tamaño de gota según la lluvia; luces de navegación en los aviones; ropa tendida que se guarda cuando llueve.

**Errores arreglados**
- **La lluvia atravesaba techos**: las gotas no chocaban con nada. Ahora la placa arma un mapa de alturas de 44 m alrededor de la cámara y cada gota muere en lo primero que toca. Visto bajo la galería del templo de Tokio. En OpenGL (Compatibilidad) queda como antes.
- **Bloques en la ruta de Haneda**: eran pilares del tren elevado, puestos sobre el carril por medir mal la altura del suelo (`rail_line.gd`). También salen postes y casas que habían quedado sobre rutas en los bordes de los barrios: `tools/shibuya/despejar.gd` guarda las piezas corregidas en `assets/<barrio>/despejado.res` sin tocar `mallas.res`. Lo que tiene interior o mide más de 30 m queda: ver la lista que imprime la herramienta.
- **Cables casi invisibles con Vulkan y Metal** (error viejo): el ancho mínimo daba negativo y salían al 25 % de opacidad.

**Los seis repositorios de la auditoría** (probados en una carpeta aparte; no se sumó ninguna dependencia)
| Repositorio | Versión · licencia | Prueba | Decisión |
|---|---|---|---|
| Jolt Physics | 5.7.0-dev · MIT | 400 cajas, 5 s: 1,68 ms por paso, ninguna hundida; bala a 300 m/s no atraviesa el piso | **Ya se usa**: viene dentro de Godot y es el motor activo |
| meshoptimizer | 1.3 · MIT | niveles de detalle de los 8 árboles fractales: de 3144 a 962, 278, 88 y 34 triángulos | **Se usa** el que trae Godot (`ImporterMesh.generate_lods`) |
| Terrain3D | 1.1.0 · MIT | 1024 m: 39 ms, +21,8 MB, 83 llamadas | No: repite el terreno propio y el primer `--import` sin pantalla aborta (rompería las compilaciones) |
| Effekseer | 1.80 / 1.80.7 para Godot 4 · MIT | sin binarios de Linux: no se pudo correr | No: habría que compilarlo por plataforma. Se usan partículas de Godot |
| Material Maker | 1.8 · MIT | el binario oficial se cierra acá; desde el código exporta con Godot 4.7.2 si se saca `addons/godotsteam` | Herramienta opcional. Los materiales nuevos son sombreadores, que no pesan en la descarga |
| ozz-animation | 0.17.0 · MIT | sus 190 pruebas pasan; 60 huesos: 0,87 µs contra 11,8 µs de Godot | No: con 30 personajes ahorra unos 0,3 ms, la multitud ya se anima en la placa y pediría una extensión por plataforma |

**nedo-blender** (GPL-3.0): se usó afuera del juego para simular la tela de los noren (`tools/estilo/tela.py` → `assets/real/tela.bin`). Su código no está en este repositorio.

**Cómo se comprobó**
Capturas de cerca (de arriba y desde la calle) en Shibuya, Akihabara y Tokio, estilo realista. Pruebas del 30/12: `check_scripts` 0 errores; `shibuya_test` via0 12/0, viaje 47/0, manejo 7/0; `pais_test` base, gps y despejadas:haneda 0 mal; `viajes_test taxi` 0 mal; `street_test` 7/0; `variantes.py --ver` al día.

**Calles y rutas** (sigue Astra: ver [ASTRA_CALLES.md](ASTRA_CALLES.md))
- 13 calles que terminaban cortadas en el borde de un barrio ahora siguen hasta una ruta (`tools/pais/enganchar.gd`). Llegan niveladas al cruce.
- Líneas en zigzag y sobre el pasto: el eje de la avenida y su cantero estaban trazados por separado. `tools/shibuya/ejes.gd` los junta y repinta (`rayas.res`) en Shibuya, Akihabara y Tokio.
- Suelo y asfalto del campo se funden con los del barrio; los canteros terminan en punta.
- Ruta 246, salida este de Shibuya: la autopista elevada era un bloque macizo sobre la calzada. Ahora es un tablero con pilares (`despejar.gd`, `VIADUCTOS`).
- Los autos esperan si la entrada al barrio está ocupada, en vez de encimarse.

**Falla o no se comprobó**
- `pais_test bocas:0:3`: 1 mal, la esquina de Akihabara `e_nn`. En otros lugares hay fallas: paredes en Osaka, Fukuoka y Arashiyama, objetos en calles angostas y cuestas que la prueba toma por obstáculos.
- `lugares_test` entero no terminó en 15 minutos: falta correrlo por partes. Estilos anime y mixto sin mirar después de estos cambios.
- Los empalmes no están en la imagen del mapa.

**Habilidades sumadas**: cinco de godot-claude-skills en `.claude/skills`; `godot-live-edit` y `godot-interactive` necesitan el complemento godot-mcp en el editor.

## 29/12 · cuatro arreglos de la auditoría (rama `claude/amazing-feynman-vlqsjo`, SIN publicar)
- **Hilo de la apertura y del final** (`apertura.gd`, `final.gd`, `cuerpo.gd`): salía del centro del hueso y corría por dentro de la manga, así que asomaba a mitad del antebrazo. Ahora nace en la pulsera, y al cambiar de plano la pose no llega atrasada (`Cuerpo.corte`). `apertura_test`: 10 personajes, 0 mal; mirado en capturas.
- **Pasajes de avión** (`air_ride.gd`, `pages_city.gd`): el pasaje se guarda en la partida (`Life.s.vuelo`) y no vence hasta usarlo; cambiar de destino cobra o devuelve solo la diferencia. `viajes_test -- pasajes` (nueva) y `-- avion`: 0 mal.
- **a09, Akari y Sayo encimadas** (`escena.gd`, `_junto_a`): quien entrega algo busca un lugar libre al lado del otro. 0 mal en a09 (4 veces) y en a01, a02, a03, a04, a06, a08, a10, a11, a22, a23, a27, a28, a30, c01 y c09.
- **Lluvia bajo techo** (`audio_manager.gd`): el volumen cambia sin cortar el sonido. `musica_test`: 0 mal. Esa prueba va SIN `--fixed-fps`, porque mide el reloj del audio.
- **Sin comprobar**: nada en un teléfono; las pruebas `avion2` y `avion3`; el resto de los episodios; las 10 pasadas de a09 que pide la auditoría.
- **Visto y sin tocar**: `train_ride.gd` puede cobrar dos veces el boleto de tren de la misma forma.
- **Akari nueva** (`assets/heroes/akari.*`, modelo del dueño, `tools/build_hero.py akari`): prototipo SIN conectar al juego. Tiene el esqueleto, pero no la cara (gestos, labios, parpadeo) ni la física de pelo y ropa. Antes de cambiarla hay que resolver eso: `menu_stage.gd` usa `Rostro.en(akari)` sin comprobar que exista, y se caería.

## 2.1.6 · integración de Astra
Ver [relevo para Claude](RELEVO_CLAUDE.md) y las mediciones al final de este archivo. Versión de actualización para la base 22. Mapa y Veneno llegan como estaban en version-2. Se corrieron pruebas del mapa, sin inspección visual del minimapa ni del Veneno en partida. Los resultados de instalación y publicación se consultan en Actions.

## Pausa del 26/12 (límite semanal)
- **Mapa sin contorno** (en `version-2`, SIN publicar): `tools/pais/mapa.py` funde ciudades, campo y mar; revisado con capturas del mapa grande, faltan el minimapa, Ciudad Neón de cerca y correr las pruebas. Después: publicar.
- **Fachadas nítidas** (rama `fachadas-nitidas`, SIN probar; la sigue Astra, tarea 3 de `AGENTS.md`): en el estilo realista la foto aérea se pegaba en la pared y salía borrosa; ahora da sólo el color y las ventanas se dibujan. Idea de https://github.com/jeantimex/tokyo (MIT, Yong Su; si se publica, sumarlo a LICENCIAS.md). Ver con `tests/dev/shib.tscn`.
- De ese repositorio también sirven: vereda y calzada separadas con OpenStreetMap, líneas de calle medidas desde el cordón, luces de cuartos más suaves de noche y fotos reales de techos. Lo decorativo nuestro se queda.
- **Veneno** (en `version-2`, SIN publicar): las cubiertas habían quedado con picos al reducir el modelo; `tools/car_specs/cubiertas.py` las rehace redondas, y el conductor sube 11 cm (solo asomaba el pelo). Visto en el banco `tests/dev` y en el tráiler; falta correr las pruebas.
- Cierre en Android: falta el dato del teléfono (Ajustes → Mundo → «Último cierre inesperado»).

## 2.1.5 (26/12) — cierres en Android
- **Pedido**: "En Android a mi novia le saca del juego en la última versión" (2.1.3 o 2.1.4; falta el modelo del teléfono y en qué momento). **La causa no está confirmada**: no hay registro del teléfono.
- Android arranca con el mundo pintado salvo que se elija otro en Ajustes (`mundo_elegido`); árboles reales livianos (`Models.arbol_liviano`).
- `src/core/centinela.gd`: detecta que el sistema cerró el juego de golpe, arranca más liviano (1 caída: un nivel menos; 2: mundo pintado y Bajo) y deja un informe en Ajustes > Mundo > "Último cierre inesperado". Pedir ese texto.
- Cuelgue reproducido en la computadora: `Estilo.poner` con el mundo abierto (reescribe sombreadores mientras otros hilos los compilan). Ajustes ahora guarda el estilo y se aplica al reabrir.
- Esperas de hilos en `pais_mundo`, `outskirts`, `tele`, `street_screens` pasadas a `Warm.esperar` / `Warm.esperar_grupo`.

## 2.1.4 (26/12) — la 2.1.3 se trababa al arrancar en la casa (sombreadores cargados por primera vez en un hilo); usar `Warm.esperar`

Estilo de fábrica: «Mundo real» (elegido por quien juega el 26/12): `Estilo.mundo = false`, `Estilo.arboles = true`, gente animé. En Ajustes siguen Animé
y Realista. Árboles de `tools/arboles_real.py`; los de lejos son láminas (`tools/estilo/lejos.gd -- real`). En Saiko bajó de 6-9 millones de triángulos
a 0,3. Cuadros por segundo en iPhone y Android: sin medir. 

Para seguir con los gráficos (pedido: que se vean aún mejores, más Japón real):
- Luz y sombras de día del mundo real: `src/world/world_sky.gd` (rama `else` de `if Estilo.mundo`). `mundo_real` es un parámetro global de sombreado que
  crea `Estilo` si la app instalada no lo trae; la apertura, el final y el menú lo apagan mientras están en pantalla (`Estilo.pintada`).
- `shaders/pueblo.gdshader` (`real_`): revoque, ladrillo, teja y madera con la foto de `interior_c.webp`. Las machiya de Kioto, las enredaderas y las
  máquinas expendedoras siguen planas: es lo primero que falta. Después: plantas de vereda, rocas y agua.
- Ver antes y después: `tests/dev/pais.tscn` (sitios del país), `tests/dev/shib.tscn` (barrios), `tests/dev/mapa_ver.tscn` (iconos del mapa).
- Historia a01, paso 7: en 2 de 10 frases la cámara deja a Kiku fuera de cuadro (`_plano` en `src/open/escena.gd`; se ve con `tests/story_test.tscn -- a01`).
- La chica del final de a31 lleva un pulóver crema que al atardecer se confunde con la piel: conviene darle otro color.
- Falta de las fotos: canal de Kamakura con muros de piedra y puente arqueado. Falta medir FPS del mundo real en iPhone 12 y Android.
- Calles copiadas de la realidad: PLATEAU nivel 3 tiene fachadas con foto en Nakamise (Asakusa) y partes de Kioto; está sin empezar.

Lugares nuevos sueltos por el país, a partir de fotos que pasó quien juega: Saiko (aldea de paja con el Fuji), Matsumoto, Hirosaki, el cruce del
Enoden en Kamakura, la escalera de Ōyama, Kumanoimasu, la cascada de Nachi y el puente rojo de Sado. `pais_test sitios:0:99`: 93 bien, 0 mal.
Falta el canal de Kamakura con el mar al fondo.

Monte Fuji: sale de las alturas oficiales de Japón (GSI, `tools/pais/fuji.py`), en escala reducida.

Los 30 lugares: plantas, macetas, bicis, medidores, máquinas y espejos en las veredas (`tools/shibuya/barrio.py`), carteles sin pared
(`miradas.py`), huecos entre pisos (`malla.py`) y farolas, postes y cables que atravesaban puentes, aleros y autopistas (`techos.py`). Fachadas dibujadas a la resolución de la pantalla.
Quedan candidatos a cartel sin edificio detrás, sobre todo en Shibuya y Akihabara (muchos son carteles finos de canto): sin revisar uno por uno.

Bugs: reiniciar el auto varias veces ya no lo hace volar (`tests/dev/dado.tscn`, Yotsuya y Shibuya), rematar a quien está en el piso y policía con el
arma en la mano (`action_test bajas`: 24 bien), caminadora al derecho, gente del aeropuerto que cruzaba columnas.

Mapa: escuelas, academias, comisarías y hospitales tienen prioridad sobre los cafés; santuarios, templos, miradores, puentes y parques con ícono;
cada sitio del país con el suyo; filtros «Escuelas», «Para visitar» y «Comisarías». Hay escuela en 5 lugares y academia en 9: el resto todavía no tiene.

Estilo realista (en prueba, no es el que viene puesto): el modo «realista» de Ajustes tenía las fachadas rotas por un error de compilación, ya corregido.
Estrena luz, y árboles con hojas de fotos (`tools/arboles_real.py`, `shaders/arbol_real.gdshader`). `ESTILO=mixto` (mundo realista, gente animé) y `ESTILO=medio`
(animé con árboles reales) solo existen en las capturas de desarrollo. Los árboles lejanos realistas pesan demasiado para un celular: hay que hornearlos
como los del estilo animé antes de ofrecerlo. FPS sin medir.

## 2.1.1 y 2.1.2 (26/12)

La 2.1.2 es la 2.1.1 con los carteles de 13 pueblos otra vez en la textura liviana: al rehacer los lugares `tools/shibuya/importar.py` los había puesto en la pesada (291 MB más de descarga). Ahora respeta la que ya tienen.

Calles y suelo: se rehicieron los 30 lugares y el país. Cada calle que sale de una ciudad sigue en la ruta con su ancho, sus líneas y su
vereda, y el suelo ya no se abre donde la calle y la vereda están a distinta altura. En Shirakawa la calle del medio de la aldea es peatonal.
Locales, casas y departamentos conservan cantidad y orden, así que las partidas guardadas siguen valiendo.

Al revisar las salidas en el juego aparecieron dos fallas propias, ya corregidas: en el borde de cada lugar el terreno del país tomaba la
altura de otro lado y se levantaba como una rampa (`tests/dev/bordes_pais.tscn` mide los 30 bordes: quedan 12 desniveles sueltos, ninguno de más
de 3,2 m), y la calzada con el estilo animé seguía con el dibujo anterior (faltaba correr `tools/estilo/variantes.py`).

Puestos de comida: el mapa marca 284. En 27 lugares se midió que ninguno quedara dentro de un edificio (169 puestos), y se vieron en el
juego los de Yotsuya y Tokio. No se pudo reproducir el puesto que falta.

Mapa: se arrastra por todo Japón y las rutas van en una sola malla (de unas 15.000 llamadas de dibujo a unas 30).

Salto: la pose cambia durante todo el vuelo, la caída cede con las rodillas y, corriendo, empalma con el paso que toca
(`src/people/pose_move.gd`, `tests/dev/salto.tscn` lo muestra cuadro por cuadro). El salto sube lo mismo que antes y dura 0,62 s en vez de 0,74 s.

Apertura: de poco más de un minuto a casi dos, con planos nuevos (se puede saltear).

Final: al completar el último episodio se ve una escena final (`src/ui/final.gd`), espejo de la apertura: el muelle con la luna blanca, las
fotos que sacó quien juega borrándose una por una mientras se apagan los faroles, y los dos en la escalera con el hilo entre las manos. Usa
grabaciones de la propia historia. Después, los créditos con el reparto, las fotos que vuelven y todas las atribuciones (dedo apoyado = más
rápido; Saltear pasa primero a los créditos). Dura unos 3 minutos y 50 segundos en total. Se repite desde el teléfono, en Historia. De a dos no
corta la partida: queda en el teléfono.

Letra: los puntos suspensivos de Shippori Mincho van en el renglón (`tools/ui/puntos.py`). Quien se sienta en un almohadón ya no queda hundido.

Historia: la cena de Kiku pasó a un patio entre casas de Suga, con mesa, bancos y platos.

## 2.1 (26/12)

Nuevo: cinemática de apertura, aeropuertos con vuelos que se ven desde el asiento, el pasillo y la ventanilla, 11 crónicas con voz
japonesa, festival de verano, libreta y fichas que guían las misiones, rutas del país y Ciudad Neón con el dibujo animé, calles de
borde empalmadas con la ruta, nieve que cae en los lugares fríos, botes de cisne en los lagos de Suwa y Fukuoka y globos de día en Suwa
y Fuji, veleros y gaviotas en las costas, y estacionamientos por hora (con autos que se pueden robar) y placitas en los terrenos vacíos de
Osaka, Yokohama, Nagoya, Fukuoka, Hiroshima y Sapporo. Las costas ya no tienen la franja de arena recta entre el lugar y el mar, y en las escenas la cámara busca la cara de quien habla.

Fachadas: Osaka, Sapporo, Fukuoka, Nagoya, Hiroshima y Yokohama llevan frentes armados por **tipos** sacados de fotos libres (edificio
de bares, lonas de cartelera, karaoke, izakaya, arcada del barrio chino). No son copias edificio por edificio como las de Shibuya,
Akihabara y Tokio, y los nombres son inventados.

Escenas: se revisaron por fotos las escenas de los 32 episodios y de las 11 crónicas y se corrigieron tomas tapadas, brazos delante
de la cara, abrazos que no se soltaban, horas de día en escenas de noche y el monte Fuji, que no se veía donde Akari lo mira.

Árboles: siete especies terminaban en punta y parecían flotar; ahora van plantadas hasta donde el tronco es ancho.

Probado en la computadora: crónicas 384/384, lugares de la historia 219/219, viajes en taxi, tren y avión, puertas de Shibuya (los
negocios de día a las 12:30 y los bares a las 21), muebles, vallas, gestos y partidas de a dos en red.

Sin medir: los FPS en el iPhone 12 y en Android. Las voces se revisaron por transcripción automática solo en parte.

## 2.0 (26/12)

Probado en la computadora, sin teléfono: los 32 episodios de principio a fin (cada escena sin personajes encimados, enterrados
ni tapados), una partida nueva completa, puertas de los locales, viajes, rescate, horarios de los negocios, red social,
computadoras, muebles arrastrados con toques reales y partidas de a dos en red.

Las voces se revisaron por transcripción automática solo en parte.

## Probado sin teléfono

| Prueba | Resultado |
|---|---|
| Compilación de scripts | 373 archivos, 0 errores |
| Recorrido completo: crear personaje, comprar, comer, trabajar, auto, nafta, carrera, casa, decorar, dormir, mascota, taller, guardar y volver a abrir | 71/71 |
| Reglas de la vida (banco, negocios, pareja, capital inicial, etc.) | 59/59 |
| Palanca táctil, motos con conductor, paradas y accesos | 28/28 |
| Garaje propio con los 16 autos, y partida vieja que lo recibe | 30/30 |
| Semáforos y carteles (todas las letras japonesas están en la fuente) | 5/5 y 5/5 |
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
| Volver a cargar la partida deja todo igual, y el personaje no cae mientras carga | 20/20 |
| Dos partidas conectadas: encontrarse, vivir juntos, permisos, decorar a la vez, cuenta, transferencias | 36 + 36, sin fallas |
| Dos partidas: viajar juntos, auto prestado, bailar y salida | 13 + 22, sin fallas |
| Dos partidas: ver el auto del otro, caminar de la mano, dormir los dos, contactos | 25 + 32, sin fallas |
| Dos partidas: mascotas e hijos compartidos | 18 + 26, sin fallas |
| Tele: canales, volumen, luz, GIF propios, noticiero con datos de la partida y los cinco videos de licencia libre | 42/42 |
| Dos partidas: mirar la misma tele y pasarse un GIF | 14 + 17, sin fallas |
| Actualización desde el juego: bajar, cortar y seguir, firma falsa, clave vencida, pasarla por Wi-Fi, volver atrás si no arranca, y sin clave con el GitHub público | 19/19, contra un servidor de prueba |
| Primera actualización publicada (1.2.1, 62 MB): firma válida y huella igual a la del paquete publicado | Comprobado en Releases |
| Actualización con el juego de tamaño real (491 MB): el paquete de un cambio chico pesó 2 KB y la app lo tomó al reiniciar | Hecha en Linux |
| **Autopista**: ida y vuelta manejando por el puente y los seis tubos; sin huecos, sin nada atravesado, sin nada que tape la calzada, túneles visibles por dentro, el barrio cambia en marcha | 19/19, 14/14 y 14/14 |
| **Akihabara y Tokio**: llegar, centros comerciales con escalera mecánica, monumentos | 4/4, 10/10 y 10/10 |
| **Akihabara, Shibuya y Tokio unidos**: las dos avenidas tienen piso y están libres de punta a punta, se cruza en auto sin corte ni ida y vuelta, el GPS da el camino y el taxi lleva de un barrio a otro | 6/6, 15/15 y 14/14 |
| **Los 256 locales** de los tres barrios: se entra a todos, con muebles y algo para usar | 122, 76 y 58, sin fallas |
| Viviendas de Akihabara y Tokio: todas, compradas y recorridas | 42 y 22, sin fallas |
| **Carteles que se mueven**: los GIF propios entran en las pantallas de la calle, los archivos rotos se saltean, y sin archivos no queda nada prendido | 4/4 |
| **Historia de la 1.9, "El hilo rojo"** (en la 2.0 la reemplaza «Las luces de Akari», 32 episodios): los 10 episodios y las 6 crónicas | 332/332 y 101/101 en la 1.9; ya no aplica |
| **Historia de a dos**: dos partidas conectadas, con diálogos, objetivos y finales compartidos | 35 + 38, sin fallas |
| **AkaiPhone**: encender, desbloquear, pasar páginas, abrir y cerrar con gestos, recientes y centro de control | 19/19 |
| **Taxi y trenes**: llega, se sube, se ve el recorrido, se saltea y se baja | Sin fallas en los tres barrios y la ciudad |
| **Robo de autos, choques, policía con estrellas, armas y poderes** | Sin fallas |
| **Jugar por internet**: sala con código, pelea entre jugadores y volver solo si se corta | Sin fallas, con dos partidas pasando por el servidor real (sala, vida en pareja, pelea y cortes) |
| **Estilo animé**: se cambia en Ajustes con la partida abierta, ida y vuelta, y todos los sombreadores tienen su versión | 16/16 |
| **Hoshimi-chō**: 478 puntos de paso libres, se entra a los cuatro locales, vecinos, y el tren respeta la barrera y a quien esté en la vía | 12/12 |
| **Autos nuevos**: se compran, se suben, aceleran, frenan y se bajan | 15/15 |
| **19 ciudades y pueblos**: llegar en shinkansen y en auto, sin huecos en el piso, entrar a los 823 locales, comprar una vivienda y volver | 185/185 y 21/21 |
| **Memoria al viajar**: ocho viajes seguidos entre ciudades | Estable, entre 713 y 736 MB (antes sumaba unos 55 MB por viaje y no los devolvía) |
| **Cambio de barrio**: el peor cuadro de guiones al acercarse al barrio de al lado | 18 ms, contra 91 a 95 ms antes, en una computadora |
| **Sombreadores que se compilan en medio del juego** | Ninguno en los barrios, de noche, con lluvia, al cambiar la calidad y en Osaka, Fujiyoshida y Ginzan |
| **Cultura japonesa**: objetos en las calles, café de manga, lectura y paso a nivel | 31/31 |
| Carreras de punta a punta con rivales | 24/24 |
| Salir del juego en cualquier momento del menú sin que quede colgado | 7 momentos distintos |
| Shibuya: llegar y volver en tren, usar puestos, máquinas y juegos | 39/39 y 21/21 |
| Viviendas de Shibuya: la mitad de los departamentos y todas las casas (compra, ascensor, entrar, ventanas) | 46/46 y 21/21 |
| Shibuya: manejar, trabajos, pedido por teléfono y carrera nocturna | 7/7, 16/16 y 9/9 |
| Pista de Shibuya: nada la bloquea, y los rivales la terminan en las tres dificultades | 507 puntos sin obstáculos, 6 de 6 autos cada vez |
| Paquete de la 1.3 encima de la app 1.2 publicada: abre Shibuya y corre la carrera sin reinstalar | Hecha en Linux |
| Menús y táctil del juego de carreras, con el volante | 49/49 y 41/41 |
| Reglas de carrera, guardado, física | 13/13, 7/7, 15/15 |
| Carrera completa, contrarreloj, modo libre | 19/19, 4/4, 3/3 |
| APK firmado, instalado y abierto en un Android 14 emulado, con OpenGL | La 1.4 llegó al menú; adentro del mundo no se probó ahí |
| Sombreadores compilados de antemano para que el teléfono no lo haga jugando | El IPA de la 1.8 salió sin ellos por un error del armado, y eso explica buena parte de los congelamientos. Desde la 1.9 el armado falla si faltan |
| El APK de la 1.4 se instala encima de la 1.3 | Misma firma y número de versión mayor (22 contra 20), comprobado en los archivos |

La red se probó con dos partidas en la misma computadora, no con dos teléfonos. El toque se probó con eventos simulados y las imágenes con un renderizador por software. La versión 1.0 se jugó en un iPhone y en un Android, conectados entre sí; de ahí salieron los arreglos de esta. La 1.5 se jugó en un iPhone 12: anda fluida, con microtirones; de ahí salieron los arreglos de la 1.6. **La 1.6 y la 1.7 todavía no se abrieron en ningún teléfono ni en una PC con Windows.**

El Android emulado no muestra Vulkan de Godot (un proyecto vacío también queda en negro), así que la prueba usa OpenGL en la calidad mínima. El primer arranque compila los sombreadores con el procesador y a veces Android lo corta por lento; en ese caso la prueba lo abre de nuevo. Sirve para saber que el juego se instala, abre, carga, llega al menú y sale bien; no dice nada de Vulkan ni de velocidad.

## Rendimiento: estilo animé contra realista (1.5)

Medido en una computadora con dibujo por software, a las 21 h, en las mismas diez vistas (cinco de Shibuya y cinco de la ciudad), con el mismo juego en los dos estilos. Sirve para comparar un estilo con el otro; **no son FPS de ningún teléfono**.

| | Costo de dibujo | Triángulos con sombras | Tandas de dibujo |
|---|---|---|---|
| Shibuya, calidad Bajo (Android) | −37 % | +8 % | −2 % |
| Shibuya, calidad Alto (iPhone 12) | −18 % | +8 % | igual |
| Ciudad, calidad Bajo (Android) | −35 % | −27 % | −3 % |
| Ciudad, calidad Alto (iPhone 12) | −14 % | −24 % | igual |

En una de las veinte mediciones (el núcleo de la ciudad en Alto) el animé costó 10 % más. La memoria de video baja unos 30 MB en las dos zonas. Las primeras medidas daban al revés: el terreno y el suelo pintados leían demasiadas texturas, y se corrigió antes de publicar.

## Rendimiento: 1.4 contra 1.3

Medido en una computadora con dibujo por software, a las 21 h, en las mismas diez vistas (cinco de Shibuya y cinco de la ciudad). Sirve para comparar las dos versiones entre sí; **no son FPS de ningún teléfono**.

| | Costo de dibujo | Triángulos con sombras | Tandas de dibujo |
|---|---|---|---|
| Shibuya, calidad Bajo (Android) | −26 % | −33 % | −21 % |
| Shibuya, calidad Alto (iPhone 12) | −55 % | −25 % | −20 % |
| Ciudad, calidad Bajo (Android) | −37 % | −8 % | −4 % |
| Ciudad, calidad Alto (iPhone 12) | −16 % | −5 % | −3 % |

En una de las diez vistas (el núcleo de la ciudad en Bajo) el costo subió 11 %. A cambio usa más memoria de video: unos 73 MB más en Shibuya (de 570 a 643 MB, medido en la computadora). La entrada al mundo pasó de 5,1 a 3,6 segundos en esa computadora, y a 2,2 si antes se estuvo en el menú, que adelanta trabajo.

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
- El estilo animé entero: las imágenes salieron de un renderizador por software. En pantalla de teléfono los colores pueden verse más o menos fuertes.
- La ciudad nocturna nueva: las capturas de control se hicieron con un renderizador por software.
- Sensación táctil, inclinación, vibración, zonas seguras y sonido.
- La actualización desde el juego en un iPhone y en un Android de verdad: hasta ahora se probó en una computadora.
- El video de la tele (Theora, decodificado por el procesador): se ve bien en las pruebas, pero no se midió cuánto consume en un teléfono.
- Las 19 ciudades y pueblos: aspecto, fluidez y memoria.
- Los tirones de la 1.8: las causas encontradas se corrigieron y se midieron en una computadora, no en el iPhone.
- La autopista y los tres barrios de Tokio: aspecto, fluidez y memoria, sobre todo al cambiar de barrio en el túnel. Shibuya es la zona más cargada y la primera a mirar con **Mostrar FPS**.
- La historia de a dos entre un iPhone y un Android de verdad.
- La carga más corta: se midió en una computadora.
- Las novedades de a dos (mano, dormir, mascotas, hijos, autos a la vista) entre un iPhone y un Android de verdad.

## Límites conocidos

- Actualizar desde el juego no cambia el motor ni los permisos del teléfono: para eso hay que instalar la app de nuevo. En iPhone con cuenta gratuita, la firma de 7 días de Apple sigue igual.
- La tele no trae One Piece ni otras series comerciales completas. Trae animé con licencia libre o de dominio público, cortos originales y lo que cada uno cargue en "Mis GIF".
- iOS no le da a Godot un selector de archivos: los GIF se pasan por la app Archivos o pegando un enlace.
- En Shibuya, Akihabara y Tokio los locales, sus nombres y sus interiores son inventados: de los barrios reales salen los edificios, las calles y el relieve. Las distancias entre barrios también: están más cerca que en la realidad.
- Se recorre un barrio a la vez y el de al lado se carga entero al acercarse al borde. Cerca de esos bordes hay dos barrios en memoria: es lo más pesado del juego y falta verlo en un teléfono. Desde más lejos se ve su perfil, no sus calles. Los que no tienen puerta marcada no se pueden visitar.
- El servidor de salas (`servidor/`) está publicado; la dirección está en `data/red.json`. Falta probarlo entre teléfonos de verdad.
- En las peleas de la historia de a dos, cada teléfono tiene sus propios Ecos; alcanza con que gane uno.
- Las 19 ciudades y pueblos no están pegados al mapa: se viaja en shinkansen o por autopista, con un corte corto. Se recorre un recorte de cada lugar, no la ciudad entera, y sus fachadas son interpretaciones, no copias foto por foto como las calles conocidas de Shibuya, Akihabara y Tokio.
- Los destinos del aeropuerto son viajes con efecto en la partida, no ciudades para recorrer.
- La ropa de los personajes prediseñados cambia de color, no de prenda. Frieren además tiene capa, bastón y pijama que se ponen y se sacan.
- Las fotos se guardan en la carpeta del juego (app Archivos), no en Fotos.
- Sin trazado de rayos: Godot no lo ofrece en iOS ni en Android. Los reflejos nocturnos de la ciudad son un cálculo propio, no trazado.
- iOS no informa el estado térmico a Godot. El control reduce la resolución cuando bajan los cuadros, no por temperatura.
- El LC 500 no tiene interior modelado: su cámara interior usa la del capó.
- Los espejos de casas y baños reflejan de verdad en calidad Alta; en Baja reflejan menos detalle. Los retrovisores de los autos no reflejan.
- En estilo animé el taxi, el furgón, el camión y la moto siguen con su modelo anterior, pintado con el sombreado nuevo. Los 16 autos del garaje también conservan su modelo, a propósito.
- Los sonidos de motor son sintetizados, no grabaciones.
- La potencia y el agarre de los rivales se equilibran con tu auto para que haya pelea; no hay aceleración artificial durante la carrera.

### Shibuya · calles
El generador completa contornos LOD1 cerca de ejes con ancho conocido, centra cebras y mide líneas laterales y flechas desde los bordes. Referencia [Procedural Tokyo](https://github.com/jeantimex/tokyo), MIT, Yong Su. Sin cambios en otros barrios ni en los recursos horneados.
Desde tools/shibuya, python -m unittest test_cordon pasó 3 casos (seis sendas del cruce y perfiles sintéticos). Falta regenerar con los CityGML, revisar el mobiliario y comparar en el juego.

Prueba parcial en juego: se recalcularon sólo las seis cebras de CRUCE con franjas() sobre los triángulos de piso 0, 1 y 10 de suelo_3_3 y suelo_4_3, 12 mm por encima. Se conservó el resto de la malla. En tests/dev/shib.tscn cruce,13,0,3,59,0,0,0,58 se ven completas, 145 llamadas antes y después y 425903 → 427633 primitivas. Falta hornear las calles restantes desde los originales. No se midieron teléfonos.

### Shibuya · referencias de calle
Se agregaron bandas rojas en los accesos de 9 a 20 m de ancho con detención, debajo de las marcas blancas. Se ajustaron el grano y color del asfalto y de la vereda y la escala de los árboles de calle. Sin moverlos ni alterar la circulación. Se recortaron las bandas sobre los triángulos originales de asfalto en 17 celdas. Cuatro pruebas de test_cordon correctas y variantes al día. Prueba combinada con astra/tokyo-fachadas en shib.tscn, Q=3, 1920×1080, avenida a las 13 desde 11,-29,1.65 hacia 21,-65,5 a 63°: 193 llamadas antes y después. Falta verificar todo el horneado desde datos originales y en teléfonos.

### Fachadas · prueba desde el cruce de Shibuya
Integrado el sombreador de 95d6265 sobre version-2, con luz difusa y variación de tono por cuarto. Se mantiene la decoración. El sombreador es compartido, por lo que hay que revisar los demás barrios antes de integrar.
Godot 4.7.2 Mobile (llvmpipe), tests/dev/shib.tscn a 800×450 desde 0,0,2 hacia -36,-26,11, FOV 62. Antes y después, 183 llamadas a las 13 y 190 a las 21. Diferencia sutil desde el cruce. check_scripts revisó 154 sombreadores y 396 scripts sin error. variantes.py --ver al día. Faltan techos con fotos, otros estilos y teléfonos.

### Prueba Full HD
Persianas con lamas sombreadas, zócalo más oscuro y menos contraste a distancia. Vista combinada con astra/tokyo-calles, tests/dev/shib.tscn Q=3 y 1920×1080, desde la avenida y el cruce. 154 sombreadores y 396 scripts sin error en check_scripts. No se midió en teléfonos.

### Visibilidad en Shibuya
Se separó la actualización de visibilidad por baldosa del detalle por distancia. Godot 4.7.2 --headless res://tests/dev/visibilidad.tscn, 30 vueltas de 100 posiciones por proceso, tres procesos por versión en la misma máquina. Medianas en µs antes 8230/8849/9037, después 6036/7729/5319. Máximos antes 8953/12370/12524, después 6862/10661/7521. En shib.tscn desde el cruce de día se mantienen 183 llamadas y 647034 primitivas. check_scripts sin errores. Falta medir cambios de barrio, memoria y teléfonos.

### Historia · cena y atardecer
En perfiles de cena_kiku se abre el campo visual a 48° para aspecto menor que 1,4. Pulóver índigo de Akari sólo en mar_sola. Sin tocar voces ni texto. story_test a01:7 pasó de 8/10 a 10/10 frases en cuadro. Con a31:5, 25 bien y 0 mal. Hubo avisos de recursos al cerrar y errores de RID en una corrida auxiliar. El mundo completo con dibujo excedió la memoria. Se revisaron poses y cámara en Godot en estudio aislado, sin luz de atardecer ni escenario.

### Kamakura · canal del Enoden
Canal ornamental de 36 m junto al tren, con muros de piedra y puente arqueado. El mar queda al fondo. No hay conexión hidráulica ni modificación del relieve. Godot 4.7.2, pais_test sitios:24:25 sin fallos, check_scripts sin errores y 65/65 rayos verticales sobre el tablero. Visto en pais.tscn. Pendiente cruzarlo con personajes y revisar en teléfono.

### Mundo real · materiales de Kioto
Veta y sombras en las machiya, hojas con variación de luz en las enredaderas y piezas de primer plano en las expendedoras. Malla adicional compartida de la máquina fuera de Bajo y del estilo pintado. En shib.tscn, Kioto Q=3 a 1920×1080: la toma de la máquina pasa de 146 a 147 llamadas y suma 576 primitivas. Comparados la máquina y el muro con hiedra. check_scripts y variantes correctos. Pendientes dispositivos y estilos restantes.

### PLATEAU · peso antes de integrar fotos
Fuente [Project PLATEAU, MLIT](https://www.mlit.go.jp/plateau/), CC BY 4.0. Sólo medición. Los ZIP y sus imágenes no se suben al juego. Desde tools/shibuya, con los GML y directorios de fotos originales:
- [Kioto 2024](https://www.geospatial.jp/ckan/dataset/plateau-26100-kyoto-shi-2024), ZIP 2709450841 bytes. `python medir_fotos.py 52354601_bldg_6697_op.gml 35 135.7625 35.00834 135.775` encontró 26702 polígonos de pared y 3023 de techo LOD3 con 138 archivos compartidos. 103067002 bytes de imágenes y 12346840824 bytes estimados en RGBA8 con mipmaps sin compresión, sin contar geometría. No es memoria medida en el teléfono.
- [Taitō 2023](https://www.geospatial.jp/ckan/dataset/plateau-13106-taito-ku-2023), ZIP 477775272 bytes. `python medir_fotos.py 53394653_bldg_6697_op.gml 35.7105 139.7958 35.7134 139.7975` encontró sólo LOD2 en el recorte de Nakamise, 380 fotos, 3142362 bytes de archivos y 145435920 bytes RGBA8 con mipmaps. Se filtra por primer vértice de cada cara.
- Pendiente identificar otra fuente de edificios LOD3 en Nakamise. En Kioto falta evaluar recortes, eliminar marcas y medir los atlas finales antes de integrar.

### Carteles · revisión sin borrado
Con exportar_carteles.gd y revisar_carteles.py (NumPy, SciPy y embreex) sobre las mallas del juego, cinco rayos por lado detectaron 2214 placas candidatas en Shibuya y 3806 en Akihabara. De ellas, 1888 y 3072 parecen de doble cara. Quedan 304 y 658 sin indicio de apoyo, además de los casos de puntal o entrada. Son indicios, no permisos de borrado. Vistas de prueba en Shibuya 4663 y 5806 y Akihabara 14795 y 6686 sin flotación inequívoca. La vista 6153 quedó tapada. Falta revisión individual del resto.

### Túnel · diagnóstico de la salida del vehículo
Tres corridas de shibuya_test via0 y una con TRAZA_VOLANTE=1, las cuatro con 12 bien y 0 mal en Godot 4.7.2 sin pantalla a paso fijo. No se reprodujo el fallo de boca_out. La variable activa trazas en Fleet para impactos graves, salida y liberación del coche en uso. La prueba y la conducción quedan iguales. Sigue pendiente identificar el origen si reaparece. Al cerrar hubo avisos de objetos y recursos en uso.

### Cursos en librerías
Se conservan los locales, su orden y sus compras. En 26 librerías hay cursos de 90 minutos en el mostrador. No inscriben al alumno en una escuela lejana ni lo trasladan a un pupitre inexistente. tests/dev/academias revisó 26 planos, shops libros revisó el acceso en Shibuya y action_test academia pasó 9 controles (diálogos, pago, tiempo, experiencia y matrícula). Vista de prueba del interior de Kamakura con las opciones del mostrador. Falta recorrer a pie cada sede y probar en teléfonos físicos.

### Inicio de la computadora
El inicio de phone con pc activo ahora muestra PagesPC. La prueba action_test akai pasó de 18 bien y 1 mal a 19 bien, 0 mal. action_test pc --pc dio 18 bien, 0 mal. Se compararon las vistas de inicio aisladas. La búsqueda de amigos no pudo abrir el socket en el entorno de pruebas.
