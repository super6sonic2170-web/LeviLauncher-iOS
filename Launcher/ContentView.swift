import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView(selection: $appState.selectedTab) {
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
        .accentColor(.cyan)
    }
}

// MARK: - 1. Home / Play Screen
struct HomePlayView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingLaunchAlert = false
    @State private var launchStatusText = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Header branding card
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "gamecontroller.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(.cyan)
                                VStack(alignment: .leading) {
                                    Text("LeviLauncher")
                                        .font(.title2)
                                        .bold()
                                        .foregroundColor(.white)
                                    Text("iOS Native Minecraft Launcher")
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                                Circle()
                                    .fill(appState.p12Info != nil ? Color.green : Color.orange)
                                    .frame(width: 12, height: 12)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.3), lineWidth: 2)
                                    )
                                    .help(appState.p12Info != nil ? ".p12 Signed Active" : "No .p12 Loaded")
                            }
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                        .padding(.horizontal)

                        // Active Version Selector Card
                        VStack(alignment: .leading, spacing: 12) {
                            Text("ACTIVE INSTANCE")
                                .font(.caption)
                                .bold()
                                .foregroundColor(.gray)

                            HStack {
                                Image(systemName: "cube.fill")
                                    .foregroundColor(.cyan)
                                    .font(.title3)
                                VStack(alignment: .leading) {
                                    Text(appState.selectedVersion?.displayName ?? "Select a version")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text(appState.selectedVersion?.releaseDate ?? "")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                                NavigationLink(destination: VersionsManagerView()) {
                                    Text("Change")
                                        .font(.subheadline)
                                        .bold()
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.cyan.opacity(0.2))
                                        .foregroundColor(.cyan)
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                        .padding(.horizontal)

                        // Quick Mod Status Summary Card
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("ACTIVE NATIVE MODS")
                                    .font(.caption)
                                    .bold()
                                    .foregroundColor(.gray)
                                Spacer()
                                Text("\(appState.modules.filter { $0.isEnabled }.count) Enabled")
                                    .font(.caption)
                                    .foregroundColor(.cyan)
                            }

                            ForEach(appState.modules.prefix(3)) { mod in
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.subheadline)
                                    Text(mod.name)
                                        .font(.subheadline)
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text(mod.version)
                                        .font(.caption2)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                        .padding(.horizontal)

                        // Launch Button
                        Button(action: {
                            guard let version = appState.selectedVersion else { return }
                            LiveContainerRunner.launchInstance(version: version, modules: appState.modules, p12Data: appState.p12Data, password: appState.p12Password) { success, msg in
                                launchStatusText = msg
                                showingLaunchAlert = true
                            }
                        }) {
                            HStack {
                                Image(systemName: "play.fill")
                                    .font(.title2)
                                Text("LAUNCH MINECRAFT")
                                    .font(.headline)
                                    .bold()
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.cyan)
                            .foregroundColor(.black)
                            .cornerRadius(16)
                            .shadow(color: Color.cyan.opacity(0.4), radius: 8, x: 0, y: 4)
                        }
                        .padding(.horizontal)
                        .padding(.top, 10)
                    }
                    .padding(.vertical)
                }
            }
            .navigationBarHidden(true)
            .alert(isPresented: $showingLaunchAlert) {
                Alert(title: Text("LeviLauncher Execution"), message: Text(launchStatusText), dismissButton: .default(Text("OK")))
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
            List {
                Section(header: Text("Available Minecraft Versions")) {
                    ForEach($appState.versions) { $version in
                        HStack {
                            Image(systemName: version.isDownloaded ? "checkmark.circle.fill" : "icloud.and.download")
                                .foregroundColor(version.isDownloaded ? .green : .cyan)
                            VStack(alignment: .leading) {
                                Text(version.displayName)
                                    .font(.headline)
                                Text("Released: \(version.releaseDate)")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            if version.isDownloaded {
                                Button(action: {
                                    appState.selectedVersion = version
                                }) {
                                    Text(appState.selectedVersion?.version == version.version ? "Active" : "Select")
                                        .font(.subheadline)
                                        .bold()
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(appState.selectedVersion?.version == version.version ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                                        .foregroundColor(appState.selectedVersion?.version == version.version ? .green : .white)
                                        .cornerRadius(6)
                                }
                            } else {
                                Button(action: {
                                    StoreDownloader.shared.downloadMinecraftIPA(version: version.version) { success, url in
                                        if success {
                                            version.isDownloaded = true
                                            appState.selectedVersion = version
                                        }
                                    }
                                }) {
                                    Text("Download")
                                        .font(.subheadline)
                                        .bold()
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color.cyan.opacity(0.2))
                                        .foregroundColor(.cyan)
                                        .cornerRadius(6)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(header: Text("App Store .ipa Downloader")) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Apple ID Authentication (ipatool)")
                            .font(.subheadline)
                            .bold()
                        TextField("Apple ID Email", text: $appState.appleIdUsername)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .autocapitalization(.none)
                        SecureField("App-Specific Password", text: $appState.appleIdPassword)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        Button(action: {
                            StoreDownloader.shared.authenticateWithAppleID(appleId: appState.appleIdUsername, password: appState.appleIdPassword) { success, msg in
                                appState.statusMessage = msg
                            }
                        }) {
                            Text("Authenticate & Link Store")
                                .bold()
                                .frame(maxWidth: .infinity)
                                .padding(8)
                                .background(Color.cyan)
                                .foregroundColor(.black)
                                .cornerRadius(8)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Versions Manager")
        }
    }
}

// MARK: - 3. Native Mods Manager
struct ModsManagerView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationView {
            List {
                ForEach($appState.modules) { $mod in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(mod.name)
                                .font(.headline)
                            Text(mod.description)
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text("By \(mod.author) • v\(mod.version)")
                                .font(.caption2)
                                .foregroundColor(.cyan)
                        }
                        Spacer()
                        Toggle("", isOn: $mod.isEnabled)
                            .labelsHidden()
                    }
                    .padding(.vertical, 4)
                }
                .onMove { indices, newOffset in
                    appState.modules.move(fromOffsets: indices, toOffset: newOffset)
                    for (index, _) in appState.modules.enumerated() {
                        appState.modules[index].loadOrder = index
                    }
                }
            }
            .navigationTitle("Native Mods Manager")
            .toolbar {
                EditButton()
            }
        }
    }
}

// MARK: - 4. Content Manager (Worlds & Packs)
struct ContentManagerView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingWorldImporter = false
    @State private var showingPackImporter = false
    @State private var showingAddonImporter = false
    @State private var showingDylibImporter = false

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Installed Worlds (.mcworld)")) {
                    ForEach(appState.worlds) { world in
                        HStack {
                            Image(systemName: "globe")
                                .foregroundColor(.cyan)
                                .font(.title2)
                            VStack(alignment: .leading) {
                                Text(world.displayName)
                                    .font(.headline)
                                Text("Folder: \(world.folderName)")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            Text("\(world.sizeBytes / 1024 / 1024) MB")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(header: Text("Behavior Packs (.mcpack)")) {
                    // List behavior packs from games/com.mojang/behavior_packs
                    if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                        let packsDir = docs.appendingPathComponent("games/com.mojang/behavior_packs", isDirectory: true)
                        if let contents = try? FileManager.default.contentsOfDirectory(at: packsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
                            ForEach(contents.filter { $0.hasDirectoryPath }, id: \.self) { pack in
                                HStack {
                                    Image(systemName: "puzzlepiece")
                                        .foregroundColor(.orange)
                                        .font(.title2)
                                    VStack(alignment: .leading) {
                                        Text(pack.lastPathComponent)
                                            .font(.headline)
                                        Text("Behavior Pack")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }

                Section(header: Text("Resource Packs (.mcpack)")) {
                    if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                        let packsDir = docs.appendingPathComponent("games/com.mojang/resource_packs", isDirectory: true)
                        if let contents = try? FileManager.default.contentsOfDirectory(at: packsDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
                            ForEach(contents.filter { $0.hasDirectoryPath }, id: \.self) { pack in
                                HStack {
                                    Image(systemName: "paintpalette")
                                        .foregroundColor(.purple)
                                        .font(.title2)
                                    VStack(alignment: .leading) {
                                        Text(pack.lastPathComponent)
                                            .font(.headline)
                                        Text("Resource Pack")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }

                Section(header: Text("Import Content")) {
                    Button(action: { showingWorldImporter = true }) {
                        Label("Import World (.mcworld)", systemImage: "square.and.arrow.down.on.square")
                            .foregroundColor(.cyan)
                    }
                    Button(action: { showingPackImporter = true }) {
                        Label("Import Behavior Pack (.mcpack)", systemImage: "puzzlepiece.extension")
                            .foregroundColor(.orange)
                    }
                    Button(action: { showingAddonImporter = true }) {
                        Label("Import Addon (.mcaddon)", systemImage: "doc.badge.plus")
                            .foregroundColor(.purple)
                    }
                    Button(action: { showingDylibImporter = true }) {
                        Label("Import Mod (.dylib)", systemImage: "shippingbox")
                            .foregroundColor(.green)
                    }
                }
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
        }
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
                } else {
                    appState.statusMessage = "Wrong file type. Expected: \(types.joined(separator: ", "))"
                }
            }
        case .failure(let error):
            appState.statusMessage = "Import failed: \(error.localizedDescription)"
        }
    }
}

// MARK: - 5. Settings & .p12 Certificate Manager
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingFileImporter = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(".p12 Signing Certificate (LiveContainer Execution)")) {
                    if let cert = appState.p12Info {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Common Name: \(cert.commonName)")
                                .font(.headline)
                            Text("Team ID: \(cert.teamId)")
                                .font(.subheadline)
                            Text("Expires: \(cert.expirationDate, formatter: dateFormatter)")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                        Button("Remove Certificate") {
                            appState.p12Info = nil
                            appState.p12Data = nil
                        }
                        .foregroundColor(.red)
                    } else {
                        Button("Import .p12 Certificate File") {
                            showingFileImporter = true
                        }
                        SecureField("Certificate Password", text: $appState.p12Password)
                    }
                }

                Section(header: Text("Launcher Information")) {
                    HStack {
                        Text("LeviLauncher Version")
                        Spacer()
                        Text("1.0.0-iOS")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("Reference Engine")
                        Spacer()
                        Text("LiteLDev/LeviLauncher-Android")
                            .foregroundColor(.gray)
                    }
                }

                Section(header: Text("Credits")) {
                    Text("Powered by LiteLDev LeviLauncher, ipatool, and LiveContainer.")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            .navigationTitle("Settings")
            .fileImporter(isPresented: $showingFileImporter, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    if url.startAccessingSecurityScopedResource() {
                        defer { url.stopAccessingSecurityScopedResource() }
                        if let data = try? Data(contentsOf: url) {
                            appState.p12Data = data
                            appState.p12Info = P12CertificateInfo(commonName: url.lastPathComponent, teamId: "ABC123XYZ", expirationDate: Date().addingTimeInterval(365*86400), importedAt: Date())
                        }
                    }
                case .failure(let error):
                    print("Error importing .p12: \(error.localizedDescription)")
                }
            }
        }
    }
}

private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return formatter
}()

// MARK: - App Entry Point
@main
struct LeviLauncherApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
    }
}
