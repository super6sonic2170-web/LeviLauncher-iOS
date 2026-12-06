import SwiftUI

struct ModConfigView: View {
    let module: ModModule
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: modIcon(for: module.identifier))
                    .leviIconChip(color: modColor(for: module.identifier))
                Text("\(module.name) Configuration")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
            }

            Divider().background(Color.leviBackgroundTertiary)

            VStack(spacing: 16) {
                switch module.identifier {
                // Visual Mods
                case "motion_blur":
                    configSection("Visual Settings") {
                        configSlider(key: "blur_amount", label: "Blur Amount", range: 0...100, step: 1)
                        configToggle(key: "enabled", label: "Enable Motion Blur")
                    }

                case "zoom_module":
                    configSection("Zoom Settings") {
                        configSlider(key: "zoom_fov", label: "Zoom FOV", range: 10...70, step: 1)
                        configSlider(key: "smoothness", label: "Transition Smoothness", range: 0...100, step: 1)
                        configToggle(key: "enabled", label: "Enable Zoom")
                    }

                case "custom_crosshair":
                    configSection("Crosshair Settings") {
                        configSlider(key: "size", label: "Crosshair Size", range: 1...32, step: 1)
                        configSlider(key: "thickness", label: "Line Thickness", range: 1...8, step: 1)
                        configSlider(key: "gap", label: "Center Gap", range: 0...16, step: 1)
                        configToggle(key: "enabled", label: "Enable Custom Crosshair")
                    }

                case "hit_color":
                    configSection("Hit Color Settings") {
                        configSlider(key: "red", label: "Red", range: 0...255, step: 1)
                        configSlider(key: "green", label: "Green", range: 0...255, step: 1)
                        configSlider(key: "blue", label: "Blue", range: 0...255, step: 1)
                        configSlider(key: "duration", label: "Flash Duration (ms)", range: 50...1000, step: 50)
                        configToggle(key: "enabled", label: "Enable Hit Color")
                    }

                case "no_hurt_cam":
                    configSection("Camera Settings") {
                        configToggle(key: "enabled", label: "Disable Hurt Camera Shake")
                    }

                case "freelook":
                    configSection("Freelook Settings") {
                        configToggle(key: "smooth", label: "Smooth Camera Movement")
                        configSlider(key: "sensitivity", label: "Sensitivity", range: 10...200, step: 5)
                        configToggle(key: "enabled", label: "Enable Freelook")
                    }

                case "fullbright":
                    configSection("Brightness Settings") {
                        configToggle(key: "enabled", label: "Enable Fullbright")
                    }

                // HUD Mods
                case "fps_counter":
                    configSection("FPS Counter Settings") {
                        configSlider(key: "scale", label: "HUD Scale", range: 50...200, step: 5)
                        configSlider(key: "opacity", label: "Opacity", range: 30...100, step: 5)
                        configToggle(key: "background", label: "Show Background")
                        configToggle(key: "show_avg", label: "Show Average FPS")
                        configToggle(key: "enabled", label: "Enable FPS Counter")
                    }

                case "cps_counter":
                    configSection("CPS Counter Settings") {
                        configSlider(key: "scale", label: "HUD Scale", range: 50...200, step: 5)
                        configSlider(key: "opacity", label: "Opacity", range: 30...100, step: 5)
                        configToggle(key: "show_right", label: "Show Right Click CPS")
                        configToggle(key: "background", label: "Show Background")
                        configToggle(key: "enabled", label: "Enable CPS Counter")
                    }

                case "keystrokes_hud":
                    configSection("Keystrokes HUD Settings") {
                        configSlider(key: "scale", label: "HUD Scale", range: 50...200, step: 5)
                        configSlider(key: "opacity", label: "Opacity", range: 30...100, step: 5)
                        configToggle(key: "show_mouse", label: "Show Mouse Buttons")
                        configToggle(key: "show_space", label: "Show Space Key")
                        configToggle(key: "show_shift", label: "Show Shift Key")
                        configToggle(key: "background", label: "Show Background")
                        configToggle(key: "enabled", label: "Enable Keystrokes HUD")
                    }

                case "combo_counter":
                    configSection("Combo Counter Settings") {
                        configSlider(key: "scale", label: "HUD Scale", range: 50...200, step: 5)
                        configSlider(key: "opacity", label: "Opacity", range: 30...100, step: 5)
                        configSlider(key: "reset_time", label: "Reset Time (seconds)", range: 1...10, step: 1)
                        configToggle(key: "background", label: "Show Background")
                        configToggle(key: "enabled", label: "Enable Combo Counter")
                    }

                case "clock":
                    configSection("Clock Settings") {
                        configToggle(key: "format_24h", label: "24-Hour Format")
                        configToggle(key: "show_seconds", label: "Show Seconds")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Clock")
                    }

                case "server_ip":
                    configSection("Server IP Settings") {
                        configToggle(key: "show_port", label: "Show Port")
                        configToggle(key: "show_ping", label: "Show Ping")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Server IP")
                    }

                case "armor_hud":
                    configSection("Armor HUD Settings") {
                        configToggle(key: "vertical", label: "Vertical Orientation")
                        configToggle(key: "show_durability", label: "Show Durability")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Armor HUD")
                    }

                case "potion_hud":
                    configSection("Potion HUD Settings") {
                        configToggle(key: "timers", label: "Show Timers")
                        configToggle(key: "vertical", label: "Vertical Orientation")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Potion HUD")
                    }

                case "coordinates_hud":
                    configSection("Coordinates HUD Settings") {
                        configToggle(key: "show_nether", label: "Show Nether Equivalent")
                        configToggle(key: "show_chunk", label: "Show Chunk Coordinates")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Coordinates HUD")
                    }

                case "ping_counter":
                    configSection("Ping Counter Settings") {
                        configToggle(key: "text_mode", label: "Text Mode (instead of bars)")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Ping Counter")
                    }

                case "player_list":
                    configSection("Player List Settings") {
                        configToggle(key: "show_health", label: "Show Health")
                        configToggle(key: "show_gamemode", label: "Show Gamemode")
                        configSlider(key: "scale", label: "Scale", range: 50...150, step: 5)
                        configToggle(key: "enabled", label: "Enable Player List")
                    }

                case "chat_colors":
                    configSection("Chat Colors Settings") {
                        configToggle(key: "enabled", label: "Enable Chat Colors")
                    }

                // Utility Mods
                case "auto_gg":
                    configSection("Auto GG Settings") {
                        configTextField(key: "message", label: "GG Message")
                        configToggle(key: "enabled", label: "Enable Auto GG")
                    }

                case "toggle_sprint":
                    configSection("Toggle Sprint Settings") {
                        configToggle(key: "fly_boost", label: "Creative Fly Boost")
                        configToggle(key: "enabled", label: "Enable Toggle Sprint")
                    }

                default:
                    configSection("Settings") {
                        configToggle(key: "enabled", label: "Enable \(module.name)")
                        Text("No additional configuration available.")
                            .font(.caption)
                            .foregroundColor(.leviTextMuted)
                            .padding(.top, 8)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.leviBackgroundElevated)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.leviBackgroundTertiary, lineWidth: 1)
        )
        .cornerRadius(16)
    }

    @ViewBuilder
    private func configSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.caption.bold())
                .foregroundColor(.leviTextMuted)
            content()
        }
    }

    private func configSlider(key: String, label: String, range: ClosedRange<Double>, step: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
                Spacer()
                Text(valueString(for: key))
                    .font(.caption.monospaced())
                    .foregroundColor(.leviGreenPrimary)
            }

            Slider(value: Binding(
                get: { currentValue(for: key) },
                set: { newVal in
                    let stepped = round(newVal / step) * step
                    updateValue(key: key, value: "\(stepped)")
                }
            ), in: range, step: step)
            .accentColor(.leviGreenPrimary)
        }
    }

    private func configToggle(key: String, label: String) -> some View {
        Toggle(label, isOn: Binding(
            get: { appState.options["mod.\(module.identifier).\(key)"] == "true" },
            set: { updateValue(key: key, value: $0 ? "true" : "false") }
        ))
        .font(.subheadline)
        .foregroundColor(.leviTextSecondary)
        .tint(.leviGreenPrimary)
    }

    private func configTextField(key: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.leviTextSecondary)
            TextField(label, text: Binding(
                get: { appState.options["mod.\(module.identifier).\(key)"] ?? "" },
                set: { updateValue(key: key, value: $0) }
            ))
            .leviTextField()
        }
    }

    private func currentValue(for key: String) -> Double {
        let val = appState.options["mod.\(module.identifier).\(key)"] ?? "0"
        return Double(val) ?? 0
    }

    private func valueString(for key: String) -> String {
        let val = appState.options["mod.\(module.identifier).\(key)"] ?? "0"
        if let doubleVal = Double(val) {
            return doubleVal.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(doubleVal))" : String(format: "%.1f", doubleVal)
        }
        return val
    }

    private func updateValue(key: String, value: String) {
        appState.options["mod.\(module.identifier).\(key)"] = value
        SoundManager.shared.play(.click)
    }

    private func modIcon(for identifier: String) -> String {
        switch identifier {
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
