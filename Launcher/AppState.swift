import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AppState: ObservableObject {
    // Selected tab index (0=Home, 1=Versions, 2=Mods, 3=Worlds, 4=Settings)
    @Published var selectedTab = 0

    // Version list and selected version
    @Published var versions: [MinecraftVersion] = []
    @Published var selectedVersion: MinecraftVersion?

    // Module list (defined in LiveContainerRunner.swift)
    @Published var modules: [ModModule] = []

    // World list (defined in LiveContainerRunner.swift)
    @Published var worlds: [WorldItem] = []

    // .p12 certificate info (defined in LiveContainerRunner.swift)
    @Published var p12Info: P12CertificateInfo?

    // .p12 certificate data
    @Published var p12Data: Data?

    // .p12 certificate password
    @Published var p12Password = ""

    // Apple ID credentials for store downloading
    @Published var appleIdUsername = ""
    @Published var appleIdPassword = ""

    // Status message for user feedback
    @Published var statusMessage = ""

    // Onboarding completion flag
    @Published var hasCompletedOnboarding = false

    // Download state
    @Published var isDownloadingVersion = false
    @Published var downloadingVersion = ""
    @Published var downloadProgress: Double = 0

    // Apple ID auth state
    @Published var isAppleIDAuthenticated = false

    // Minecraft import state
    @Published var hasImportedMinecraft = false

    // Sound effects enabled
    @Published var soundEnabled = true

    // MARK: - Initialization

    init() {
        loadBuiltInVersions()
        loadBuiltInModules()
        checkOnboardingStatus()
    }

    // MARK: - Built-in Data

    private func loadBuiltInVersions() {
        versions = [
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
        // Built-in dylibs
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
            ModModule(identifier: "TaCZBridge",
                     name: "TaCZBridge",
                     version: "1.0.0",
                     author: "LeviLauncher Team",
                     description: "Bridge for TaCZ (The Aether Combat Zone) integration",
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

    /// Import .mcworld, .mcpack, .mcaddon, or .dylib files into Documents/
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

    func importMojangFolder(from url: URL) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            statusMessage = "Failed to access Documents directory"
            return
        }

        guard url.startAccessingSecurityScopedResource() else {
            statusMessage = "No access to selected folder"
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }

        let targetDir = docs.appendingPathComponent("games/com.mojang", isDirectory: true)

        do {
            if FileManager.default.fileExists(atPath: targetDir.path) {
                try FileManager.default.removeItem(at: targetDir)
            }
            try FileManager.default.copyItem(at: url, to: targetDir)
            statusMessage = "Successfully imported com.mojang folder"
            hasImportedMinecraft = true
            refreshWorlds()
        } catch {
            statusMessage = "Failed to import folder: \(error.localizedDescription)"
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
}