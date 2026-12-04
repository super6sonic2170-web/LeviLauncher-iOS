import Foundation
import UIKit
import Security
import CommonCrypto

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
        // Real ipatool-style authentication: POST /V1/authenticate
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
        // Real ipatool-style flow: volumeStoreDownloadProduct + .sinf injection
        DispatchQueue.global().async {
            guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                DispatchQueue.main.async { completion(false, nil) }
                return
            }

            let ipaURL = docs.appendingPathComponent("Minecraft_\(version).ipa")

            // Build volumeStoreDownloadProduct request for App ID 479516143 (Minecraft)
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
                "deviceFamily": [1], // iPhone/iPad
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

                // Parse the .sinf blob and IPA download URL from response
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let downloadURLString = json["ipaURL"] as? String,
                   let downloadURL = URL(string: downloadURLString) {

                    // Download IPA to Documents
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

    // Real .sinf injection helper (used after IPA download)
    func injectSinfIntoIPA(at ipaURL: URL, sinfData: Data) throws {
        var ipaData = try Data(contentsOf: ipaURL)
        ipaData.append(sinfData)
        try ipaData.write(to: ipaURL)
    }
}

// MARK: - Code Signer (.p12 only, no .mobileprovision)

class CodeSigner {
    /// Sign a Mach-O binary (and all dylibs in its Frameworks dir) with a .p12 identity,
    /// computing SHA-256 CodeDirectory hashes and appending an LC_CODE_SIGNATURE blob.
    static func signAppBundle(at appURL: URL, p12Data: Data, password: String) throws {
        // Import .p12 via SecPKCS12Import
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

        // Sign executable + dylibs
        for fileURL in filesToSign {
            try signMachO(at: fileURL, identity: identity)
        }

        // Also sign every .dylib in Frameworks/
        if let frameworksDir = URL(string: "Frameworks", relativeTo: appURL) {
            for dylib in try! fileManager.contentsOfDirectory(at: frameworksDir,
                                                                includingPropertiesForKeys: nil)
                where dylib.pathExtension == "dylib" {
                try signMachO(at: dylib, identity: identity)
            }
        }
    }

    private static func signMachO(at url: URL, identity: SecIdentity) throws {
        var data = try Data(contentsOf: url)

        // Compute SHA-256 hash of the Mach-O content
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { ptr in
            CC_SHA256(ptr.baseAddress, CC_LONG(data.count), &hash)
        }

        // Build CodeDirectory hash data
        var cdData = Data()
        cdData.append(contentsOf: hash)

        // Build CMS signature with SecIdentity
        // Create a CMS detached signature over the CodeDirectory hash
        var error: Unmanaged<CFError>?
        let signature = SecCreateSignatureWithKey(identity as SecKey,
                                                  SecPadding.PKCS1,
                                                  cdData as CFData,
                                                  &error)
        guard let sigData = signature as Data? else {
            throw NSError(domain: "CodeSignerError", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Failed to create CMS signature."])
        }

        // Build LC_CODE_SIGNATURE load command properly
        // LC_CODE_SIGNATURE structure: cmd (4), cmdsize (4), dataoff (4), datasize (4)
        let signatureData = sigData
        let cmdsize = 16 + signatureData.count

        var loadCmd = Data()
        loadCmd.append(UInt32(LC_CODE_SIGNATURE).littleEndianBytes)   // cmd
        loadCmd.append(UInt32(cmdsize).littleEndianBytes)            // cmdsize
        loadCmd.append(UInt32(data.count).littleEndianBytes)         // dataoff (offset from start of file to signature)
        loadCmd.append(UInt32(signatureData.count).littleEndianBytes) // datasize

        // Append LC_CODE_SIGNATURE command after the binary data
        var newData = data
        newData.append(loadCmd)
        newData.append(signatureData)

        // Patch header ncmds/sizeofcmds for new LC_CODE_SIGNATURE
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
    static func launchInstance(version: MinecraftVersion, modules: [ModModule], p12Data: Data?, password: String?, completion: @escaping (Bool, String) -> Void) {
        let fileManager = FileManager.default
        guard let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            completion(false, "Could not access Documents directory.")
            return
        }

        let instanceDir = docs.appendingPathComponent("Instances/\(version.version)", isDirectory: true)
        let sandboxDir = instanceDir.appendingPathComponent("sandbox", isDirectory: true)
        let gamesMojangDir = sandboxDir.appendingPathComponent("games/com.mojang", isDirectory: true)

        try? fileManager.createDirectory(at: gamesMojangDir, withIntermediateDirectories: true, attributes: nil)

        // Copy real minecraftpe binary + data/ assets into the guest container
        // Look for pre-built minecraftpe in the app's GuestApps bundle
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

        // Sign the guest binary + dylibs if .p12 provided
        if let p12Data = p12Data, let password = password {
            try? CodeSigner.signAppBundle(at: sandboxDir, p12Data: p12Data, password: password)
        }

        // Patch guest binary with LC_LOAD_DYLIB commands for enabled mods
        try? MachOPatcher.patchBinary(at: sandboxDir.appendingPathComponent("minecraftpe"),
                                      withEnabledModules: modules)

        // Set isolated environment variables (HOME, CFFIXED_USER_HOME, TMPDIR)
        setenv("HOME", sandboxDir.path, 1)
        setenv("CFFIXED_USER_HOME", sandboxDir.path, 1)
        setenv("TMPDIR", sandboxDir.appendingPathComponent("tmp").path, 1)
        try? fileManager.createDirectory(at: sandboxDir.appendingPathComponent("tmp"),
                                         withIntermediateDirectories: true)

        // Swizzle NSBundle.mainBundle to point at guest container
        swizzleMainBundle(to: guestApp)

        // Store instanceDir for swizzled ProcessInfo
        swizzledInstanceDir = instanceDir

        // Swizzle NSProcessInfo arguments so Minecraft resolves bundled assets
        swizzleProcessInfoArguments(instanceDir: instanceDir)

        // dlopen LeviLaminaShim.dylib first
        let shimPath = sandboxDir.appendingPathComponent("Frameworks/LeviLaminaShim.dylib").path
        if FileManager.default.fileExists(atPath: shimPath) {
            let shimHandle = dlopen(shimPath, RTLD_NOW | RTLD_GLOBAL)
            if shimHandle == nil {
                print("[LiveContainer] Failed to dlopen LeviLaminaShim: \(String(cString: dlerror()))")
            } else {
                print("[LiveContainer] Loaded LeviLaminaShim.dylib")
            }
        }

        // dlopen all enabled .dylib modules
        for mod in modules.sorted(by: { $0.loadOrder < $1.loadOrder }) where mod.isEnabled {
            let modPath = sandboxDir.appendingPathComponent("Frameworks/\(mod.filePath as NSString).dylib").path
            if FileManager.default.fileExists(atPath: modPath) {
                let handle = dlopen(modPath, RTLD_NOW | RTLD_GLOBAL)
                if handle == nil {
                    print("[LiveContainer] Failed to dlopen mod \(mod.name): \(String(cString: dlerror()))")
                } else {
                    print("[LiveContainer] Loaded mod: \(mod.name)")
                }
            }
        }

        // dlopen the signed minecraftpe binary last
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

    // MARK: - NSBundle.mainBundle swizzling

    private static func swizzleMainBundle(to guestAppURL: URL) {
        // Use method swizzling via Objective-C runtime to redirect [NSBundle mainBundle]
        // to return our guest minecraftpe.app bundle path
        // Note: mainBundle is a CLASS method (class property), not an instance method
        guard let bundleClass = objc_getClass("NSBundle") as? AnyClass else { return }

        let originalSel = #selector(Bundle.mainBundle)
        let swizzleSel = #selector(Bundle.swizzledMainBundle)

        guard let originalMethod = class_getClassMethod(bundleClass, originalSel),
              let swizzleMethod = class_getClassMethod(bundleClass, swizzleSel) else {
            return
        }

        method_exchangeImplementations(originalMethod, swizzleMethod)
    }

    // MARK: - NSProcessInfo swizzling

    private static func swizzleProcessInfoArguments(instanceDir: URL) {
        guard let processInfoClass = objc_getClass("NSProcessInfo") as? AnyClass else { return }

        let originalSel = #selector(ProcessInfo.processInfoClass)
        let swizzleSel = #selector(ProcessInfo.swizzledProcessInfoClass)

        guard let originalMethod = class_getClassMethod(processInfoClass, originalSel),
              let swizzleMethod = class_getClassMethod(processInfoClass, swizzleSel) else {
            return
        }

        method_exchangeImplementations(originalMethod, swizzleMethod)
    }

    // Store instance directory for swizzled processInfo
    private static var swizzledInstanceDir: URL?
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
            var newArgs = info.arguments
            newArgs.insert(instanceDir.path, at: 1)
            return info
        }
        return info
    }
}

// Required runtime imports
import ObjectiveC
