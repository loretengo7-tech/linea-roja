# Línea Roja

Juego de carreras 3D para iPhone, en horizontal y con controles táctiles. Hecho con Godot 4.7.2 (licencia MIT), renderizador Mobile sobre Metal y física Jolt. Proyecto personal: **mantené este repositorio privado**, porque incluye modelos de autos de terceros.

![Professional Raceway](docs/captura_circuito.png)
![Tokyo Night](docs/captura_tokyo.png)

## Qué trae

- 5 circuitos: Coastal Highway, Tokyo Night, Mountain Pass, Desert Circuit y Professional Raceway.
- 5 autos: AMG GT3 Evo, M4 Competition, LaFerrari, LC 500 y Veneno.
- Modos: carrera contra IA (1 a 5 rivales, 3 dificultades), contrarreloj con fantasma y modo libre.
- Día, atardecer o noche, con cielo despejado, nublado, lluvia o niebla.
- Garaje 3D, ajustes, estadísticas y repetición cinematográfica.

## Obtener el IPA

1. En GitHub, abrí **Actions → IPA sin firmar → Run workflow** (también corre con cada push a `main`).
2. Al terminar, bajá el artefacto `LineaRoja-IPA-sin-firmar`. Es un zip que contiene `LineaRoja-sin-firmar.ipa`.
3. Firmalo e instalalo con [docs/INSTALAR_EN_IPHONE.md](docs/INSTALAR_EN_IPHONE.md).

## Abrir el proyecto en una computadora

1. Instalá [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (versión estándar, no .NET).
2. Importá `project.godot` y esperá la primera importación, que tarda varios minutos.
3. Ejecutá con F5. Teclado: flechas o WASD, espacio (freno de mano), Shift (nitro), C (cámara), R (reubicar), Esc (pausa).

## Documentación

| Archivo | Contenido |
|---|---|
| [docs/INSTALAR_EN_IPHONE.md](docs/INSTALAR_EN_IPHONE.md) | Firma e instalación sin Mac ni cuenta paga |
| [docs/IMPORTAR_AUTOS.md](docs/IMPORTAR_AUTOS.md) | Agregar autos propios |
| [docs/ARQUITECTURA.md](docs/ARQUITECTURA.md) | Módulos, pistas, gráficos y sonidos |
| [docs/ESTADO.md](docs/ESTADO.md) | Qué está implementado, qué se probó y qué falta probar en el teléfono |
| [LICENCIAS.md](LICENCIAS.md) | Origen y licencia de cada recurso |

## Pruebas

```bash
bash tests/run.sh
```
