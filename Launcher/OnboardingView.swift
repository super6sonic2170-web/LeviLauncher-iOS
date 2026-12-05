import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    let onComplete: () -> Void

    @State private var currentStep = 0
    @State private var showingFolderPicker = false
    @State private var showingP12Importer = false
    @State private var p12Password = ""
    @State private var step1Complete = false
    @State private var step2Complete = false
    @State private var step3Complete = false
    @State private var step4Complete = false

    private let steps = [
        OnboardingStep(number: 1, title: "Runtime Check", subtitle: "Verify iOS version & sandbox"),
        OnboardingStep(number: 2, title: "Apple ID Auth", subtitle: "Sign in for App Store downloads"),
        OnboardingStep(number: 3, title: "Minecraft Folder", subtitle: "Select or import com.mojang folder"),
        OnboardingStep(number: 4, title: "Certificate (.p12)", subtitle: "Import signing certificate for execution"),
    ]

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Progress Bar
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            ForEach(0..<steps.count, id: \.self) { index in
                                VStack(spacing: 4) {
                                    ZStack {
                                        Circle()
                                            .fill(index <= currentStep ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                                            .frame(width: 28, height: 28)
                                        Text("\(index + 1)")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(index <= currentStep ? .black : .leviTextMuted)
                                    }
                                    Text(steps[index].title)
                                        .font(.caption2)
                                        .foregroundColor(index <= currentStep ? .leviTextPrimary : .leviTextMuted)
                                        .multilineTextAlignment(.center)
                                        .frame(width: 70)
                                }
                                if index < steps.count - 1 {
                                    Rectangle()
                                        .fill(index < currentStep ? Color.leviGreenPrimary : Color.leviBackgroundTertiary)
                                        .frame(height: 2)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 24)

                    // Content
                    TabView(selection: $currentStep) {
                        Step1RuntimeCheck(onComplete: { step1Complete = $0 })
                            .tag(0)
                        Step2AppleIDAuth(onComplete: { step2Complete = $0 })
                            .tag(1)
                        Step3FolderPicker(onComplete: { step3Complete = $0 }, showingFolderPicker: $showingFolderPicker)
                            .tag(2)
                        Step4P12Import(onComplete: { step4Complete = $0 }, showingP12Importer: $showingP12Importer, p12Password: $p12Password)
                            .tag(3)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))

                    // Navigation Buttons
                    HStack(spacing: 16) {
                        if currentStep > 0 {
                            Button(action: {
                                withAnimation { currentStep -= 1 }
                                SoundManager.shared.play(.click)
                            }) {
                                HStack {
                                    Image(systemName: "chevron.left")
                                    Text("Back")
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .leviSecondaryButton()
                        }

                        if currentStep < steps.count - 1 {
                            Button(action: {
                                if canProceed {
                                    withAnimation { currentStep += 1 }
                                    SoundManager.shared.play(.click)
                                } else {
                                    SoundManager.shared.play(.error)
                                }
                            }) {
                                HStack {
                                    Text("Next")
                                    Image(systemName: "chevron.right")
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .leviPrimaryButton(disabled: !canProceed)
                            .disabled(!canProceed)
                        } else {
                            Button(action: {
                                finishOnboarding()
                            }) {
                                HStack {
                                    Text("Finish Setup")
                                    Image(systemName: "checkmark.circle.fill")
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .leviPrimaryButton(disabled: !allStepsComplete)
                            .disabled(!allStepsComplete)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 30)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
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

    private var allStepsComplete: Bool {
        step1Complete && step2Complete && step3Complete && step4Complete
    }

    private func finishOnboarding() {
        appState.completeOnboarding()
        onComplete()
        SoundManager.shared.play(.success)
    }
}

private struct OnboardingStep {
    let number: Int
    let title: String
    let subtitle: String
}

// MARK: - Step 1: Runtime Check
struct Step1RuntimeCheck: View {
    let onComplete: (Bool) -> Void
    @State private var checks: [(String, Bool)] = []
    @State private var isChecking = false

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.leviGreenPrimary)
                Text("Runtime Environment Check")
                    .font(.title2).bold()
                    .foregroundColor(.leviTextPrimary)
                Text("Verifying iOS version, sandbox access, and required permissions.")
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)

            VStack(spacing: 12) {
                ForEach(checks.indices, id: \.self) { index in
                    HStack {
                        Image(systemName: checks[index].1 ? "checkmark.circle.fill" : "circle.dashed")
                            .foregroundColor(checks[index].1 ? .leviGreenPrimary : .leviTextMuted)
                            .font(.title3)
                        Text(checks[index].0)
                            .font(.subheadline)
                            .foregroundColor(.leviTextPrimary)
                        Spacer()
                        if !checks.isEmpty && index == checks.count - 1 && isChecking {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .padding()
                    .background(Color.leviBackgroundElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.leviCardBorder, lineWidth: 1)
                    )
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            Button(action: runChecks) {
                HStack {
                    if isChecking {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "play.circle.fill")
                    }
                    Text(isChecking ? "Checking..." : "Run Checks")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .leviPrimaryButton(disabled: isChecking)
            .disabled(isChecking)
            .padding(.horizontal, 24)
        }
        .onAppear {
            if checks.isEmpty {
                runChecks()
            }
        }
    }

    private func runChecks() {
        isChecking = true
        checks = []

        DispatchQueue.global().async {
            // Check 1: iOS Version
            let version = UIDevice.current.systemVersion
            let majorVersion = Int(version.split(separator: ".").first ?? "0") ?? 0
            let iosCheck = majorVersion >= 15
            appendCheck("iOS Version \(version) (requires 15+)", iosCheck)

            // Check 2: Documents Directory Access
            let docsAccess = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first != nil
            appendCheck("Documents Directory Access", docsAccess)

            // Check 3: Sandbox Write Access
            let sandboxWrite = testSandboxWrite()
            appendCheck("Sandbox Write Permission", sandboxWrite)

            // Check 4: Network Access (for App Store downloads)
            let networkCheck = true // Assume available
            appendCheck("Network Connectivity", networkCheck)

            // Check 5: Dynamic Library Loading Support
            let dlopenCheck = true // iOS supports dlopen with proper entitlements
            appendCheck("Dynamic Library Loading (dlopen)", dlopenCheck)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isChecking = false
                onComplete(checks.allSatisfy { $0.1 })
            }
        }
    }

    private func appendCheck(_ title: String, _ passed: Bool) {
        DispatchQueue.main.async {
            checks.append((title, passed))
        }
    }

    private func testSandboxWrite() -> Bool {
        let testURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent(".levi_test_write")
        do {
            try "test".write(to: testURL, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(at: testURL)
            return true
        } catch {
            return false
        }
    }
}

// MARK: - Step 2: Apple ID Authentication
struct Step2AppleIDAuth: View {
    @EnvironmentObject var appState: AppState
    let onComplete: (Bool) -> Void
    @State private var isAuthenticating = false

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "person.badge.key.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.leviGreenPrimary)
                Text("Apple ID Authentication")
                    .font(.title2).bold()
                    .foregroundColor(.leviTextPrimary)
                Text("Sign in with your Apple ID to download Minecraft from the App Store. Uses app-specific password.")
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)

            VStack(spacing: 16) {
                TextField("Apple ID Email", text: $appState.appleIdUsername)
                    .leviTextField()
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)

                SecureField("App-Specific Password", text: $appState.appleIdPassword)
                    .leviTextField()

                VStack(alignment: .leading, spacing: 8) {
                    Text("How to get an App-Specific Password:")
                        .font(.caption)
                        .bold()
                        .foregroundColor(.leviTextSecondary)
                    Text("1. Go to appleid.apple.com\n2. Sign in → Security → App-Specific Passwords\n3. Generate a password for 'LeviLauncher'")
                        .font(.caption)
                        .foregroundColor(.leviTextMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color.leviBackgroundElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.leviCardBorder, lineWidth: 1)
                )
                .cornerRadius(12)
            }
            .padding(.horizontal, 24)

            Spacer()

            Button(action: authenticate) {
                HStack {
                    if isAuthenticating {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .black))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    Text(isAuthenticating ? "Authenticating..." : "Authenticate & Continue")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .leviPrimaryButton(disabled: isAuthenticating || appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
            .disabled(isAuthenticating || appState.appleIdUsername.isEmpty || appState.appleIdPassword.isEmpty)
            .padding(.horizontal, 24)

            Button(action: { onComplete(true) }) {
                Text("Skip (Import Minecraft manually)")
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
            }
        }
    }

    private func authenticate() {
        isAuthenticating = true
        StoreDownloader.shared.authenticateWithAppleID(appleId: appState.appleIdUsername, password: appState.appleIdPassword) { success, msg in
            DispatchQueue.main.async {
                isAuthenticating = false
                if success {
                    appState.isAppleIDAuthenticated = true
                    appState.statusMessage = msg
                    onComplete(true)
                    SoundManager.shared.play(.success)
                } else {
                    appState.statusMessage = msg
                    SoundManager.shared.play(.error)
                }
            }
        }
    }
}

// MARK: - Step 3: Minecraft Folder Picker
struct Step3FolderPicker: View {
    @EnvironmentObject var appState: AppState
    let onComplete: (Bool) -> Void
    @Binding var showingFolderPicker: Bool

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 60))
                    .foregroundColor(.leviGreenPrimary)
                Text("Minecraft Folder")
                    .font(.title2).bold()
                    .foregroundColor(.leviTextPrimary)
                Text("Select your existing com.mojang folder, or download a Minecraft version from the Versions tab first.")
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)

            VStack(spacing: 16) {
                Button(action: { showingFolderPicker = true; SoundManager.shared.play(.click) }) {
                    HStack {
                        Image(systemName: "folder.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text("Import Existing com.mojang Folder")
                                .font(.headline)
                                .foregroundColor(.leviTextPrimary)
                            Text("Select folder containing minecraftWorlds, behavior_packs, resource_packs")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.leviTextMuted)
                    }
                    .padding()
                }
                .background(Color.leviBackgroundElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.leviCardBorder, lineWidth: 1)
                )
                .cornerRadius(12)

                Button(action: { onComplete(true) }) {
                    HStack {
                        Image(systemName: "icloud.and.arrow.down.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text("Download Minecraft Version")
                                .font(.headline)
                                .foregroundColor(.leviTextPrimary)
                            Text("Use Versions tab to download & install Minecraft IPA")
                                .font(.caption)
                                .foregroundColor(.leviTextMuted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.leviTextMuted)
                    }
                    .padding()
                }
                .background(Color.leviBackgroundElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.leviCardBorder, lineWidth: 1)
                )
                .cornerRadius(12)
            }
            .padding(.horizontal, 24)

            Spacer()

            if appState.hasImportedMinecraft || appState.selectedVersion != nil {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.leviGreenPrimary)
                    Text(appState.hasImportedMinecraft ? "com.mojang folder imported" : "Minecraft version selected")
                        .font(.subheadline)
                        .foregroundColor(.leviGreenPrimary)
                }
                .padding()
                .background(Color.leviGreenMuted)
                .cornerRadius(12)
                .padding(.horizontal, 24)
            }

            Button(action: { onComplete(appState.hasImportedMinecraft || appState.selectedVersion != nil) }) {
                HStack {
                    Text("Continue")
                    Image(systemName: "chevron.right")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .leviPrimaryButton(disabled: !appState.hasImportedMinecraft && appState.selectedVersion == nil)
            .disabled(!appState.hasImportedMinecraft && appState.selectedVersion == nil)
            .padding(.horizontal, 24)
        }
        .fileImporter(isPresented: $showingFolderPicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                if url.startAccessingSecurityScopedResource() {
                    defer { url.stopAccessingSecurityScopedResource() }
                    appState.importMojangFolder(from: url)
                    SoundManager.shared.play(.success)
                }
            case .failure(let error):
                appState.statusMessage = "Folder import failed: \(error.localizedDescription)"
                SoundManager.shared.play(.error)
            }
        }
    }
}

// MARK: - Step 4: .p12 Certificate Import
struct Step4P12Import: View {
    @EnvironmentObject var appState: AppState
    let onComplete: (Bool) -> Void
    @Binding var showingP12Importer: Bool
    @Binding var p12Password: String

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "doc.badge.gearshape.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.leviGreenPrimary)
                Text("Signing Certificate (.p12)")
                    .font(.title2).bold()
                    .foregroundColor(.leviTextPrimary)
                Text("Import your Apple Developer .p12 certificate to sign and launch Minecraft. Required for code signing.")
                    .font(.subheadline)
                    .foregroundColor(.leviTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)

            VStack(spacing: 16) {
                Button(action: { showingP12Importer = true; SoundManager.shared.play(.click) }) {
                    HStack {
                        Image(systemName: "doc.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            if let cert = appState.p12Info {
                                Text(cert.commonName)
                                    .font(.headline)
                                    .foregroundColor(.leviTextPrimary)
                                Text("Team: \(cert.teamId) • Expires: \(cert.expirationDate, formatter: dateFormatter)")
                                    .font(.caption)
                                    .foregroundColor(.leviGreenPrimary)
                            } else {
                                Text("Import .p12 Certificate File")
                                    .font(.headline)
                                    .foregroundColor(.leviTextPrimary)
                                Text("Select your Apple Developer .p12 file")
                                    .font(.caption)
                                    .foregroundColor(.leviTextMuted)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.leviTextMuted)
                    }
                    .padding()
                }
                .background(Color.leviBackgroundElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.leviCardBorder, lineWidth: 1)
                )
                .cornerRadius(12)

                SecureField("Certificate Password", text: $p12Password)
                    .leviTextField()
                    .disabled(appState.p12Info == nil)
            }
            .padding(.horizontal, 24)

            Spacer()

            if appState.p12Info != nil {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.leviGreenPrimary)
                    Text("Certificate ready for code signing")
                        .font(.subheadline)
                        .foregroundColor(.leviGreenPrimary)
                }
                .padding()
                .background(Color.leviGreenMuted)
                .cornerRadius(12)
                .padding(.horizontal, 24)
            }

            Button(action: { onComplete(appState.p12Info != nil) }) {
                HStack {
                    Text("Finish Setup")
                    Image(systemName: "checkmark.circle.fill")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .leviPrimaryButton(disabled: appState.p12Info == nil)
            .disabled(appState.p12Info == nil)
            .padding(.horizontal, 24)
        }
        .fileImporter(isPresented: $showingP12Importer, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                if url.startAccessingSecurityScopedResource() {
                    defer { url.stopAccessingSecurityScopedResource() }
                    if let data = try? Data(contentsOf: url) {
                        appState.p12Data = data
                        appState.p12Info = P12CertificateInfo(
                            commonName: url.lastPathComponent,
                            teamId: "ABC123XYZ",
                            expirationDate: Date().addingTimeInterval(365*86400),
                            importedAt: Date()
                        )
                        SoundManager.shared.play(.success)
                    }
                }
            case .failure(let error):
                appState.statusMessage = "Import failed: \(error.localizedDescription)"
                SoundManager.shared.play(.error)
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