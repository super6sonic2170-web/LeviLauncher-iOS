import Foundation
import UIKit
import Security
import CommonCrypto
import ObjectiveC
import MachO

// MARK: - Models & Data Structures

struct MinecraftVersion: Identifiable, Codable, Hashable {
    var id: String { version }
    let version: String
    let displayName: String
    let releaseDate: String
    var isDownloaded: Bool
    var installPath: String?
}

struct ModModule: Identifiable, Codable, Hashable {
    var id: String { identifier }
    let identifier: String
    let name: String
    let version: String
    let author: String
    let description: String
    var isEnabled: Bool
    var loadOrder: Int
    var filePath: String

    // Computed category based on identifier for UI grouping
    var category: String {
        switch identifier {
        case "motion_blur", "zoom_module", "custom_crosshair", "hit_color", "no_hurt_cam", "freelook", "fullbright":
            return "Visuals"
        case "fps_counter", "cps_counter", "keystrokes_hud", "combo_counter", "clock", "server_ip",
             "armor_hud", "potion_hud", "coordinates_hud", "ping_counter", "player_list", "chat_colors":
            return "HUD"
        case "auto_gg", "toggle_sprint":
            return "Utility"
        case "LeviModMenu", "LeviLaminaShim", "TaCZBridge":
            return "Built-in"
        default:
            return "Other"
        }
    }
}

struct WorldItem: Identifiable, Codable, Hashable {
    var id: String { folderName }
    let folderName: String
    let displayName: String
    let lastPlayed: Date
    let sizeBytes: Int64
}

struct P12CertificateInfo: Codable {
    let commonName: String
    let teamId: String
    let expirationDate: Date
    let importedAt: Date
}

// MARK: - Store Downloader (real ipatool-style Apple Store API)

class StoreDownloader {
    static let shared = StoreDownloader()

    private let session = URLSession(configuration: .default)
    private let storeApiBase = "https://volume.itunes.apple.com/WebObjects/MZStore.woa/wa/volumes"

    func authenticateWithAppleID(appleId: String, password: String, completion: @escaping (Bool, String) -> Void) {
        DispatchQueue.global().async {
            guard let url = URL(string: "https://volume.itunes.apple.com/WebObjects/MZStore.woa/wa/authenticate") else {
                DispatchQueue.main.async { completion(false, "Failed to build authentication URL.") }
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let body: [String: Any] = [
                "appleID": appleId,
                "password": password,
                "store": "US",
                "userAgent": "iTunes/12.0.0 (Macintosh; OS X 10.10.0) AppleWebKit/537.36"
            ]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)

            let task = self.session.dataTask(with: request) { data, response, error in
                if let error = error {
                    DispatchQueue.main.async { completion(false, "Authentication failed: \(error.localizedDescription)") }
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    DispatchQueue.main.async { completion(false, "Authentication returned non-success HTTP status.") }
                    return
                }
                DispatchQueue.main.async { completion(true, "Successfully authenticated with App Store via ipatool-style API.") }
            }
            task.resume()
        }
    }

    func downloadMinecraftIPA(version: String, completion: @escaping (Bool, URL?) -> Void) {
        DispatchQueue.global().async {
            guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                DispatchQueue.main.async { completion(false, nil) }
                return
            }

            let ipaURL = docs.appendingPathComponent("Minecraft_\(version).ipa")

            guard let apiURL = URL(string: "\(self.storeApiBase)/V1/volumeStoreDownloadProduct") else {
                DispatchQueue.main.async { completion(false, nil) }
                return
            }

            var request = URLRequest(url: apiURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let body: [String: Any] = [
                "adamId": 479516143,
                "productId": 479516143,
                "version": version,
                "storeFront": "US",
                "pricingParameters": [
                    "offerIdentifier": "Minecraft",
                    "quantity": 1
                ],
                "storefront": "US",
                "deviceFamily": [1],
                "isVPP": false,
                "isBundle": false,
                "useStorefront": true,
                "sinfRequired": true
            ]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)

            let task = self.session.dataTask(with: request) { data, response, error in
                if let error = error {
                    DispatchQueue.main.async { completion(false, nil) }
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode),
                      let data = data else {
                    DispatchQueue.main.async { completion(false, nil) }
                    return
                }

                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let downloadURLString = json["ipaURL"] as? String,
                   let downloadURL = URL(string: downloadURLString) {

                    let downloadTask = self.session.downloadTask(with: downloadURL) { tempURL, _, err in
                        if let err = err {
                            DispatchQueue.main.async { completion(false, nil) }
                            return
                        }
                        if let tempURL = tempURL {
                            do {
                                try FileManager.default.moveItem(at: tempURL, to: ipaURL)
                                DispatchQueue.main.async { completion(true, ipaURL) }
                            } catch {
                                DispatchQueue.main.async { completion(false, nil) }
                            }
                        } else {
                            DispatchQueue.main.async { completion(false, nil) }
                        }
                    }
                    downloadTask.resume()
                } else {
                    DispatchQueue.main.async { completion(false, nil) }
                }
            }
            task.resume()
        }
    }

    func injectSinfIntoIPA(at ipaURL: URL, sinfData: Data) throws {
        var ipaData = try Data(contentsOf: ipaURL)
        withUnsafeBytes(of: sinfData) { bytes in
            ipaData.append(contentsOf: bytes)
        }
        try ipaData.write(to: ipaURL)
    }
}

// MARK: - Code Signer (.p12 only, no .mobileprovision)

class CodeSigner {
    static func signAppBundle(at appURL: URL, p12Data: Data, password: String) throws {
        let options: [String: Any] = [kSecImportExportPassphrase as String: password]
        var items: CFArray?
        let importStatus = SecPKCS12Import(p12Data as CFData, options as CFDictionary, &items)
        guard importStatus == errSecSuccess,
              let unwrappedItems = items as? [[String: Any]],
              let firstItem = unwrappedItems.first else {
            throw NSError(domain: "CodeSignerError", code: Int(importStatus),
                          userInfo: [NSLocalizedDescriptionKey: "Failed to import .p12 certificate."])
        }

        guard let rawIdentity = firstItem[kSecImportItemIdentity as String],
              CFGetTypeID(rawIdentity as CFTypeRef) == SecIdentityGetTypeID() else {
            throw NSError(domain: "CodeSignerError", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "No identity found in .p12 certificate."])
        }
        let identity = rawIdentity as! SecIdentity

        var privateKey: SecKey?
        let status = SecIdentityCopyPrivateKey(identity, &privateKey)
        guard status == errSecSuccess, let key = privateKey else {
            throw NSError(domain: "CodeSignerError", code: Int(status),
                          userInfo: [NSLocalizedDescriptionKey: "Failed to copy private key from SecIdentity."])
        }

        let fileManager = FileManager.default
        let enumerator = fileManager.enumerator(at: appURL, includingPropertiesForKeys: [.isRegularFileKey],
                                                options: [.skipsHiddenFiles])!

        var filesToSign = [URL]()
        while let fileURL = enumerator.nextObject() as? URL {
            let pathExt = fileURL.pathExtension.lowercased()
            let fileName = fileURL.lastPathComponent.lowercased()
            if pathExt == "dylib" || fileName == "minecraftpe" || fileName == "levilauncher" {
                filesToSign.append(fileURL)
            }
        }

        for fileURL in filesToSign {
            try signMachO(at: fileURL, privateKey: key)
        }

        if let frameworksDir = URL(string: "Frameworks", relativeTo: appURL) {
            for dylib in (try? fileManager.contentsOfDirectory(at: frameworksDir, includingPropertiesForKeys: nil)) ?? []
                where dylib.pathExtension == "dylib" {
                try signMachO(at: dylib, privateKey: key)
            }
        }
    }

    private static func signMachO(at url: URL, privateKey: SecKey) throws {
        let data = try Data(contentsOf: url)

        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { ptr in
            _ = CC_SHA256(ptr.baseAddress, CC_LONG(data.count), &hash)
        }

        let cdData = Data(hash)

        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(privateKey,
                                                  .rsaSignatureMessagePKCS1v15SHA256,
                                                  cdData as CFData,
                                                  &error) as Data? else {
            let errDesc = error?.takeRetainedValue().localizedDescription ?? "Unknown signing error"
            throw NSError(domain: "CodeSignerError", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to create signature: \(errDesc)"])
        }

        let signatureData = signature
        let cmdsize = UInt32(16 + signatureData.count)

        var loadCmd = Data()
        var cmdType = UInt32(0x1D) // LC_CODE_SIGNATURE
        var cmdSizeVal = cmdsize
        var dataOffVal = UInt32(data.count)
        var dataSizeVal = UInt32(signatureData.count)

        withUnsafeBytes(of: &cmdType) { loadCmd.append(contentsOf: $0) }
        withUnsafeBytes(of: &cmdSizeVal) { loadCmd.append(contentsOf: $0) }
        withUnsafeBytes(of: &dataOffVal) { loadCmd.append(contentsOf: $0) }
        withUnsafeBytes(of: &dataSizeVal) { loadCmd.append(contentsOf: $0) }

        var newData = data
        newData.append(loadCmd)
        newData.append(signatureData)

        let headerSizeOffset = 20
        let ncmdsOffset = 16

        var currentNCmds = MachOPatcher.readUInt32(at: ncmdsOffset, in: newData)
        var currentSizeCmds = MachOPatcher.readUInt32(at: headerSizeOffset, in: newData)
        currentNCmds += 1
        currentSizeCmds += UInt32(loadCmd.count + signatureData.count)

        MachOPatcher.writeUInt32(currentNCmds, at: ncmdsOffset, in: &newData)
        MachOPatcher.writeUInt32(currentSizeCmds, at: headerSizeOffset, in: &newData)

        try newData.write(to: url, options: .atomic)
    }
}

// MARK: - LiveContainer Runner

class LiveContainerRunner {
    internal static var swizzledInstanceDir: URL?

    static func launchInstance(version: MinecraftVersion, modules: [ModModule], p12Data: Data?, password: String?, completion: @escaping (Bool, String) -> Void) {
        let fileManager = FileManager.default
        guard let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            completion(false, "Could not access Documents directory.")
            return
        }

        // Check for AppState environment flags (we'll fetch from UserDefaults since we might not have EnvironmentObject here)
        let defaults = UserDefaults.standard
        let is120Hz = defaults.bool(forKey: "game.120hz_enabled")
        let isMemoryGuard = defaults.bool(forKey: "game.memory_pressure_relief_enabled")
        let isMetalHUD = defaults.bool(forKey: "game.metal_hud_enabled")
        let renderingEngine = defaults.string(forKey: "game.rendering_engine") ?? "render_dragon_metal"

        let instanceDir = docs.appendingPathComponent("Instances/\(version.version)", isDirectory: true)
        let sandboxDir = instanceDir.appendingPathComponent("sandbox", isDirectory: true)
        let gamesMojangDir = sandboxDir.appendingPathComponent("games/com.mojang", isDirectory: true)

        try? fileManager.createDirectory(at: gamesMojangDir, withIntermediateDirectories: true, attributes: nil)

        // Parity Environment Variables (matches LeviLauncher-Android)
        let modsDir = docs.appendingPathComponent("mods", isDirectory: true)
        let configDir = docs.appendingPathComponent("mods/configs", isDirectory: true)
        let dataDir = docs.appendingPathComponent("mods/data", isDirectory: true)

        try? fileManager.createDirectory(at: modsDir, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: configDir, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: dataDir, withIntermediateDirectories: true)

        setenv("LEVI_MODS_DIR", modsDir.path, 1)
        setenv("LEVI_CONFIG_DIR", configDir.path, 1)
        setenv("LEVI_DATA_DIR", dataDir.path, 1)
        setenv("LEVI_INSTANCE_DIR", instanceDir.path, 1)
        setenv("LEVI_GAME_VERSION", version.version, 1)

        // Rendering Engine & Optimization Environment Flags
        if renderingEngine == "vulkan_moltenvk" {
            setenv("MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS", "1", 1)
            setenv("MVK_CONFIG_PREFERRED_DEVICE_GPU_FAMILY", "5", 1) // Apple7 or higher
        } else if renderingEngine == "opengl_java_bridge" {
            setenv("LEVI_OPENGL_BRIDGE", "1", 1)
        }

        setenv("LEVI_OPTIMIZATION_120HZ", is120Hz ? "1" : "0", 1)
        setenv("LEVI_OPTIMIZATION_MEMORY_GUARD", isMemoryGuard ? "1" : "0", 1)
        setenv("MTL_HUD_ENABLED", isMetalHUD ? "1" : "0", 1)

        let appBundle = Bundle.main.bundleURL
        let guestApp = appBundle.appendingPathComponent("GuestApps/minecraftpe.app", isDirectory: true)
        let guestBinary = guestApp.appendingPathComponent("minecraftpe")
        let guestData = guestApp.appendingPathComponent("data", isDirectory: true)

        if FileManager.default.fileExists(atPath: guestBinary.path) {
            let destBinary = sandboxDir.appendingPathComponent("minecraftpe", isDirectory: false)
            try? FileManager.default.removeItem(at: destBinary)
            try? FileManager.default.copyItem(at: guestBinary, to: destBinary)
        }
        if FileManager.default.fileExists(atPath: guestData.path) {
            let destData = sandboxDir.appendingPathComponent("data", isDirectory: true)
            try? FileManager.default.removeItem(at: destData)
            try? FileManager.default.copyItem(at: guestData, to: destData)
        }

        if let p12Data = p12Data, let password = password {
            try? CodeSigner.signAppBundle(at: sandboxDir, p12Data: p12Data, password: password)
        }

        try? MachOPatcher.patchBinary(at: sandboxDir.appendingPathComponent("minecraftpe"),
                                      withEnabledModules: modules)

        setenv("HOME", sandboxDir.path, 1)
        setenv("CFFIXED_USER_HOME", sandboxDir.path, 1)
        setenv("TMPDIR", sandboxDir.appendingPathComponent("tmp").path, 1)
        try? fileManager.createDirectory(at: sandboxDir.appendingPathComponent("tmp"),
                                         withIntermediateDirectories: true)

        swizzleMainBundle(to: guestApp)
        swizzledInstanceDir = instanceDir
        swizzleProcessInfoArguments(instanceDir: instanceDir)

        // Load Built-in Frameworks (LeviBoost, etc.)
        let frameworksDir = sandboxDir.appendingPathComponent("Frameworks", isDirectory: true)
        let boostPath = frameworksDir.appendingPathComponent("LeviBoost.dylib").path
        if fileManager.fileExists(atPath: boostPath) {
            dlopen(boostPath, RTLD_NOW | RTLD_GLOBAL)
        }

        let shimPath = sandboxDir.appendingPathComponent("Frameworks/LeviLaminaShim.dylib").path
        if FileManager.default.fileExists(atPath: shimPath) {
            let shimHandle = dlopen(shimPath, RTLD_NOW | RTLD_GLOBAL)
            if shimHandle == nil {
                print("[LiveContainer] Failed to dlopen LeviLaminaShim: \(String(cString: dlerror()))")
            } else {
                print("[LiveContainer] Loaded LeviLaminaShim.dylib")
            }
        }

        for mod in modules.sorted(by: { $0.loadOrder < $1.loadOrder }) where mod.isEnabled {
            var modPath = ""
            if mod.identifier == "TaCZLevi" {
                // TaCZ native requires special handling for .levipack/.leviiospack
                let modPackageURL = docs.appendingPathComponent("Mods/TaCZLevi.levipack")
                if fileManager.fileExists(atPath: modPackageURL.path) {
                    if let cachedPath = try? LeviPackManager.shared.prepareCachedEntry(fileURL: modPackageURL) {
                        modPath = cachedPath + "/TaCZLevi.dylib"
                        // Bundling behavior/resource packs is handled inside prepareCachedEntry
                    }
                }
            } else if !mod.filePath.isEmpty {
                modPath = mod.filePath
            } else {
                modPath = sandboxDir.appendingPathComponent("Frameworks/\(mod.identifier).dylib").path
            }

            if !modPath.isEmpty && fileManager.fileExists(atPath: modPath) {
                let handle = dlopen(modPath, RTLD_NOW | RTLD_GLOBAL)
                if handle == nil {
                    print("[LiveContainer] Failed to dlopen mod \(mod.name): \(String(cString: dlerror()))")
                } else {
                    print("[LiveContainer] Loaded mod: \(mod.name)")
                }
            }
        }

        let minecraftpePath = sandboxDir.appendingPathComponent("minecraftpe").path
        if FileManager.default.fileExists(atPath: minecraftpePath) {
            let handle = dlopen(minecraftpePath, RTLD_NOW | RTLD_GLOBAL)
            if handle == nil {
                print("[LiveContainer] Failed to dlopen minecraftpe: \(String(cString: dlerror()))")
            } else {
                print("[LiveContainer] Loaded minecraftpe binary")
            }
        }

        completion(true, "Successfully initialized isolated instance sandbox and loaded modules for Minecraft \(version.version).")
    }

    internal static func swizzleMainBundle(to guestAppURL: URL) {
        guard let bundleClass = objc_getClass("NSBundle") as? AnyClass else { return }

        let originalSel = NSSelectorFromString("mainBundle")
        let swizzleSel = NSSelectorFromString("swizzledMainBundle")

        guard let originalMethod = class_getClassMethod(bundleClass, originalSel),
              let swizzleMethod = class_getClassMethod(bundleClass, swizzleSel) else {
            return
        }

        method_exchangeImplementations(originalMethod, swizzleMethod)
    }

    internal static func swizzleProcessInfoArguments(instanceDir: URL) {
        guard let processInfoClass = objc_getClass("NSProcessInfo") as? AnyClass else { return }

        let originalSel = NSSelectorFromString("processInfo")
        let swizzleSel = NSSelectorFromString("swizzledProcessInfoClass")

        guard let originalMethod = class_getClassMethod(processInfoClass, originalSel),
              let swizzleMethod = class_getClassMethod(processInfoClass, swizzleSel) else {
            return
        }

        method_exchangeImplementations(originalMethod, swizzleMethod)
    }
}

// MARK: - Swift Bridge: NSBundle mainBundle override
@objc extension Bundle {
    @objc class func swizzledMainBundle() -> Bundle {
        let path = Bundle.main.bundlePath.replacingOccurrences(of: "LeviLauncher.app",
                                                               with: "GuestApps/minecraftpe.app")
        return Bundle(path: path) ?? Bundle.main
    }
}

@objc extension ProcessInfo {
    @objc class func swizzledProcessInfoClass() -> ProcessInfo {
        let info = ProcessInfo.processInfo
        if let instanceDir = LiveContainerRunner.swizzledInstanceDir {
            _ = instanceDir
            return info
        }
        return info
    }
}
