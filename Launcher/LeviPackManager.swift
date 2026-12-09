import Foundation
import CryptoKit

/// Manager for .leviiospack (TaCZLevi native mod packages)
/// Implements ABI parity with Android ModNativeLoader
struct LeviPackManager {
    static let shared = LeviPackManager()
    
    /// Parses a .leviiospack, validates manifest, and prepares for injection
    func prepareCachedEntry(fileURL: URL) throws -> String {
        // 1. Create temporary extraction path
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        // 2. Unzip .leviiospack (it's a signed ZIP)
        try MiniZip.unzip(fileAt: fileURL, to: tempDir)
        
        // 3. Verify manifest
        let manifestURL = tempDir.appendingPathComponent("manifest.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw MiniZipError("Missing manifest.json in .leviiospack")
        }
        
        // 4. Hash content for ABI verification
        let manifestData = try Data(contentsOf: manifestURL)
        let hash = SHA256.hash(data: manifestData)
        let hashString = hash.compactMap { String(format: "%02x", $0) }.joined()
        
        // 5. Move extracted content to cache/mods/tacz/
        let cacheDir = getCacheDirectory().appendingPathComponent(hashString)
        if !FileManager.default.fileExists(atPath: cacheDir.path) {
            try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: tempDir, to: cacheDir)
        }
        
        try? FileManager.default.removeItem(at: tempDir)
        
        return cacheDir.path
    }
    
    private func getCacheDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Mods/cache/tacz", isDirectory: true)
    }
}
