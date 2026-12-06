import Foundation
import SwiftUI
import UIKit
import AVFoundation
import AudioToolbox

// MARK: - Sound Types

enum SoundType: CaseIterable {
    case click          // Button tap / UI navigation
    case toggle         // Switch toggle on/off
    case success        // Operation completed successfully
    case error          // Operation failed / error
    case launch         // Minecraft launching
    case importSuccess  // Content imported successfully
    case warning        // Warning state

    var systemSoundID: SystemSoundID {
        switch self {
        case .click: return 1104        // Tock
        case .toggle: return 1105       // Tock variant
        case .success: return 1000      // Mail sent
        case .error: return 1006        // Error
        case .launch: return 1016       // Calendar alert
        case .importSuccess: return 1003 // Received message
        case .warning: return 1005      // Warning
        }
    }

    var hapticStyle: UIImpactFeedbackGenerator.FeedbackStyle {
        switch self {
        case .click: return .light
        case .toggle: return .medium
        case .success: return .heavy
        case .error: return .heavy
        case .launch: return .heavy
        case .importSuccess: return .medium
        case .warning: return .medium
        }
    }

    var notificationType: UINotificationFeedbackGenerator.FeedbackType {
        switch self {
        case .success, .importSuccess: return .success
        case .error: return .error
        case .warning: return .warning
        default: return .success
        }
    }
}

// MARK: - Sound Manager

@MainActor
final class SoundManager {
    static let shared = SoundManager()

    private var audioPlayer: AVAudioPlayer?
    private var isEnabled = true
    private var volume: Float = 0.7

    // Haptic generators
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()

    private init() {
        // Prepare haptic generators
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        selectionFeedback.prepare()
        notificationFeedback.prepare()

        // Load enabled state from UserDefaults
        let defaults = UserDefaults.standard
        isEnabled = defaults.object(forKey: "levi_sound_enabled") as? Bool ?? true
        volume = defaults.object(forKey: "levi_sound_volume") as? Float ?? 0.7
    }

    // MARK: - Public API

    /// Plays a sound with haptic feedback
    func play(_ type: SoundType) {
        guard isEnabled else { return }

        // Play haptic feedback
        playHaptic(for: type)

        // Play system sound
        AudioServicesPlaySystemSound(type.systemSoundID)
    }

    /// Plays a sound with custom volume
    func play(_ type: SoundType, volume: Float) {
        let previousVolume = self.volume
        self.volume = volume
        play(type)
        self.volume = previousVolume
    }

    /// Enables or disables all sounds
    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        let defaults = UserDefaults.standard
        defaults.set(enabled, forKey: "levi_sound_enabled")
        defaults.synchronize()
    }

    /// Sets the global volume (0.0 - 1.0)
    func setVolume(_ volume: Float) {
        self.volume = max(0.0, min(1.0, volume))
        let defaults = UserDefaults.standard
        defaults.set(self.volume, forKey: "levi_sound_volume")
        defaults.synchronize()
    }

    /// Gets current enabled state
    func getEnabled() -> Bool {
        return isEnabled
    }

    /// Gets current volume
    func getVolume() -> Float {
        return volume
    }

    // MARK: - Private Helpers

    private func playHaptic(for type: SoundType) {
        switch type {
        case .click:
            lightImpact.impactOccurred()
            lightImpact.prepare()
        case .toggle:
            selectionFeedback.selectionChanged()
            selectionFeedback.prepare()
        case .success:
            heavyImpact.impactOccurred()
            notificationFeedback.notificationOccurred(.success)
            heavyImpact.prepare()
            notificationFeedback.prepare()
        case .error:
            heavyImpact.impactOccurred()
            notificationFeedback.notificationOccurred(.error)
            heavyImpact.prepare()
            notificationFeedback.prepare()
        case .launch:
            heavyImpact.impactOccurred()
            heavyImpact.prepare()
        case .importSuccess:
            mediumImpact.impactOccurred()
            notificationFeedback.notificationOccurred(.success)
            mediumImpact.prepare()
            notificationFeedback.prepare()
        case .warning:
            mediumImpact.impactOccurred()
            notificationFeedback.notificationOccurred(.warning)
            mediumImpact.prepare()
            notificationFeedback.prepare()
        }
    }
}

// MARK: - SwiftUI Environment Integration

extension EnvironmentValues {
    @MainActor var soundManager: SoundManager {
        get { SoundManager.shared }
        set { }
    }
}

// MARK: - View Modifier for Easy Sound Playing

struct SoundEffectModifier: ViewModifier {
    let sound: SoundType
    let trigger: Bool

    func body(content: Content) -> some View {
        content
            .onChange(of: trigger) { newValue in
                if newValue {
                    SoundManager.shared.play(sound)
                }
            }
    }
}

extension View {
    /// Plays a sound when a binding changes to true
    func soundEffect(_ sound: SoundType, trigger: Bool) -> some View {
        modifier(SoundEffectModifier(sound: sound, trigger: trigger))
    }

    /// Plays a sound on tap gesture
    func onTapSound(_ sound: SoundType = .click) -> some View {
        onTapGesture {
            SoundManager.shared.play(sound)
        }
    }
}
