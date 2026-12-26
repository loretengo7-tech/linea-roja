# Instalar el juego en Android

El APK sale **listo para instalar**: no hace falta computadora, cuenta ni firma aparte.

1. En GitHub: **Releases → App 2.0 para instalar → `AkaiYoru-android.apk`**.
2. Pasale el APK al teléfono Android (Drive, WhatsApp como documento, cable o Quick Share).
3. Abrilo desde **Archivos**. Android pide permiso para "instalar apps desconocidas": aceptalo solo para esa app.
4. Si Play Protect avisa que no conoce la aplicación, tocá **Más detalles → Instalar de todas formas**. Avisa porque no viene de la tienda.

**Requisitos:** Android 7 o posterior y 64 bits. Recomendado: Vulkan y 4 GB de memoria o más. Sin Vulkan, el juego usa OpenGL: se ve la misma ciudad, con más contraste y bordes menos suaves.

## Actualizar

Desde la 1.5 se actualiza [desde el propio juego](ACTUALIZAR.md). Si alguna vez hace falta la app nueva:

Instalá el APK nuevo encima del anterior y la partida se conserva. Si Android dice que "la app no se instaló porque el paquete entra en conflicto", cambió la firma: hay que desinstalar la anterior, y **eso borra la partida**.

La firma no está en el repositorio. La crea el servidor de GitHub la primera vez y la guarda en la caché privada de Actions; una tarea cada 5 días evita que venza. Para no depender de esa caché, creá una firma propia y cargala como secretos `ANDROID_KEYSTORE_B64` y `ANDROID_KEYSTORE_PASSWORD` (alias `linearoja`) en **Settings → Secrets and variables → Actions**.

## Jugar con alguien de iPhone

1. Los dos teléfonos con **la misma versión** del juego. Si no coincide, el juego lo avisa.
2. Los dos en el mismo Wi-Fi, o uno conectado al internet compartido del otro.
3. En el juego: **Teléfono → Amigos**. Uno toca **Abrir mi ciudad** y el otro entra.
4. Para mandar plata: **Teléfono → Amigos → Mandar dinero**, o desde **Banco**.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| No aparece la ciudad del otro | Algunos Wi-Fi públicos aíslan los teléfonos entre sí: usá internet compartido |
| Va lento o calienta | La calidad Automática baja sola en unos segundos y lo recuerda. También podés fijar Bajo y 30 FPS. Para saber qué está pasando, activá **Ajustes → Mostrar FPS**: abajo a la izquierda salen los cuadros, la calidad en uso y el chip gráfico |
| Pantalla negra al abrir | El controlador de video es muy viejo: actualizá Android |
