# LeviLauncher iOS — Development Roadmap

A living roadmap for **LeviLauncher iOS**, tracking upcoming features, mod runtime upgrades, UI/UX polish, and long-term ecosystem plans.

---

## Phase 1: Core Stability & Quality of Life (Short-Term)
- [ ] **Auto Minecraft Version Display Updater**
  - Automatically check Apple App Store / iTunes Lookup metadata (`https://apple.com`) on launcher startup.
  - Display a live **"New Update Available"** green badge and version banner on the Home tab whenever Mojang releases a newer Bedrock update.
- [ ] **Multi-Instance & Profile Manager**
  - Support isolated `games/com.mojang` profiles (e.g., *PvP / Shaders*, *TaCZ Modded*, *Vanilla Survival*) so switching versions never overwrites worlds or `options.txt`.
- [ ] **One-Tap `.mcpack` / `.mcaddon` / `.mcworld` Auto-Installer**
  - Register custom document types in `Info.plist` so tapping any Bedrock pack or world in Safari/Files opens LeviLauncher and installs it automatically.
- [ ] **Crash Log & Runtime Console Viewer**
  - Built-in log viewer capturing `LeviLaminaShim`, `TaCZBridge`, and `LiveContainerRunner` stdout/stderr with a one-tap **Copy Crash Report** button.

---

## Phase 2: Modding & Visual Engine Upgrades (Mid-Term)
- [ ] **Expanded `LeviLaminaShim` & `TaCZBridge` API**
  - Full custom item, firearm attachment, recoil, and reload animation bridging for Java-to-Bedrock `TaCZ` packs.
  - Safe dylib load-order manager (drag-to-reorder `.dylib` injection priority and toggle individual plugins without deleting them).
- [ ] **Shader & Resource Pack Compatibility Checker**
  - Detect RenderDragon / PBR / Deferred Technical Preview compatibility before launch and warn if a pack requires specific graphics toggles in `options.txt`.
- [ ] **In-Game Mod Menu (`LeviModMenu.dylib`) V2**
  - Custom HUD layout editor (drag FPS, CPS, Keystrokes, Coordinates, and Armor HUD elements directly on screen) + quick-save presets.

---

## Phase 3: Cloud Sync & Long-Term Ecosystem (Long-Term)
- [ ] **LeviLauncher Plus (Optional Supporter / Premium Tier)**
  - Keep all core launching, sideloading, mod injection, and local features **100% free** for everyone.
  - Optional Plus perks for supporters:
    - **Cloud Config & World Backup:** Sync `options.txt`, HUD layouts, and mod profiles across devices.
    - **Custom Accent Themes & Animated Launcher Banners:** Unlock extra UI themes beyond the default Dark Gray & Green palette.
    - **Curated Modpack Presets:** One-tap verified mod + shader + texture bundles tested for iPad performance.
    - **Priority Beta Builds & Supporter Badge.**
- [ ] **On-Device Certificate Renewal Reminders**
  - Track `.p12` / sideload signing expiration dates and send local iOS notifications before certificates expire.
