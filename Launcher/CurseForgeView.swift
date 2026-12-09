import SwiftUI
import WebKit

/// Full CurseForge Desktop Browser supporting add-on, mod, world, and shader pack downloads
struct CurseForgeView: View {
    @State private var selectedCategory: CurseCategory = .addons
    @State private var webView = InnerWebView(url: URL(string: "https://www.curseforge.com/minecraft")!)

    enum CurseCategory: String, CaseIterable, Identifiable {
        var id: String { rawValue }
        case addons = "Addons"
        case mods = "Mods"
        case worlds = "Worlds"
        case texturePacks = "Resource Packs"
        case shaders = "Shaders"

        var urlPath: String {
            switch self {
            case .addons: return "mc-addons"
            case .mods: return "mc-mods"
            case .worlds: return "worlds"
            case .texturePacks: return "texture-packs"
            case .shaders: return "shaders"
            }
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Category Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CurseCategory.allCases) { cat in
                            Button(action: {
                                selectedCategory = cat
                                webView.load(url: URL(string: "https://www.curseforge.com/minecraft/\(cat.urlPath)")!)
                            }) {
                                Text(cat.rawValue)
                                    .font(.subheadline.bold())
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(selectedCategory == cat ? Color.leviGreenPrimary : Color.leviBackgroundElevated)
                                    .foregroundColor(selectedCategory == cat ? .black : .leviTextPrimary)
                                    .cornerRadius(20)
                            }
                        }
                    }
                    .padding(12)
                }
                .background(Color.leviBackgroundSecondary)

                // WebView Browser
                webView
                    .edgesIgnoringSafeArea(.bottom)
            }
            .navigationTitle("CurseForge Browser")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.leviBackgroundPrimary.ignoresSafeArea())
        }
        .navigationViewStyle(.stack)
    }
}

struct InnerWebView: UIViewRepresentable {
    let url: URL
    private let wkWebView = WKWebView()

    func makeUIView(context: Context) -> WKWebView {
        wkWebView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        wkWebView.configuration.preferences.javaScriptEnabled = true
        let request = URLRequest(url: url)
        wkWebView.load(request)
        return wkWebView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func load(url: URL) {
        wkWebView.load(URLRequest(url: url))
    }
}
