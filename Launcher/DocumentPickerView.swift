import SwiftUI
import UniformTypeIdentifiers
import MobileCoreServices

// MARK: - DocumentPickerView
/// A SwiftUI wrapper around UIDocumentPickerViewController for folder/file picking
/// Replaces deprecated .fileImporter with full iOS 15+ compatibility
struct DocumentPickerView: UIViewControllerRepresentable {

    enum Mode {
        case folder
        case files([UTType])
        case allFiles
    }

    let mode: Mode
    let allowsMultipleSelection: Bool
    let onCompletion: ([URL]) -> Void
    let onCancel: (() -> Void)?

    init(
        mode: Mode = .allFiles,
        allowsMultipleSelection: Bool = false,
        onCompletion: @escaping ([URL]) -> Void,
        onCancel: (() -> Void)? = nil
    ) {
        self.mode = mode
        self.allowsMultipleSelection = allowsMultipleSelection
        self.onCompletion = onCompletion
        self.onCancel = onCancel
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let contentTypes: [UTType]

        switch mode {
        case .folder:
            contentTypes = [.folder]
        case .files(let types):
            contentTypes = types
        case .allFiles:
            contentTypes = [.item, .data, .zip, .folder]
        }

        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = context.coordinator
        picker.modalPresentationStyle = .formSheet

        // Set directory for folder picker
        if case .folder = mode {
            picker.directoryURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        }

        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {
        // No updates needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerView

        init(_ parent: DocumentPickerView) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            // Start accessing security-scoped resources
            for url in urls {
                _ = url.startAccessingSecurityScopedResource()
            }
            parent.onCompletion(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onCancel?()
        }
    }
}

// MARK: - Convenience Extensions

extension DocumentPickerView {
    /// Factory for folder picker (Step 3: Minecraft Data)
    static func folderPicker(onCompletion: @escaping (URL) -> Void, onCancel: (() -> Void)? = nil) -> DocumentPickerView {
        DocumentPickerView(mode: .folder, allowsMultipleSelection: false) { urls in
            if let url = urls.first {
                onCompletion(url)
            }
        } onCancel: {
            onCancel?()
        }
    }

    /// Factory for .p12 certificate picker (Step 4: Code Signing)
    static func p12Picker(onCompletion: @escaping (URL) -> Void, onCancel: (() -> Void)? = nil) -> DocumentPickerView {
        DocumentPickerView(mode: .files([.data, .item]), allowsMultipleSelection: false) { urls in
            if let url = urls.first {
                onCompletion(url)
            }
        } onCancel: {
            onCancel?()
        }
    }

    /// Factory for content import (.mcworld, .mcpack, .mcaddon, .zip, .dylib)
    static func contentPicker(allowsMultiple: Bool = true, onCompletion: @escaping ([URL]) -> Void, onCancel: (() -> Void)? = nil) -> DocumentPickerView {
        DocumentPickerView(
            mode: .files([.zip, .data, .item, UTType(filenameExtension: "mcworld")!, UTType(filenameExtension: "mcpack")!, UTType(filenameExtension: "mcaddon")!, UTType(filenameExtension: "dylib")!]),
            allowsMultipleSelection: allowsMultiple,
            onCompletion: onCompletion,
            onCancel: onCancel
        )
    }

    /// Factory for IPA installer
    static func ipaPicker(onCompletion: @escaping (URL) -> Void, onCancel: (() -> Void)? = nil) -> DocumentPickerView {
        DocumentPickerView(mode: .files([UTType(filenameExtension: "ipa")!]), allowsMultipleSelection: false) { urls in
            if let url = urls.first {
                onCompletion(url)
            }
        } onCancel: {
            onCancel?()
        }
    }
}

// MARK: - View Modifier for Easy Presentation

struct DocumentPickerPresenter: ViewModifier {
    @Binding var isPresented: Bool
    let picker: DocumentPickerView

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            picker
        }
    }
}

extension View {
    func documentPicker(isPresented: Binding<Bool>, picker: DocumentPickerView) -> some View {
        modifier(DocumentPickerPresenter(isPresented: isPresented, picker: picker))
    }
}