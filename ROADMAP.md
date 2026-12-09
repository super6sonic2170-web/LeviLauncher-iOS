# LeviLauncher iOS — Development Roadmap

A living roadmap for **LeviLauncher iOS**, prioritizing **100% real, working functionality (zero UI-only stubs)** and everyday launcher essentials first, followed by custom `.leviiospack` mod packaging, guest app container execution, shader loaders, and long-term ecosystem goals.

---

## Phase 1: Real End-to-End Functionality & Core Launcher Essentials (Top Priority)
- [ ] **Zero-Placeholder Functional Audit (Every Button Must Work)**
  - Audit every screen and button (Home, Versions, Mods, Worlds/Content, CurseForge, Optimization, Settings) to guarantee real file I/O, real network calls, and real `options.txt` persistence—no mock data or dead buttons.
- [ ] **Auto Minecraft Version Display Updater**
  - Automatically check Apple App Store / iTunes Lookup metadata (`https://apple.com`) on launcher startup and via the manual refresh button.
  - Display a live **"New Update Available"** green badge and version banner on the Home tab whenever Mojang releases a newer Bedrock update (including `1.26.66.1`+).
- [x] ~~**Multi-Instance & Profile Manager**~~
  - ~~Support isolated `games/com.mojang` profiles (e.g., *PvP / HUD*, *TaCZ Modded*, *Shaders*, *Vanilla Survival*) so switching versions never overwrites worlds, servers, or `options.txt`.~~
- [x] ~~**One-Tap `.leviiospack` / `.mcpack` / `.mcaddon` / `.mcworld` Auto-Installer**~~
  - ~~Register custom document types in `Info.plist` so tapping any pack or world in Safari or the iOS Files app opens LeviLauncher and installs it automatically.~~
- [x] ~~**Microsoft / Xbox Live Account & Server Quick-Join**~~
  - ~~Preserve Xbox Live authentication tokens across guest app re-signs and support one-tap custom server/port quick-launch cards on the Home tab.~~
- [x] ~~**Screenshot & World Backup Manager**~~
  - ~~Built-in gallery for in-game screenshots plus one-tap `.zip` world backup and restore so sideload reinstalls never wipe survival worlds.~~
- [x] ~~**Persistent Settings (`options.txt`) & Universal File/Folder Picker**~~
  - ~~Sync all launcher toggles, mod configs, and selected versions to `Documents/options.txt` and `games/com.mojang/minecraftpe/options.txt`, with native `UIDocumentPicker` support for folders and packs.~~

---

## Phase 2: Custom `.leviiospack` Format, Guest App Execution & Pairing/JIT Helpers
- [ ] **Custom `.leviiospack` Mod Archive Format (`.zip` -> `.leviiospack`)**
  - Replace raw `.dylib`-only imports with a structured **`.leviiospack`** package (`.zip` renamed to `.leviiospack`) supporting rich customization:
    - `manifest.json`: Mod ID, name, version, author, description, target Minecraft Bedrock version, and custom UI settings schema (toggles, sliders, dropdowns, color pickers) rendered automatically in LeviLauncher's Mods tab.
    - `dylib/`: Compiled `arm64` `.dylib` binary(s) injected into `minecraftpe`.
    - `icon.png`: Custom mod thumbnail displayed in the launcher.
    - `packs/` (optional): Bundled `behavior_pack` / `resource_pack` auto-installed into `games/com.mojang/` alongside the dylib (ideal for `TaCZLevi` gun packs and custom UI mods).
- [ ] **Guest App Container & Dynamic `.dylib` Execution (`LiveContainer` Architecture)**
  - Align `LiveContainerRunner` and `MachOPatcher` with **[LiveContainer](https://github.com)** (`dlopen`, `LC_LOAD_DYLIB` patching, sandbox container isolation, and environment variable injection) so imported `minecraftpe.app` guest bundles launch and load injected `.dylib`s cleanly.
- [ ] **Built-In StikDebug JIT, Pairing & Notification Manager (`SideInstaller` & `StikDebug` Architecture)**
  - **Live JIT Status & StikDebug Helper:** Query real `csops` (`CS_DEBUGGED`) status, detect **[StikDebug](https://github.com)** (`stikdebug://`), and provide one-tap deep-link JIT attachment from the Home tab.
  - **Pairing File Manager:** Import, validate, and share `.mobiledevicepairing` files and check `LocalDevVPN` loopback readiness, modeled after **[SideInstaller](https://github.com)**.
  - **Local Notifications (`UNUserNotificationCenter`):** Schedule 7-day `.p12`/sideload certificate expiration warnings and background download/install completion alerts.
  - **On-Device `.dylib` Code-Signing:** Automatically sign every `.dylib` extracted from a `.leviiospack` with the user's active `.p12` certificate so iOS `dyld` loads them without code-signature crashes.
- [ ] **CurseForge Bedrock Desktop Browser & Auto-Importer Polish**
  - Ensure `https://curseforge.com` loads in full desktop layout and intercepts `.mcpack`/`.mcaddon`/`.mcworld`/`.leviiospack`/`.zip` downloads cleanly into `com.mojang` or `Mods`.
- [ ] **Crash Log & Runtime Console Viewer**
  - Built-in live log viewer capturing `dyld`, `LeviBoost`, `LeviLaminaShim`, and `LiveContainerRunner` stdout/stderr with a one-tap **Copy Crash Report** button.

---

## Phase 3: Performance Optimization & Shader Loaders
- [x] ~~**`LeviBoost.dylib` C++ Engine Optimizer & Rendering Engine Selector**~~
  - ~~Native `CADisplayLink` frame-pacing / V-Sync unlock, iOS Jetsam memory pressure watchdog, Apple Metal Performance HUD toggle, and Rendering Engine selector (`RenderDragon / Metal`, `Vulkan / MoltenVK`, `OpenGL / Java Shader Bridge`).~~
- [ ] **Bedrock Shader Loader (Minecraft Hynis-Style RenderDragon Pipeline)**
  - Direct `.mcpack` / RenderDragon `.material.bin` shader loader supporting custom skies, water reflections, shadows, and PBR/LabPBR packs without manual file replacement.
  - Pre-launch shader compatibility checker that automatically toggles required graphics flags in `options.txt` and warns about unsupported GPU/Metal features.
- [ ] **Java-Style Shader Loader (`Iris` / `OptiFine` GLSL-to-Metal Pipeline)**
  - Parse `shaders.properties` and Java-style shader packs (inspired by **Iris/Oculus**, **LeviMod**, and **[Horizon Pocket Edition (iOS)](https://github.com)**), translating GLSL uniforms/passes for Metal on iOS/iPadOS.
  - In-game shader settings menu (`LeviModMenu` Shader Options tab) to tweak shadow resolution, bloom, aurora/sky effects, and fog distance live.

---

## Phase 4: Upcoming Mods (`TaCZLevi`, `LeviMod` & `Horizon PE iOS` Ecosystem)
- [ ] **Timeless and Classics Zero (`TaCZ`) Full Bridge V2 (`TaCZLevi` iOS Port)**
  - Package `TaCZLevi` as a `.leviiospack` + `.mcaddon` bundle and read unconverted Java TaCZ gun packs directly from `Documents/mods/tacz/gunpacks/` (folder or `.zip`, attachments, refit screen, and `/tacz reload`) for Bedrock `1.26.66.1`.
- [ ] **Java-to-Bedrock Mod Bridge (`LeviMod` & `Horizon PE iOS` Compatibility)**
  - Expand `LeviLaminaShim` with common mod loader hooks, custom item/entity registration, and shared mod catalog patterns inspired by **[Horizon Pocket Edition (iOS)](https://github.com)** and **[LeviLaunchios](https://github.com)**.
- [ ] **Replay Mod / Camera Path Recorder (`ReplayBridge.dylib`)**
  - Record local gameplay packets and replay camera paths with smooth spline keyframes on iPad.
- [ ] **WorldEdit & Litematica Hologram Blueprints (`WorldEditShim.dylib` / `HoloBuild.dylib`)**
  - Fast brush, fill, `.mcstructure` clipboard tools, and translucent ghost block blueprints with layer checklists.
- [ ] **Minimap, Waypoints & FPS Optimizer (`LeviMap.dylib` / `LeviBoost.dylib`)**
  - Real-time surface/cave minimap, death waypoints, entity culling, and particle limiter for smooth FPS on iPad.
- [ ] **Safe Dylib Load-Order & Conflict Manager**
  - Drag-to-reorder `.leviiospack` injection priority, toggle individual plugins without deleting them, and auto-detect version mismatches.

---

## Phase 5: Cloud Sync & Long-Term Ecosystem
- [ ] **LeviLauncher Plus (Optional Supporter / Premium Tier)**
  - Keep all core launching, sideloading, mod injection, and local features **100% free** for everyone.
  - Optional Plus perks for supporters:
    - **Cloud Config & World Backup:** Sync `options.txt`, HUD layouts, and mod profiles across devices.
    - **Custom Accent Themes & Animated Launcher Banners:** Unlock extra UI themes beyond the default Dark Gray & Green palette.
    - **Curated Modpack & Shader Presets:** One-tap verified `.leviiospack` + shader bundles tested for iPad performance.
    - **Priority Beta Builds & Supporter Badge.**
- [ ] **On-Device Certificate Renewal Reminders**
  - Track `.p12` / sideload signing expiration dates and send local iOS notifications before certificates expire.

---

## References & Inspiration
- **[LiveContainer](https://github.com)** — Reference for running unsigned/guest iOS `.app` containers (`dlopen`, `LC_LOAD_DYLIB` Mach-O patching, sandbox isolation, and dynamic `.dylib` injection).
- **[SideInstaller](https://github.com)** — Reference for `.mobiledevicepairing` file management, `LocalDevVPN` checks, local `UNUserNotificationCenter` expiration alerts, and on-device `.p12`/`.dylib` signing.
- **[StikDebug](https://github.com)** — Reference for `csops` (`CS_DEBUGGED`) JIT status detection and `stikdebug://` URL-scheme JIT attachment.
- **[LeviLaunchios (Dylib-Based iOS Port)](https://github.com)** — Reference fork of `LiteLDev/LeviLauncher-Android` exploring dylib-only iOS injection, preloader resources, and Microsoft authentication flows.
- **[TaCZLevi (TaCZ-Bedrock for LeviLauncher)](https://github.com)** — Native C++ port of TaCZ 1.2.0 for LeviLauncher on Bedrock `1.26.66.1`, supporting `.levipack` + `.mcaddon` packaging and direct unconverted Java gun pack loading.
- **Horizon Pocket Edition (iOS) — Reference for iOS touch controls (Control Hub, Bridge button), Iris/OptiFine shader pack pipelines, and native iOS mod packaging workflows.
