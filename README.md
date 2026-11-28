# Super Bandicoot Racer Remake

![Intro](Sources/ctrmac/Resources/intro.jpg)

Native **SwiftUI** app for **CTR-Online on Mac** — the custom version made for you:

- **Own interface**: dark "nitro" theme (orange/red), square style, big play button, own tab bar (Play / Settings).
- **Step onboarding**: Language → Game/Saves → Main menu, with sliding transitions. Can be repeated from Settings.
- **Folder selection with Finder**: "Select..." button for game and saves, with "Use default" option.
- **Optimized for modest hardware**: lightweight launcher (SwiftUI + Foundation, no extra layers), launches the game in its own process and does not keep heavy load.

## What it does

1. Reads/writes settings in `~/Library/Application Support/ctrmac/settings.json`.
2. When pressing **Play**, it assembles the game environment (`BB_*`, `VK_ICD_FILENAMES`, `ROSETTA_ADVERTISE_AVX`, …) like the GTK4 launcher of the port and starts `port/bin/CTR-Online` (or `out/gpu-mac/sacredfire`).

## Requirements

- **Mac with Apple Silicon (M1 or higher)** — including the 8 GB RAM MacBook Air M1.
- macOS 15+ recommended (running); macOS 14+ to build the app.

> The emulation logic (PS4 runtime, Vulkan/Metal renderer, shaders, FSR) is the port's.
> This app covers the interface and launch layer, custom-made for your MacBook Air M1.

## Credits

This project is a custom macOS launcher inspired by and built on top of:

- **[SacredFire](https://github.com/T3CHNOLOG1C/SacredFire)** — native Linux port of CTR Nitro-Fueled.
- **[CTR-NitroFueled-PC](https://github.com/GetLostIn/CTR-NitroFueled-PC)** — Windows build of SacredFire.
- **[OCTR](https://github.com/Ryu7w7/OCTR-NitroFueled-PC)** — the fork this project is based on.
- **[bbport](https://github.com/deadinside28/bloodborne_pc)** — native PS4 runtime design.
- **[shadPS4](https://github.com/shadps4-emu/shadPS4)** — PS4 graphics core and shader recompiler.
- **[Mesa / KosmicKrisp](https://github.com/KhronosGroup/MoltenVK)** — Vulkan on Metal.
- **[MoltenVK](https://github.com/KhronosGroup/MoltenVK)** — Vulkan on Metal (macOS 15 fallback).
- **[AMD FidelityFX](https://github.com/GPUOpen-Effects/FidelityFX-FSR)** — FSR 3.1 upscaling.
- **[LibAtrac9](https://github.com/Thealexbarney/LibAtrac9)** — ATRAC9 audio decoding.

The game itself (*Crash Team Racing Nitro-Fueled*) is © Activision Publishing, Inc. This project does not include any game files; users must provide their own legally obtained dump.
