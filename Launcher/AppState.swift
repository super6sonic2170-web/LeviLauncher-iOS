import SwiftUI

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
}