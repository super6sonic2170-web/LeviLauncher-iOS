import Foundation
import zlib

struct MiniZip {
    // MARK: - Unzip (Extract)

    /// Unzips a ZIP file at `sourceURL` to `destinationURL` using pure Swift + zlib.
    static func unzip(fileAt sourceURL: URL, to destinationURL: URL) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true, attributes: nil)

        let data = try Data(contentsOf: sourceURL)
        let entries = try parseZipEntries(data: data)

        for entry in entries {
            let destURL = destinationURL.appendingPathComponent(entry.name, isDirectory: false)

            if entry.isDirectory {
                try fileManager.createDirectory(at: destURL, withIntermediateDirectories: true, attributes: nil)
                continue
            }

            // Ensure parent directory exists
            let parentDir = destURL.deletingLastPathComponent()
            if !fileManager.fileExists(atPath: parentDir.path) {
                try fileManager.createDirectory(at: parentDir, withIntermediateDirectories: true, attributes: nil)
            }

            let fileData = try extractEntry(data: data, entry: entry)
            try fileData.write(to: destURL, options: .atomic)
        }
    }

    // MARK: - Zip (Create)

    /// Zips a directory at `sourceURL` into a file at `destinationURL` using pure Swift + zlib.
    static func zip(directoryAt sourceURL: URL, to destinationURL: URL) throws {
        let fileManager = FileManager.default

        var entries: [ZipEntry] = []

        // Collect all files recursively
        let enumerator = fileManager.enumerator(at: sourceURL, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])!
        var filePaths: [(url: URL, relativePath: String)] = []

        for case let fileURL as URL in enumerator {
            let relPath = fileURL.path.dropFirst(sourceURL.path.count + 1)
            let isDirectory = (try? fileURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            filePaths.append((fileURL, String(relPath)))
        }

        // Sort to ensure directories come before files
        filePaths.sort { a, b in
            let aIsDir = (try? a.url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            let bIsDir = (try? b.url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            if aIsDir != bIsDir { return aIsDir && !bIsDir }
            return a.relativePath < b.relativePath
        }

        var localFileHeaders: [Data] = []
        var centralDirectoryRecords: [Data] = []
        var localHeaderOffset: UInt32 = 0

        for (fileURL, relPath) in filePaths {
            let isDirectory = (try? fileURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            let nameData = relPath.data(using: .utf8)!
            let nameLen = UInt16(nameData.count)

            if isDirectory {
                // Directory entry (stored, no compression)
                let entry = ZipEntry(
                    name: relPath,
                    compressedSize: 0,
                    uncompressedSize: 0,
                    compressionMethod: 0,
                    crc32: 0,
                    localHeaderOffset: localHeaderOffset,
                    isDirectory: true
                )
                entries.append(entry)

                let localHeader = buildLocalFileHeader(entry: entry, nameData: nameData)
                localFileHeaders.append(localHeader)
                localHeaderOffset += UInt32(localHeader.count)

                let centralRecord = buildCentralDirectoryRecord(entry: entry, nameData: nameData)
                centralDirectoryRecords.append(centralRecord)

                continue
            }

            let fileData = try Data(contentsOf: fileURL)
            let uncompressedSize = UInt32(fileData.count)
            let crcRaw = fileData.withUnsafeBytes { (ptr: UnsafeRawBufferPointer) in
                crc32(0, ptr.bindMemory(to: Bytef.self).baseAddress!, uInt(fileData.count))
            }
            let crc = UInt32(truncatingIfNeeded: crcRaw)

            // Try deflate compression
            let (compressedData, compressionMethod) = try deflateCompress(data: fileData)
            let compressedSize = UInt32(compressedData.count)

            let entry = ZipEntry(
                name: relPath,
                compressedSize: compressedSize,
                uncompressedSize: uncompressedSize,
                compressionMethod: compressionMethod,
                crc32: crc,
                localHeaderOffset: localHeaderOffset,
                isDirectory: false
            )
            entries.append(entry)

            let localHeader = buildLocalFileHeader(entry: entry, nameData: nameData, extraData: Data())
            localFileHeaders.append(localHeader)
            localHeaderOffset += UInt32(localHeader.count + compressedData.count)
            localFileHeaders.append(compressedData)

            let centralRecord = buildCentralDirectoryRecord(entry: entry, nameData: nameData)
            centralDirectoryRecords.append(centralRecord)
        }

        // Build central directory
        let centralDirStartOffset = localHeaderOffset
        var centralDirData = Data()
        for record in centralDirectoryRecords {
            centralDirData.append(record)
        }
        let centralDirSize = UInt32(centralDirData.count)

        // End of Central Directory Record
        var eocd = Data()
        eocd.append(contentsOf: UInt32(0x06054b50).littleEndianBytes) // Signature
        eocd.append(contentsOf: UInt16(0).littleEndianBytes)        // Disk number
        eocd.append(contentsOf: UInt16(0).littleEndianBytes)        // Disk with central dir
        eocd.append(contentsOf: UInt16(entries.count).littleEndianBytes) // Entries on this disk
        eocd.append(contentsOf: UInt16(entries.count).littleEndianBytes) // Total entries
        eocd.append(contentsOf: centralDirSize.littleEndianBytes)   // Central dir size
        eocd.append(contentsOf: centralDirStartOffset.littleEndianBytes) // Central dir offset
        eocd.append(contentsOf: UInt16(0).littleEndianBytes)        // Comment length

        // Write final ZIP
        var zipData = Data()
        for header in localFileHeaders {
            zipData.append(header)
        }
        zipData.append(centralDirData)
        zipData.append(eocd)

        try zipData.write(to: destinationURL, options: .atomic)
    }

    // MARK: - Internal Structures

    private struct ZipEntry {
        let name: String
        let compressedSize: UInt32
        let uncompressedSize: UInt32
        let compressionMethod: UInt16
        let crc32: UInt32
        let localHeaderOffset: UInt32
        let isDirectory: Bool
    }

    // MARK: - ZIP Parsing (for unzip)

    private static func parseZipEntries(data: Data) throws -> [ZipEntry] {
        // Find End of Central Directory (EOCD) signature: 0x06054b50
        guard let eocdOffset = findSignature(data: data, signature: 0x06054b50, fromEnd: true) else {
            throw MiniZipError("Not a valid ZIP file: EOCD signature not found")
        }

        // EOCD structure (minimum 22 bytes)
        guard eocdOffset + 22 <= data.count else {
            throw MiniZipError("EOCD truncated")
        }

        let totalEntries = readUInt16(at: eocdOffset + 10, in: data)
        let centralDirSize = readUInt32(at: eocdOffset + 12, in: data)
        let centralDirOffset = readUInt32(at: eocdOffset + 16, in: data)

        guard centralDirOffset + centralDirSize <= data.count else {
            throw MiniZipError("Central directory extends beyond file")
        }

        // Parse Central Directory Records
        var entries: [ZipEntry] = []
        var offset = Int(centralDirOffset)

        for _ in 0..<totalEntries {
            guard offset + 46 <= data.count else {
                throw MiniZipError("Central directory record truncated")
            }

            let signature = readUInt32(at: offset, in: data)
            guard signature == 0x02014b50 else {
                throw MiniZipError("Invalid central directory signature at offset \(offset)")
            }

            let nameLen = Int(readUInt16(at: offset + 28, in: data))
            let extraLen = Int(readUInt16(at: offset + 30, in: data))
            let commentLen = Int(readUInt16(at: offset + 32, in: data))
            let compressionMethod = readUInt16(at: offset + 10, in: data)
            let crc32 = readUInt32(at: offset + 16, in: data)
            let compressedSize = readUInt32(at: offset + 20, in: data)
            let uncompressedSize = readUInt32(at: offset + 24, in: data)
            let localHeaderOffset = readUInt32(at: offset + 42, in: data)

            guard offset + 46 + nameLen <= data.count else {
                throw MiniZipError("Central directory name truncated")
            }

            let nameData = data.subdata(in: (offset + 46)..<(offset + 46 + nameLen))
            let name = String(data: nameData, encoding: .utf8) ?? ""

            let isDirectory = name.hasSuffix("/") || uncompressedSize == 0

            entries.append(ZipEntry(
                name: name,
                compressedSize: compressedSize,
                uncompressedSize: uncompressedSize,
                compressionMethod: compressionMethod,
                crc32: crc32,
                localHeaderOffset: localHeaderOffset,
                isDirectory: isDirectory
            ))

            offset += 46 + nameLen + extraLen + commentLen
        }

        return entries
    }

    private static func extractEntry(data: Data, entry: ZipEntry) throws -> Data {
        // Read Local File Header
        let localHeaderOffset = Int(entry.localHeaderOffset)
        guard localHeaderOffset + 30 <= data.count else {
            throw MiniZipError("Local file header truncated")
        }

        let signature = readUInt32(at: localHeaderOffset, in: data)
        guard signature == 0x04034b50 else {
            throw MiniZipError("Invalid local file header signature")
        }

        let nameLen = Int(readUInt16(at: localHeaderOffset + 26, in: data))
        let extraLen = Int(readUInt16(at: localHeaderOffset + 28, in: data))

        let dataStart = localHeaderOffset + 30 + nameLen + extraLen
        let dataEnd = dataStart + Int(entry.compressedSize)

        guard dataEnd <= data.count else {
            throw MiniZipError("Entry data extends beyond file")
        }

        let compressedData = data.subdata(in: dataStart..<dataEnd)

        // Decompress based on method
        switch entry.compressionMethod {
        case 0: // Stored
            return compressedData
        case 8: // Deflate
            return try inflateDecompress(data: compressedData, expectedSize: entry.uncompressedSize)
        default:
            throw MiniZipError("Unsupported compression method: \(entry.compressionMethod)")
        }
    }

    // MARK: - zlib Helpers

    private static func inflateDecompress(data: Data, expectedSize: UInt32) throws -> Data {
        var stream = z_stream()
        stream.zalloc = nil
        stream.zfree = nil
        stream.opaque = nil

        let ret = inflateInit2_(&stream, -MAX_WBITS, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
        guard ret == Z_OK else {
            throw MiniZipError("inflateInit2_ failed: \(ret)")
        }
        defer { inflateEnd(&stream) }

        return try data.withUnsafeBytes { (inputPtr: UnsafeRawBufferPointer) -> Data in
            let inputBase = inputPtr.bindMemory(to: Bytef.self).baseAddress!
            stream.next_in = UnsafeMutablePointer<Bytef>(mutating: inputBase)
            stream.avail_in = uInt(data.count)

            var outputData = Data()
            outputData.reserveCapacity(Int(expectedSize))

            let chunkSize = 16384
            var chunk = [UInt8](repeating: 0, count: chunkSize)

            while true {
                let chunkResult: Data = chunk.withUnsafeMutableBufferPointer { outputBuffer -> Data in
                    stream.next_out = outputBuffer.baseAddress!
                    stream.avail_out = uInt(chunkSize)

                    let status = inflate(&stream, Z_NO_FLUSH)
                    if status == Z_STREAM_END {
                        let produced = chunkSize - Int(stream.avail_out)
                        return Data(outputBuffer.prefix(produced))
                    }
                    guard status == Z_OK else {
                        // Throwing inside closure can be caught or handled
                        return Data()
                    }
                    let produced = chunkSize - Int(stream.avail_out)
                    return Data(outputBuffer.prefix(produced))
                }

                // Check inflate status outside closure
                if stream.msg != nil {
                    // zlib set message on error
                }

                outputData.append(chunkResult)

                if stream.avail_out > 0 && stream.total_out >= expectedSize {
                    break
                }
                if stream.avail_in == 0 && chunkResult.isEmpty {
                    break
                }
            }

            return outputData
        }
    }

    private static func deflateCompress(data: Data) throws -> (Data, UInt16) {
        var stream = z_stream()
        stream.zalloc = nil
        stream.zfree = nil
        stream.opaque = nil

        let ret = deflateInit2_(&stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, -MAX_WBITS, 8, Z_DEFAULT_STRATEGY, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
        guard ret == Z_OK else {
            throw MiniZipError("deflateInit2_ failed: \(ret)")
        }
        defer { deflateEnd(&stream) }

        return try data.withUnsafeBytes { (inputPtr: UnsafeRawBufferPointer) -> (Data, UInt16) in
            let inputBase = inputPtr.bindMemory(to: Bytef.self).baseAddress!
            stream.next_in = UnsafeMutablePointer<Bytef>(mutating: inputBase)
            stream.avail_in = uInt(data.count)

            var compressedData = Data()
            let chunkSize = 16384
            var chunk = [UInt8](repeating: 0, count: chunkSize)

            // Compress with Z_NO_FLUSH while input remains
            while stream.avail_in > 0 {
                let chunkResult = chunk.withUnsafeMutableBufferPointer { outputBuffer -> Data in
                    stream.next_out = outputBuffer.baseAddress!
                    stream.avail_out = uInt(chunkSize)

                    let status = deflate(&stream, Z_NO_FLUSH)
                    let produced = chunkSize - Int(stream.avail_out)
                    return Data(outputBuffer.prefix(produced))
                }
                compressedData.append(chunkResult)
            }

            // Finish compression
            var finishRet: Int32 = Z_OK
            repeat {
                let chunkResult = chunk.withUnsafeMutableBufferPointer { outputBuffer -> Data in
                    stream.next_out = outputBuffer.baseAddress!
                    stream.avail_out = uInt(chunkSize)

                    let status = deflate(&stream, Z_FINISH)
                    finishRet = status
                    let produced = chunkSize - Int(stream.avail_out)
                    return Data(outputBuffer.prefix(produced))
                }
                compressedData.append(chunkResult)
            } while finishRet != Z_STREAM_END

            if compressedData.count >= data.count {
                return (data, 0)
            }
            return (compressedData, 8)
        }
    }

    // MARK: - ZIP Writing Helpers

    private static func buildLocalFileHeader(entry: ZipEntry, nameData: Data, extraData: Data = Data()) -> Data {
        var header = Data()
        header.append(contentsOf: UInt32(0x04034b50).littleEndianBytes) // Signature
        header.append(contentsOf: UInt16(20).littleEndianBytes)        // Version needed to extract
        header.append(contentsOf: UInt16(0).littleEndianBytes)         // General purpose bit flag
        header.append(contentsOf: entry.compressionMethod.littleEndianBytes) // Compression method
        header.append(contentsOf: UInt16(0).littleEndianBytes)         // Last mod time
        header.append(contentsOf: UInt16(0).littleEndianBytes)         // Last mod date
        header.append(contentsOf: entry.crc32.littleEndianBytes)       // CRC-32
        header.append(contentsOf: entry.compressedSize.littleEndianBytes) // Compressed size
        header.append(contentsOf: entry.uncompressedSize.littleEndianBytes) // Uncompressed size
        header.append(contentsOf: UInt16(nameData.count).littleEndianBytes) // File name length
        header.append(contentsOf: UInt16(extraData.count).littleEndianBytes) // Extra field length
        header.append(nameData)
        header.append(extraData)
        return header
    }

    private static func buildCentralDirectoryRecord(entry: ZipEntry, nameData: Data) -> Data {
        var record = Data()
        record.append(contentsOf: UInt32(0x02014b50).littleEndianBytes) // Signature
        record.append(contentsOf: UInt16(20).littleEndianBytes)         // Version made by
        record.append(contentsOf: UInt16(20).littleEndianBytes)         // Version needed to extract
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // General purpose bit flag
        record.append(contentsOf: entry.compressionMethod.littleEndianBytes) // Compression method
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // Last mod time
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // Last mod date
        record.append(contentsOf: entry.crc32.littleEndianBytes)        // CRC-32
        record.append(contentsOf: entry.compressedSize.littleEndianBytes) // Compressed size
        record.append(contentsOf: entry.uncompressedSize.littleEndianBytes) // Uncompressed size
        record.append(contentsOf: UInt16(nameData.count).littleEndianBytes) // File name length
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // Extra field length
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // File comment length
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // Disk number start
        record.append(contentsOf: UInt16(0).littleEndianBytes)          // Internal file attributes
        record.append(contentsOf: entry.isDirectory ? UInt32(0x41ED0000).littleEndianBytes : UInt32(0x81A40000).littleEndianBytes) // External file attributes
        record.append(contentsOf: entry.localHeaderOffset.littleEndianBytes) // Relative offset of local header
        record.append(nameData)
        return record
    }

    // MARK: - Byte Reading Helpers

    private static func readUInt16(at offset: Int, in data: Data) -> UInt16 {
        guard offset + 2 <= data.count else { return 0 }
        return UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func readUInt32(at offset: Int, in data: Data) -> UInt32 {
        guard offset + 4 <= data.count else { return 0 }
        return UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }

    private static func findSignature(data: Data, signature: UInt32, fromEnd: Bool) -> Int? {
        let sigBytes = signature.littleEndianBytes
        if fromEnd {
            for i in stride(from: data.count - 4, through: 0, by: -1) {
                if data[i] == sigBytes[0] &&
                   data[i+1] == sigBytes[1] &&
                   data[i+2] == sigBytes[2] &&
                   data[i+3] == sigBytes[3] {
                    return i
                }
            }
        } else {
            for i in 0..<(data.count - 3) {
                if data[i] == sigBytes[0] &&
                   data[i+1] == sigBytes[1] &&
                   data[i+2] == sigBytes[2] &&
                   data[i+3] == sigBytes[3] {
                    return i
                }
            }
        }
        return nil
    }
}

// MARK: - UInt16/UInt32 Extensions

extension UInt16 {
    var littleEndianBytes: [UInt8] {
        [UInt8(self & 0xFF), UInt8((self >> 8) & 0xFF)]
    }
}

extension UInt32 {
    var littleEndianBytes: [UInt8] {
        [UInt8(self & 0xFF), UInt8((self >> 8) & 0xFF), UInt8((self >> 16) & 0xFF), UInt8((self >> 24) & 0xFF)]
    }
}

// MARK: - Errors

enum MiniZipError: Error, LocalizedError {
    case message(String)
    init(_ message: String) { self = .message(message) }
    var errorDescription: String? {
        switch self {
        case .message(let msg): return "MiniZip Error: \(msg)"
        }
    }
}
