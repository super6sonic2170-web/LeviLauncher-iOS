# LeviLauncher iOS — Development Roadmap

A living roadmap for **LeviLauncher iOS**, tracking upcoming features, new native/ported mods, shader compatibility, and long-term ecosystem plans.

---

## Phase 1: Core Stability & Quality of Life (Short-Term)
- [ ] **Auto Minecraft Version Display Updater**
  - Automatically check Apple App Store / iTunes Lookup metadata (`https://apple.com`) on launcher startup.
  - Display a live **"New Update Available"** green badge and version banner on the Home tab whenever Mojang releases a newer Bedrock update.
- [ ] **Multi-Instance & Profile Manager**
  - Support isolated `games/com.mojang` profiles (e.g., *PvP / HUD*, *TaCZ Modded*, *PBR Shaders*, *Vanilla Survival*) so switching versions never overwrites worlds or `options.txt`.
- [ ] **One-Tap `.mcpack` / `.mcaddon` / `.mcworld` Auto-Installer**
  - Register custom document types in `Info.plist` so tapping any Bedrock pack or world in Safari/Files opens LeviLauncher and installs it automatically.
- [ ] **Crash Log & Runtime Console Viewer**
  - Built-in log viewer capturing `LeviLaminaShim`, `TaCZBridge`, and `LiveContainerRunner` stdout/stderr with a one-tap **Copy Crash Report** button.

---

## Phase 2: Upcoming & Planned Mods (`LeviLaminaShim` & `TaCZBridge`)
- [ ] **Timeless and Classics Zero (`TaCZ`) Full Bridge V2**
  - Complete firearm attachment system (scopes, suppressors, extended mags), custom recoil curves, shell ejection, and reload animations for Bedrock.
- [ ] **Replay Mod / Camera Path Recorder (`ReplayBridge.dylib`)**
  - Record local gameplay packets and replay camera paths with smooth spline keyframes on iPad.
- [ ] **WorldEdit / Structure Builder (`WorldEditShim.dylib`)**
  - Fast brush, fill, copy/paste, and `.schem` / `.mcstructure` clipboard tools for creative building.
- [ ] **Litematica / Hologram Blueprints (`HoloBuild.dylib`)**
  - Render translucent ghost block blueprints in-world with layer-by-layer material checklists.
- [ ] **Minimap & Waypoints HUD (`LeviMap.dylib`)**
  - Real-time surface/cave minimap, death waypoints, entity radar, and biome indicator inside `LeviModMenu`.
- [ ] **Sodium / Bedrock FPS & Chunk Optimizer (`LeviBoost.dylib`)**
  - Entity culling, particle limiter, custom fog/render-distance slider, and reduced input latency for low-end and mid-range iPads.
- [ ] **Safe Dylib Load-Order & Conflict Manager**
  - Drag-to-reorder `.dylib` injection priority, toggle individual plugins on/off without deleting them, and auto-detect version mismatches.

---

## Phase 3: Shaders, HUD Customization & Long-Term Ecosystem
- [ ] **RenderDragon / PBR Shader Compatibility Checker**
  - Inspect resource packs for PBR/LabPBR/Deferred Technical Preview materials before launch and auto-configure `options.txt` toggles.
- [ ] **In-Game Mod Menu (`LeviModMenu.dylib`) V2**
  - Drag-and-drop HUD layout editor (position FPS, CPS, Keystrokes, Coordinates, Ping, and Armor HUD directly on screen) + quick-save presets.
- [ ] **LeviLauncher Plus (Optional Supporter / Premium Tier)**
  - Keep all core launching, sideloading, mod injection, and local features **100% free** for everyone.
  - Optional Plus perks for supporters:
    - **Cloud Config & World Backup:** Sync `options.txt`, HUD layouts, and mod profiles across devices.
    - **Custom Accent Themes & Animated Launcher Banners:** Unlock extra UI themes beyond the default Dark Gray & Green palette.
    - **Curated Modpack Presets:** One-tap verified mod + shader + texture bundles tested for iPad performance.
    - **Priority Beta Builds & Supporter Badge.**
- [ ] **On-Device Certificate Renewal Reminders**
  - Track `.p12` / sideload signing expiration dates and send local iOS notifications before certificates expire.
