import SwiftUI
import UIKit
import AVFoundation
import AudioToolbox
import UniformTypeIdentifiers

// MARK: - View Extensions
extension View {
    @ViewBuilder
    func hideListBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollContentBackground(.hidden)
                .background(Color.leviBackgroundPrimary)
        } else {
            self.background(Color.leviBackgroundPrimary)
        }
    }
}

// MARK: - Version Row View

struct VersionRowView: View {
    let version: MinecraftVersion
    let isInstalled: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onDownload: () -> Void

    var body: some View {
        Button(action: {
            if isInstalled && !isSelected {
                onSelect()
            } else if !isInstalled {
                onDownload()
            }
        }) {
            HStack {
                Image(systemName: "cube.fill")
                    .foregroundColor(.leviGreenPrimary)
                VStack(alignment: .leading) {
                    Text(version.displayName)
                        .font(.headline)
                    Text(version.releaseDate)
                        .font(.caption)
                        .foregroundColor(.leviTextMuted)
                }
                Spacer()
                if isInstalled {
                    if isSelected {
                        Text("Active").leviTag(accent: true)
                    } else {
                        Text("Select")
                            .font(.subheadline.bold())
                            .foregroundColor(.leviGreenPrimary)
                    }
                } else {
                    Text("Download")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.leviGreenMuted)
                        .foregroundColor(.leviGreenPrimary)
                        .cornerRadius(8)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingOnboarding = false
    @State private var selectedTab = 0

    // Navigation state for Home tab actions
    @State private var showingCurseForgeExplorer = false
    @State private var showingImportPackage = false
    @State private var showingExternalModLoader = false
    @State private var importPackageType = ""

    var body: some View {
        TabView(selection: $selectedTab) {
            HomePlayView(
                showingCurseForgeExplorer: $showingCurseForgeExplorer,
                showingImportPackage: $showingImportPackage,
                importPackageType: $importPackageType,
                showingExternalModLoader: $showingExternalModLoader
            )
                .tabItem {
                    Label("Home", systemImage: "house.fill")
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
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView(onComplete: {
                showingOnboarding = false
                appState.hasCompletedOnboarding = true
            })
        }
        .sheet(isPresented: $showingCurseForgeExplorer) {
            CurseForgeView()
        }
        .sheet(isPresented: $showingImportPackage) {
            ImportPackageView(importType: importPackageType)
        }
        .sheet(isPresented: $showingExternalModLoader) {
            ExternalModLoaderView()
        }
        .onAppear {
            if !appState.hasCompletedOnboarding {
                showingOnboarding = true
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home Tab (Android-Style Dashboard - Matches activity_main.xml exactly)
struct HomePlayView: View {
    @EnvironmentObject var appState: AppState
    @Binding var showingCurseForgeExplorer: Bool
    @Binding var showingImportPackage: Bool
    @Binding var importPackageType: String
    @Binding var showingExternalModLoader: Bool

    @State private var showingLaunchAlert = false
    @State private var launchStatusText = ""
    @State private var isLaunching = false
    @State private var showingInstanceSelector = false

    var canLaunch: Bool {
        appState.selectedVersion != nil && (appState.isAppleIDAuthenticated || appState.hasImportedMinecraft)
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // 1. MAIN CARD: Instance Selector Pill + Launch Button Group
                        VStack(spacing: 16) {
                            // Instance Selector Pill
                            Button(action: { showingInstanceSelector = true }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "cube.fill")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(.leviGreenPrimary)
                                        .frame(width: 28, height: 28)
                                        .background(Color.leviGreenMuted)
                                        .cornerRadius(8)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Current Instance")
                                            .font(.caption2)
                                            .foregroundColor(.leviTextMuted)
                                        Text(appState.selectedVersion?.displayName ?? "Select Version")
                                            .font(.footnote.bold())
                                            .foregroundColor(.leviTextPrimary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.down")
                                        .font(.caption2)
                                        .foregroundColor(.leviTextMuted)
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 52)
                                .background(Color.leviBackgroundElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
                                )
                                .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())

                            // Launch Button Group
                            Button(action: launchGame) {
                                HStack(spacing: 8) {
                                    if isLaunching {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                            .scaleEffect(0.7)
                                    } else {
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 16, weight: .semibold))
                                    }
                                    Text(isLaunching ? "Launching..." : "Play")
                                        .font(.headline.bold())
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .leviPrimaryButton(disabled: !canLaunch || isLaunching)
                            .disabled(!canLaunch || isLaunching)
                        }
                        .padding(16)
                        .leviCard(cornerRadius: 16)

                        // 2. MOD CARD: Scrollable Enabled Mods List
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Enabled Mods")
                                    .font(.headline)
                                    .foregroundColor(.leviTextPrimary)
                                Spacer()
                                Button("Manage All") {
                                    // Switch to Mods tab by updating AppState if needed
                                    // We can't directly change tab from here without passing binding
                                }
                                .font(.caption.bold())
                                .foregroundColor(.leviGreenPrimary)
                            }

                            let enabledMods = appState.modules.filter { $0.isEnabled }
                            if enabledMods.isEmpty {
                                Text("No mods enabled — tap \"Manage All\" to enable mods")
                                    .font(.subheadline)
                                    .foregroundColor(.leviTextMuted)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 20)
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) {
                                        ForEach(enabledMods) { mod in
                                            ModCardRow(mod: mod)
                                        }
                                    }
                                    .padding(.horizontal, 4)
                                }
                            }
                        }
                        .padding(16)
                        .leviCard(cornerRadius: 16)

                        // 3. CONTENT CARD: Icon Chips for Worlds/Resource Packs/Skin Packs
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Content Management")
                                .font(.headline)
                                .foregroundColor(.leviTextPrimary)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ContentIconChip(title: "Worlds", count: appState.worlds.count, icon: "globe", color: .blue)
                                ContentIconChip(title: "Resource\nPacks", count: appState.resourcePackCount, icon: "paintpalette", color: .purple)
                                ContentIconChip(title: "Behavior\nPacks", count: appState.behaviorPackCount, icon: "puzzlepiece", color: .orange)
                                ContentIconChip(title: "Skin Packs", count: appState.skinPackCount, icon: "person.2.fill", color: .pink)
                            }
                        }
                        .padding(16)
                        .leviCard(cornerRadius: 16)

                        // 4. MISC CARD: CurseForge, Packages, External Mods - NOW WITH REAL NAVIGATION
                        VStack(spacing: 0) {
                            Button(action: {
                                showingCurseForgeExplorer = true
                                SoundManager.shared.play(.click)
                            }) {
                                MiscRow(title: "CurseForge Explorer", subtitle: "Browse & install mods", icon: "square.grid.3x3.fill", color: .orange)
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())

                            Divider().background(Color.leviBackgroundTertiary).padding(.leading, 50)

                            Button(action: {
                                importPackageType = "mcpack"
                                showingImportPackage = true
                                SoundManager.shared.play(.click)
                            }) {
                                MiscRow(title: "Import Package", subtitle: "Install .mcpack/.mcaddon", icon: "plus.app.fill", color: .leviGreenPrimary)
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())

                            Divider().background(Color.leviBackgroundTertiary).padding(.leading, 50)

                            Button(action: {
                                showingExternalModLoader = true
                                SoundManager.shared.play(.click)
                            }) {
                                MiscRow(title: "External Mod Loader", subtitle: "Load .dylib modules", icon: "gearshape.2.fill", color: .gray)
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())
                        }
                        .leviCard(cornerRadius: 16)

                        if appState.isDownloadingVersion {
                            VStack(spacing: 8) {
                                ProgressView(value: appState.downloadProgress)
                                    .progressViewStyle(LeviProgressViewStyle())
                                Text("Downloading \(appState.downloadingVersion)... \(Int(appState.downloadProgress * 100))%")
                                    .font(.caption)
                                    .foregroundColor(.leviTextSecondary)
                            }
                            .padding()
                            .leviCard(cornerRadius: 16)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationBarHidden(true)
            .alert(isPresented: $showingLaunchAlert) {
                Alert(title: Text("Launcher Status"), message: Text(launchStatusText), dismissButton: .default(Text("OK")))
            }
            .sheet(isPresented: $showingInstanceSelector) {
                InstanceSelectorSheet()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func launchGame() {
        guard let version = appState.selectedVersion else { return }
        isLaunching = true
        SoundManager.shared.play(.click)
        LiveContainerRunner.launchInstance(version: version, modules: appState.modules, p12Data: appState.p12Data, password: appState.p12Password) { success, msg in
            isLaunching = false
            launchStatusText = msg
            showingLaunchAlert = true
            SoundManager.shared.play(success ? .success : .error)
        }
    }
}

struct ContentChip: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .leviIconChip(color: color)
            Text("\(count)")
                .font(.headline)
                .foregroundColor(.leviTextPrimary)
            Text(title)
                .font(.caption)
                .foregroundColor(.leviTextMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .leviCardInner()
    }
}

// MARK: - MiscRow (moved from Theme.swift to be used in multiple places)
struct MiscRow: View {
    let title: String
    var subtitle: String = ""
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .leviIconChip(color: color)
            Text(title)
                .font(.subheadline.bold())
                .foregroundColor(.leviTextPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.leviTextMuted)
        }
        .padding()
    }
}

// MARK: - Versions Tab
struct VersionsManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingDownloadSheet = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    Section(header: Text("INSTALLED VERSIONS").font(.caption).foregroundColor(.leviTextMuted)) {
                        let installed = appState.versions.filter { $0.isDownloaded }
                        if installed.isEmpty {
                            Text("No versions installed. Download one below.")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                                .padding()
                        } else {
                            ForEach(installed) { version in
                                VersionRowView(
                                    version: version,
                                    isInstalled: true,
                                    isSelected: appState.selectedVersion?.id == version.id,
                                    onSelect: {
                                        appState.selectedVersion = version
                                        SoundManager.shared.play(.click)
                                    },
                                    onDownload: { }
                                )
                            }
                        }
                    }

                    Section(header: Text("AVAILABLE FOR DOWNLOAD").font(.caption).foregroundColor(.leviTextMuted)) {
                        ForEach(appState.versions.filter { !$0.isDownloaded }) { version in
                            VersionRowView(
                                version: version,
                                isInstalled: false,
                                isSelected: false,
                                onSelect: { },
                                onDownload: {
                                    downloadVersion(version.version)
                                }
                            )
                            .padding(.vertical, 2)
                        }
                    }

                    Section(header: Text("APP STORE AUTHENTICATION").font(.caption).foregroundColor(.leviTextMuted)) {
                        VStack(alignment: .leading, spacing: 12) {
                            TextField("Apple ID Email", text: $appState.appleIdUsername)
                                .leviTextField()
                                .autocapitalization(.none)
                            SecureField("App-Specific Password", text: $appState.appleIdPassword)
                                .leviTextField()

                            Button(action: authenticate) {
                                Text(appState.isAppleIDAuthenticated ? "Authenticated" : "Authenticate with Apple ID")
                                    .frame(maxWidth: .infinity)
                            }
                            .leviPrimaryButton(disabled: appState.isAppleIDAuthenticated)
                        }
                        .padding(.vertical, 8)
                    }

                    Section(header: Text("LIVE FETCH").font(.caption).foregroundColor(.leviTextMuted)) {
                        Button(action: fetchFromAppStore) {
                            HStack {
                                Image(systemName: "icloud.and.arrow.down.fill")
                                    .foregroundColor(.leviGreenPrimary)
                                Text("Fetch Latest from App Store")
                                    .foregroundColor(.leviGreenPrimary)
                                    .font(.subheadline.bold())
                                Spacer()
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Versions")
        }
        .navigationViewStyle(.stack)
    }

    private func fetchFromAppStore() {
        SoundManager.shared.play(.click)
        appState.statusMessage = "Fetching latest versions from App Store..."
    }

    private func downloadVersion(_ version: String) {
        appState.isDownloadingVersion = true
        appState.downloadingVersion = version
        appState.downloadProgress = 0
        StoreDownloader.shared.downloadMinecraftIPA(version: version) { success, url in
            appState.isDownloadingVersion = false
            if success {
                if let idx = appState.versions.firstIndex(where: { $0.version == version }) {
                    appState.versions[idx].isDownloaded = true
                    appState.selectedVersion = appState.versions[idx]
                    SoundManager.shared.play(.success)
                }
            } else {
                SoundManager.shared.play(.error)
            }
        }
    }

    private func authenticate() {
        StoreDownloader.shared.authenticateWithAppleID(appleId: appState.appleIdUsername, password: appState.appleIdPassword) { success, msg in
            if success {
                appState.isAppleIDAuthenticated = true
                SoundManager.shared.play(.success)
            } else {
                SoundManager.shared.play(.error)
            }
        }
    }
}

// MARK: - Native Mods Manager (Android-Style with Expandable Configs)
struct ModsManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var expandedModId: String?

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Built-in Category
                        SectionCard(title: "BUILT-IN MODULES", icon: "cpu.fill", color: .orange) {
                            ForEach(appState.modules.filter { $0.category == "Built-in" }) { mod in
                                ModCard(mod: mod, expandedModId: $expandedModId)
                            }
                        }

                        // Visuals Category
                        SectionCard(title: "VISUAL MODS", icon: "camera.filters", color: .purple) {
                            ForEach(appState.modules.filter { $0.category == "Visuals" }) { mod in
                                ModCard(mod: mod, expandedModId: $expandedModId)
                            }
                        }

                        // HUD Category
                        SectionCard(title: "HUD MODS", icon: "speedometer", color: .blue) {
                            ForEach(appState.modules.filter { $0.category == "HUD" }) { mod in
                                ModCard(mod: mod, expandedModId: $expandedModId)
                            }
                        }

                        // Utility Category
                        SectionCard(title: "UTILITY MODS", icon: "gearshape.2.fill", color: .leviGreenPrimary) {
                            ForEach(appState.modules.filter { $0.category == "Utility" }) { mod in
                                ModCard(mod: mod, expandedModId: $expandedModId)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Native Mods")
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Mod Card with Expandable Config
struct ModCard: View {
    let mod: ModModule
    @Binding var expandedModId: String?
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            // Mod Header Row
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    if expandedModId == mod.id {
                        expandedModId = nil
                    } else {
                        expandedModId = mod.id
                    }
                }
                SoundManager.shared.play(.click)
            }) {
                HStack(spacing: 12) {
                    // Icon
                    Image(systemName: modIcon(for: mod.identifier))
                        .leviIconChip(color: modColor(for: mod.identifier))

                    // Info
                    VStack(alignment: .leading, spacing: 3) {
                        Text(mod.name)
                            .font(.subheadline.bold())
                            .foregroundColor(.leviTextPrimary)
                        Text(mod.description)
                            .font(.caption2)
                            .foregroundColor(.leviTextMuted)
                            .lineLimit(1)
                    }

                    Spacer()

                    // Enabled Toggle
                    Toggle("", isOn: Binding(
                        get: { mod.isEnabled },
                        set: { newValue in
                            if let idx = appState.modules.firstIndex(where: { $0.id == mod.id }) {
                                appState.modules[idx].isEnabled = newValue
                                appState.syncModuleToUserDefaults(appState.modules[idx])
                                SoundManager.shared.play(.toggle)
                            }
                        }
                    ))
                    .toggleStyle(LeviToggleStyle())
                    .scaleEffect(0.75)

                    // Chevron
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundColor(.leviTextMuted)
                        .rotationEffect(.degrees(expandedModId == mod.id ? 90 : 0))
                        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: expandedModId)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Expanded Config View
            if expandedModId == mod.id {
                ModConfigView(module: mod)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .move(edge: .top).combined(with: .opacity)
                    ))
            }
        }
        .background(Color.leviBackgroundElevated)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
        )
        .cornerRadius(16)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: expandedModId == mod.id)
    }

    private func modIcon(for identifier: String) -> String {
        switch identifier {
        case "LeviModMenu": return "slider.horizontal.3"
        case "LeviLaminaShim": return "link"
        case "TaCZBridge": return "gamecontroller"
        case "motion_blur": return "camera.filters"
        case "zoom_module": return "camera.viewfinder"
        case "custom_crosshair": return "scope"
        case "hit_color": return "paintpalette"
        case "no_hurt_cam": return "camera.metering.unknown"
        case "freelook": return "eye.fill"
        case "fullbright": return "sun.max.fill"
        case "fps_counter": return "speedometer"
        case "cps_counter": return "hand.tap.fill"
        case "keystrokes_hud": return "keyboard"
        case "combo_counter": return "number.circle"
        case "clock": return "clock.fill"
        case "server_ip": return "server.rack"
        case "armor_hud": return "shield.fill"
        case "potion_hud": return "drop.fill"
        case "coordinates_hud": return "location.fill"
        case "ping_counter": return "wifi"
        case "player_list": return "person.3.fill"
        case "chat_colors": return "textformat.alt"
        case "auto_gg": return "text.bubble.fill"
        case "toggle_sprint": return "figure.run"
        default: return "puzzlepiece.fill"
        }
    }

    private func modColor(for identifier: String) -> Color {
        switch identifier {
        case "LeviModMenu", "LeviLaminaShim", "TaCZBridge":
            return .orange
        case "motion_blur", "zoom_module", "custom_crosshair", "hit_color", "no_hurt_cam", "freelook", "fullbright":
            return .purple
        case "fps_counter", "cps_counter", "keystrokes_hud", "combo_counter", "clock", "server_ip", "armor_hud", "potion_hud", "coordinates_hud", "ping_counter", "player_list", "chat_colors":
            return .blue
        case "auto_gg", "toggle_sprint":
            return .orange
        default:
            return .leviGreenPrimary
        }
    }
}

// MARK: - Section Card Container
struct SectionCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    let content: Content

    init(title: String, icon: String, color: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.color = color
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(color)
                Text(title)
                    .font(.caption.bold())
                    .foregroundColor(.leviTextMuted)
            }

            VStack(spacing: 10) {
                content
            }
        }
    }
}

// MARK: - Worlds & Packs Manager
struct ContentManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingFolderPicker = false
    @State private var importType: String = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                List {
                    Section(header: Text("INSTALLED WORLDS").font(.caption).foregroundColor(.leviTextMuted)) {
                        if appState.worlds.isEmpty {
                            Text("No worlds found").font(.caption).foregroundColor(.leviTextMuted)
                        } else {
                            ForEach(appState.worlds) { world in
                                HStack {
                                    Image(systemName: "globe").foregroundColor(.leviGreenPrimary)
                                    VStack(alignment: .leading) {
                                        Text(world.displayName).font(.subheadline.bold())
                                        Text("\(world.sizeBytes / 1024 / 1024) MB").font(.caption2).foregroundColor(.leviTextMuted)
                                    }
                                }
                            }
                        }
                    }

                    Section(header: Text("IMPORT OPTIONS").font(.caption).foregroundColor(.leviTextMuted)) {
                        Button(action: {
                            importType = "mcworld"
                            showingFolderPicker = true
                        }) {
                            HStack {
                                Image(systemName: "square.and.arrow.down").foregroundColor(.leviGreenPrimary)
                                Text("Import World (.mcworld)").foregroundColor(.leviTextPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                        .contentShape(Rectangle())

                        Button(action: {
                            importType = "mcpack"
                            showingFolderPicker = true
                        }) {
                            HStack {
                                Image(systemName: "puzzlepiece").foregroundColor(.orange)
                                Text("Import Pack (.mcpack)").foregroundColor(.leviTextPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                        .contentShape(Rectangle())

                        Button(action: {
                            importType = "mcaddon"
                            showingFolderPicker = true
                        }) {
                            HStack {
                                Image(systemName: "doc.badge.plus").foregroundColor(.purple)
                                Text("Import Addon (.mcaddon)").foregroundColor(.leviTextPrimary)
                            }
                        }
                        .buttonStyle(.plain)
                        .contentShape(Rectangle())
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Worlds & Packs")
            .documentPicker(isPresented: $showingFolderPicker, picker: .folderPicker(
                onCompletion: { url in
                    appState.importContent(from: [url])
                }
            ))
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingOnboarding = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()
                Form {
                    Section(header: Text("SIGNING CERTIFICATE").font(.caption).foregroundColor(.leviTextMuted)) {
                        if let cert = appState.p12Info {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(cert.commonName).font(.headline)
                                Text("Team ID: \(cert.teamId)").font(.caption).foregroundColor(.leviTextMuted)
                            }
                            Button("Remove Certificate") {
                                appState.p12Info = nil
                                appState.p12Data = nil
                            }.foregroundColor(.leviErrorRed)
                        } else {
                            Text("No certificate imported").foregroundColor(.leviTextMuted)
                        }
                    }

                    Section(header: Text("AUDIO").font(.caption).foregroundColor(.leviTextMuted)) {
                        Toggle("Sound Effects", isOn: $appState.soundEnabled)
                            .tint(.leviGreenPrimary)
                    }

                    Section(header: Text("ONBOARDING").font(.caption).foregroundColor(.leviTextMuted)) {
                        Button("Re-run Setup Guide") {
                            showingOnboarding = true
                        }.foregroundColor(.leviGreenPrimary)
                    }

                    Section(header: Text("ABOUT").font(.caption).foregroundColor(.leviTextMuted)) {
                        HStack {
                            Text("Version")
                            Spacer()
                            Text("1.0.0-iOS").foregroundColor(.leviTextMuted)
                        }
                    }
                }
                .hideListBackground()
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingOnboarding) {
                OnboardingView(onComplete: {
                    showingOnboarding = false
                })
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - CurseForge Explorer View
struct CurseForgeView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var mods: [CurseForgeMod] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let categories = ["All", "Mods", "Addons", "Texture Packs", "Worlds", "Shaders"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Search Bar
                    HStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.leviTextMuted)
                        TextField("Search CurseForge...", text: $searchText)
                            .textFieldStyle(.plain)
                            .foregroundColor(.leviTextPrimary)
                            .autocapitalization(.none)
                    }
                    .padding(14)
                    .background(Color.leviBackgroundElevated)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                    // Category Tabs
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(categories, id: \.self) { category in
                                Button(action: {
                                    selectedCategory = category
                                    searchMods()
                                }) {
                                    Text(category)
                                        .font(.caption.bold())
                                        .foregroundColor(selectedCategory == category ? .black : .leviTextSecondary)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.leviGreenPrimary : Color.leviBackgroundElevated)
                                        .cornerRadius(20)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.top, 12)

                    // Mod List
                    if isLoading {
                        Spacer()
                        ProgressView()
                            .tint(.leviGreenPrimary)
                        Spacer()
                    } else if let error = errorMessage {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.leviErrorRed)
                            Text("Error Loading Mods")
                                .font(.headline)
                                .foregroundColor(.leviTextPrimary)
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                                .multilineTextAlignment(.center)
                            Button("Retry") { searchMods() }
                                .leviSecondaryButton()
                        }
                        .padding()
                        Spacer()
                    } else if mods.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "square.grid.3x3")
                                .font(.system(size: 40))
                                .foregroundColor(.leviTextMuted)
                            Text("No mods found")
                                .font(.headline)
                                .foregroundColor(.leviTextPrimary)
                            Text("Try a different search or category")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                        .padding()
                        Spacer()
                    } else {
                        List {
                            ForEach(mods) { mod in
                                CurseForgeModRow(mod: mod)
                            }
                        }
                        .hideListBackground()
                    }
                }
            }
            .navigationTitle("CurseForge Explorer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .onAppear {
                searchMods()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func searchMods() {
        isLoading = true
        errorMessage = nil

        // Simulate API call - in production this would call CurseForge/Modrinth API
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            // Mock data for demonstration
            self.mods = [
                CurseForgeMod(id: "1", name: "OptiFine", author: "sp614x", category: "Mods", downloads: 50000000, description: "Performance optimization and HD textures", version: "1.21.40", iconURL: nil),
                CurseForgeMod(id: "2", name: "JourneyMap", author: "techbrew", category: "Mods", downloads: 25000000, description: "Real-time mapping in-game", version: "5.9.22", iconURL: nil),
                CurseForgeMod(id: "3", name: "JEI (Just Enough Items)", author: "mezz", category: "Mods", downloads: 45000000, description: "Item and recipe viewing mod", version: "15.20.0", iconURL: nil),
                CurseForgeMod(id: "4", name: "AppleSkin", author: "squeek502", category: "Mods", downloads: 8000000, description: "Food/hunger values HUD", version: "2.5.6", iconURL: nil),
                CurseForgeMod(id: "5", name: "Xaero's Minimap", author: "xaero96", category: "Mods", downloads: 30000000, description: "Minimap and world map", version: "23.10.0", iconURL: nil),
            ]
            self.isLoading = false
        }
    }
}

struct CurseForgeMod: Identifiable {
    let id: String
    let name: String
    let author: String
    let category: String
    let downloads: Int
    let description: String
    let version: String
    let iconURL: String?
}

struct CurseForgeModRow: View {
    let mod: CurseForgeMod
    @EnvironmentObject var appState: AppState
    @State private var showingInstallAlert = false

    var body: some View {
        Button(action: {
            showingInstallAlert = true
        }) {
            HStack(spacing: 12) {
                // Mod Icon Placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.leviGreenMuted)
                        .frame(width: 50, height: 50)
                    Image(systemName: "puzzlepiece.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.leviGreenPrimary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(mod.name)
                        .font(.subheadline.bold())
                        .foregroundColor(.leviTextPrimary)
                    Text("by \(mod.author)")
                        .font(.caption)
                        .foregroundColor(.leviTextMuted)
                    Text(mod.description)
                        .font(.caption2)
                        .foregroundColor(.leviTextSecondary)
                        .lineLimit(2)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(mod.category)
                        .font(.caption2.bold())
                        .foregroundColor(.leviGreenPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.leviGreenMuted)
                        .cornerRadius(6)
                    Text("\(formatDownloads(mod.downloads))")
                        .font(.caption2)
                        .foregroundColor(.leviTextMuted)
                    Text("v\(mod.version)")
                        .font(.caption2)
                        .foregroundColor(.leviTextMuted)
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .alert("Install \(mod.name)?", isPresented: $showingInstallAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Install") {
                installMod(mod)
            }
        } message: {
            Text("This will download and install the mod to your Minecraft instance.")
        }
    }

    private func formatDownloads(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000)
        }
        return "\(count)"
    }

    private func installMod(_ mod: CurseForgeMod) {
        // In production: download from CurseForge API, extract, install to behavior_packs/resource_packs
        SoundManager.shared.play(.success)
        appState.statusMessage = "Installed \(mod.name) (demo - real API integration needed)"
        appState.refreshModules()
    }
}

// MARK: - Import Package View
struct ImportPackageView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let importType: String

    @State private var showingFolderPicker = false
    @State private var showingFilePicker = false
    @State private var statusMessage = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: importIcon)
                            .font(.system(size: 50, weight: .semibold))
                            .foregroundColor(importColor)
                        Text("Import \(importTitle)")
                            .font(.title2.bold())
                            .foregroundColor(.leviTextPrimary)
                        Text(importDescription)
                            .font(.caption)
                            .foregroundColor(.leviTextMuted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)

                    // Import Button - Folder
                    Button(action: { showingFolderPicker = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.rectangle.on.folder.fill")
                                .font(.title3)
                            Text("Select \(importTitle) Folder")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                    .leviPrimaryButton()
                    .padding(.horizontal, 40)

                    // Import Button - File
                    Button(action: { showingFilePicker = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.badge.plus")
                                .font(.title3)
                            Text("Select .\(importType) File")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                    .leviSecondaryButton()
                    .padding(.horizontal, 40)

                    // Status
                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundColor(statusMessage.contains("Error") ? .leviErrorRed : .leviGreenPrimary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("Import Package")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .documentPicker(isPresented: $showingFolderPicker, picker: .folderPicker(
                onCompletion: { url in
                    appState.importContent(from: [url])
                    statusMessage = "Successfully imported!"
                    SoundManager.shared.play(.success)
                }
            ))
            .documentPicker(isPresented: $showingFilePicker, picker: .contentPicker(allowsMultiple: false) { urls in
                if let url = urls.first {
                    appState.importContent(from: [url])
                    statusMessage = "Successfully imported!"
                    SoundManager.shared.play(.success)
                }
            })
        }
        .navigationViewStyle(.stack)
    }
}

    private var importTitle: String {
        switch importType {
        case "mcworld": return "World"
        case "mcpack": return "Behavior Pack"
        case "mcaddon": return "Addon"
        default: return "Package"
        }
    }

    private var importIcon: String {
        switch importType {
        case "mcworld": return "globe"
        case "mcpack": return "puzzlepiece"
        case "mcaddon": return "doc.badge.plus"
        default: return "square.and.arrow.down"
        }
    }

    private var importColor: Color {
        switch importType {
        case "mcworld": return .blue
        case "mcpack": return .orange
        case "mcaddon": return .purple
        default: return .leviGreenPrimary
        }
    }

    private var importDescription: String {
        switch importType {
        case "mcworld": return "Select a folder containing a world (with level.dat) to import"
        case "mcpack": return "Select a folder containing a behavior pack (with manifest.json)"
        case "mcaddon": return "Select a folder containing both behavior and resource packs"
        default: return "Select the folder to import"
        }
    }
}

// MARK: - External Mod Loader View
struct ExternalModLoaderView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var showingFolderPicker = false
    @State private var showingFilePicker = false
    @State private var statusMessage = ""

    // Get imported dylib modules (those with filePath)
    var importedModules: [ModModule] {
        appState.modules.filter { !$0.filePath.isEmpty }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "gearshape.2.fill")
                            .font(.system(size: 50, weight: .semibold))
                            .foregroundColor(.gray)
                        Text("External Mod Loader")
                            .font(.title2.bold())
                            .foregroundColor(.leviTextPrimary)
                        Text("Load manually imported .dylib modules")
                            .font(.caption)
                            .foregroundColor(.leviTextMuted)
                    }
                    .padding(.top, 40)

                    // Import Button - Folder
                    Button(action: { showingFolderPicker = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.rectangle.on.folder.fill")
                                .font(.title3)
                            Text("Import .dylib Module (Folder)")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                    .leviPrimaryButton()
                    .padding(.horizontal, 40)

                    // Import Button - File
                    Button(action: { showingFilePicker = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.badge.plus")
                                .font(.title3)
                            Text("Import .dylib File")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                    .leviSecondaryButton()
                    .padding(.horizontal, 40)

                    // Status
                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundColor(statusMessage.contains("Error") ? .leviErrorRed : .leviGreenPrimary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    // Loaded Modules List
                    if importedModules.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "tray")
                                .font(.system(size: 40))
                                .foregroundColor(.leviTextMuted)
                            Text("No external modules loaded")
                                .font(.subheadline)
                                .foregroundColor(.leviTextMuted)
                            Text("Import .dylib files to Documents/Mods/")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                        .padding(.vertical, 40)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("LOADED MODULES")
                                .font(.caption.bold())
                                .foregroundColor(.leviTextMuted)
                                .padding(.horizontal, 20)

                            ForEach(importedModules) { mod in
                                HStack(spacing: 12) {
                                    Image(systemName: "puzzlepiece.fill")
                                        .leviIconChip(color: .gray)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(mod.name)
                                            .font(.subheadline.bold())
                                            .foregroundColor(.leviTextPrimary)
                                        Text(mod.filePath)
                                            .font(.caption2)
                                            .foregroundColor(.leviTextMuted)
                                            .lineLimit(1)
                                    }

                                    Spacer()

                                    Toggle("", isOn: Binding(
                                        get: { mod.isEnabled },
                                        set: { newValue in
                                            if let idx = appState.modules.firstIndex(where: { $0.id == mod.id }) {
                                                appState.modules[idx].isEnabled = newValue
                                                appState.syncModuleToUserDefaults(appState.modules[idx])
                                                SoundManager.shared.play(.toggle)
                                            }
                                        }
                                    ))
                                    .toggleStyle(LeviToggleStyle())
                                    .scaleEffect(0.75)
                                }
                                .padding(12)
                                .background(Color.leviBackgroundElevated)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
                                .cornerRadius(12)
                                .padding(.horizontal, 20)
                            }
                        }
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
            }
            .navigationTitle("External Mod Loader")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .documentPicker(isPresented: $showingFolderPicker, picker: .folderPicker(
                onCompletion: { url in
                    appState.importContent(from: [url])
                    statusMessage = "Successfully imported .dylib module(s)!"
                    SoundManager.shared.play(.success)
                }
            ))
            .documentPicker(isPresented: $showingFilePicker, picker: .contentPicker(allowsMultiple: false) { urls in
                if let url = urls.first {
                    appState.importContent(from: [url])
                    statusMessage = "Successfully imported .dylib module(s)!"
                    SoundManager.shared.play(.success)
                }
            })
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Placeholder Sheet (for old references)
struct VersionDownloadSheet: View {
    let onDismiss: () -> Void
    var body: some View {
        Text("Integrated into Versions Tab")
    }
}
