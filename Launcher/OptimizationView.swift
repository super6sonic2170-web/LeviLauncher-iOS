import SwiftUI

// MARK: - OptimizationView
/// Optimization suite: Rendering Engine selector + LeviBoost dylib settings
struct OptimizationView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        // Rendering Engine Selector
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Rendering Engine")
                                .font(.subheadline.bold())
                                .foregroundColor(.leviTextMuted)
                                .padding(.horizontal, 4)

                            LeviSegmentedControl(
                                items: ["RenderDragon (Metal)", "Vulkan (MoltenVK)", "OpenGL (Bridge)"],
                                selection: Binding(
                                    get: { appState.renderingEngine.rawValue },
                                    set: { newValue in
                                        if let engine = RenderingEngine(rawValue: newValue) {
                                            appState.renderingEngine = engine
                                        }
                                    }
                                )
                            )
                        }
                        .padding(.horizontal, 16)

                        // Performance Boost Options
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Performance Features")
                                .font(.subheadline.bold())
                                .foregroundColor(.leviTextMuted)
                                .padding(.horizontal, 4)

                            VStack(spacing: 1) {
                                ToggleItem(title: "60/120Hz Refresh Rate", isOn: .constant(true))
                                Divider().background(Color.leviBackgroundTertiary)
                                ToggleItem(title: "Memory Pressure Relief", isOn: .constant(true))
                                Divider().background(Color.leviBackgroundTertiary)
                                ToggleItem(title: "MTL_HUD_ENABLED", isOn: .constant(false))
                            }
                            .background(Color.leviBackgroundElevated)
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Optimization")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

struct ToggleItem: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.leviTextPrimary)
            Spacer()
            Toggle("", isOn: $isOn)
                .toggleStyle(LeviToggleStyle())
                .scaleEffect(0.7)
        }
        .padding(16)
    }
}
