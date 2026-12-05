import SwiftUI
import UIKit
import AVFoundation
import AudioToolbox
import UniformTypeIdentifiers

// MARK: - Color Extensions
extension Color {
    static let leviBackgroundPrimary = Color(hex: "141619")
    static let leviBackgroundElevated = Color(hex: "1E2126")
    static let leviBackgroundTertiary = Color(hex: "2A2E35")
    static let leviGreenPrimary = Color(hex: "22C55E")
    static let leviGreenSecondary = Color(hex: "16A34A")
    static let leviGreenMuted = Color(hex: "22C55E").opacity(0.15)
    static let leviGreenGlow = Color(hex: "22C55E").opacity(0.4)
    static let leviTextPrimary = Color.white
    static let leviTextSecondary = Color.white.opacity(0.7)
    static let leviTextMuted = Color.white.opacity(0.4)
    static let leviTextOnGreen = Color.black
    static let leviCardBorder = Color.leviBackgroundTertiary
    static let leviDisabledGray = Color(hex: "3A3F47")
    static let leviErrorRed = Color(hex: "EF4444")
    static let leviWarningOrange = Color(hex: "F97316")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 1, 1, 1)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// MARK: - View Extensions
extension View {
    func leviCard() -> some View {
        self
            .background(Color.leviBackgroundElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.leviCardBorder, lineWidth: 1)
            )
            .cornerRadius(16)
    }

    func leviTextField() -> some View {
        self
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.leviBackgroundElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.leviCardBorder, lineWidth: 1)
            )
            .cornerRadius(10)
            .foregroundColor(.leviTextPrimary)
            .accentColor(.leviGreenPrimary)
    }

    func leviPrimaryButton(disabled: Bool = false) -> some View {
        self
            .font(.headline)
            .bold()
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(disabled ? Color.leviDisabledGray : Color.leviGreenPrimary)
            .cornerRadius(12)
            .animation(.easeInOut(duration: 0.2), value: disabled)
    }

    func leviSecondaryButton() -> some View {
        self
            .font(.headline)
            .bold()
            .foregroundColor(.leviGreenPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.leviGreenMuted)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.leviGreenPrimary.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(12)
    }

    func hideListBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Color.leviBackgroundPrimary)
    }
}

// MARK: - Custom Progress View Style
struct LeviProgressViewStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.leviBackgroundTertiary)
                    .frame(height: 10)
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.leviGreenPrimary)
                    .frame(width: geometry.size.width * (configuration.fractionCompleted ?? 0), height: 10)
            }
        }
        .frame(height: 10)
    }
}

// MARK: - Toggle Style
struct LeviToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: { configuration.isOn.toggle() }) {
            RoundedRectangle(cornerRadius: 16)
                .fill(configuration.isOn ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                .frame(width: 52, height: 32)
                .overlay(
                    Circle()
                        .fill(Color.white)
                        .frame(width: 26, height: 26)
                        .offset(x: configuration.isOn ? 10 : -10)
                        .shadow(radius: 2)
                )
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isOn)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showOnboarding = false
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomePlayView()
                .tabItem {
                    Label("Play", systemImage: "play.circle.fill")
                }
                .tag(0)

            VersionsManagerView()
                .tabItem {
                    Label("Versions", systemImage: "cube.box.fill")
                }
                .tag(1)

            ModsManagerView()
                .tabItem {
                    Label("Native Mods", systemImage: "puzzlepiece.extension.fill")
                }
                .tag(2)

            ContentManagerView()
                .tabItem {
                    Label("Worlds & Packs", systemImage: "map.fill")
                }
                .tag(3)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(4)
        }
        .accentColor(.leviGreenPrimary)
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(onComplete: { showOnboarding = false })
        }
        .onAppear {
            if !appState.hasCompletedOnboarding {
                showOnboarding = true
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - 1. Home / Play Screen
struct HomePlayView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingLaunchAlert = false
    @State private var launchStatusText = ""
    @State private var showingVersionPicker = false
    @State private var showingDownloadPicker = false
    @State private var isLaunching = false

    var canLaunch: Bool {
        appState.selectedVersion != nil && (appState.isAppleIDAuthenticated || appState.hasImportedMinecraft)
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Header branding card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "gamecontroller.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(.leviGreenPrimary)
                                VStack(alignment: .leading) {
                                    Text("LeviLauncher")
                                        .font(.title2)
                                        .bold()
                                        .foregroundColor(.leviTextPrimary)
                                    Text("iOS Native Minecraft Launcher")
                                        .font(.subheadline)
                                        .foregroundColor(.leviTextSecondary)
                                }
                                Spacer()
                                Circle()
                                    .fill(appState.p12Info != nil ? Color.leviGreenPrimary : Color.leviWarningOrange)
                                    .frame(width: 12, height: 12)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.leviTextPrimary.opacity(0.3), lineWidth: 2)
                                    )
                            }
                        }
                        .padding()
                        .leviCard()
                        .padding(.horizontal)

                        // Active Version Selector Card
                        VStack(alignment: .leading, spacing: 12) {
                            Text("ACTIVE INSTANCE")
                                .font(.caption)
                                .bold()
                                .foregroundColor(.leviTextMuted)

                            HStack {
                                Image(systemName: "cube.fill")
                                    .foregroundColor(.leviGreenPrimary)
                                    .font(.title3)
                                VStack(alignment: .leading) {
                                    Text(appState.selectedVersion?.displayName ?? "Select a version")
                                        .font(.headline)
                                        .foregroundColor(.leviTextPrimary)
                                    Text(appState.selectedVersion?.releaseDate ?? "")
                                        .font(.caption)
                                        .foregroundColor(.leviTextMuted)
                                }
                                Spacer()
                                NavigationLink(destination: VersionsManagerView()) {
                                    Text("Change")
                                        .font(.subheadline)
                                        .bold()
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.leviGreenMuted)
                                        .foregroundColor(.leviGreenPrimary)
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding()
                        .leviCard()
                        .padding(.horizontal)

                        // Quick Mod Status Summary Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("ACTIVE NATIVE MODS")
                                    .font(.caption)
                                    .bold()
                                    .foregroundColor(.leviTextMuted)
                                Spacer()
                                Text("\(appState.modules.filter { $0.isEnabled }.count) Enabled")
                                    .font(.caption)
                                    .foregroundColor(.leviGreenPrimary)
                            }

                            if appState.modules.filter({ $0.isEnabled }).isEmpty {
                                Text("No mods enabled")
                                    .font(.subheadline)
                                    .foregroundColor(.leviTextMuted)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 8)
                            } else {
                                ForEach(appState.modules.filter { $0.isEnabled }.prefix(3)) { mod in
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.leviGreenPrimary)
                                            .font(.subheadline)
                                        Text(mod.name)
                                            .font(.subheadline)
                                            .foregroundColor(.leviTextPrimary)
                                        Spacer()
                                        Text(mod.version)
                                            .font(.caption2)
                                            .foregroundColor(.leviTextMuted)
                                    }
                                }
                            }
                        }
                        .padding()
                        .leviCard()
                        .padding(.horizontal)

                        // Apple ID Status / Launch Readiness Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: canLaunch ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                                    .foregroundColor(canLaunch ? .leviGreenPrimary : .leviWarningOrange)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(canLaunch ? "Ready to Launch" : "Setup Required")
                                        .font(.headline)
                                        .foregroundColor(.leviTextPrimary)
                                    Text(canLaunch ? "All requirements met" : launchHintText)
                                        .font(.caption)
                                        .foregroundColor(.leviTextSecondary)
                                }
                            }
                        }
                        .padding()
                        .leviCard()
                        .padding(.horizontal)

                        // Launch Button
                        Button(action: {
                            guard let version = appState.selectedVersion else { return }
                            isLaunching = true
                            SoundManager.shared.play(.click)
                            LiveContainerRunner.launchInstance(version: version, modules: appState.modules, p12Data: appState.p12Data, password: appState.p12Password) { success, msg in
                                isLaunching = false
                                launchStatusText = msg
                                showingLaunchAlert = true
                                SoundManager.shared.play(success ? .success : .error)
                            }
                        }) {
                            HStack {
                                if isLaunching {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                        .scaleEffect(0.9)
                                } else {
                                    Image(systemName: "play.fill")
                                        .font(.title2)
                                }
                                Text(isLaunching ? "LAUNCHING..." : "LAUNCH MINECRAFT")
                                    .font(.headline)
                                    .bold()
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                        }
                        .leviPrimaryButton(disabled: !canLaunch || isLaunching)
                        .disabled(!canLaunch || isLaunching)
                        .padding(.horizontal)

                        // Download Minecraft Version Button
                        Button(action: {
                            showingDownloadPicker = true
                            SoundManager.shared.play(.click)
                        }) {
                            HStack {
                                Image(systemName: "icloud.and.arrow.down.fill")
                                    .font(.title3)
                                Text("DOWNLOAD MINECRAFT VERSION")
                                    .font(.headline)
                                    .bold()
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                        }
                        .leviSecondaryButton()
                        .padding(.horizontal)

                        // Download Progress (if downloading)
                        if appState.isDownloadingVersion {
                            VStack(spacing: 8) {
                                ProgressView(value: appState.downloadProgress)
                                    .progressViewStyle(LeviProgressViewStyle())
                                Text("Downloading Minecraft \(appState.downloadingVersion)… \(Int(appState.downloadProgress * 100))%")
                                    .font(.caption)
                                    .foregroundColor(.leviTextSecondary)
                            }
                            .padding()
                            .leviCard()
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationBarHidden(true)
            .alert(isPresented: $showingLaunchAlert) {
                Alert(title: Text("LeviLauncher Execution"), message: Text(launchStatusText), dismissButton: .default(Text("OK")))
            }
            .sheet(isPresented: $showingDownloadPicker) {
                VersionDownloadSheet(onDismiss: { showingDownloadPicker = false })
            }
        }
        .navigationViewStyle(.stack)
    }

    private var launchHintText: String {
        var hints: [String] = []
        if !appState.isAppleIDAuthenticated {
            hints.append("Sign in with Apple ID")
        }
        if !appState.hasImportedMinecraft && appState.selectedVersion == nil {
            hints.append("Select or import Minecraft")
        }
        return hints.joined(separator: " or ")
    }
}

// MARK: - Version Download Sheet
struct VersionDownloadSheet: View {
    @EnvironmentObject var appState: AppState
    let onDismiss: () -> Void

    private let availableVersions = [
        ("1.21.44", "1.21.44", "Nov 2024"),
        ("1.21.43", "1.21.43", "Oct 2024"),
        ("1.21.42", "1.21.42", "Oct 2024"),
        ("1.21.41", "1.21.41", "Sep 2024"),
        ("1.21.40", "1.21.40", "Sep 2024"),
        ("1.21.30", "1.21.30", "Aug 2024"),
        ("1.21.20", "1.21.20", "Jul 2024"),
        ("1.21.10", "1.21.10", "Jun 2024"),
        ("1.21.0", "1.21.0 (Tricky Trials)", "Jun 2024"),
        ("1.20.81", "1.20.81", "May 2024"),
    ]

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    Section(header: Text("AVAILABLE VERSIONS").font(.caption).foregroundColor(.leviTextMuted)) {
                        ForEach(availableVersions, id: \.0) { version in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(version.1)
                                        .font(.headline)
                                        .foregroundColor(.leviTextPrimary)
                                    Text("Released: \(version.2)")
                                        .font(.caption)
                                        .foregroundColor(.leviTextMuted)
                                }
                                Spacer()
                                if appState.isDownloadingVersion && appState.downloadingVersion == version.1 {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .leviGreenPrimary))
                                        .scaleEffect(0.8)
                                } else if appState.versions.contains(where: { $0.version == version.1 && $0.isDownloaded }) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.leviGreenPrimary)
                                } else {
                                    Button(action: {
                                        downloadVersion(version.1)
                                    }) {
                                        Text("Download")
                                            .font(.subheadline)
                                            .bold()
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 6)
                                            .background(Color.leviGreenMuted)
                                            .foregroundColor(.leviGreenPrimary)
                                            .cornerRadius(8)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Download Version")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        onDismiss()
                        SoundManager.shared.play(.click)
                    }
                    .foregroundColor(.leviGreenPrimary)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func downloadVersion(_ version: String) {
        appState.isDownloadingVersion = true
        appState.downloadingVersion = version
        appState.downloadProgress = 0

        StoreDownloader.shared.downloadMinecraftIPA(version: version) { success, url in
            DispatchQueue.main.async {
                appState.isDownloadingVersion = false
                if success {
                    appState.statusMessage = "Downloaded Minecraft \(version)"
                    SoundManager.shared.play(.success)
                    if let idx = appState.versions.firstIndex(where: { $0.version == version }) {
                        appState.versions[idx].isDownloaded = true
                        appState.selectedVersion = appState.versions[idx]
                    }
                } else {
                    appState.statusMessage = "Failed to download \(version)"
                    SoundManager.shared.play(.error)
                }
            }
        }
    }
}

// MARK: - 2. Versions & Instances Manager
struct VersionsManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingAddVersion = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    Section(header: Text("AVAILABLE MINECRAFT VERSIONS").font(.caption).foregroundColor(.leviTextMuted)) {
                        ForEach($appState.versions) { $version in
                            HStack {
                                Image(systemName: version.isDownloaded ? "checkmark.circle.fill" : "icloud.and.download")
                                    .foregroundColor(version.isDownloaded ? .leviGreenPrimary : .leviGreenPrimary.opacity(0.6))
                                    .font(.title3)
                                VStack(alignment: .leading) {
                                    Text(version.displayName)
                                        .font(.headline)
                                        .foregroundColor(.leviTextPrimary)
                                    Text("Released: \(version.releaseDate)")
                                        .font(.caption)
                                        .foregroundColor(.leviTextMuted)
                                }
                                Spacer()
                                if version.isDownloaded {
                                    Button(action: {
                                        appState.selectedVersion = version
                                        SoundManager.shared.play(.click)
                                    }) {
                                        Text(appState.selectedVersion?.version == version.version ? "Active" : "Select")
                                            .font(.subheadline)
                                            .bold()
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(appState.selectedVersion?.version == version.version ? Color.leviGreenMuted : Color.leviBackgroundTertiary)
                                            .foregroundColor(appState.selectedVersion?.version == version.version ? .leviGreenPrimary : .leviTextSecondary)
                                            .cornerRadius(6)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Button(action: {
                                        downloadVersion(version.version)
                                    }) {
                                        Text("Download")
                                            .font(.subheadline)
                                            .bold()
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Color.leviGreenMuted)
                                            .foregroundColor(.leviGreenPrimary)
                                            .cornerRadius(6)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section(header: Text("APP STORE .IPA DOWNLOADER").font(.caption).foregroundColor(.leviTextMuted)) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Apple ID Authentication (ipatool)")
                                .font(.subheadline)
                                .bold()
                                .foregroundColor(.leviTextPrimary)

                            TextField("Apple ID Email", text: $appState.appleIdUsername)
                                .leviTextField()
                                .autocapitalization(.none)

                            SecureField("App-Specific Password", text: $appState.appleIdPassword)
                                .leviTextField()

                            Button(action: {
                                authenticateAppleID()
                            }) {
                                HStack {
                                    Image(systemName: "person.badge.key.fill")
                                    Text("Authenticate & Link Store")
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                            }
                            .leviPrimaryButton(disabled: appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
                            .disabled(appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Versions Manager")
        }
        .navigationViewStyle(.stack)
    }

    private func downloadVersion(_ version: String) {
        appState.isDownloadingVersion = true
        appState.downloadingVersion = version
        appState.downloadProgress = 0

        StoreDownloader.shared.downloadMinecraftIPA(version: version) { success, url in
            DispatchQueue.main.async {
                appState.isDownloadingVersion = false
                if success {
                    appState.statusMessage = "Downloaded Minecraft \(version)"
                    SoundManager.shared.play(.success)
                    if let idx = appState.versions.firstIndex(where: { $0.version == version }) {
                        appState.versions[idx].isDownloaded = true
                        appState.selectedVersion = appState.versions[idx]
                    }
                } else {
                    appState.statusMessage = "Failed to download \(version)"
                    SoundManager.shared.play(.error)
                }
            }
        }
    }

    private func authenticateAppleID() {
        StoreDownloader.shared.authenticateWithAppleID(appleId: appState.appleIdUsername, password: appState.appleIdPassword) { success, msg in
            DispatchQueue.main.async {
                appState.statusMessage = msg
                if success {
                    appState.isAppleIDAuthenticated = true
                    SoundManager.shared.play(.success)
                } else {
                    SoundManager.shared.play(.error)
                }
            }
        }
    }
}

// MARK: - 3. Native Mods Manager
struct ModsManagerView: View {
    @EnvironmentObject var appState: AppState

    private var categorizedModules: [(String, [ModModule])] {
        let visuals = appState.modules.filter { $0.category == "Visuals" }
        let hud = appState.modules.filter { $0.category == "HUD" }
        let packet = appState.modules.filter { $0.category == "Packet / Utility" }
        return [
            ("VISUALS", visuals),
            ("HUD", hud),
            ("PACKET / UTILITY", packet)
        ].filter { !$0.1.isEmpty }
    }

    private var moduleIndices: [(String, [Int])] {
        categorizedModules.map { category, modules in
            let indices = modules.compactMap { module in
                appState.modules.firstIndex { $0.id == module.id }
            }
            return (category, indices)
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    ForEach(categorizedModules, id: \.0) { category, modules in
                        Section(header:
                            Text(category)
                                .font(.caption)
                                .bold()
                                .foregroundColor(.leviTextMuted)
                                .textCase(.uppercase)
                        ) {
                            ForEach(modules.indices, id: \.self) { index in
                                let module = modules[index]
                                let binding = Binding(
                                    get: { module.isEnabled },
                                    set: { newValue in
                                        if let stateIndex = appState.modules.firstIndex(where: { $0.id == module.id }) {
                                            appState.modules[stateIndex].isEnabled = newValue
                                            appState.syncModuleToUserDefaults(appState.modules[stateIndex])
                                            SoundManager.shared.play(.toggle)
                                        }
                                    }
                                )
                                ModuleRow(module: module, isEnabled: binding)
                            }
                            .onMove { indices, newOffset in
                                moveModules(in: category, indices: indices, newOffset: newOffset)
                            }
                        }
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Native Mods Manager")
            .toolbar {
                EditButton()
                    .foregroundColor(.leviGreenPrimary)
            }
        }
        .navigationViewStyle(.stack)
    }

    private func moveModules(in category: String, indices: IndexSet, newOffset: Int) {
        var allModules = appState.modules
        var categoryModules = allModules.filter { $0.category == category }
        categoryModules.move(fromOffsets: indices, toOffset: newOffset)

        var index = 0
        for (i, mod) in allModules.enumerated() {
            if mod.category == category {
                allModules[i].loadOrder = categoryModules[index].loadOrder
                index += 1
            }
        }
        appState.modules = allModules
    }
}

// MARK: - Module Row Helper View
struct ModuleRow: View {
    let module: ModModule
    @Binding var isEnabled: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(module.name)
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Text(module.description)
                    .font(.caption)
                    .foregroundColor(.leviTextSecondary)
                Text("By \(module.author) • v\(module.version)")
                    .font(.caption2)
                    .foregroundColor(.leviTextMuted)
            }
            Spacer()
            Toggle("", isOn: $isEnabled)
                .labelsHidden()
                .toggleStyle(LeviToggleStyle())
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 4. Content Manager (Worlds & Packs)
struct ContentManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingWorldImporter = false
    @State private var showingPackImporter = false
    @State private var showingAddonImporter = false
    @State private var showingDylibImporter = false
    @State private var showingFolderPicker = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    Section(header: Text("INSTALLED WORLDS (.MCWORLD)").font(.caption).foregroundColor(.leviTextMuted)) {
                        if appState.worlds.isEmpty {
                            Text("No worlds installed")
                                .foregroundColor(.leviTextMuted)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 20)
                        } else {
                            ForEach(appState.worlds) { world in
                                HStack {
                                    Image(systemName: "globe")
                                        .foregroundColor(.leviGreenPrimary)
                                        .font(.title2)
                                    VStack(alignment: .leading) {
                                        Text(world.displayName)
                                            .font(.headline)
                                            .foregroundColor(.leviTextPrimary)
                                        Text("Folder: \(world.folderName)")
                                            .font(.caption)
                                            .foregroundColor(.leviTextMuted)
                                    }
                                    Spacer()
                                    Text("\(world.sizeBytes / 1024 / 1024) MB")
                                        .font(.caption)
                                        .foregroundColor(.leviTextMuted)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    Section(header: Text("BEHAVIOR PACKS (.MCPACK)").font(.caption).foregroundColor(.leviTextMuted)) {
                        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                            let packsDir = docs.appendingPathComponent("games/com.mojang/behavior_packs", isDirectory: true)
                            if let contents = try? FileManager.default.contentsOfDirectory(at: packsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
                                let packs = contents.filter { $0.hasDirectoryPath }
                                if packs.isEmpty {
                                    Text("No behavior packs installed")
                                        .foregroundColor(.leviTextMuted)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.vertical, 10)
                                } else {
                                    ForEach(packs, id: \.self) { pack in
                                        HStack {
                                            Image(systemName: "puzzlepiece")
                                                .foregroundColor(.leviWarningOrange)
                                                .font(.title2)
                                            VStack(alignment: .leading) {
                                                Text(pack.lastPathComponent)
                                                    .font(.headline)
                                                    .foregroundColor(.leviTextPrimary)
                                                Text("Behavior Pack")
                                                    .font(.caption)
                                                    .foregroundColor(.leviTextMuted)
                                            }
                                            Spacer()
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            } else {
                                Text("No behavior packs installed")
                                    .foregroundColor(.leviTextMuted)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 10)
                            }
                        }
                    }

                    Section(header: Text("RESOURCE PACKS (.MCPACK)").font(.caption).foregroundColor(.leviTextMuted)) {
                        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                            let packsDir = docs.appendingPathComponent("games/com.mojang/resource_packs", isDirectory: true)
                            if let contents = try? FileManager.default.contentsOfDirectory(at: packsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
                                let packs = contents.filter { $0.hasDirectoryPath }
                                if packs.isEmpty {
                                    Text("No resource packs installed")
                                        .foregroundColor(.leviTextMuted)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.vertical, 10)
                                } else {
                                    ForEach(packs, id: \.self) { pack in
                                        HStack {
                                            Image(systemName: "paintpalette")
                                                .foregroundColor(.purple)
                                                .font(.title2)
                                            VStack(alignment: .leading) {
                                                Text(pack.lastPathComponent)
                                                    .font(.headline)
                                                    .foregroundColor(.leviTextPrimary)
                                                Text("Resource Pack")
                                                    .font(.caption)
                                                    .foregroundColor(.leviTextMuted)
                                            }
                                            Spacer()
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            } else {
                                Text("No resource packs installed")
                                    .foregroundColor(.leviTextMuted)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 10)
                            }
                        }
                    }

                    Section(header: Text("IMPORT CONTENT").font(.caption).foregroundColor(.leviTextMuted)) {
                        Button(action: { showingWorldImporter = true; SoundManager.shared.play(.click) }) {
                            Label("Import World (.mcworld)", systemImage: "square.and.arrow.down.on.square")
                                .foregroundColor(.leviGreenPrimary)
                        }
                        Button(action: { showingPackImporter = true; SoundManager.shared.play(.click) }) {
                            Label("Import Behavior Pack (.mcpack)", systemImage: "puzzlepiece.extension")
                                .foregroundColor(.leviWarningOrange)
                        }
                        Button(action: { showingAddonImporter = true; SoundManager.shared.play(.click) }) {
                            Label("Import Addon (.mcaddon)", systemImage: "doc.badge.plus")
                                .foregroundColor(.purple)
                        }
                        Button(action: { showingDylibImporter = true; SoundManager.shared.play(.click) }) {
                            Label("Import Mod (.dylib)", systemImage: "shippingbox")
                                .foregroundColor(.leviGreenPrimary)
                        }
                        Button(action: { showingFolderPicker = true; SoundManager.shared.play(.click) }) {
                            Label("Import Existing com.mojang Folder", systemImage: "folder.badge.plus")
                                .foregroundColor(.leviGreenSecondary)
                        }
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Worlds & Packs")
            .fileImporter(isPresented: $showingWorldImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                handleImport(result: result, types: ["mcworld"])
            }
            .fileImporter(isPresented: $showingPackImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                handleImport(result: result, types: ["mcpack"])
            }
            .fileImporter(isPresented: $showingAddonImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                handleImport(result: result, types: ["mcaddon"])
            }
            .fileImporter(isPresented: $showingDylibImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                handleImport(result: result, types: ["dylib"])
            }
            .fileImporter(isPresented: $showingFolderPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                handleFolderImport(result: result)
            }
        }
        .navigationViewStyle(.stack)
    }

    private func handleImport(result: Result<[URL], Error>, types: [String]) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            if url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                let ext = url.pathExtension.lowercased()
                if types.contains(ext) {
                    appState.importContent(from: [url])
                    SoundManager.shared.play(.success)
                } else {
                    appState.statusMessage = "Wrong file type. Expected: \(types.joined(separator: ", "))"
                    SoundManager.shared.play(.error)
                }
            }
        case .failure(let error):
            appState.statusMessage = "Import failed: \(error.localizedDescription)"
            SoundManager.shared.play(.error)
        }
    }

    private func handleFolderImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            if url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                appState.importMojangFolder(from: url)
                SoundManager.shared.play(.success)
            }
        case .failure(let error):
            appState.statusMessage = "Folder import failed: \(error.localizedDescription)"
            SoundManager.shared.play(.error)
        }
    }
}

// MARK: - 5. Settings & .p12 Certificate Manager
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingFileImporter = false
    @State private var showingOnboarding = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                Form {
                    Section(header: Text(".P12 SIGNING CERTIFICATE (LiveContainer Execution)").font(.caption).foregroundColor(.leviTextMuted)) {
                        if let cert = appState.p12Info {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Common Name: \(cert.commonName)")
                                    .font(.headline)
                                    .foregroundColor(.leviTextPrimary)
                                Text("Team ID: \(cert.teamId)")
                                    .font(.subheadline)
                                    .foregroundColor(.leviTextSecondary)
                                Text("Expires: \(cert.expirationDate, formatter: dateFormatter)")
                                    .font(.caption)
                                    .foregroundColor(.leviGreenPrimary)
                            }
                            Button("Remove Certificate") {
                                appState.p12Info = nil
                                appState.p12Data = nil
                                SoundManager.shared.play(.click)
                            }
                            .foregroundColor(.leviErrorRed)
                        } else {
                            Button("Import .p12 Certificate File") {
                                showingFileImporter = true
                                SoundManager.shared.play(.click)
                            }
                            .foregroundColor(.leviGreenPrimary)
                            SecureField("Certificate Password", text: $appState.p12Password)
                                .leviTextField()
                        }
                    }

                    Section(header: Text("UI SOUND EFFECTS").font(.caption).foregroundColor(.leviTextMuted)) {
                        Toggle("Enable Sound Effects", isOn: $appState.soundEnabled)
                            .tint(.leviGreenPrimary)
                            .foregroundColor(.leviTextPrimary)
                    }

                    Section(header: Text("ONBOARDING").font(.caption).foregroundColor(.leviTextMuted)) {
                        Button("Re-run Setup Guide") {
                            showingOnboarding = true
                            SoundManager.shared.play(.click)
                        }
                        .foregroundColor(.leviGreenPrimary)
                    }

                    Section(header: Text("LAUNCHER INFORMATION").font(.caption).foregroundColor(.leviTextMuted)) {
                        HStack {
                            Text("LeviLauncher Version")
                            Spacer()
                            Text("1.0.0-iOS")
                                .foregroundColor(.leviTextMuted)
                        }
                        HStack {
                            Text("Reference Engine")
                            Spacer()
                            Text("LiteLDev/LeviLauncher-Android")
                                .foregroundColor(.leviTextMuted)
                        }
                    }

                    Section(header: Text("CREDITS").font(.caption).foregroundColor(.leviTextMuted)) {
                        Text("Powered by LiteLDev LeviLauncher, ipatool, and LiveContainer.")
                            .font(.caption)
                            .foregroundColor(.leviTextMuted)
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Settings")
        }
        .navigationViewStyle(.stack)
    }

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }()
}
