# Encargo para Astra · calles y rutas

El dueño repartió el trabajo así: **Astra arregla calles, rutas y lo que las tapa. Claude revisa cada entrega, le muestra imágenes al dueño y la suma.** Claude sigue con el resto de la auditoría (clima, naturaleza, vehículos, personas, sonido).

## Alcance

**Todo el mapa, no solo la lista de pendientes.** La lista es lo que ya se midió; seguro hay más. Recorrer los 30 lugares y las rutas entre ellos, con el proyecto abierto, y arreglar lo que aparezca:

- **Calles mal trazadas**: cortadas, torcidas, con quiebres, que no empalman, con escalones, demasiado angostas o empinadas, o que no siguen el dibujo real de OpenStreetMap.
- **Líneas mal pintadas**: en zigzag, sobre el pasto o la vereda, cortadas, o que no coinciden entre barrio y ruta.
- **Casas, edificios y bloques atravesados** en la calzada, enteros o con una esquina, y también paredes invisibles: lo que se ve y lo que choca tienen que coincidir.
- **Objetos en el medio**: pilares, postes, árboles, máquinas, pasto o terreno encima del asfalto.

Anotar en el pull request lo que se vea y no se arregle.

## Cómo trabajamos

- Salir de `claude/amazing-feynman-vlqsjo`, **no** de `version-2`: ahí están los empalmes, las líneas nuevas y las herramientas de abajo.
- Una rama por tarea: `astra/calles-<lugar o tema>`. Commits chicos con `[skip ci]` al final del título.
- Al terminar, pull request **hacia `claude/amazing-feynman-vlqsjo`**. No juntarlo: lo revisa Claude. Nada a `main`.
- En cada pull request: qué se arregló, coordenadas, captura de antes y después (de arriba y desde la calle, a 1600×900) y la salida de las pruebas. Lo que no se pudo comprobar, decirlo.
- Entregas chicas: un lugar o un tipo de error por vez. Así se revisan rápido.
- Mandar recursos generados (`.res`, `.json`) junto con la herramienta que los genera.

## Archivos, para no pisarnos

| Astra | Claude (no tocar) |
|---|---|
| `tools/shibuya/ejes.*`, `despejar.gd`, `calle.py`, `malla.py`, `barrio.py`, `suelo.py` | `src/world/` (lluvia, pasto, cielo, fauna) |
| `tools/pais/enganchar.*` | `src/vehicle/`, `src/open/fleet.gd`, `src/open/walker.gd` |
| `assets/<lugar>/plano.json`, `rayas.res`, `despejado.res`, `assets/pais/pais.json` | `src/audio/`, `src/ui/`, `src/story/` |
| `src/pais/pais_mundo.gd`, `pais.gd`, `src/shibuya/shibuya.gd`, `shib_street.gd`, `shib_traffic.gd` | `docs/ESTADO.md` (lo escribe Claude al sumar) |
| `shaders/pais_ruta.gdshader`, `shaders/pais.gdshader` | los demás sombreadores |

Si hace falta tocar algo del otro lado, avisar en el pull request antes.

## Lo que ya está y conviene reusar

- `tools/shibuya/ejes.gd` + `ejes.py`: centra el eje de la avenida en su cantero, endereza las puntas torcidas (`TORCIDA`) y repinta las líneas en `rayas.res`. La causa de las líneas en zigzag y sobre el pasto era que eje y cantero se habían trazado por separado.
- `tools/pais/enganchar.gd` + `enganchar.py`: une a las rutas las calles que quedaban cortadas (13). `CORRER` reacomoda los primeros metros de una ruta vieja que pisa un edificio.
- `enganchar.gd -- medir`: revisa las 358 salidas e informa, por cada una, cuánto se tuerce la punta y cuánto lugar queda hasta las paredes (negativo: hay una pared dentro de la calzada).
- `tools/shibuya/despejar.gd`: saca o recorta edificios parados en la calzada, sin tocar `mallas.res`. `VIADUCTOS` levanta un bloque macizo y le pone pilares.
- **El orden importa**: ejes, después enganchar, después despejar. `ejes` y `enganchar` parten de los archivos originales: si se corren sobre lo ya hecho, el resultado se corre de más. Los originales están en el commit `fee5119`:

```bash
for z in shibuya akihabara tokio; do git show fee5119:assets/$z/plano.json > assets/$z/plano.json; done
godot --headless --path . -s tools/shibuya/ejes.gd -- /tmp/ejes.json && python3 tools/shibuya/ejes.py /tmp/ejes.json
git show fee5119:assets/pais/pais.json > assets/pais/pais.json
godot --headless --path . -s tools/pais/enganchar.gd -- /tmp/eng.json && python3 tools/pais/enganchar.py /tmp/eng.json
godot --headless --path . -s tools/shibuya/despejar.gd -- shibuya akihabara tokio furukawa
```

## Pendientes, por orden

1. **Paredes dentro de la calzada** en salidas de barrios (medidas con `enganchar.gd -- medir`; los metros son lo que la pared entra):
   - Akihabara `e_nn` (Shōwa-dōri): **hecho** en el PR 18, junto con el tramo 653 y los otros accesos.
   - Osaka `e_52`: 4,2 m, en (−5361, −4611). Fukuoka `e_20`: 4,4 m, en (−13565, −2142). Arashiyama `e_11`: 4,1 m, en (−4922, −4877). Correr la ruta no alcanzó en estos tres: hay edificios de los dos lados.
   - Kamakura `e_16` y `e_17`, Otaru `e_83` y `e_84`, Takayama `e_96`, Miyajima `e_13`: de 1,3 a 4,2 m. Mirar primero si es una pared o la ladera.
2. **Puntas torcidas** (la calle dobla de golpe en los últimos metros): Sapporo `e_88` y `e_99`, Nagoya `e_59`, Hiroshima `e_33` y `e_22`, Arashiyama `e_25`, Kamakura `e_21`, Ginzan `e_3`, Tokio `e_bs` y `e_gw`, Shibuya `e_246e` y `e_bk`. Lista completa en la salida de `medir`.
3. **Avenidas con cantero** fuera de Shibuya, Akihabara y Tokio: revisar si las líneas cruzan el pasto. Osaka y Nagoya primero. No aplicar `ejes` a Hiroshima sin mirarla: el tranvía va por el medio.
4. **Terreno por encima del asfalto** (de la auditoría): Otaru, tramo 29378, 23,4 cm; Ouchi 26535 y 30132; Shirakawa 4720, 23498, 11317 y 6424. Los números de tramo son anteriores a los 13 empalmes: buscarlos por lugar.
5. **Rutas cortadas**: `pais_test calles` falla en 17 de los viajes, pero casi siempre son los mismos 7 lugares, donde la ruta pega un salto de 500 a 1.000 metros (medido el 30/12). Arreglar el empalme y no la prueba:
   - Onomichi: (−8577, −4426), (−9534, −4405) y (−9418, −4363). Rompe 7 viajes: es el primero.
   - Shirakawa: (−3289, −8420) y (−4140, −7906). Rompe 3.
   - Kamakura: (2150, −5258) y (1475, −5566). Yotsuya: (1657, −7585) y (849, −8309). Ginzan: (3964, −13429) y (3666, −12985). Rompen 2 cada uno.
   - Ine: (−5106, −7689). Rompe 1.
   - Aparte, los carriles muy empinados de Sendai.
6. **Calles sin salida**: Shibuya `e_fe` (Cat Street) y `e_246w`, Ine `e_7`, Kanazawa `n8` no tienen empalme.
7. **Objetos dentro de calles angostas** (expendedoras y cajas, 1 × 1,8 m) en Furukawa, Kanazawa, Otaru, Magome y Ginzan. Correrlos a la vereda, no borrarlos.
8. **Autopista**: a veces el juego deja de tener a la persona al volante (`src/open/fleet.gd`, cerca de la línea 274; ese archivo es de Claude, avisar). Intermitente.
9. **Mapa**: los 13 empalmes no están dibujados en la imagen del mapa. Es un área reservada: solo anotarlo.

## Más trabajo, medido el 30/12

**A. Calles tapadas, lugar por lugar.** Salida de `pais_test bocas` en los 30 lugares: 20 fallan. Una entrega por lugar, de arriba hacia abajo. "Pared o ladera" es malla (puede ser terreno que sube: mirar antes); "objetos" son cajas de menos de 3 m que se corren a la vereda.

| Lugar | Tapados | Dónde (x, z) y qué |
|---|---|---|
| Kanazawa | 15 | pared o ladera: (-4126, -9645) (-3736, -9632) (-3342, -8913) (-3338, -9341) (-3329, -9032) (-3309, -9559) (-3290, -9052) (-3284, -9003); objetos: (-4061, -9590) (-3946, -9609) (-3944, -9609) (-3918, -9620) |
| Takayama | 9 | pared o ladera: (-2986, -7777) (-2885, -7995) (-2794, -8030) (-2025, -7688); objetos: (-2887, -8020) (-2082, -7678) (-2080, -7679) |
| Shirakawa | 8 | pared o ladera: (-4247, -8081) (-4231, -7994) (-4224, -8085) (-4214, -8140) (-3920, -8495) (-3919, -8503) (-3232, -8400) |
| Otaru | 8 | objetos: (4017, -23994) (4044, -24002) (4046, -24003) (4079, -24014); pared o ladera: (4388, -23229) (4669, -23222) (4713, -23249) |
| Magome | 8 | objetos: (-1473, -6104) (-1471, -6105); pared o ladera: (-1184, -6835) (-1037, -6063) (-1034, -6067) (-746, -6707) (-743, -6707) (-737, -6709) |
| Furukawa | 7 | objetos: (-2928, -8917) (-2927, -8919) (-2925, -8920) (-2463, -9173) (-2462, -9175) (-2460, -9176) |
| Suwa | 6 | pared o ladera: (144, -7449) (255, -7478) (479, -8077) (481, -7398); objetos: (482, -8080) (487, -8081) |
| Ginzan | 5 | pared o ladera: (3834, -13032) (3878, -13033) (3884, -12980) (3886, -12986); objetos: (3876, -13034) |
| Onomichi | 3 | objetos: (-9507, -4434) (-8623, -4121); pared o ladera: (-9483, -4381) |
| Kamakura | 3 | pared o ladera: (1191, -5107) (1203, -5110) (2135, -5368) |
| Osaka | 3 | pared o ladera: (-5361, -4611) (-5048, -4611) |
| Hiroshima | 3 | pared o ladera: (-10836, -4658); objetos: (-10833, -5013) |
| Miyajima | 2 | pared o ladera: (-11144, -3216) (-10431, -3893) |
| Ouchi | 2 | pared o ladera: (3166, -11936) (3179, -11778) |
| Sapporo | 2 | objetos: (5286, -23565) (6240, -23685) |
| Fuji | 1 | pared o ladera: (68, -6646) |
| Arashiyama | 1 | pared o ladera: (-4922, -4877) |
| Miyama | 1 | pared o ladera: (-4308, -6295) |
| Yokohama | 1 | pared o ladera: (2454, -5083) |
| Fukuoka | 1 | pared o ladera: (-13576, -2160) |

**B. Lugares por dentro.** `lugares_test.tscn -- osaka,kioto` (los nombres que se quieran, separados por coma) viaja, entra a los locales y vuelve. Correrlo con todos los lugares, de a dos, anotar lo que falla y arreglar lo que sea calle, escalera o entrada.

**C. Lo que se ve contra lo que choca.** En cada lugar, manejar diez cuadras y caminar otras diez. Anotar con coordenadas: paredes invisibles, cosas que se atraviesan, autos que quedan colgados, personas que caminan por la calzada.

**D. Esquinas y cruces.** Sendas peatonales que no llegan a la vereda, líneas de frenado del lado equivocado (en Japón se maneja por la izquierda), semáforos que miran a una pared, cordones que cortan un garaje.

**E. Bordes de barrio.** Donde el barrio termina y empieza el país: cambio brusco de color de piso, veredas que mueren en el pasto, escalones. Los 30 lugares, con captura de los cuatro lados.

**F. Rutas de montaña.** Curvas sin baranda sobre el vacío, túneles cuya boca no coincide con la ruta, puentes sin apoyo, nieve que tapa las líneas (Shirakawa, Ginzan, Sapporo).

**G. Estacionamientos y estaciones de servicio.** Que se pueda entrar y salir manejando en todos. Lista con los que no.

**H. Tránsito.** Diez minutos parado en un cruce de Shibuya, Osaka y Kanazawa: autos trabados, que se atraviesan, que doblan por la vereda o que desaparecen a la vista. Con hora y coordenadas.

Para B, C, G y H alcanza con el informe si no da el tiempo de arreglar: con coordenadas y captura, cada cosa se resuelve rápido.

## Reglas que más importan acá

- No cambiar cantidad ni orden de `venues`, `homes` ni `houses`: rompe partidas. Los nodos y tramos nuevos van al final de la lista.
- Lo decorativo se corre, no se borra. Lo que tiene interior no se toca.
- Mirar de arriba **y** desde la calle, de cerca, antes de decir que quedó bien. Los tres estilos: anime, mixto y realista.
- Después de tocar un sombreador con versión animé: `python3 tools/estilo/variantes.py`.

## Pruebas para cada entrega

```bash
godot --headless --path . res://tests/check_scripts.tscn
godot --headless --path . --fixed-fps 60 res://tests/pais_test.tscn -- bocas:0:3
godot --headless --path . --fixed-fps 60 res://tests/pais_test.tscn -- base
godot --headless --path . --fixed-fps 60 res://tests/shibuya_test.tscn -- via0
godot --headless --path . --fixed-fps 60 res://tests/shibuya_test.tscn -- viaje
```

`bocas:0:3` son los tres primeros lugares (Shibuya, Akihabara, Tokio); hay 30, de a tres. Hoy `bocas` falla en varios lugares de montaña porque la caja de prueba toca la cuesta, y por los objetos del punto 7: comparar siempre contra el número de antes.
