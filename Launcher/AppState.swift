import SwiftUI
import UniformTypeIdentifiers

// Rendering Engine Options
enum RenderingEngine: String, CaseIterable, Identifiable {
    case renderDragonMetal = "render_dragon_metal"
    case vulkanMoltenVK = "vulkan_moltenvk"
    case openGLJavaBridge = "opengl_java_bridge"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .renderDragonMetal: return "RenderDragon / Metal (Default)"
        case .vulkanMoltenVK: return "Vulkan / MoltenVK"
        case .openGLJavaBridge: return "OpenGL / Java Shader Bridge"
        }
    }

    var description: String {
        switch self {
        case .renderDragonMetal: return "Native RenderDragon with Metal backend - best compatibility & performance"
        case .vulkanMoltenVK: return "Vulkan via MoltenVK translation layer - experimental"
        case .openGLJavaBridge: return "OpenGL ES via Java Shader Bridge - legacy support"
        }
    }

    var icon: String {
        switch self {
        case .renderDragonMetal: return "cpu.fill"
        case .vulkanMoltenVK: return "triangle.fill"
        case .openGLJavaBridge: return "rectangle.3.group.fill"
        }
    }
}

// TaCZLevi Integration Options
enum TaCZLeviFeature: String, CaseIterable, Identifiable {
    case levipack = "levipack"
    case mcaddon = "mcaddon"
    case gunpacks = "gunpacks"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .levipack: return "Native .levipack Module"
        case .mcaddon: return "Behavior + Resource Pack (.mcaddon)"
        case .gunpacks: return "Java Gun Packs (gunpacks/)"
        }
    }

    var description: String {
        switch self {
        case .levipack: return "TaCZLevi native mod package - loads directly without conversion"
        case .mcaddon: return "TaCZ behavior pack + resource pack bundle"
        case .gunpacks: return "Drop Java gun packs (.zip/folder) into mods/tacz/gunpacks/"
        }
    }

    var icon: String {
        switch self {
        case .levipack: return "cube.transparent.fill"
        case .mcaddon: return "doc.badge.plus"
        case .gunpacks: return "folder.fill.badge.gearshape"
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    // Selected tab index (0=Home, 1=Versions, 2=Mods, 3=Worlds, 4=Settings)
    @Published var selectedTab = 0

    // Version list and selected version
    @Published var versions: [MinecraftVersion] = []
    @Published var selectedVersion: MinecraftVersion? {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    // Module list (defined in LiveContainerRunner.swift)
    @Published var modules: [ModModule] = [] {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    // World list (defined in LiveContainerRunner.swift)
    @Published var worlds: [WorldItem] = []

    // .p12 certificate info (defined in LiveContainerRunner.swift)
    @Published var p12Info: P12CertificateInfo?

    // .p12 certificate data
    @Published var p12Data: Data?

    // .p12 certificate password
    @Published var p12Password = ""

    // Apple ID credentials for store downloading
    @Published var appleIdUsername = "" {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }
    @Published var appleIdPassword = ""

    // Status message for user feedback
    @Published var statusMessage = ""

    // Onboarding completion flag
    @Published var hasCompletedOnboarding = false {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    // Download state
    @Published var isDownloadingVersion = false
    @Published var downloadingVersion = ""
    @Published var downloadProgress: Double = 0

    // Apple ID auth state
    @Published var isAppleIDAuthenticated = false

    // Minecraft import state
    @Published var hasImportedMinecraft = false

    // Sound effects enabled
    @Published var soundEnabled = true {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    // MARK: - Options Manager
    @Published var options: [String: String] = [:] {
        didSet {
            if !isInitializing {
                saveOptionsToFile()
            }
        }
    }

    // Rendering Engine Selector (RenderDragon/Metal default, Vulkan/MoltenVK, OpenGL/Java Shader Bridge)
    @Published var renderingEngine: RenderingEngine = .renderDragonMetal {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    // Optimization Suite Toggles (synced with LeviBoost dylib)
    @Published var is120HzEnabled: Bool = true {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }
    @Published var isMemoryPressureReliefEnabled: Bool = true {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }
    @Published var isMetalHUDEnabled: Bool = false {
        didSet {
            if !isInitializing {
                saveOptions()
            }
        }
    }

    private let optionsFileName = "options.txt"

    private var optionsFileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(optionsFileName)
    }

    private var isInitializing = true

    // MARK: - Initialization

    init() {
        loadBuiltInVersions()
        loadBuiltInModules()
        loadOptionsFromFile()
        checkOnboardingStatus()
        isInitializing = false

        // Wire up notifications
        NotificationManager.shared.requestAuthorization()
        if let p12 = p12Info {
            NotificationManager.shared.scheduleCertificateExpiryWarning(expiryDate: p12.expirationDate)
        }
        NotificationManager.shared.scheduleJITReminder()
    }

    // MARK: - Options Persistence (options.txt)

    func loadOptionsFromFile() {
        let url = optionsFileURL
        guard let data = try? Data(contentsOf: url),
              let content = String(data: data, encoding: .utf8) else {
            // Initialize default options if file doesn't exist
            setInitialDefaultOptions()
            return
        }

        var loaded: [String: String] = [:]
        let lines = content.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
            let parts = trimmed.components(separatedBy: ":")
            if parts.count >= 2 {
                let key = parts[0].trimmingCharacters(in: .whitespaces)
                let val = parts.dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                loaded[key] = val
            }
        }

        // Restore from loaded options
        options = loaded

        // Restore selectedVersion
        if let versionStr = loaded["selectedVersion"],
           let version = versions.first(where: { $0.version == versionStr }) {
            selectedVersion = version
        }

        // Restore module states from options.txt (format: mod.<identifier>.enabled)
        for i in modules.indices {
            let enabledKey = "mod.\(modules[i].identifier).enabled"
            if let enabledStr = loaded[enabledKey] {
                modules[i].isEnabled = (enabledStr == "true")
            }
            // Restore all mod config values
            for (key, val) in loaded where key.hasPrefix("mod.\(modules[i].identifier).") {
                options[key] = val
            }
        }

        // Restore soundEnabled
        if let soundStr = loaded["game.sound_enabled"] {
            soundEnabled = (soundStr == "true")
        }

        // Restore hasCompletedOnboarding
        if let onboardingStr = loaded["game.onboarding_completed"] {
            hasCompletedOnboarding = (onboardingStr == "true")
        }

        // Restore appleIdUsername
        if let username = loaded["appleId.username"] {
            appleIdUsername = username
        }

        // Restore renderingEngine
        if let engineStr = loaded["game.rendering_engine"],
           let engine = RenderingEngine(rawValue: engineStr) {
            renderingEngine = engine
        }

        // Restore optimization toggles
        if let str = loaded["game.120hz_enabled"] {
            is120HzEnabled = (str == "true")
        }
        if let str = loaded["game.memory_pressure_relief_enabled"] {
            isMemoryPressureReliefEnabled = (str == "true")
        }
        if let str = loaded["game.metal_hud_enabled"] {
            isMetalHUDEnabled = (str == "true")
        }

        // Sync all modules to UserDefaults
        syncAllModulesToUserDefaults()
    }

    func saveOptions() {
        saveOptionsToFile()
        saveToUserDefaults()
        saveToMinecraftOptionsTxt()

        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            LeviPackManager.shared.syncActiveModules(modules: modules, docs: docs)
        }
    }

    func saveOptionsToFile() {
        let url = optionsFileURL
        var lines: [String] = ["# LeviLauncher Options & Mod Configs", "# Auto-generated - do not edit manually while running", ""]

        // Save core settings
        if let selected = selectedVersion {
            lines.append("selectedVersion:\(selected.version)")
        }
        lines.append("game.sound_enabled:\(soundEnabled ? "true" : "false")")
        lines.append("game.onboarding_completed:\(hasCompletedOnboarding ? "true" : "false")")
        lines.append("game.rendering_engine:\(renderingEngine.rawValue)")
        lines.append("game.120hz_enabled:\(is120HzEnabled ? "true" : "false")")
        lines.append("game.memory_pressure_relief_enabled:\(isMemoryPressureReliefEnabled ? "true" : "false")")
        lines.append("game.metal_hud_enabled:\(isMetalHUDEnabled ? "true" : "false")")
        lines.append("appleId.username:\(appleIdUsername)")

        // Save all mod states and configs
        for mod in modules {
            lines.append("mod.\(mod.identifier).enabled:\(mod.isEnabled ? "true" : "false")")
        }

        // Save all options (mod configs, etc.)
        for (key, val) in options.sorted(by: { $0.key < $1.key }) {
            // Skip keys already saved above
            if !key.hasPrefix("mod.") || !key.hasSuffix(".enabled") {
                lines.append("\(key):\(val)")
            }
        }

        let content = lines.joined(separator: "\n")
        try? content.write(to: url, atomically: true, encoding: .utf8)
    }

    func saveToUserDefaults() {
        let defaults = UserDefaults.standard
        defaults.set(soundEnabled, forKey: "game.sound_enabled")
        defaults.set(hasCompletedOnboarding, forKey: "game.onboarding_completed")
        defaults.set(appleIdUsername, forKey: "appleId.username")
        defaults.set(renderingEngine.rawValue, forKey: "game.rendering_engine")
        defaults.set(is120HzEnabled, forKey: "game.120hz_enabled")
        defaults.set(isMemoryPressureReliefEnabled, forKey: "game.memory_pressure_relief_enabled")
        defaults.set(isMetalHUDEnabled, forKey: "game.metal_hud_enabled")
        if let selected = selectedVersion {
            defaults.set(selected.version, forKey: "selectedVersion")
        }
        for mod in modules {
            defaults.set(mod.isEnabled, forKey: "levi_mod_\(mod.identifier)")
        }
        defaults.synchronize()
    }

    func saveToMinecraftOptionsTxt() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let mcOptionsURL = docs.appendingPathComponent("games/com.mojang/minecraftpe/options.txt")
        try? FileManager.default.createDirectory(at: mcOptionsURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        var lines: [String] = ["# Minecraft Bedrock Options (synced from LeviLauncher)"]
        // Write sound setting
        lines.append("sound_enabled:\(soundEnabled ? "true" : "false")")
        // Write all mod configs that Minecraft might read
        for (key, val) in options {
            if key.hasPrefix("mod.") {
                lines.append("\(key):\(val)")
            }
        }
        let content = lines.joined(separator: "\n")
        try? content.write(to: mcOptionsURL, atomically: true, encoding: .utf8)
    }

    private func setInitialDefaultOptions() {
        var defaults: [String: String] = [
            "game.sound_enabled": "true",
            "game.auto_login": "false",
            "game.rendering_engine": RenderingEngine.renderDragonMetal.rawValue
        ]
        // Default configs for all 22 mods
        let defaultModConfigs: [String: [String: String]] = [
            "motion_blur": ["blur_amount": "50", "enabled": "false"],
            "zoom_module": ["zoom_fov": "30", "keybind": "C", "enabled": "false"],
            "custom_crosshair": ["size": "16", "color": "#00FF00", "enabled": "false"],
            "hit_color": ["red": "255", "green": "0", "blue": "0", "enabled": "false"],
            "no_hurt_cam": ["enabled": "false"],
            "freelook": ["smooth": "true", "enabled": "false"],
            "fps_counter": ["scale": "100", "background": "true", "enabled": "false"],
            "cps_counter": ["show_right": "false", "enabled": "false"],
            "keystrokes_hud": ["show_mouse": "true", "enabled": "false"],
            "combo_counter": ["reset_time": "2", "enabled": "false"],
            "clock": ["format_24h": "false", "enabled": "false"],
            "server_ip": ["show_port": "true", "enabled": "false"],
            "fullbright": ["enabled": "false"],
            "armor_hud": ["vertical": "false", "enabled": "false"],
            "potion_hud": ["timers": "true", "enabled": "false"],
            "coordinates_hud": ["show_nether": "true", "enabled": "false"],
            "ping_counter": ["text_mode": "false", "enabled": "false"],
            "auto_gg": ["message": "GG all!", "enabled": "false"],
            "toggle_sprint": ["fly_boost": "false", "enabled": "false"],
            "player_list": ["show_health": "true", "show_gamemode": "true", "enabled": "false"],
            "chat_colors": ["enabled": "false"]
        ]
        for (modId, configs) in defaultModConfigs {
            for (k, v) in configs {
                defaults["mod.\(modId).\(k)"] = v
            }
        }
        options = defaults
    }

    // MARK: - Built-in Data

    private func loadBuiltInVersions() {
        versions = [
            // Latest versions (Minecraft 1.26.66.1+ for TaCZLevi compatibility)
            MinecraftVersion(version: "1.26.66.1", displayName: "Minecraft 1.26.66.1", releaseDate: "Dec 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.62", displayName: "Minecraft 1.26.62", releaseDate: "Nov 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.60", displayName: "Minecraft 1.26.60", releaseDate: "Nov 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.52", displayName: "Minecraft 1.26.52", releaseDate: "Aug 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.40", displayName: "Minecraft 1.26.40", releaseDate: "Jul 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.20", displayName: "Minecraft 1.26.20", releaseDate: "Jun 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.26.0", displayName: "Minecraft 1.26.0 (2026 Preview)", releaseDate: "Jul 2026", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.132", displayName: "Minecraft 1.21.132", releaseDate: "Jul 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.120", displayName: "Minecraft 1.21.120", releaseDate: "Jun 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.100", displayName: "Minecraft 1.21.100", releaseDate: "May 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.80", displayName: "Minecraft 1.21.80", releaseDate: "Apr 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.70", displayName: "Minecraft 1.21.70", releaseDate: "Mar 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.60", displayName: "Minecraft 1.21.60", releaseDate: "Feb 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.51", displayName: "Minecraft 1.21.51", releaseDate: "Jan 2025", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.50", displayName: "Minecraft 1.21.50", releaseDate: "Dec 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.44", displayName: "Minecraft 1.21.44", releaseDate: "Nov 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.43", displayName: "Minecraft 1.21.43", releaseDate: "Oct 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.42", displayName: "Minecraft 1.21.42", releaseDate: "Oct 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.41", displayName: "Minecraft 1.21.41", releaseDate: "Sep 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.40", displayName: "Minecraft 1.21.40", releaseDate: "Sep 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.30", displayName: "Minecraft 1.21.30", releaseDate: "Aug 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.20", displayName: "Minecraft 1.21.20", releaseDate: "Jul 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.10", displayName: "Minecraft 1.21.10", releaseDate: "Jun 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.21.0", displayName: "Minecraft 1.21.0 (Tricky Trials)", releaseDate: "Jun 2024", isDownloaded: false, installPath: nil),
            MinecraftVersion(version: "1.20.81", displayName: "Minecraft 1.20.81", releaseDate: "May 2024", isDownloaded: false, installPath: nil),
        ]
    }

    private func loadBuiltInModules() {
        // Built-in dylibs - TaCZLevi native integration (replaces TaCZBridge)
        let builtInDylibs: [ModModule] = [
            ModModule(identifier: "LeviModMenu",
                     name: "LeviModMenu",
                     version: "1.0.0",
                     author: "LeviLauncher Team",
                     description: "In-game floating mod menu with Visuals, HUD, and Packet tabs",
                     isEnabled: false,
                     loadOrder: 0,
                     filePath: ""),
            ModModule(identifier: "LeviLaminaShim",
                     name: "LeviLaminaShim",
                     version: "1.0.0",
                     author: "LeviLauncher Team",
                     description: "Lamina compatibility shim for native mod loading",
                     isEnabled: true,
                     loadOrder: 1,
                     filePath: ""),
            ModModule(identifier: "TaCZLevi",
                     name: "Timeless and Classics Zero (TaCZ) - Native iOS",
                     version: "1.2.0-beta.1",
                     author: "MCModderAnchor / LiteLDev",
                     description: "Native C++ port of TaCZ 1.2.0 for Minecraft 1.26.66.1. Loads Java gun packs directly (no conversion). Features: 3D firearms, attachments, ballistics, refit screen, gun workbench, ammo boxes, PBR rendering. Requires .levipack + .mcaddon installation.",
                     isEnabled: false,
                     loadOrder: 2,
                     filePath: ""),
        ]

        // Standard modules (19 modules from ModuleManager.hpp SDKBridge::initDefaults)
        let standardModules: [ModModule] = [
            ModModule(identifier: "motion_blur",
                     name: "Motion Blur",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Adds smooth motion blur effect to camera movement",
                     isEnabled: false,
                     loadOrder: 10,
                     filePath: ""),
            ModModule(identifier: "zoom_module",
                     name: "Zoom",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Hold key to zoom in (OptiFine-style zoom)",
                     isEnabled: false,
                     loadOrder: 11,
                     filePath: ""),
            ModModule(identifier: "custom_crosshair",
                     name: "Custom Crosshair",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Customizable crosshair styles and colors",
                     isEnabled: false,
                     loadOrder: 12,
                     filePath: ""),
            ModModule(identifier: "hit_color",
                     name: "Hit Color",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Color feedback when hitting entities",
                     isEnabled: false,
                     loadOrder: 13,
                     filePath: ""),
            ModModule(identifier: "no_hurt_cam",
                     name: "No Hurt Camera",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Disables camera shake on damage",
                     isEnabled: false,
                     loadOrder: 14,
                     filePath: ""),
            ModModule(identifier: "freelook",
                     name: "Freelook",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Look around without moving the camera",
                     isEnabled: false,
                     loadOrder: 15,
                     filePath: ""),
            ModModule(identifier: "fps_counter",
                     name: "FPS Counter",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows current frames per second",
                     isEnabled: false,
                     loadOrder: 16,
                     filePath: ""),
            ModModule(identifier: "cps_counter",
                     name: "CPS Counter",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows clicks per second",
                     isEnabled: false,
                     loadOrder: 17,
                     filePath: ""),
            ModModule(identifier: "keystrokes_hud",
                     name: "Keystrokes HUD",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows pressed keys on screen (WASD + Space + Shift)",
                     isEnabled: false,
                     loadOrder: 18,
                     filePath: ""),
            ModModule(identifier: "combo_counter",
                     name: "Combo Counter",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows hit combo count in combat",
                     isEnabled: false,
                     loadOrder: 19,
                     filePath: ""),
            ModModule(identifier: "clock",
                     name: "Clock",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Real-time clock display",
                     isEnabled: false,
                     loadOrder: 20,
                     filePath: ""),
            ModModule(identifier: "server_ip",
                     name: "Server IP",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows current server IP address",
                     isEnabled: false,
                     loadOrder: 21,
                     filePath: ""),
            ModModule(identifier: "fullbright",
                     name: "Fullbright",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Removes darkness (max brightness at all times)",
                     isEnabled: false,
                     loadOrder: 22,
                     filePath: ""),
            ModModule(identifier: "armor_hud",
                     name: "Armor HUD",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows armor durability and status",
                     isEnabled: false,
                     loadOrder: 23,
                     filePath: ""),
            ModModule(identifier: "potion_hud",
                     name: "Potion HUD",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows active potion effects with timers",
                     isEnabled: false,
                     loadOrder: 24,
                     filePath: ""),
            ModModule(identifier: "coordinates_hud",
                     name: "Coordinates HUD",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows current XYZ coordinates",
                     isEnabled: false,
                     loadOrder: 25,
                     filePath: ""),
            ModModule(identifier: "ping_counter",
                     name: "Ping Counter",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Shows network latency to server",
                     isEnabled: false,
                     loadOrder: 26,
                     filePath: ""),
            ModModule(identifier: "auto_gg",
                     name: "Auto GG",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Automatically says 'GG' on game end",
                     isEnabled: false,
                     loadOrder: 27,
                     filePath: ""),
            ModModule(identifier: "toggle_sprint",
                     name: "Toggle Sprint",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Toggles sprint instead of holding",
                     isEnabled: false,
                     loadOrder: 28,
                     filePath: ""),
            ModModule(identifier: "player_list",
                     name: "Player List",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Enhanced player list with health and gamemode",
                     isEnabled: false,
                     loadOrder: 29,
                     filePath: ""),
            ModModule(identifier: "chat_colors",
                     name: "Chat Colors",
                     version: "1.0.0",
                     author: "LeviLauncher",
                     description: "Colorized chat messages and formatting",
                     isEnabled: false,
                     loadOrder: 30,
                     filePath: ""),
        ]

        modules = builtInDylibs + standardModules
        syncAllModulesToUserDefaults()
    }

    // MARK: - NSUserDefaults Sync

    /// Syncs a single module's enabled state to NSUserDefaults (key: "levi_mod_<id>")
    func syncModuleToUserDefaults(_ mod: ModModule) {
        let defaults = UserDefaults.standard
        let key = "levi_mod_\(mod.identifier)"
        defaults.set(mod.isEnabled, forKey: key)
        defaults.synchronize()
    }

    /// Syncs all modules to NSUserDefaults
    func syncAllModulesToUserDefaults() {
        let defaults = UserDefaults.standard
        for mod in modules {
            let key = "levi_mod_\(mod.identifier)"
            defaults.set(mod.isEnabled, forKey: key)
        }
        defaults.synchronize()
    }

    /// Loads all modules from NSUserDefaults
    func loadModulesFromUserDefaults() {
        let defaults = UserDefaults.standard
        for i in modules.indices {
            let key = "levi_mod_\(modules[i].identifier)"
            if defaults.object(forKey: key) != nil {
                modules[i].isEnabled = defaults.bool(forKey: key)
            }
        }
    }

    // MARK: - Content Importing

    /// Import .mcworld, .mcpack, .mcaddon, .levipack, or .dylib files into Documents/
    func importContent(from urls: [URL]) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            statusMessage = "Failed to access Documents directory"
            return
        }

        var importedCount = 0
        var errors: [String] = []

        for url in urls {
            guard url.startAccessingSecurityScopedResource() else {
                errors.append("No access to \(url.lastPathComponent)")
                continue
            }
            defer { url.stopAccessingSecurityScopedResource() }

            let ext = url.pathExtension.lowercased()

            do {
                switch ext {
                case "mcworld":
                    try importWorld(url: url, docs: docs)
                    importedCount += 1
                case "mcpack":
                    try importBehaviorPack(url: url, docs: docs)
                    importedCount += 1
                case "mcaddon":
                    try importAddon(url: url, docs: docs)
                    importedCount += 1
                case "levipack":
                    try importLeviPack(url: url, docs: docs)
                    importedCount += 1
                case "dylib":
                    try importDylib(url: url, docs: docs)
                    importedCount += 1
                default:
                    errors.append("Unsupported file type: \(ext)")
                }
            } catch {
                errors.append("\(url.lastPathComponent): \(error.localizedDescription)")
            }
        }

        refreshWorlds()
        refreshModules()

        if importedCount > 0 {
            statusMessage = "Successfully imported \(importedCount) item(s)"
        }
        if !errors.isEmpty {
            statusMessage += errors.isEmpty ? "" : "\nErrors: \(errors.joined(separator: "; "))"
        }
    }

    private func importWorld(url: URL, docs: URL) throws {
        let worldsDir = docs.appendingPathComponent("games/com.mojang/minecraftWorlds", isDirectory: true)
        try FileManager.default.createDirectory(at: worldsDir, withIntermediateDirectories: true)

        // .mcworld is a zip file containing a world folder
        let tempDir = docs.appendingPathComponent("TempImport_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Use MiniZip to extract
        try MiniZip.unzip(fileAt: url, to: tempDir)

        // Find the world folder (should contain level.dat)
        let contents = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
        var worldFolder: URL?
        for item in contents {
            if item.hasDirectoryPath {
                let levelDat = item.appendingPathComponent("level.dat")
                if FileManager.default.fileExists(atPath: levelDat.path) {
                    worldFolder = item
                    break
                }
            }
        }

        guard let worldFolder = worldFolder else {
            throw NSError(domain: "ImportError", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "No valid world found in .mcworld"])
        }

        // Copy to minecraftWorlds with unique name
        let destName = uniqueWorldName(baseName: worldFolder.lastPathComponent, in: worldsDir)
        let destURL = worldsDir.appendingPathComponent(destName, isDirectory: true)

        try FileManager.default.copyItem(at: worldFolder, to: destURL)
    }

    private func importBehaviorPack(url: URL, docs: URL) throws {
        let packsDir = docs.appendingPathComponent("games/com.mojang/behavior_packs", isDirectory: true)
        try FileManager.default.createDirectory(at: packsDir, withIntermediateDirectories: true)

        let tempDir = docs.appendingPathComponent("TempImport_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer { try? FileManager.default.removeItem(at: tempDir) }

        try MiniZip.unzip(fileAt: url, to: tempDir)

        // Find pack folder (contains manifest.json)
        let contents = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
        var packFolder: URL?
        for item in contents {
            if item.hasDirectoryPath {
                let manifest = item.appendingPathComponent("manifest.json")
                if FileManager.default.fileExists(atPath: manifest.path) {
                    packFolder = item
                    break
                }
            }
        }

        guard let packFolder = packFolder else {
            throw NSError(domain: "ImportError", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "No valid behavior pack found in .mcpack"])
        }

        let destName = uniquePackName(baseName: packFolder.lastPathComponent, in: packsDir)
        let destURL = packsDir.appendingPathComponent(destName, isDirectory: true)

        try FileManager.default.copyItem(at: packFolder, to: destURL)
    }

    private func importAddon(url: URL, docs: URL) throws {
        let behaviorDir = docs.appendingPathComponent("games/com.mojang/behavior_packs", isDirectory: true)
        let resourceDir = docs.appendingPathComponent("games/com.mojang/resource_packs", isDirectory: true)
        try FileManager.default.createDirectory(at: behaviorDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: resourceDir, withIntermediateDirectories: true)

        let tempDir = docs.appendingPathComponent("TempImport_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer { try? FileManager.default.removeItem(at: tempDir) }

        try MiniZip.unzip(fileAt: url, to: tempDir)

        // .mcaddon contains both behavior_packs/ and resource_packs/ folders
        let contents = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)

        for item in contents where item.hasDirectoryPath {
            let folderName = item.lastPathComponent
            if folderName == "behavior_packs" {
                let packs = try FileManager.default.contentsOfDirectory(at: item, includingPropertiesForKeys: nil)
                for pack in packs where pack.hasDirectoryPath {
                    let destName = uniquePackName(baseName: pack.lastPathComponent, in: behaviorDir)
                    let destURL = behaviorDir.appendingPathComponent(destName, isDirectory: true)
                    try FileManager.default.copyItem(at: pack, to: destURL)
                }
            } else if folderName == "resource_packs" {
                let packs = try FileManager.default.contentsOfDirectory(at: item, includingPropertiesForKeys: nil)
                for pack in packs where pack.hasDirectoryPath {
                    let destName = uniquePackName(baseName: pack.lastPathComponent, in: resourceDir)
                    let destURL = resourceDir.appendingPathComponent(destName, isDirectory: true)
                    try FileManager.default.copyItem(at: pack, to: destURL)
                }
            }
        }
    }

    private func importDylib(url: URL, docs: URL) throws {
        // Import .dylib to Mods/ directory for manual loading
        let modsDir = docs.appendingPathComponent("Mods", isDirectory: true)
        try FileManager.default.createDirectory(at: modsDir, withIntermediateDirectories: true)

        let destURL = modsDir.appendingPathComponent(url.lastPathComponent)
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.copyItem(at: url, to: destURL)
    }

    /// Import TaCZLevi native .levipack mod package
    private func importLeviPack(url: URL, docs: URL) throws {
        // .levipack is a native mod package - copy to Mods/ directory
        let modsDir = docs.appendingPathComponent("Mods", isDirectory: true)
        try FileManager.default.createDirectory(at: modsDir, withIntermediateDirectories: true)

        let destURL = modsDir.appendingPathComponent(url.lastPathComponent)
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.copyItem(at: url, to: destURL)

        // Also create gunpacks directory structure for TaCZLevi
        let taczModDir = modsDir.appendingPathComponent("tacz", isDirectory: true)
        let gunpacksDir = taczModDir.appendingPathComponent("gunpacks", isDirectory: true)
        try FileManager.default.createDirectory(at: gunpacksDir, withIntermediateDirectories: true)
    }

    /// Import a Minecraft app folder or com.mojang data folder
    func importMinecraftFolder(from url: URL) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            statusMessage = "Failed to access Documents directory"
            return
        }

        guard url.startAccessingSecurityScopedResource() else {
            statusMessage = "No access to selected folder"
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }

        // Check if it's a Minecraft app / Payload folder (contains minecraftpe binary or Info.plist)
        let contents = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        let hasMinecraftBinary = contents.contains { $0.lastPathComponent == "minecraftpe" }
        let hasInfoPlist = contents.contains { $0.lastPathComponent == "Info.plist" }
        let hasComMojang = contents.contains { $0.lastPathComponent == "com.mojang" }
        let hasMinecraftWorlds = contents.contains { $0.lastPathComponent == "minecraftWorlds" }
        let hasResourcePacks = contents.contains { $0.lastPathComponent == "resource_packs" }
        let hasBehaviorPacks = contents.contains { $0.lastPathComponent == "behavior_packs" }
        let hasOptionsTxt = contents.contains { $0.lastPathComponent == "options.txt" }

        if hasMinecraftBinary || hasInfoPlist {
            // It's a Minecraft app folder - copy to GuestApps/minecraftpe.app/
            let guestAppsDir = docs.appendingPathComponent("GuestApps", isDirectory: true)
            let targetAppDir = guestAppsDir.appendingPathComponent("minecraftpe.app", isDirectory: true)
            try? FileManager.default.removeItem(at: targetAppDir)
            try? FileManager.default.createDirectory(at: guestAppsDir, withIntermediateDirectories: true)

            do {
                try FileManager.default.copyItem(at: url, to: targetAppDir)
                statusMessage = "Successfully imported Minecraft app to GuestApps/minecraftpe.app"
                hasImportedMinecraft = true

                // Mark the first version as downloaded and select it
                if let idx = versions.firstIndex(where: { !$0.isDownloaded }) {
                    versions[idx].isDownloaded = true
                    versions[idx].installPath = targetAppDir.path
                    selectedVersion = versions[idx]
                }
            } catch {
                statusMessage = "Failed to import Minecraft app: \(error.localizedDescription)"
            }
        } else if hasComMojang || hasMinecraftWorlds || hasResourcePacks || hasBehaviorPacks || hasOptionsTxt {
            // It's a com.mojang / Minecraft data folder
            let targetDir = docs.appendingPathComponent("games/com.mojang", isDirectory: true)

            do {
                if FileManager.default.fileExists(atPath: targetDir.path) {
                    try FileManager.default.removeItem(at: targetDir)
                }
                try FileManager.default.copyItem(at: url, to: targetDir)
                statusMessage = "Successfully imported com.mojang folder with worlds, packs, and options.txt"
                hasImportedMinecraft = true
                refreshWorlds()
            } catch {
                statusMessage = "Failed to import folder: \(error.localizedDescription)"
            }
        } else {
            statusMessage = "Selected folder doesn't appear to be a valid Minecraft app or data folder"
        }
    }

    private func uniqueWorldName(baseName: String, in dir: URL) -> String {
        var name = baseName
        var counter = 1
        while FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path) {
            name = "\(baseName)_\(counter)"
            counter += 1
        }
        return name
    }

    private func uniquePackName(baseName: String, in dir: URL) -> String {
        var name = baseName
        var counter = 1
        while FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path) {
            name = "\(baseName)_\(counter)"
            counter += 1
        }
        return name
    }

    // MARK: - Refresh Helpers

    func refreshWorlds() {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let worldsDir = docs.appendingPathComponent("games/com.mojang/minecraftWorlds", isDirectory: true)

        var found: [WorldItem] = []
        if let contents = try? FileManager.default.contentsOfDirectory(at: worldsDir, includingPropertiesForKeys: [.fileSizeKey, .creationDateKey], options: [.skipsHiddenFiles]) {
            for item in contents where item.hasDirectoryPath {
                let levelDat = item.appendingPathComponent("level.dat")
                if FileManager.default.fileExists(atPath: levelDat.path) {
                    let attrs = try? FileManager.default.attributesOfItem(atPath: item.path)
                    let size = (attrs?[.size] as? Int64) ?? 0
                    let date = (attrs?[.creationDate] as? Date) ?? Date()
                    found.append(WorldItem(folderName: item.lastPathComponent,
                                          displayName: item.lastPathComponent,
                                          lastPlayed: date,
                                          sizeBytes: size))
                }
            }
        }
        worlds = found.sorted { $0.lastPlayed > $1.lastPlayed }
    }

    func refreshModules() {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let modsDir = docs.appendingPathComponent("Mods", isDirectory: true)

        var found: [ModModule] = []
        if let contents = try? FileManager.default.contentsOfDirectory(at: modsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for item in contents where item.pathExtension == "dylib" {
                let name = item.deletingPathExtension().lastPathComponent
                found.append(ModModule(identifier: name,
                                      name: name,
                                      version: "1.0.0",
                                      author: "Imported",
                                      description: "Manually imported dylib module",
                                      isEnabled: false,
                                      loadOrder: found.count + modules.count,
                                      filePath: item.path))
            }
        }
        // Append imported modules to built-in modules (preserve built-in ones)
        let builtInCount = modules.filter { $0.filePath.isEmpty }.count
        modules = Array(modules.prefix(builtInCount)) + found
        loadModulesFromUserDefaults()
    }

    // MARK: - Onboarding

    private func checkOnboardingStatus() {
        let defaults = UserDefaults.standard
        hasCompletedOnboarding = defaults.bool(forKey: "levi_onboarding_completed")
    }

    func completeOnboarding() {
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: "levi_onboarding_completed")
        defaults.synchronize()
        hasCompletedOnboarding = true
    }

    func resetOnboarding() {
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: "levi_onboarding_completed")
        defaults.synchronize()
        hasCompletedOnboarding = false
    }

    // MARK: - Content Count Properties (for Home Dashboard)

    var resourcePackCount: Int {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return 0 }
        let resourcePacksDir = docs.appendingPathComponent("games/com.mojang/resource_packs", isDirectory: true)
        guard let contents = try? FileManager.default.contentsOfDirectory(at: resourcePacksDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return 0 }
        return contents.filter { $0.hasDirectoryPath }.count
    }

    var behaviorPackCount: Int {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return 0 }
        let behaviorPacksDir = docs.appendingPathComponent("games/com.mojang/behavior_packs", isDirectory: true)
        guard let contents = try? FileManager.default.contentsOfDirectory(at: behaviorPacksDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return 0 }
        return contents.filter { $0.hasDirectoryPath }.count
    }

    var skinPackCount: Int {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return 0 }
        let skinPacksDir = docs.appendingPathComponent("games/com.mojang/skin_packs", isDirectory: true)
        guard let contents = try? FileManager.default.contentsOfDirectory(at: skinPacksDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return 0 }
        return contents.filter { $0.hasDirectoryPath }.count
    }
}
