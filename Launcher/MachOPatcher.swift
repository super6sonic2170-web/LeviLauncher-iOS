import Foundation

// MARK: - Mach-O 64-bit Constants
private let MH_MAGIC_64: UInt32 = 0xFEEDFACF
private let LC_LOAD_DYLIB: UInt32 = 0x0C
private let LC_CODE_SIGNATURE: UInt32 = 0x1D
private let MACH_HEADER_64_SIZE = 32

// MARK: - MachOPatcher
class MachOPatcher {
    static func patchBinary(at binaryURL: URL, withEnabledModules modules: [ModModule]) throws {
        var mutableData = try Data(contentsOf: binaryURL)

        // 1. Validate Mach-O 64-bit magic
        guard mutableData.count >= MACH_HEADER_64_SIZE else {
            throw MachOError.invalidBinary("File too small for Mach-O header")
        }
        let magic = readUInt32(at: 0, in: mutableData)
        guard magic == MH_MAGIC_64 else {
            throw MachOError.invalidBinary("Not a Mach-O 64-bit binary (magic: 0x\(String(magic, radix: 16)))")
        }

        // 2. Parse load commands
        let ncmds = Int(readUInt32(at: 16, in: mutableData))
        let sizeofcmds = Int(readUInt32(at: 20, in: mutableData))
        var loadCommands: [(cmd: UInt32, cmdsize: UInt32, data: Data)] = []

        var offset = MACH_HEADER_64_SIZE
        for _ in 0..<ncmds {
            guard offset + 8 <= mutableData.count else { break }
            let cmd = readUInt32(at: offset, in: mutableData)
            let cmdsize = readUInt32(at: offset + 4, in: mutableData)
            guard cmdsize >= 8, offset + Int(cmdsize) <= mutableData.count else { break }
            let data = mutableData.subdata(in: offset..<offset + Int(cmdsize))
            loadCommands.append((cmd, cmdsize, data))
            offset += Int(cmdsize)
        }

        // 3. Filter out LC_CODE_SIGNATURE, keep others
        var keptCommands: [(UInt32, UInt32, Data)] = []
        var newCmdCount: UInt32 = 0
        var newCmdSize: UInt32 = 0

        for (cmd, cmdsize, data) in loadCommands {
            if cmd == LC_CODE_SIGNATURE {
                continue // strip old signature
            }
            keptCommands.append((cmd, cmdsize, data))
            newCmdCount += 1
            newCmdSize += cmdsize
        }

        // 4. Build new LC_LOAD_DYLIB commands for enabled mods
        var newDylibCommands: [(UInt32, UInt32, Data)] = []
        for mod in modules where mod.isEnabled {
            let dylibPath = "@executable_path/Frameworks/\(mod.filePath as NSString).dylib"
            if let cmdData = try? buildLCLoadDylib(path: dylibPath) {
                newDylibCommands.append((LC_LOAD_DYLIB, cmdData.cmdsize, cmdData.data))
                newCmdCount += 1
                newCmdSize += cmdData.cmdsize
            }
        }

        // 5. Reconstruct binary: header + kept commands + new dylib commands
        var newBinary = Data()
        newBinary.reserveCapacity(mutableData.count + newDylibCommands.count * 80)

        // Write header (will fix ncmds/sizeofcmds after)
        newBinary.append(mutableData.subdata(in: 0..<MACH_HEADER_64_SIZE))

        // Write kept commands
        for (cmd, cmdsize, data) in keptCommands {
            newBinary.append(data)
        }

        // Write new dylib commands
        for (cmd, cmdsize, data) in newDylibCommands {
            newBinary.append(data)
        }

        // 6. Patch header: ncmds at offset 16, sizeofcmds at offset 20
        writeUInt32(newCmdCount, at: 16, in: &newBinary)
        writeUInt32(newCmdSize, at: 20, in: &newBinary)

        // 7. Write patched binary
        try newBinary.write(to: binaryURL, options: .atomic)

        // 8. Copy enabled mod dylibs into Frameworks/ directory
        let appDir = binaryURL.deletingLastPathComponent()
        let frameworksDir = appDir.appendingPathComponent("Frameworks", isDirectory: true)
        try FileManager.default.createDirectory(at: frameworksDir, withIntermediateDirectories: true, attributes: nil)
        for mod in modules where mod.isEnabled {
            let srcURL = URL(fileURLWithPath: mod.filePath)
            let destURL = frameworksDir.appendingPathComponent(srcURL.lastPathComponent)
            if FileManager.default.fileExists(atPath: destURL.path) {
                try? FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: srcURL, to: destURL)
        }
    }

    // MARK: - Helpers

    private static func readUInt32(at offset: Int, in data: Data) -> UInt32 {
        guard offset + 4 <= data.count else { return 0 }
        var value: UInt32 = 0
        for i in 0..<4 {
            value |= UInt32(data[offset + i]) << (8 * i)
        }
        return value
    }

    private static func writeUInt32(_ value: UInt32, at offset: Int, in data: inout Data) {
        guard offset + 4 <= data.count else { return }
        for i in 0..<4 {
            data[offset + i] = UInt8((value >> (8 * i)) & 0xFF)
        }
    }

    private static func buildLCLoadDylib(path: String) throws -> (cmdsize: UInt32, data: Data) {
        let nameData = path.data(using: .utf8)!
        let nameLen = nameData.count + 1 // include null terminator
        let cmdSize = 24 + ((nameLen + 7) / 8) * 8 // aligned to 8 bytes

        var data = Data()
        data.append(UInt32(LC_LOAD_DYLIB).littleEndianBytes)
        data.append(UInt32(cmdSize).littleEndianBytes)
        data.append(UInt32(24).littleEndianBytes) // name offset (sizeof lc + dylib struct = 24)
        data.append(UInt32(0).littleEndianBytes)  // timestamp
        data.append(UInt32(1).littleEndianBytes)  // current_version
        data.append(UInt32(1).littleEndianBytes)  // compatibility_version
        data.append(nameData)
        data.append(0) // null terminator
        // pad to 8-byte alignment
        while data.count % 8 != 0 { data.append(0) }

        return (UInt32(data.count), data)
    }
}

// MARK: - Errors
enum MachOError: Error, LocalizedError {
    case invalidBinary(String)
    var errorDescription: String? {
        switch self {
        case .invalidBinary(let msg): return "Mach-O Error: \(msg)"
        }
    }
}

// MARK: - UInt32 extension
extension UInt32 {
    var littleEndianBytes: [UInt8] {
        [UInt8(self & 0xFF), UInt8((self >> 8) & 0xFF), UInt8((self >> 16) & 0xFF), UInt8((self >> 24) & 0xFF)]
    }
}

// MARK: - Data extension
extension Data {
    mutating func append(_ value: UInt32) {
        append(contentsOf: value.littleEndianBytes)
    }
}