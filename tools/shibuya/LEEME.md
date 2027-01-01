# Cómo se arman Shibuya, Akihabara y Tokio

Todo sale de datos públicos: volúmenes, relieve, calles y fotos de fachada de [Project PLATEAU](https://www.mlit.go.jp/plateau/) (CC BY 4.0), y rubros y objetos de la calle de [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL). No se usa nada de Google.

Con `ZONA=shibuya|akihabara|tokio`, una carpeta de trabajo `W` y una de salida `O`:

| Etapa | Qué hace |
|---|---|
| `leer.py`, `suelo.py`, `vias.py`, `edificios.py`, `calle.py` | Del CityGML a edificios, relieve, calles, veredas, cruces y red peatonal |
| `osm.py` | Baja el extracto de OpenStreetMap: rubro, posición y piso de cada negocio, sin nombres → `osm/<zona>.json` |
| `fotos.py GML W URL` | Lista qué foto y qué recorte corresponde a cada pared. Las fotos se bajan aparte y **no** van al repositorio |
| `fachadas.py W FOTOS O` | Endereza la foto de cada pared, quita lo que la tapa y la redibuja: muro en paños de color y ventanas en rectángulos por piso → `O/fachadas.webp`. Anota dónde había carteles grandes. Con `x n radio` al final saca solo una muestra |
| `anime.py videos <carpeta>`, `anime.py letras` | Cuadros sueltos y bucles de los videos con licencia libre (`anime/*.jpg`, `assets/calle/gifs.webp`) y tiras de letras que corren (`letras.webp`). `CLIPS`, `N`, `COL` y `FIL` deben coincidir con `shaders/shib_anim.gdshader` |
| `carteles.py O` | Atlas de rótulos y afiches inventados, por rubro (`rubros.py`) |
| `malla.py W O` | Geometría final, carteles por piso según el rubro real, carteles en el lugar que muestra la foto, azoteas y telones |
| `puestos.py W O/plano.json` | Expendedoras, buzones y reciclaje donde los marca OpenStreetMap; puestos de comida; pasillos (muros, macetas, aires, ropa, faroles) sin cortar nunca el paso |
| `via_tokio.py via_tokio.json O/plano.json` | Solo Tokio: la vía elevada |
| `revisar.py W O/plano.json` | **Después de tocar objetos**: corre lo que quedó en la calzada, en una puerta o en una senda |
| `union.py O/plano.json` | Une los barrios: suma las avenidas Kyōkai-dori y Shin-Meiji-dori, sus faroles, árboles, cruces, sendas y la abertura en la pared del borde. **No es repetible**: siempre sobre un plano recién hecho |
| `vista.py W O` | Qué partes se ven desde cada lugar |
| `hornear.gd -- O <zona>` | Pasa todo a `assets/<zona>`. Después: importar, `vaciar.tscn -- <zona>` y `luces.py <zona> assets/<zona>/luz.png` |

El orden y la cantidad de locales (`venues`, `homes`, `houses`) no puede cambiar: las partidas guardadas los nombran por número.

**Qué es real y qué no.** Son reales el volumen, la altura y el lugar de cada edificio, el color del muro y la distribución de ventanas donde hay foto (1092 de 1613 edificios en Shibuya, 1358 de 2173 en Akihabara y 640 de 1250 en Tokio), y el rubro de los negocios anotados. Son inventados los nombres, los logos, los afiches, los interiores y las fachadas sin foto o sin ventanas.

## Calles copiadas edificio por edificio

`replicas_<zona>.py` arma a mano las cuadras más conocidas (el cruce de Shibuya, Center-gai, la avenida de Akihabara con su puente verde, Daimon...) sobre el volumen real de cada edificio: `replicas.py` tiene las piezas (muro, vidriera, cartel, bandera, valla, pantalla), `replica_dibujos.py` los dibujos y `replica_arte.py` la lámina de cada barrio. `marcas.py` son las cadenas, con nombre y logo inventados. Se miraron fotos libres de Wikimedia Commons y KartaView para ver qué hay en cada lugar y se volvió a dibujar todo; **ninguna foto va en el repositorio**.

Las seis ciudades grandes (Osaka, Sapporo, Yokohama, Nagoya, Fukuoka e Hiroshima) usan `replica_tipos.py`: tipos de fachada sacados de fotos a nivel de calle (el frente de lonas del canal de Dotonbori, el edificio de bares con una placa por piso de Susukino, el barrio chino de Yokohama...) repartidos sobre las paredes que dan a las calles comerciales. Cada `replicas_<ciudad>.py` trae los rubros, comidas y nombres de su lugar. No es una copia edificio por edificio como la de Tokio.

**Carteles que se mueven** (piezas `anim`, `shib_anim.gdshader`): bucles de animé, letras que corren y pantallas grandes que cambian cada siete segundos. En las réplicas se eligen con `GIF`, `f.letras` y `f.pantalla`; en el resto los sortea `mueve()` de `malla.py` (la mitad de los afiches, casi un tercio de los rótulos sin local y una de cada cinco columnas). Las pantallas intercalan los GIF propios del jugador (`src/shibuya/street_screens.gd`).

## Vida de barrio, huecos y objetos que chocan
- `barrio.py <w> <mallas de entrada> <mallas de salida> <plano.json> <story.json>`: pinta los pasajes (líneas de borde, 止まれ, tapas, franja rosa, canaleta) y reparte canteros,
  azaleas, setos, cercos, espejos de esquina, transformadores y carteleras. Se apoya en `assets/anime/roji/{barrio,verde}.glb` (hechos con `tools/barrio_piezas.py`).
- `miradas.py <carpeta>`: tira miradas desde la altura de los ojos contra la malla y cuenta las que se cuelan por un hueco del piso.
- `techos.py <carpeta> <plano.json> [mirar]`: anota en `tapados` los faroles, postes, árboles y cables que atravesarían una autopista elevada, un puente o un alero.
- `muros.gd` y `relieves.py <muros> <barrio> …`: saca las paredes de la malla y reparte balcones, aleros, rejas, toldos y letreros en `assets/<barrio>/relieve.bin`. Se corre después de hornear un barrio o de mover letreros y postes.
- `rotulos.py`: los 32 letreros de los locales que no se visitan (nombres inventados), en el mismo orden que `../vitrinas.gd`.
- `lineas.gd -- saca`, `lineas.py` y `lineas.gd -- pone`: cortan la raya blanca en las bocas de los pasajes y la alisan (`assets/<barrio>/lineas.bin`). **Va último**, después de `ejes.gd` y `despejar.gd`: guarda números de vértice, así que si se hornea de nuevo un barrio hay que rehacerlo.
- `../pais/fuji.py`: monte Fuji con las alturas oficiales del GSI (地理院タイル).
Orden: `barrio.py` → `hornear.gd` → `vaciar` → `luces.py` → `nevar` → `techos.py`.
