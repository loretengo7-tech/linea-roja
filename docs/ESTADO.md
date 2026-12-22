# Estado real del proyecto

## Probado sin iPhone

| Prueba | Resultado |
|---|---|
| Compilación de scripts | 58 archivos, 0 errores |
| Menús, garaje, ajustes, selección de auto y pista | 45/45 |
| Táctil: multitoque, tres tipos de dirección, disposición en 4 tamaños de pantalla, pausa | 29/29 |
| Reglas: checkpoints, sanciones, vueltas inválidas, final | 13/13 |
| Guardado | 7/7 |
| Carrera completa → resultados → repetición → reinicio | 19/19 |
| Contrarreloj con fantasma y modo libre | 4/4 y 3/3 |
| Física por auto y superficie | 15/15 |
| Carreras de IA | 16, en las 5 pistas y 3 dificultades: terminaron los 6 autos en todas |
| Paquete exportado para iOS | Carga las 5 pistas y vuelve al menú |
| Proyecto de Xcode | Se genera sin errores |
| Workflow "Pruebas" en GitHub | Correcto |
| Workflow "IPA sin firmar" en GitHub (macOS) | Correcto: compila y publica un IPA de 113 MB, arm64, iOS 15 o posterior |

El workflow abre el IPA y comprueba arquitectura, identificador y contenido. **Nadie lo firmó, instaló ni abrió todavía en un iPhone.**

El toque se probó con eventos simulados. Las imágenes se revisaron con un renderizador por software.

## Pendiente de probar en el iPhone

- **Rendimiento: no se midió ningún FPS.** Hay objetivo de 60 y modo de 30, pero son objetivos, no resultados.
- Aspecto con Metal, MetalFX, temperatura, batería y memoria.
- Sensación táctil, inclinación, vibración, zonas seguras y sonido.

## Límites conocidos

- Sin trazado de rayos: Godot no lo ofrece en iOS.
- iOS no informa el estado térmico a Godot. El control reduce la resolución cuando bajan los cuadros, no por temperatura.
- El LC 500 no tiene interior modelado: su cámara interior usa la del capó.
- Los retrovisores no reflejan.
- Los sonidos de motor son sintetizados, no grabaciones.
- La potencia y el agarre de los rivales se equilibran con tu auto para que haya pelea; no hay aceleración artificial durante la carrera.
