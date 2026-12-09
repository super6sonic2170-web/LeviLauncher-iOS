import Foundation
import UIKit
import UniformTypeIdentifiers

/// Manages extraction, manifest verification, and caching for .levipack and .leviiospack archives
class LeviPackManager {
    static let shared = LeviPackManager()

    struct Manifest: Codable {
        let id: String
        let name: String
        let version: String
        let author: String
        let description: String
        let targetMinecraftVersion: String?
        let dylibName: String?
        let dependencies: [String]?
        let settings: [ModSetting]?
    }

    struct ModSetting: Codable, Identifiable {
        var id: String { key }
        let key: String
        let label: String
        let type: String // "toggle", "slider", "choice"
        let defaultValue: CodableValue
        let min: Double?
        let max: Double?
        let options: [String]?
    }

    enum CodableValue: Codable, Equatable {
        case bool(Bool)
        case double(Double)
        case string(String)

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            // fallback decoding
            let single = try decoder.singleValueContainer()
            if let b = try? single.decode(Bool.self) { self = .bool(b); return }
            if let d = try? single.decode(Double.self) { self = .double(d); return }
            if let s = try? single.decode(String.self) { self = .string(s); return }
            self = .string("")
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .bool(let v): try container.encode(v)
            case .double(let v): try container.encode(v)
            case .string(let v): try container.encode(v)
            }
        }
    }

    func prepareCachedEntry(fileURL: URL) throws -> String {
        guard fileURL.startAccessingSecurityScopedResource() else {
            throw NSError(domain: "LeviPackManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Security scoped resource access denied."])
        }
        defer { fileURL.stopAccessingSecurityScopedResource() }

        let fileManager = FileManager.default
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let cacheDir = docs.appendingPathComponent("ModCache/\(fileURL.lastPathComponent.deletingPathExtension)", isDirectory: true)

        if fileManager.fileExists(atPath: cacheDir.path) {
            return cacheDir.path
        }

        try fileManager.createDirectory(at: cacheDir, withIntermediateDirectories: true)

        // Unzip via MiniZip (pure Swift+zlib)
        try MiniZip.unzip(fileAt: fileURL, to: cacheDir)

        // Post-extraction: Auto-copy behavior/resource packs if they exist
        try autoCopyPacks(from: cacheDir, docs: docs)

        // Post-extraction: Extract config.json to Documents/mods/configs/
        try extractConfig(from: cacheDir, docs: docs)

        print("[LeviPackManager] Prepared cached entry at \(cacheDir.path)")
        return cacheDir.path
    }

    private func autoCopyPacks(from packageDir: URL, docs: URL) throws {
        let fileManager = FileManager.default
        let bpSource = packageDir.appendingPathComponent("behavior_pack")
        let rpSource = packageDir.appendingPathComponent("resource_pack")

        if fileManager.fileExists(atPath: bpSource.path) {
            let bpDest = docs.appendingPathComponent("games/com.mojang/behavior_packs/\(packageDir.lastPathComponent)", isDirectory: true)
            try? fileManager.createDirectory(at: bpDest.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: bpDest.path) { try? fileManager.removeItem(at: bpDest) }
            try fileManager.copyItem(at: bpSource, to: bpDest)
            print("[LeviPackManager] Auto-copied behavior_pack to games/com.mojang/")
        }

        if fileManager.fileExists(atPath: rpSource.path) {
            let rpDest = docs.appendingPathComponent("games/com.mojang/resource_packs/\(packageDir.lastPathComponent)", isDirectory: true)
            try? fileManager.createDirectory(at: rpDest.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: rpDest.path) { try? fileManager.removeItem(at: rpDest) }
            try fileManager.copyItem(at: rpSource, to: rpDest)
            print("[LeviPackManager] Auto-copied resource_pack to games/com.mojang/")
        }
    }

    private func extractConfig(from packageDir: URL, docs: URL) throws {
        let fileManager = FileManager.default
        let configSource = packageDir.appendingPathComponent("config.json")
        if fileManager.fileExists(atPath: configSource.path) {
            let configsDir = docs.appendingPathComponent("mods/configs", isDirectory: true)
            try fileManager.createDirectory(at: configsDir, withIntermediateDirectories: true)

            let manifest = parseManifest(at: packageDir)
            let modId = manifest?.id ?? packageDir.lastPathComponent
            let configDest = configsDir.appendingPathComponent("\(modId).json")

            if !fileManager.fileExists(atPath: configDest.path) {
                try fileManager.copyItem(at: configSource, to: configDest)
                print("[LeviPackManager] Extracted initial config.json for \(modId)")
            }
        }
    }

    func syncActiveModules(modules: [ModModule], docs: URL) {
        let activeModules = modules.filter { $0.isEnabled }.map { $0.identifier }
        let activeURL = docs.appendingPathComponent("mods/active_modules.json")
        if let data = try? JSONEncoder().encode(activeModules) {
            try? data.write(to: activeURL)
        }
    }

    func parseManifest(at packageDir: URL) -> Manifest? {
        let manifestURL = packageDir.appendingPathComponent("manifest.json")
        guard let data = try? Data(contentsOf: manifestURL) else { return nil }
        return try? JSONDecoder().decode(Manifest.self, from: data)
    }
}

extension URL {
    var deletingPathExtension: String {
        return self.deletingPathExtension().lastPathComponent // helper
    }
}
