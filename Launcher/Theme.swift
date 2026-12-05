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
            .font(.headline).fontWeight(.bold)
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
            .font(.subheadline).fontWeight(.bold)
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
            .font(.headline).fontWeight(.bold)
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
                        .font(.subheadline).fontWeight(.bold)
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
