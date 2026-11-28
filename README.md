# Super Bandicoot Racer Remake

App nativo **SwiftUI** para **CTR-Online on Mac** — la versión custom hecha por ti:

- **Interfaz propia**: tema oscuro "nitro" (naranja/rojo), estilo cuadrado, botón grande de jugar, pill de estado online y tab bar propia (Jugar / Ajustes).
- **Onboarding por pasos**: Idioma → Juego/Guardados → Menú principal, con transiciones deslizantes. Se puede repetir desde Ajustes.
- **Selección de carpetas con Finder**: botón "Seleccionar..." para juego y guardados, con opción "Usar por defecto".
- **Optimizada para hardware modesto**: launcher ligero (SwiftUI + Foundation, sin capas extra), lanza el juego en su propio proceso y no mantiene carga pesada.

## Qué hace

1. Lee/escribe ajustes en `~/Library/Application Support/ctrmac/settings.json`.
2. Al pulsar **Jugar**, arma el entorno del juego (`BB_*`, `VK_ICD_FILENAMES`, `ROSETTA_ADVERTISE_AVX`, …) igual que el launcher GTK4 del port y arranca `port/bin/CTR-Online` (o `out/gpu-mac/sacredfire`).

## Requisitos

- macOS 14+ (compilación), **15+ recomendado** para ejecutar el juego (Rosetta + AVX).
- El ejecutable del port (`CTR-Online on Mac.app/Contents/Resources/port/bin/CTR-Online`).

## Build

```sh
cd "Super Bandicoot Racer Remake"
swift build
swift run
```

## Ajustes disponibles

- Online (RyuNET): activar / apodo (`BB_ONLINE`, `BB_ONLINE_NAME`).
- Partida: carpeta del juego (`BB_GAME_DIR`), carpeta de saves (`BB_USER_DIR`), idioma.
- Presentación y render: pantalla completa, presentación (Mailbox/FIFO), frame stats, save log, MangoHud, validación Vulkan, borrado de shader cache.
- GPU (Mac): driver automático / KosmicKrisp / MoltenVK, GPU preferida, retención MoltenVK.

> La lógica de emulación (runtime PS4, renderer Vulkan/Metal, shaders, FSR) sigue siendo la del port.
> Esta app cubre la capa de interfaz y arranque, hecha a medida para tu MacBook Air M1.
