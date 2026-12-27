# Relevo para Claude después de 2.1.6

Los tres PR parten de version-2 en d075472. Cada uno agrega su propio apartado a ESTADO.md. Al integrarlos, conservar los tres apartados. No hubo cambios de versión ni publicación en esta ronda.

## Animación · astra/movimiento · #12

Ver pose_move, vuelo, cuerpo y human en src/people y la conexión en walker y fleet. El estudio de tests/dev/movimiento.tscn permite comparar poses, con un impulso simulado. Las pruebas de movimiento y choques dieron 11/11 y 15/15. Falta revisar manos al volante, pasajeros, prendas extremas y saltos encadenados en juego. El pelo y la falda siguen una aproximación del viento relativo. No hay una simulación completa de contacto tela-cuerpo.

## Calles · astra/faroles · #13

Models crea una malla compartida a partir de la referencia de Frid.blend. Ver LICENCIAS.md. ShibStreet mantiene la luz y el halo en la transformación de la luminaria. Ward ajusta 64 posiciones antes de construir las zonas, sin reordenar listas. Dos faroles de Shibuya tienen menos altura bajo el viaducto. Al regenerar planos hay que volver a validar las coordenadas originales.

Ejecutar `godot --headless res://tests/dev/auditar.tscn -- /tmp/cruces.csv`. Se revisaron 31.973 elementos en 30 zonas. De 66 candidatos iniciales no quedaron detecciones en los segmentos muestreados contra las mallas de suelo, edificios, carteles y réplicas. Falta revisar los salientes laterales, cables, copas, puertas, cruces entre objetos y zonas fuera de estos planos. Comprobar de cerca los postes desplazados más de cinco metros.

## Paisaje · astra/paisaje

Los videos del dueño orientaron el trabajo en el estilo realista. arbol_real ajusta la iluminación de las copas y la nieve. shib_facade añade variación al vidrio, fibras de paja y vetas en machiya. shib_ground modifica nieve, asfalto, roca y canales. Se aprovechan texturas disponibles. No se incorpora código de los videos ni se añade una segunda cámara de reflejos. Confirmar cada material con distintos climas y calidades y medir en Android e iPhone reales antes de publicar.

Siguen abiertos el fallo intermitente del túnel, la revisión individual de carteles, escuelas adicionales, la extensión de fachadas fotográficas y la auditoría de zonas sin cobertura. Ver RELEVO_CLAUDE.md para las pruebas anteriores y el diagnóstico de cierres.

### Las once técnicas de referencia

| Técnica | Estado verificado o pendiente |
|---|---|
| Displacement mapping | water desplaza vértices por oleaje. Falta un mapa de alturas en la roca. |
| Fractal trees | Árboles de assets/real y ramilletes. Falta ramificación recursiva nueva. |
| Alpha masking | arbol_real ya recorta hojas y suaviza contornos. |
| Procedural textures | Actualizadas en fachadas, suelo, roca y canales. |
| PCSS | Filtro de sombras direccionales en graphics_settings, sin verificar PCSS. |
| GTAO | Sombreado local de materiales. GTAO pendiente. |
| Planar reflection | Reflejos existentes, sin cámara plana nueva para el agua. |
| Flow map | Ondas animadas, pendiente dirección de corriente por tramo. |
| Particle system | Efectos en vehicle_fx y action_fx. Pendientes partículas de cascadas. |
| Volumetric lighting | No verificada en el bosque. |
| Emissive + bloom | glow_surface y world_sky. Depende de calidad y ajuste de bloom. |
