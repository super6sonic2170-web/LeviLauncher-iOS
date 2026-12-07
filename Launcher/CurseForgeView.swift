import SwiftUI
import WebKit
import UniformTypeIdentifiers

// MARK: - CurseForgeView with Real WKWebView Browser
struct CurseForgeView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                CurseForgeWebView(
                    onError: { msg in
                        errorMessage = msg
                        showingError = true
                    },
                    onDownloadComplete: { url in
                        // Handle downloaded .mcpack/.mcaddon/.mcworld/.zip
                        appState.importContent(from: [url])
                    }
                )
            }
            .navigationTitle("CurseForge Bedrock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button(action: {
                            // Navigate back
                        }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.leviGreenPrimary)
                        }
                        Button(action: {
                            // Navigate forward
                        }) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.leviGreenPrimary)
                        }
                        Button(action: {
                            // Refresh
                        }) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.leviGreenPrimary)
                        }
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
}

// MARK: - WKWebView Wrapper with Download Delegate
struct CurseForgeWebView: UIViewRepresentable {
    let onError: (String) -> Void
    let onDownloadComplete: (URL) -> Void

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        // Set up process pool for cookie sharing
        let processPool = WKProcessPool()
        configuration.processPool = processPool

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        // Configure for Bedrock Minecraft mod site
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1 LeviLauncher/1.0"

        // Load CurseForge Bedrock page
        if let url = URL(string: "https://curseforge.com/minecraft/mc-mods?class=mc-mods&gameVersionTypeId=5") {
            webView.load(URLRequest(url: url))
        } else {
            if let url = URL(string: "https://curseforge.com/minecraft/mc-mods") {
                webView.load(URLRequest(url: url))
            }
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // No updates needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onError: onError, onDownloadComplete: onDownloadComplete)
    }

    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        let onError: (String) -> Void
        let onDownloadComplete: (URL) -> Void

        init(onError: @escaping (String) -> Void, onDownloadComplete: @escaping (URL) -> Void) {
            self.onError = onError
            self.onDownloadComplete = onDownloadComplete
        }

        // Handle navigation decisions
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Allow all navigation
            decisionHandler(.allow)
        }

        // Handle download decisions
        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            // Check if this is a downloadable file
            if let mimeType = navigationResponse.response.mimeType,
               let url = navigationResponse.response.url {
                let ext = url.pathExtension.lowercased()
                let downloadableExtensions = ["mcpack", "mcaddon", "mcworld", "zip", "dylib", "ipa"]

                if downloadableExtensions.contains(ext) || mimeType == "application/zip" || mimeType == "application/octet-stream" {
                    decisionHandler(.download)
                    return
                }
            }
            decisionHandler(.allow)
        }

        // Handle download
        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        // WKDownloadDelegate methods
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let downloadsPath = documentsPath.appendingPathComponent("Downloads", isDirectory: true)

            // Create Downloads directory if needed
            try? FileManager.default.createDirectory(at: downloadsPath, withIntermediateDirectories: true)

            let destinationURL = downloadsPath.appendingPathComponent(suggestedFilename)
            completionHandler(destinationURL)
        }

        func downloadDidFinish(_ download: WKDownload) {
            // Find the downloaded file
            if let destinationURL = download.originalRequest?.url {
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let downloadsPath = documentsPath.appendingPathComponent("Downloads", isDirectory: true)
                let localURL = downloadsPath.appendingPathComponent(destinationURL.lastPathComponent)

                if FileManager.default.fileExists(atPath: localURL.path) {
                    DispatchQueue.main.async {
                        self.onDownloadComplete(localURL)
                    }
                }
            }
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            DispatchQueue.main.async {
                self.onError("Download failed: \(error.localizedDescription)")
            }
        }

        // Handle navigation errors
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.onError("Failed to load: \(error.localizedDescription)")
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.onError("Navigation error: \(error.localizedDescription)")
            }
        }

        // Handle new window/tab requests (e.g., external links)
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}

// MARK: - Alternative: CurseForge View with Navigation Controls
struct CurseForgeViewWithControls: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @StateObject private var webViewModel = CurseForgeWebViewModel()

    var body: some View {
        NavigationView {
            ZStack {
                Color.leviBackgroundPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Navigation Toolbar
                    HStack(spacing: 16) {
                        Button(action: { webViewModel.goBack() }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(webViewModel.canGoBack ? .leviGreenPrimary : .leviTextMuted)
                        }
                        .disabled(!webViewModel.canGoBack)

                        Button(action: { webViewModel.goForward() }) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(webViewModel.canGoForward ? .leviGreenPrimary : .leviTextMuted)
                        }
                        .disabled(!webViewModel.canGoForward)

                        Button(action: { webViewModel.reload() }) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.leviGreenPrimary)
                        }

                        Spacer()

                        // URL Display
                        if let url = webViewModel.currentURL {
                            Text(url.host ?? "CurseForge")
                                .font(.caption)
                                .foregroundColor(.leviTextSecondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Button(action: {
                            // Open in Safari
                            if let url = webViewModel.currentURL {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Image(systemName: "safari")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.leviGreenPrimary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.leviBackgroundElevated)
                    .overlay(
                        Rectangle()
                            .frame(height: 0.5)
                            .foregroundColor(.leviBackgroundTertiary),
                        alignment: .bottom
                    )

                    // Web View
                    CurseForgeWebView(
                        onError: { msg in
                            webViewModel.errorMessage = msg
                            webViewModel.showingError = true
                        },
                        onDownloadComplete: { url in
                            appState.importContent(from: [url])
                            webViewModel.showSuccess("Imported \(url.lastPathComponent)")
                        }
                    )
                }
            }
            .navigationTitle("CurseForge Bedrock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.leviGreenPrimary)
                }
            }
            .alert("Error", isPresented: $webViewModel.showingError) {
                Button("OK") { }
            } message: {
                Text(webViewModel.errorMessage)
            }
            .alert("Success", isPresented: $webViewModel.showingSuccess) {
                Button("OK") { }
            } message: {
                Text(webViewModel.successMessage)
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Web View Model
@MainActor
class CurseForgeWebViewModel: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var currentURL: URL?
    @Published var isLoading = false
    @Published var showingError = false
    @Published var errorMessage = ""
    @Published var showingSuccess = false
    @Published var successMessage = ""

    private weak var webView: WKWebView?

    func setWebView(_ webView: WKWebView) {
        self.webView = webView
        updateNavigationState()
    }

    func goBack() {
        webView?.goBack()
        updateNavigationState()
    }

    func goForward() {
        webView?.goForward()
        updateNavigationState()
    }

    func reload() {
        webView?.reload()
    }

    private func updateNavigationState() {
        canGoBack = webView?.canGoBack ?? false
        canGoForward = webView?.canGoForward ?? false
        currentURL = webView?.url
    }

    func showSuccess(_ message: String) {
        successMessage = message
        showingSuccess = true
    }
}

// MARK: - Updated CurseForgeWebView with Model Binding
struct CurseForgeWebViewWithModel: UIViewRepresentable {
    @ObservedObject var model: CurseForgeWebViewModel
    let onError: (String) -> Void
    let onDownloadComplete: (URL) -> Void

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1 LeviLauncher/1.0"

        if let url = URL(string: "https://curseforge.com/minecraft/mc-mods?class=mc-mods&gameVersionTypeId=5") {
            webView.load(URLRequest(url: url))
        }

        // Bind to model
        DispatchQueue.main.async {
            self.model.setWebView(webView)
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Update navigation state
        model.canGoBack = uiView.canGoBack
        model.canGoForward = uiView.canGoForward
        model.currentURL = uiView.url
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model, onError: onError, onDownloadComplete: onDownloadComplete)
    }

    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        @ObservedObject var model: CurseForgeWebViewModel
        let onError: (String) -> Void
        let onDownloadComplete: (URL) -> Void

        init(model: CurseForgeWebViewModel, onError: @escaping (String) -> Void, onDownloadComplete: @escaping (URL) -> Void) {
            self.model = model
            self.onError = onError
            self.onDownloadComplete = onDownloadComplete
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if let mimeType = navigationResponse.response.mimeType,
               let url = navigationResponse.response.url {
                let ext = url.pathExtension.lowercased()
                let downloadableExtensions = ["mcpack", "mcaddon", "mcworld", "zip", "dylib", "ipa"]

                if downloadableExtensions.contains(ext) || mimeType == "application/zip" || mimeType == "application/octet-stream" {
                    decisionHandler(.download)
                    return
                }
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let downloadsPath = documentsPath.appendingPathComponent("Downloads", isDirectory: true)
            try? FileManager.default.createDirectory(at: downloadsPath, withIntermediateDirectories: true)

            let destinationURL = downloadsPath.appendingPathComponent(suggestedFilename)
            completionHandler(destinationURL)
        }

        func downloadDidFinish(_ download: WKDownload) {
            if let destinationURL = download.originalRequest?.url {
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                let downloadsPath = documentsPath.appendingPathComponent("Downloads", isDirectory: true)
                let localURL = downloadsPath.appendingPathComponent(destinationURL.lastPathComponent)

                if FileManager.default.fileExists(atPath: localURL.path) {
                    DispatchQueue.main.async {
                        self.onDownloadComplete(localURL)
                    }
                }
            }
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            DispatchQueue.main.async {
                self.onError("Download failed: \(error.localizedDescription)")
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.canGoBack = webView.canGoBack
                self.model.canGoForward = webView.canGoForward
                self.model.currentURL = webView.url
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.onError("Failed to load: \(error.localizedDescription)")
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.onError("Navigation error: \(error.localizedDescription)")
            }
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}