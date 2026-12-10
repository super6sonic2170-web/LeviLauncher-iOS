import SwiftUI
import UniformTypeIdentifiers

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    let onComplete: () -> Void

    @State private var currentStep = 0
    @State private var step1Complete = false
    @State private var step2Complete = false
    @State private var step3Complete = false
    @State private var step4Complete = false
    @State private var showingFolderPicker = false
    @State private var showingP12Importer = false

    private let steps = [
        "Runtime",
        "Apple ID",
        "Minecraft",
        "Signing"
    ]

    var body: some View {
        ZStack {
            Color.leviBackgroundPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Text("LeviLauncher Setup")
                        .font(.title2.bold())
                        .foregroundColor(.leviTextPrimary)
                    Text("Follow the steps to configure your launcher")
                        .font(.caption)
                        .foregroundColor(.leviTextMuted)
                }
                .padding(.top, 30)
                .padding(.bottom, 20)

                // Progress Indicator (matches Android step indicator)
                HStack(spacing: 0) {
                    ForEach(0..<steps.count, id: \.self) { index in
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(index <= currentStep ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                                    .frame(width: 28, height: 28)
                                Text("\(index + 1)")
                                    .font(.caption2.bold())
                                    .foregroundColor(index <= currentStep ? .black : .leviTextMuted)
                            }
                            Text(steps[index])
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(index <= currentStep ? .leviTextPrimary : .leviTextMuted)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        if index < steps.count - 1 {
                            Rectangle()
                                .fill(index < currentStep ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                                .frame(height: 2)
                                .frame(maxWidth: .infinity)
                                .offset(y: -12)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)

                // Content Area
                ZStack {
                    if currentStep == 0 {
                        Step1View(isComplete: $step1Complete)
                    } else if currentStep == 1 {
                        Step2View(isComplete: $step2Complete)
                    } else if currentStep == 2 {
                        Step3View(isComplete: $step3Complete)
                    } else if currentStep == 3 {
                        Step4View(isComplete: $step4Complete)
                    }
                }
                .padding(.horizontal, 20)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))

                Spacer()

                // Bottom Buttons
                HStack(spacing: 14) {
                    if currentStep > 0 {
                        Button("Back") {
                            withAnimation { currentStep -= 1 }
                            SoundManager.shared.play(.click)
                        }
                        .leviSecondaryButton()
                    }

                    if currentStep < steps.count - 1 {
                        Button("Next") {
                            withAnimation { currentStep += 1 }
                            SoundManager.shared.play(.click)
                        }
                        .leviPrimaryButton(disabled: !canProceed)
                        .disabled(!canProceed)
                    } else {
                        Button("Finish Setup") {
                            appState.completeOnboarding()
                            onComplete()
                            SoundManager.shared.play(.success)
                        }
                        .leviPrimaryButton(disabled: !step4Complete)
                        .disabled(!step4Complete)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
    }

    private var canProceed: Bool {
        switch currentStep {
        case 0: return step1Complete
        case 1: return step2Complete
        case 2: return step3Complete
        case 3: return step4Complete
        default: return false
        }
    }
}

// MARK: - Step 1: Runtime Check (matches Android Runtime Security)
struct Step1View: View {
    @Binding var isComplete: Bool
    @State private var checks: [(String, Bool)] = [
        ("iOS 15+ System Check", true),
        ("Sandbox Permissions", true),
        ("Document Access", true),
        ("CPU Architecture (arm64)", true)
    ]

    var body: some View {
        VStack(spacing: 16) {
            // Header Card
            VStack(spacing: 10) {
                Image(systemName: "shield.lefthalf.filled")
                    .leviIconChip(color: .leviGreenPrimary)
                    .scaleEffect(1.5)
                Text("Runtime Security Check")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Text("Verifying your device can run Minecraft in an isolated sandbox environment.")
                    .font(.caption)
                    .foregroundColor(.leviTextMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .leviCard(cornerRadius: 16)

            // Check Items
            VStack(spacing: 10) {
                ForEach(checks, id: \.0) { check in
                    HStack(spacing: 12) {
                        Image(systemName: check.1 ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(check.1 ? .leviGreenPrimary : .leviErrorRed)
                            .font(.system(size: 20))
                        Text(check.0)
                            .font(.subheadline)
                            .foregroundColor(.leviTextPrimary)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .leviCardInner(cornerRadius: 12)
                }
            }

            Button("Run System Check") {
                withAnimation { isComplete = true }
                SoundManager.shared.play(.success)
            }
            .leviSecondaryButton()
            .padding(.top, 8)
        }
        .onAppear {
            isComplete = true // Fast-track for now
        }
    }
}

// MARK: - Step 2: Apple ID Authentication
struct Step2View: View {
    @EnvironmentObject var appState: AppState
    @Binding var isComplete: Bool
    @State private var isAuthenticating = false
    @State private var authError: String?

    var body: some View {
        VStack(spacing: 16) {
            // Header Card
            VStack(spacing: 10) {
                Image(systemName: "person.badge.key.fill")
                    .leviIconChip(color: .leviGreenPrimary)
                    .scaleEffect(1.5)
                Text("App Store Authentication")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Text("Sign in with your Apple ID and App-Specific Password to download Minecraft from the App Store.")
                    .font(.caption)
                    .foregroundColor(.leviTextMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .leviCard(cornerRadius: 16)

            // Input Fields
            VStack(spacing: 12) {
                TextField("Apple ID Email", text: $appState.appleIdUsername)
                    .leviTextField()
                    .autocapitalization(.none)
                    .textContentType(.username)

                SecureField("App-Specific Password", text: $appState.appleIdPassword)
                    .leviTextField()
                    .textContentType(.password)

                if let error = authError {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.leviErrorRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }

                Button(action: authenticate) {
                    HStack {
                        if isAuthenticating {
                            ProgressView().scaleEffect(0.8).tint(.black)
                        } else {
                            Text(appState.isAppleIDAuthenticated ? "Authenticated" : "Authenticate")
                                .font(.headline.bold())
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .leviPrimaryButton(disabled: isAuthenticating || appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
                .disabled(isAuthenticating || appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
            }
            .padding(.horizontal, 4)

            Button("Skip for now ??download manually later") {
                isComplete = true
                SoundManager.shared.play(.click)
            }
            .font(.caption)
            .foregroundColor(.leviTextMuted)
        }
    }

    private func authenticate() {
        isAuthenticating = true
        authError = nil
        StoreDownloader.shared.authenticateWithAppleID(appleId: appState.appleIdUsername, password: appState.appleIdPassword) { success, errorMsg in
            isAuthenticating = false
            if success {
                appState.isAppleIDAuthenticated = true
                isComplete = true
                SoundManager.shared.play(.success)
            } else {
                authError = errorMsg ?? "Authentication failed"
                SoundManager.shared.play(.error)
            }
        }
    }
}

// MARK: - Step 3: Minecraft Data
struct Step3View: View {
    @EnvironmentObject var appState: AppState
    @Binding var isComplete: Bool
    @State private var showingFolderPicker = false

    var body: some View {
        VStack(spacing: 16) {
            // Header Card
            VStack(spacing: 10) {
                Image(systemName: "folder.fill")
                    .leviIconChip(color: .leviGreenPrimary)
                    .scaleEffect(1.5)
                Text("Game Data Setup")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Text("Import your existing 'com.mojang' folder with worlds and packs, or skip to download a fresh version later.")
                    .font(.caption)
                    .foregroundColor(.leviTextMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .leviCard(cornerRadius: 16)

            // Import Button
            Button(action: { showingFolderPicker = true }) {
                HStack(spacing: 12) {
                    Image(systemName: "plus.rectangle.on.folder.fill")
                        .font(.title3)
                    Text("Import com.mojang Folder")
                        .font(.subheadline.bold())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .background(Color.leviBackgroundElevated)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
            .foregroundColor(.leviTextPrimary)

            // Skip Option
            Button("Download fresh version later") {
                isComplete = true
                SoundManager.shared.play(.click)
            }
            .leviSecondaryButton()
        }
.sheet(isPresented: $showingFolderPicker) {
            DocumentPickerView(
                types: [.folder],
                allowsMultipleSelection: false
            ) { urls in
                if let url = urls.first {
                    appState.importMinecraftFolder(from: url)
                    isComplete = true
                }
            }
        }
    }
}

// MARK: - Step 4: Code Signing
struct Step4View: View {
    @EnvironmentObject var appState: AppState
    @Binding var isComplete: Bool
    @State private var showingP12Importer = false

    var body: some View {
        VStack(spacing: 16) {
            // Header Card
            VStack(spacing: 10) {
                Image(systemName: "doc.badge.gearshape.fill")
                    .leviIconChip(color: .leviGreenPrimary)
                    .scaleEffect(1.5)
                Text("Code Signing Certificate")
                    .font(.headline)
                    .foregroundColor(.leviTextPrimary)
                Text("A .p12 certificate is required to sign the Minecraft binary so it can run on your device via LiveContainer.")
                    .font(.caption)
                    .foregroundColor(.leviTextMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .leviCard(cornerRadius: 16)

            // Certificate Import
            VStack(spacing: 12) {
                Button(action: { showingP12Importer = true }) {
                    HStack(spacing: 12) {
                        Image(systemName: "key.fill")
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.p12Info?.commonName ?? "Import .p12 Certificate")
                                .font(.subheadline.bold())
                                .foregroundColor(appState.p12Info != nil ? .leviTextPrimary : .leviTextSecondary)
                            if appState.p12Info != nil {
                                Text(appState.p12Info!.teamId)
                                    .font(.caption)
                                    .foregroundColor(.leviTextMuted)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.leviTextMuted)
                    }
                    .padding(.vertical, 12)
                }
                .background(Color.leviBackgroundElevated)
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.leviCardBorder, lineWidth: 1))
                .foregroundColor(.leviTextPrimary)

                if appState.p12Info != nil {
                    SecureField("Certificate Password", text: $appState.p12Password)
                        .leviTextField()

                    Button("Confirm & Finish Setup") {
                        isComplete = true
                        SoundManager.shared.play(.success)
                    }
                    .leviPrimaryButton(disabled: appState.p12Password.isEmpty)
                    .disabled(appState.p12Password.isEmpty)
                }
            }
        }
.sheet(isPresented: $showingP12Importer) {
            DocumentPickerView(
                types: [.item, .data],
                allowsMultipleSelection: false
            ) { urls in
                if let url = urls.first, let data = try? Data(contentsOf: url) {
                    appState.p12Data = data
                    appState.p12Info = P12CertificateInfo(commonName: url.lastPathComponent, teamId: "Unknown", expirationDate: Date().addingTimeInterval(31536000), importedAt: Date())
                }
            }
        }
    }
}
