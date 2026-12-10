import SwiftUI
import UniformTypeIdentifiers

struct GunpackItem: Identifiable, Codable {
    var id: String { name }
    let name: String
    let author: String
    let version: String
    let description: String
    var isEnabled: Bool
}

struct GunpackView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var gunpacks: [GunpackItem] = []
    @State private var showingImportPicker = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header Info
                        VStack(alignment: .leading, spacing: 8) {
                            Text("TaCZ Java Gun Packs")
                                .font(.title2.bold())
                                .foregroundColor(.leviTextPrimary)
                            Text("Import and manage Java edition gun packs (.zip or folder) for Timeless and Classics Zero.")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 10)

                        // Action Buttons
                        HStack(spacing: 12) {
                            Button(action: { showingImportPicker = true }) {
                                Label("Import Pack", systemImage: "plus.circle.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .leviPrimaryButton()

                            Button(action: openGunpacksFolder) {
                                Label("Open Folder", systemImage: "folder.fill")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                            .leviSecondaryButton()
                        }
                        .padding(.horizontal, 20)

                        // Gun Packs List
                        if gunpacks.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "archivebox")
                                    .font(.system(size: 40))
                                    .foregroundColor(.leviTextMuted)
                                Text("No gun packs found")
                                    .font(.subheadline)
                                    .foregroundColor(.leviTextMuted)
                                Text("Import Java gun packs to mods/tacz/gunpacks/")
                                    .font(.caption2)
                                    .foregroundColor(.leviTextMuted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 60)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(gunpacks) { pack in
                                    GunpackRow(pack: pack, onToggle: { togglePack(pack) })
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Gun Packs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .onAppear(perform: loadGunpacks)
.sheet(isPresented: $showingImportPicker) {
    DocumentPickerView(
        types: [.item, .data, .zip, .folder],
        allowsMultipleSelection: true
    ) { urls in
        importPacks(urls: urls)
    }
}
        }
        .navigationViewStyle(.stack)
    }

    private func loadGunpacks() {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let gunpacksDir = docs.appendingPathComponent("mods/tacz/gunpacks", isDirectory: true)
        try? FileManager.default.createDirectory(at: gunpacksDir, withIntermediateDirectories: true)

        var found: [GunpackItem] = []
        if let contents = try? FileManager.default.contentsOfDirectory(at: gunpacksDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for item in contents {
                // In a real implementation, we would parse pack.json inside the zip/folder
                found.append(GunpackItem(
                    name: item.lastPathComponent,
                    author: "Unknown",
                    version: "1.0.0",
                    description: "Java gun pack for TaCZ",
                    isEnabled: !item.lastPathComponent.hasSuffix(".disabled")
                ))
            }
        }
        self.gunpacks = found
    }

    private func togglePack(_ pack: GunpackItem) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let gunpacksDir = docs.appendingPathComponent("mods/tacz/gunpacks", isDirectory: true)
        let sourceURL = gunpacksDir.appendingPathComponent(pack.name)

        var newName = pack.name
        if pack.isEnabled {
            if !newName.hasSuffix(".disabled") { newName += ".disabled" }
        } else {
            newName = newName.replacingOccurrences(of: ".disabled", with: "")
        }

        let destURL = gunpacksDir.appendingPathComponent(newName)
        try? FileManager.default.moveItem(at: sourceURL, to: destURL)
        loadGunpacks()
        SoundManager.shared.play(.toggle)
    }

    private func importPacks(urls: [URL]) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let gunpacksDir = docs.appendingPathComponent("mods/tacz/gunpacks", isDirectory: true)

        for url in urls {
            guard url.startAccessingSecurityScopedResource() else { continue }
            defer { url.stopAccessingSecurityScopedResource() }

            let destURL = gunpacksDir.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.copyItem(at: url, to: destURL)
        }
        loadGunpacks()
        SoundManager.shared.play(.success)
    }

    private func openGunpacksFolder() {
        // Placeholder for opening in Files app if possible
    }
}

struct GunpackRow: View {
    let pack: GunpackItem
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder.fill.badge.gearshape")
                .leviIconChip(color: .orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(pack.name)
                    .font(.subheadline.bold())
                    .foregroundColor(.leviTextPrimary)
                Text(pack.description)
                    .font(.caption2)
                    .foregroundColor(.leviTextMuted)
                    .lineLimit(1)
            }

            Spacer()

            Toggle("", isOn: Binding(get: { pack.isEnabled }, set: { _ in onToggle() }))
                .toggleStyle(LeviToggleStyle())
                .scaleEffect(0.75)
        }
        .padding(12)
        .background(Color.leviBackgroundElevated)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
        .cornerRadius(12)
    }
}
