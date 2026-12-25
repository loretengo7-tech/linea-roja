# Instalar el juego en PC (Windows 10 u 11 de 64 bits)

1. En GitHub: **Releases → App 1.8 para instalar → `AkaiYoru-PC-Windows.zip`**.
2. Clic derecho → **Extraer todo**. Abrilo siempre desde la carpeta extraída, no desde adentro del zip: el `.exe` y el `.pck` tienen que quedar juntos.
3. Abrí `AkaiYoru.exe`. Si Windows muestra "Windows protegió su PC", es porque el programa no tiene una firma paga: **Más información → Ejecutar de todas formas**. Hacelo solo con el archivo bajado de tu propio GitHub.

Hace falta una placa de video con Vulkan o DirectX 12 y los controladores al día. El juego elige la calidad según la placa; se cambia en **Ajustes**.

## Teclado y mouse

| Acción | Tecla |
|---|---|
| Moverse | W A S D |
| Mirar | Mouse |
| Correr / saltar / agacharse | Shift / Espacio / C |
| Usar lo que tenés adelante | E, F, Y |
| Soltar el mouse | Alt (mantener) |
| Teléfono, mochila, mapa | P, I, M |
| Gestos, cámara, menú | J, V, Esc |
| Sacar armas o poderes | X |
| Atacar / apuntar | Clic izquierdo / derecho |
| Recargar o tercer poder | R |
| Técnica definitiva | B |
| Cambiar arma | Rueda o Q (mantener) |
| Manejar | W A S D, Espacio freno de mano, Shift nitro |
| Luces, bocina, motor | L, H, G |
| Giros | Q, T |
| Enderezar el auto / cámara | R / C |
| Pantalla completa | F11 |

## Mando

| Acción | Botón |
|---|---|
| Moverse / mirar | Palancas |
| Saltar / agacharse | A / B |
| Usar | X, Y |
| Atacar / apuntar | RT / LT |
| Sacar arma / cambiar | RB / LB |
| Correr / técnica definitiva | Apretar palanca izquierda / derecha |
| Mapa, teléfono, mochila, recargar | Cruceta |
| Menú | Start |
| En los menús | La palanca mueve el puntero, A elige, B cierra |

Los mismos controles están en **Ajustes → Controles**.

## Partidas

Se guardan en `%APPDATA%\Godot\app_userdata\`, en la carpeta del juego. Reemplazar la carpeta del programa por una versión nueva no las toca. La partida del teléfono y la de la PC son distintas.

## Actualizar

Igual que en el teléfono: [desde el propio juego](ACTUALIZAR.md). La PC y los teléfonos no se pasan la actualización por Wi-Fi, porque el paquete es distinto.

## Jugar con los teléfonos

En el mismo Wi-Fi: teléfono del juego → **Amigos**. Windows pregunta una vez si dejás que el juego use la red: aceptá en redes privadas.

## Si no abre

- Ventana negra o error de Vulkan: abrilo con DirectX 12. En la carpeta del juego, escribí `cmd` en la barra de direcciones y ejecutá `AkaiYoru.exe --rendering-driver d3d12`.
- Va lento: **Ajustes → Calidad** más baja, y revisá en Windows que use la placa dedicada (Configuración → Pantalla → Gráficos).
