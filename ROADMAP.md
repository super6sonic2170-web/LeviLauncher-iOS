# LeviLauncher iOS — Development Roadmap

A living roadmap for **LeviLauncher iOS**, prioritizing everyday launcher essentials first, followed by core stability, mod execution, shader loaders, and long-term ecosystem goals.

---

## Phase 1: Core Launcher Essentials & Quality of Life (Top Priority)
- [ ] **Auto Minecraft Version Display Updater** *(In Progress — live App Store refresh & `1.26.6x` catalog update pending)*
  - Automatically check Apple App Store / iTunes Lookup metadata (`https://apple.com`) on launcher startup.
  - Display a live **"New Update Available"** green badge and version banner on the Home tab whenever Mojang releases a newer Bedrock update.
- [x] ~~**Multi-Instance & Profile Manager**~~
  - ~~Support isolated `games/com.mojang` profiles (e.g., *PvP / HUD*, *TaCZ Modded*, *Shaders*, *Vanilla Survival*) so switching versions never overwrites worlds, servers, or `options.txt`.~~
- [x] ~~**One-Tap `.mcpack` / `.mcaddon` / `.mcworld` Auto-Installer**~~
  - ~~Register custom document types in `Info.plist` so tapping any Bedrock pack or world in Safari or the iOS Files app opens LeviLauncher and installs it automatically.~~
- [x] ~~**Microsoft / Xbox Live Account & Server Quick-Join**~~
  - ~~Preserve Xbox Live authentication tokens across guest app re-signs and support one-tap custom server/port quick-launch cards on the Home tab.~~
- [x] ~~**Screenshot & World Backup Manager**~~
  - ~~Built-in gallery for in-game screenshots plus one-tap `.zip` world backup and restore so sideload reinstalls never wipe survival worlds.~~
- [x] ~~**Persistent Settings (`options.txt`) & Universal File/Folder Picker**~~
  - ~~Sync all launcher toggles, mod configs, and selected versions to `Documents/options.txt` and `games/com.mojang/minecraftpe/options.txt`, with native `UIDocumentPicker` support for folders and packs.~~

---

## Phase 2: Critical Bug Fixes & Successful Mod Execution
- [ ] **CurseForge Bedrock Browser & Auto-Importer Fix** *(In Progress — needs default Bedrock URL, desktop Safari layout & CDN download fix)*
  - Load `https://curseforge.com` directly in desktop layout and intercept `.mcpack`/`.mcaddon`/`.mcworld` downloads cleanly without errors.
- [ ] **End-to-End Mod Injection & Execution Verification**
  - Auto-sign every injected `.dylib` (`LeviModMenu`, `LeviLaminaShim`, `TaCZBridge`, `LeviBoost`) with the active `.p12` certificate so iOS `dyld` loads them without code-signature crashes.
  - Verify `LeviModMenu.dylib` floating overlay and HUD modules render reliably over `minecraftpe` in both portrait and landscape on iPad.
  - Validate ARM64 memory pattern scanning and JIT (`StikDebug` / SideStore JIT) execution for `LeviLaminaShim` and `TaCZBridge` on latest Bedrock versions.
- [ ] **UI Parity & Atlas Launcher Structure Alignment**
  - Match `LeviLauncher` UI layout, button actions, and `Atlas Launcher` `Info.plist` / guest app bundle structure.
- [ ] **Crash Log & Runtime Console Viewer**
  - Built-in log viewer capturing `dyld`, `LeviLaminaShim`, `TaCZBridge`, and `LiveContainerRunner` stdout/stderr with a one-tap **Copy Crash Report** button.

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

## Phase 4: Upcoming Mods (`LeviLaminaShim`, `LeviMod` & `Horizon PE iOS` Ecosystem)
- [ ] **Timeless and Classics Zero (`TaCZ`) Full Bridge V2**
  - Complete firearm attachment system (scopes, suppressors, extended mags), custom recoil curves, shell ejection, and reload animations for Bedrock.
- [ ] **Java-to-Bedrock Mod Bridge (`LeviMod` & `Horizon PE iOS` Compatibility)**
  - Expand `LeviLaminaShim` with common mod loader hooks, custom item/entity registration, and shared mod catalog patterns inspired by **[Horizon Pocket Edition (iOS)](https://github.com)** and **[LeviLaunchios](https://github.com)**.
- [ ] **Replay Mod / Camera Path Recorder (`ReplayBridge.dylib`)**
  - Record local gameplay packets and replay camera paths with smooth spline keyframes on iPad.
- [ ] **WorldEdit & Litematica Hologram Blueprints (`WorldEditShim.dylib` / `HoloBuild.dylib`)**
  - Fast brush, fill, `.mcstructure` clipboard tools, and translucent ghost block blueprints with layer checklists.
- [ ] **Minimap, Waypoints & FPS Optimizer (`LeviMap.dylib` / `LeviBoost.dylib`)**
  - Real-time surface/cave minimap, death waypoints, entity culling, and particle limiter for smooth FPS on iPad.
- [ ] **Safe Dylib Load-Order & Conflict Manager**
  - Drag-to-reorder `.dylib` injection priority, toggle individual plugins without deleting them, and auto-detect version mismatches.

---

## Phase 5: Cloud Sync & Long-Term Ecosystem
- [ ] **LeviLauncher Plus (Optional Supporter / Premium Tier)**
  - Keep all core launching, sideloading, mod injection, and local features **100% free** for everyone.
  - Optional Plus perks for supporters:
    - **Cloud Config & World Backup:** Sync `options.txt`, HUD layouts, and mod profiles across devices.
    - **Custom Accent Themes & Animated Launcher Banners:** Unlock extra UI themes beyond the default Dark Gray & Green palette.
    - **Curated Modpack & Shader Presets:** One-tap verified mod + shader bundles tested for iPad performance.
    - **Priority Beta Builds & Supporter Badge.**
- [ ] **On-Device Certificate Renewal Reminders**
  - Track `.p12` / sideload signing expiration dates and send local iOS notifications before certificates expire.

---

## References & Inspiration
- **[LeviLaunchios (Dylib-Based iOS Port)](https://github.com)** — Reference fork of `LiteLDev/LeviLauncher-Android` exploring dylib-only iOS injection, preloader resources, and Microsoft authentication flows.
- **[Horizon Pocket Edition (iOS)](https://github.com)** — Reference for iOS touch controls (Control Hub, Bridge button), Iris/OptiFine shader pack pipelines, and native iOS mod packaging workflows.
