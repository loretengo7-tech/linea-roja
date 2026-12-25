# Instalar el juego en el iPhone

El IPA sale **sin firmar**. iOS no instala aplicaciones sin firma, así que hay que firmarlo con tu Apple ID gratuito desde una computadora. No hace falta Mac ni pagar la cuenta de desarrollador.

Desde la 1.4 hace falta **iOS 16 o posterior** (se ve en Ajustes → General → Información). El iPhone 12 lo admite.

## Con Sideloadly (Windows o Mac)

1. En GitHub: **Releases → App 1.8 para instalar → `AkaiYoru-sin-firmar.ipa`**.
2. Instalá [Sideloadly](https://sideloadly.io). En Windows también pide iTunes e iCloud en las versiones de la web de Apple, no las de Microsoft Store.
3. Conectá el iPhone por USB y aceptá "Confiar en esta computadora".
4. Arrastrá el IPA a Sideloadly, escribí tu Apple ID y tocá **Start**.
5. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos →** tu Apple ID **→ Confiar**.
6. **Ajustes → Privacidad y seguridad → Modo desarrollador**, activalo y reiniciá.

## Con AltStore

1. Instalá AltServer en la computadora y AltStore en el iPhone desde [altstore.io](https://altstore.io).
2. Pasá el IPA al iPhone (Archivos, iCloud Drive o AirDrop).
3. En AltStore: **My Apps → +** y elegí el IPA.

## Límites de la cuenta gratuita (los impone Apple)

- La firma **vence a los 7 días**. Hay que volver a firmar; reinstalando encima se conservan récords y ajustes. AltStore la renueva solo si la computadora está encendida en la misma red.
- Hasta 3 aplicaciones instaladas de esta forma por dispositivo.
- Estas herramientas son de terceros. Si preferís no usar tu Apple ID principal, creá uno aparte.

## Actualizar

Desde la 1.4 las novedades se bajan [desde el propio juego](ACTUALIZAR.md). La firma de 7 días hay que seguir renovándola.

## Tus GIF en la tele

Guardá el GIF con **Compartir → Guardar en Archivos → En mi iPhone → Akai Yoru → tele**. En el juego, sentate frente a una tele: **Control remoto → Mis GIF → Actualizar**. También se puede pegar un enlace.

## Para jugar de a dos

Sirve igual si el otro teléfono es Android ([cómo instalarlo](INSTALAR_EN_ANDROID.md)). Los dos necesitan **la misma versión** del juego.

1. Los dos en el mismo Wi-Fi, o uno conectado al internet compartido del otro.
2. La primera vez, iOS pregunta por la red local: tocá **Permitir**. Si dijiste que no, se cambia en **Ajustes → Privacidad y seguridad → Red local**.
3. En el juego: **Teléfono → Amigos**. Uno toca **Abrir mi ciudad** y el otro entra.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| "No se puede verificar la app" | Falta el paso 5, o la firma venció |
| La app no abre y pide modo desarrollador | Paso 6 |
| El identificador ya está en uso | En Sideloadly, Advanced options, cambiá el bundle ID |
| Se calienta o va lento | La calidad Automática baja sola. También podés fijar Medio o Bajo, y 30 FPS |

Nunca subas al repositorio certificados, perfiles `.mobileprovision`, claves `.p12` ni contraseñas. El workflow no los necesita.
