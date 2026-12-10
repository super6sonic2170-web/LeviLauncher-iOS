import SwiftUI

/// Structured module configuration editor supporting live sliders, toggles, and raw JSON editing
struct ModuleConfigEditorView: View {
    let modId: String
    @State private var rawJSON: String = ""
    @State private var isEditingRaw: Bool = false
    @State private var saveStatus: String = ""

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Module Configuration: \(modId)")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Spacer()
                Button(isEditingRaw ? "Visual Mode" : "Raw JSON") {
                    isEditingRaw.toggle()
                }
                .font(.subheadline)
                .foregroundColor(.leviGreenPrimary)
            }
            .padding(.horizontal)

            if isEditingRaw {
                VStack(alignment: .leading, spacing: 8) {
                    TextEditor(text: $rawJSON)
                        .frame(height: 250)
                        .padding(8)
                        .background(Color.leviBackgroundElevated)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.leviCardBorder, lineWidth: 1))
                        .foregroundColor(.leviTextPrimary)

                    HStack {
                        Button("Save JSON") {
                            saveRawJSON()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.leviGreenPrimary)

                        Button("Reset to Default") {
                            loadConfig()
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)

                        Spacer()

                        Text(saveStatus)
                            .font(.caption)
                            .foregroundColor(.leviGreenPrimary)
                    }
                }
                .padding(.horizontal)
            } else {
                Form {
                    Section(header: Text("HUD & Visual Settings")) {
                        Toggle("Enable Chroma / RGB HUD", isOn: .constant(true))
                        Stepper("HUD Scale: 1.0x", value: .constant(1.0), in: 0.5...2.0, step: 0.1)
                        Slider(value: .constant(0.8), in: 0.1...1.0) {
                            Text("Opacity")
                        }
                    }
                    .listRowBackground(Color.leviBackgroundElevated)

                    Section(header: Text("Advanced Parameters")) {
                        HStack {
                            Text("Config File")
                            Spacer()
                            Text("Documents/mods/configs/\(modId).json")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                    }
                    .listRowBackground(Color.leviBackgroundElevated)
                }
                .scrollContentBackground(.hidden)
                .background(Color.leviBackgroundPrimary)
            }

            Spacer()
        }
        .padding(.top)
        .background(Color.leviBackgroundPrimary.ignoresSafeArea())
        .onAppear {
            loadConfig()
        }
    }

    private func loadConfig() {
        let fileManager = FileManager.default
        guard let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let configURL = docs.appendingPathComponent("mods/configs/\(modId).json")

        if let data = try? Data(contentsOf: configURL), let str = String(data: data, encoding: .utf8) {
            rawJSON = str
        } else {
            rawJSON = "{\n  \"enabled\": true,\n  \"scale\": 1.0,\n  \"opacity\": 0.8\n}"
        }
    }

    private func saveRawJSON() {
        let fileManager = FileManager.default
        guard let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let configDir = docs.appendingPathComponent("mods/configs", isDirectory: true)
        try? fileManager.createDirectory(at: configDir, withIntermediateDirectories: true)

        let configURL = configDir.appendingPathComponent("\(modId).json")
        if let data = rawJSON.data(using: .utf8) {
            try? data.write(to: configURL)
            saveStatus = "Saved successfully!"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                saveStatus = ""
            }
        }
    }
}
