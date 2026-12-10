import Foundation
import UIKit
import Security

// Import csops symbol
@_silgen_name("csops")
private func csops(_ pid: pid_t, _ ops: UInt32, _ useraddr: UnsafeMutableRawPointer?, _ usersize: Int) -> Int32

private let CS_DEBUGGED: UInt32 = 0x10000000

/// JIT Helper and Pairing Manager using SideInstaller / StikDebug integration
class JITHelper {
    static let shared = JITHelper()

    /// Checks status for JIT debugging via csops(CS_DEBUGGED)
    var isJITActive: Bool {
        var flags: UInt32 = 0
        let result = csops(getpid(), 0, &flags, UInt(MemoryLayout<UInt32>.size))
        return result == 0 && (flags & UInt32(CS_DEBUGGED)) != 0
    }

    /// Opens StikDebug deep link to enable JIT
    func requestJITActivation() {
        if let url = URL(string: "stikdebug://enable-jit?bundle-id=com.litelev.levilauncher.ios") {
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            } else {
                print("[JITHelper] StikDebug app not installed. Please enable JIT via JITStreamer or AltServer.")
            }
        }
    }

    /// Import and store .mobiledevicepairing file
    func importPairingFile(from url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let pairingDir = docs.appendingPathComponent("pairing", isDirectory: true)
        try FileManager.default.createDirectory(at: pairingDir, withIntermediateDirectories: true)

        let destURL = pairingDir.appendingPathComponent(url.lastPathComponent)
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.copyItem(at: url, to: destURL)
        print("[JITHelper] Imported pairing file: \(url.lastPathComponent)")
    }
}
