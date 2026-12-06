import SwiftUI

// MARK: - LeviLauncher Color Theme (Dark Gray + Vibrant Green)

extension Color {
    // Primary Background Palette
    static let leviBackgroundPrimary = Color(hex: "141619")      // #141619 - Main background
    static let leviBackgroundElevated = Color(hex: "1E2126")      // #1E2126 - Cards, sheets, elevated surfaces
    static let leviBackgroundTertiary = Color(hex: "2A2E35")      // #2A2E35 - Borders, dividers, subtle elements

    // Vibrant Green Accent Palette (Minecraft/LeviLauncher style)
    static let leviGreenPrimary = Color(hex: "22C55E")            // #22C55E - Primary buttons, active tabs, progress bars
    static let leviGreenSecondary = Color(hex: "16A34A")          // #16A34A - Hover/pressed states, darker accents
    static let leviGreenMuted = Color(hex: "22C55E").opacity(0.15) // Subtle green backgrounds, highlights
    static let leviGreenGlow = Color(hex: "22C55E").opacity(0.4)   // Glow/shadow effects

    // State Colors
    static let leviDisabledGray = Color(hex: "3A3F47")            // #3A3F47 - Disabled buttons, inactive states
    static let leviErrorRed = Color(hex: "EF4444")                // Error states
    static let leviWarningOrange = Color(hex: "F97316")           // Warning states
    static let leviSuccessGreen = Color(hex: "22C55E")            // Success states (same as primary)

    // Text Colors
    static let leviTextPrimary = Color.white                       // Primary text
    static let leviTextSecondary = Color.white.opacity(0.7)        // Secondary text
    static let leviTextMuted = Color.white.opacity(0.4)            // Muted/disabled text
    static let leviTextOnGreen = Color.black                       // Text on green buttons

    // Semantic Aliases for SwiftUI compatibility
    static let leviCardBackground = Color.leviBackgroundElevated
    static let leviCardBorder = Color.leviBackgroundTertiary
    static let leviButtonPrimary = Color.leviGreenPrimary
    static let leviButtonPrimaryHover = Color.leviGreenSecondary
    static let leviButtonDisabled = Color.leviDisabledGray
    static let leviAccent = Color.leviGreenPrimary
    static let leviDivider = Color.leviBackgroundTertiary
    static let leviSelection = Color.leviGreenMuted
    static let leviFocusRing = Color.leviGreenPrimary
}

// MARK: - Hex Color Initializer

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Extensions for LeviLauncher Styling

extension View {
    /// Applies LeviLauncher card styling: dark elevated background, subtle border, rounded corners
    func leviCard(cornerRadius: CGFloat = 16) -> some View {
        self
            .background(Color.leviCardBackground)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.leviCardBorder, lineWidth: 1)
            )
            .cornerRadius(cornerRadius)
    }

    /// Applies LeviLauncher primary button styling: vibrant green, black text, rounded
    func leviPrimaryButton(disabled: Bool = false) -> some View {
        self
            .font(.headline.bold())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(disabled ? Color.leviButtonDisabled : Color.leviButtonPrimary)
            .foregroundColor(disabled ? Color.leviTextMuted : Color.leviTextOnGreen)
            .cornerRadius(14)
            .shadow(
                color: disabled ? Color.clear : Color.leviGreenGlow,
                radius: disabled ? 0 : 8,
                x: 0,
                y: disabled ? 0 : 4
            )
            .animation(.easeInOut(duration: 0.15), value: disabled)
    }

    /// Applies LeviLauncher secondary button styling: elevated background, green text
    func leviSecondaryButton() -> some View {
        self
            .font(.subheadline.bold())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.leviBackgroundElevated)
            .foregroundColor(Color.leviGreenPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.leviGreenPrimary.opacity(0.5), lineWidth: 1.5)
            )
            .cornerRadius(10)
    }

    /// Applies LeviLauncher destructive button styling: red background
    func leviDestructiveButton() -> some View {
        self
            .font(.headline.bold())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.leviErrorRed)
            .foregroundColor(.white)
            .cornerRadius(14)
            .shadow(color: Color.leviErrorRed.opacity(0.4), radius: 8, x: 0, y: 4)
    }

    /// Applies LeviLauncher text field styling
    func leviTextField() -> some View {
        self
            .textFieldStyle(.plain)
            .padding(14)
            .background(Color.leviBackgroundPrimary)
            .foregroundColor(Color.leviTextPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.leviCardBorder, lineWidth: 1)
            )
            .cornerRadius(10)
    }

    /// Applies LeviLauncher toggle styling with green accent
    func leviToggle() -> some View {
        self
            .toggleStyle(LeviToggleStyle())
    }

    /// Applies LeviLauncher inner card styling (for nesting)
    func leviCardInner(cornerRadius: CGFloat = 12) -> some View {
        self
            .background(Color.leviBackgroundPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
            )
            .cornerRadius(cornerRadius)
    }

    /// Applies LeviLauncher row background styling
    func leviRowBackground() -> some View {
        self
            .background(Color.leviCardBackground)
            .cornerRadius(8)
    }

    /// Applies LeviLauncher tag styling
    func leviTag(accent: Bool = false) -> some View {
        self
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Capsule().fill(accent ? Color.leviGreenMuted : Color.leviBackgroundTertiary))
            .foregroundColor(accent ? Color.leviGreenPrimary : Color.leviTextSecondary)
    }

    /// Applies LeviLauncher icon chip styling
    func leviIconChip(color: Color = .leviGreenPrimary) -> some View {
        self
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(color)
            .frame(width: 32, height: 32)
            .background(color.opacity(0.15))
            .cornerRadius(10)
    }
}

// MARK: - Custom LeviLauncher Toggle Style

struct LeviToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            RoundedRectangle(cornerRadius: 16)
                .fill(configuration.isOn ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                .frame(width: 52, height: 30)
                .overlay(
                    Circle()
                        .fill(Color.leviTextOnGreen)
                        .frame(width: 26, height: 26)
                        .offset(x: configuration.isOn ? 11 : -11)
                        .shadow(color: Color.black.opacity(0.2), radius: 2, x: 0, y: 1)
                        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isOn)
                )
                .onTapGesture {
                    configuration.isOn.toggle()
                }
        }
    }
}

// MARK: - LeviLauncher Segmented Control Style

struct LeviSegmentedControl: View {
    let items: [String]
    @Binding var selection: Int
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                Button(action: {
                    selection = index
                }) {
                    Text(items[index])
                        .font(.subheadline.bold())
                        .foregroundColor(selection == index ? Color.leviTextOnGreen : Color.leviTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            selection == index ? Color.leviGreenPrimary : Color.clear
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color.leviBackgroundPrimary)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.leviCardBorder, lineWidth: 1)
        )
        .cornerRadius(10)
        .animation(.easeInOut(duration: 0.15), value: selection)
    }
}

// MARK: - LeviLauncher Progress View Style

struct LeviProgressViewStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.leviBackgroundTertiary)
                    .frame(height: 8)

                if let fraction = configuration.fractionCompleted {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.leviGreenPrimary)
                        .frame(width: geometry.size.width * fraction, height: 8)
                        .animation(.easeInOut(duration: 0.3), value: fraction)
                }
            }
        }
        .frame(height: 8)
    }
}

// MARK: - Additional LeviLauncher Components for Android Parity

// Content Icon Chip - matches Android's icon chips in content card
struct ContentIconChip: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color

    var body: some View {
        Button(action: {}) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(color.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(color)
                }

                VStack(spacing: 1) {
                    Text(title)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.leviTextPrimary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    Text("\(count)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Color.leviBackgroundPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
            )
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .scaleEffect(1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: count)
    }
}

// Mod Card Row - matches Android's mod list item in dialog_inbuilt_mod_config.xml
struct ModCardRow: View {
    let mod: ModModule
    @EnvironmentObject var appState: AppState

    var body: some View {
        Button(action: {
            // Toggle mod enabled state
            if let idx = appState.modules.firstIndex(where: { $0.id == mod.id }) {
                appState.modules[idx].isEnabled.toggle()
                appState.syncModuleToUserDefaults(appState.modules[idx])
                SoundManager.shared.play(.click)
            }
        }) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: modIcon(for: mod.identifier))
                    .leviIconChip(color: modColor(for: mod.identifier))

                VStack(alignment: .leading, spacing: 3) {
                    Text(mod.name)
                        .font(.subheadline.bold())
                        .foregroundColor(.leviTextPrimary)
                    Text(mod.version)
                        .font(.caption2)
                        .foregroundColor(.leviTextMuted)
                }

                Spacer()

                // Toggle
                Toggle("", isOn: Binding(
                    get: { mod.isEnabled },
                    set: { newValue in
                        if let idx = appState.modules.firstIndex(where: { $0.id == mod.id }) {
                            appState.modules[idx].isEnabled = newValue
                            appState.syncModuleToUserDefaults(appState.modules[idx])
                        }
                    }
                ))
                .toggleStyle(LeviToggleStyle())
                .scaleEffect(0.75)
            }
            .padding(12)
            .frame(width: 160)
            .background(Color.leviBackgroundPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
            )
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }

    private func modIcon(for identifier: String) -> String {
        switch identifier {
        case "motion_blur": return "camera.filters"
        case "zoom_module": return "camera.viewfinder"
        case "custom_crosshair": return "scope"
        case "hit_color": return "paintpalette"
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
        case "auto_gg": return "text.bubble.fill"
        case "toggle_sprint": return "figure.run"
        case "no_hurt_cam": return "camera.metering.unknown"
        case "freelook": return "eye.fill"
        case "fullbright": return "sun.max.fill"
        case "player_list": return "person.3.fill"
        case "chat_colors": return "textformat.alt"
        default: return "puzzlepiece.fill"
        }
    }

    private func modColor(for identifier: String) -> Color {
        switch identifier {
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

// Misc Row - matches Android's misc card rows
struct MiscRow: View {
    let title: String
    let subtitle: String = ""
    let icon: String
    let color: Color

    var body: some View {
        Button(action: {}) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .leviIconChip(color: color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundColor(.leviTextPrimary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.leviTextMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.leviTextMuted)
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
    }
}

// Instance Selector Sheet
struct InstanceSelectorSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                List {
                    Section(header: Text("Available Instances").foregroundColor(.leviTextSecondary)) {
                        ForEach(appState.versions.filter { $0.isDownloaded }) { version in
                            Button(action: {
                                appState.selectedVersion = version
                                dismiss()
                                SoundManager.shared.play(.click)
                            }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "cube.fill")
                                        .leviIconChip(color: .leviGreenPrimary)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(version.displayName)
                                            .font(.subheadline.bold())
                                            .foregroundColor(.leviTextPrimary)
                                        Text("Version: \(version.version) · \(version.type.rawValue.capitalized)")
                                            .font(.caption)
                                            .foregroundColor(.leviTextMuted)
                                    }

                                    Spacer()

                                    if appState.selectedVersion?.id == version.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.leviGreenPrimary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(.plain)
                        }

                        if appState.versions.filter({ $0.isDownloaded }).isEmpty {
                            Text("No instances downloaded yet")
                                .font(.subheadline)
                                .foregroundColor(.leviTextMuted)
                                .padding(.vertical, 20)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .modifier(ScrollContentBackgroundHiddenModifier())
            }
            .navigationTitle("Select Instance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
        }
        .modifier(PresentationDetentsModifier())
    }
}

// MARK: - iOS 16+ Availability Modifiers
private struct ScrollContentBackgroundHiddenModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.scrollContentBackground(.hidden)
        } else {
            content
        }
    }
}

private struct PresentationDetentsModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.presentationDetents([.medium, .large])
        } else {
            content
        }
    }
}

