# Actualizar sin reinstalar

La app 1.9 hay que instalarla una vez en cada equipo ([iPhone](INSTALAR_EN_IPHONE.md), [Android](INSTALAR_EN_ANDROID.md), [PC](INSTALAR_EN_PC.md)), encima de la anterior, sin borrarla: la partida se conserva. Une los tres barrios de Tokio, y eso cambia piezas del arranque que no pueden llegar como actualización chica. De ahí en adelante, las novedades se bajan **desde el propio juego**.

## La clave de lectura (solo si el GitHub está en privado)

Con el GitHub en público no hace falta ninguna clave: el juego busca y baja solo.

Con el GitHub en privado, el teléfono necesita una clave que solo le permite leer.

1. En el juego: **Ajustes → Actualizar → Crearla en GitHub** (o entrá a [esta página](https://github.com/settings/personal-access-tokens/new) con la cuenta dueña del repositorio).
2. Completá: un nombre cualquiera, el vencimiento más largo que te deje, **Only select repositories → linea-roja**, y en **Permissions → Contents → Read-only**. Nada más.
3. **Generate token**, copiala, volvé al juego y tocá **Pegar**.

La clave queda guardada solo en ese teléfono. No está en el juego ni en el repositorio, y se puede anular en GitHub cuando quieras.

## Cada vez que haya una versión nueva

1. El menú muestra **Actualizar a …**. Tocalo y después **Bajar**.
2. Cuando diga **Lista**, cerrá el juego del todo y volvé a abrirlo.

Si se corta, sigue desde donde quedó. Si la versión nueva no arranca dos veces seguidas, el juego vuelve solo a la anterior.

## El otro teléfono

No necesita clave ni internet. Con los dos conectados en la misma ciudad, el que tiene la versión vieja va a **Menú → Ajustes → Actualizar → Pasármela**.

## Cuándo hay que instalar de nuevo

- Si cambia el motor del juego o hace falta un permiso nuevo del teléfono. El juego lo avisa.
- En iPhone con cuenta gratuita, **la firma de Apple vence a los 7 días** y hay que renovarla con Sideloadly o AltStore. Eso lo impone Apple y la actualización desde el juego no lo evita. Se hace encima, sin borrar, y se conserva todo.

## Cómo se arma

El workflow **Actualización del juego** compara cada cambio con la app instalada (Release `base-N`), empaqueta solo lo que cambió, lo firma con la misma firma del APK y lo publica en Releases. El teléfono comprueba la firma antes de instalar. Para publicar una versión, cambiá `v` en `data/version.json` y las novedades en `docs/NOVEDADES.txt`. Si se toca el motor, los permisos, `project.godot` o `src/core/boot.gd`, subí `akai/base` en `project.godot`: las dos apps se instalan otra vez.
