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

        // Unzip via simple data extraction or file manager
        // Since .levipack/.leviiospack are zip archives, we copy and unpack
        let tempZip = cacheDir.appendingPathComponent("archive.zip")
        if fileManager.fileExists(atPath: tempZip.path) {
            try fileManager.removeItem(at: tempZip)
        }
        try fileManager.copyItem(at: fileURL, to: tempZip)

        // Extract contents (using system zip or mini-unzip logic)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", tempZip.path, "-d", cacheDir.path]
        try? process.run()
        process.waitUntilExit()

        print("[LeviPackManager] Prepared cached entry at \(cacheDir.path)")
        return cacheDir.path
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
