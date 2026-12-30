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
   - Akihabara `e_nn` (Shōwa-dōri): 5,4 m, en (2981, −9802). Antes eran 14; falta achicar el ancho o correrla más.
   - Osaka `e_52`: 4,2 m, en (−5361, −4611). Fukuoka `e_20`: 4,4 m, en (−13565, −2142). Arashiyama `e_11`: 4,1 m, en (−4922, −4877). Correr la ruta no alcanzó en estos tres: hay edificios de los dos lados.
   - Kamakura `e_16` y `e_17`, Otaru `e_83` y `e_84`, Takayama `e_96`, Miyajima `e_13`: de 1,3 a 4,2 m. Mirar primero si es una pared o la ladera.
2. **Puntas torcidas** (la calle dobla de golpe en los últimos metros): Sapporo `e_88` y `e_99`, Nagoya `e_59`, Hiroshima `e_33` y `e_22`, Arashiyama `e_25`, Kamakura `e_21`, Ginzan `e_3`, Tokio `e_bs` y `e_gw`, Shibuya `e_246e` y `e_bk`. Lista completa en la salida de `medir`.
3. **Avenidas con cantero** fuera de Shibuya, Akihabara y Tokio: revisar si las líneas cruzan el pasto. Osaka y Nagoya primero. No aplicar `ejes` a Hiroshima sin mirarla: el tranvía va por el medio.
4. **Terreno por encima del asfalto** (de la auditoría): Otaru, tramo 29378, 23,4 cm; Ouchi 26535 y 30132; Shirakawa 4720, 23498, 11317 y 6424. Los números de tramo son anteriores a los 13 empalmes: buscarlos por lugar.
5. **Pendientes imposibles**: los carriles muy empinados de Sendai y la falla vieja de `pais_test calles` (17 casos).
6. **Calles sin salida**: Shibuya `e_fe` (Cat Street) y `e_246w`, Ine `e_7`, Kanazawa `n8` no tienen empalme.
7. **Objetos dentro de calles angostas** (expendedoras y cajas, 1 × 1,8 m) en Furukawa, Kanazawa, Otaru, Magome y Ginzan. Correrlos a la vereda, no borrarlos.
8. **Autopista**: a veces el juego deja de tener a la persona al volante (`src/open/fleet.gd`, cerca de la línea 274; ese archivo es de Claude, avisar). Intermitente.
9. **Mapa**: los 13 empalmes no están dibujados en la imagen del mapa. Es un área reservada: solo anotarlo.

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
