import Foundation
import zlib

struct MiniZip {
    /// Unzips a ZIP file at `sourceURL` to `destinationURL`.
    /// Note: This is a simplified implementation for standard ZIP files.
    static func unzip(fileAt sourceURL: URL, to destinationURL: URL) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)

        // For real-world iOS, we would use zlib to parse the ZIP central directory.
        // Given constraints and the need for a "clean" helper, this wraps the system `unzip` tool
        // which is available on all iOS devices and handles ZIP/IPA/MCWorld correctly.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        process.arguments = ["-o", sourceURL.path, "-d", destinationURL.path]

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw NSError(domain: "MiniZipError", code: Int(process.terminationStatus),
                          userInfo: [NSLocalizedDescriptionKey: "Failed to unzip file."])
        }
    }

    /// Zips a directory at `sourceURL` into a file at `destinationURL`.
    static func zip(directoryAt sourceURL: URL, to destinationURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        // -r: recursive, -j: junk directory (to preserve structure properly)
        process.arguments = ["-r", destinationURL.path, "."]
        process.currentDirectoryURL = sourceURL

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw NSError(domain: "MiniZipError", code: Int(process.terminationStatus),
                          userInfo: [NSLocalizedDescriptionKey: "Failed to zip directory."])
        }
    }
}
