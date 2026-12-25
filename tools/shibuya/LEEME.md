# Cómo se arman Shibuya, Akihabara y Tokio

Todo sale de datos públicos: volúmenes, relieve, calles y fotos de fachada de [Project PLATEAU](https://www.mlit.go.jp/plateau/) (CC BY 4.0), y rubros y objetos de la calle de [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL). No se usa nada de Google.

Con `ZONA=shibuya|akihabara|tokio`, una carpeta de trabajo `W` y una de salida `O`:

| Etapa | Qué hace |
|---|---|
| `leer.py`, `suelo.py`, `vias.py`, `edificios.py`, `calle.py` | Del CityGML a edificios, relieve, calles, veredas, cruces y red peatonal |
| `osm.py` | Baja el extracto de OpenStreetMap: rubro, posición y piso de cada negocio, sin nombres → `osm/<zona>.json` |
| `fotos.py GML W URL` | Lista qué foto y qué recorte corresponde a cada pared. Las fotos se bajan aparte y **no** van al repositorio |
| `fachadas.py W FOTOS O` | Endereza la foto de cada pared, quita lo que la tapa y la redibuja: muro en paños de color y ventanas en rectángulos por piso → `O/fachadas.webp`. Anota dónde había carteles grandes. Con `x n radio` al final saca solo una muestra |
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
