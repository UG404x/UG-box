#if os(iOS)
    import Foundation
    import Libbox
    import Library
    import Perception
    import SwiftUI
    import UniformTypeIdentifiers
    #if canImport(UIKit)
        import UIKit
    #endif

    /// UG Box import sheet — Link/URL, QR Code, From File, Clipboard.
    @MainActor
    public struct UGImportSheet: View {
        @EnvironmentModel private var environments: ExtensionEnvironments
        @Environment(\.dismiss) private var dismiss
        @State private var alert: AlertState?
        @State private var importRequest: NewProfileView.ImportRequest?
        @State private var localImportRequest: NewProfileView.LocalImportRequest?
        @State private var showURLInput = false
        @State private var urlText = ""
        @State private var showFileImporter = false
        @State private var showQRScanner = false

        private static var importContentTypes: [UTType] {
            ["bpf", "json"].flatMap { UTType.types(tag: $0, tagClass: .filenameExtension, conformingTo: nil) }
        }

        public init() {}

        public var body: some View {
            NavigationStackCompat {
                VStack(spacing: 0) {
                    Text("Import Profile")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(UGTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                        .padding(.bottom, 12)
                    VStack(spacing: 12) {
                        importRow(icon: "link", title: "Link / URL", subtitle: "Paste a subscription link") {
                            showURLInput = true
                        }
                        importRow(icon: "qrcode.viewfinder", title: "QR Code", subtitle: "Scan a profile QR code") {
                            showQRScanner = true
                        }
                        importRow(icon: "doc.badge.plus", title: "From File", subtitle: "Import a .bpf or .json file") {
                            showFileImporter = true
                        }
                        importRow(icon: "doc.on.clipboard", title: "Clipboard", subtitle: "Import from copied text") {
                            importFromClipboard()
                        }
                    }
                    .padding(.horizontal, 20)
                    Spacer()
                }
                .background(UGTheme.background)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                            .foregroundStyle(UGTheme.accent)
                    }
                }
                .alert($alert)
                .fileImporter(
                    isPresented: $showFileImporter,
                    allowedContentTypes: Self.importContentTypes,
                    allowsMultipleSelection: false
                ) { result in
                    handleFileImport(result)
                }
                .sheet(isPresented: $showQRScanner) {
                    QRScannerView { result in
                        handleQRScanResult(result)
                    }
                }
                .sheet(isPresented: $showURLInput) {
                    urlInputSheet
                }
                .sheet(item: $importRequest) { request in
                    NewProfileView(request, onSuccess: { profile in
                        await SharedPreferences.selectedProfileID.set(profile.mustID)
                        environments.profileUpdate.send()
                        dismiss()
                    })
                    .environmentModel(environments)
                }
                .sheet(item: $localImportRequest) { request in
                    NewProfileView(localImportRequest: request, onSuccess: { profile in
                        await SharedPreferences.selectedProfileID.set(profile.mustID)
                        environments.profileUpdate.send()
                        dismiss()
                    })
                    .environmentModel(environments)
                }
            }
        }

        private func importRow(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
            Button(action: action) {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(UGTheme.accent)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(UGTheme.text)
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(UGTheme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(UGTheme.muted)
                }
                .padding(16)
            }
            .buttonStyle(.plain)
            .ugCard()
        }

        private var urlInputSheet: some View {
            NavigationStackCompat {
                VStack(spacing: 16) {
                    Text("Import from Link")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(UGTheme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    TextField("https://...", text: $urlText)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(UGTheme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(UGTheme.border, lineWidth: 1))
                        .foregroundStyle(UGTheme.text)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Button("Import") {
                        importFromURL()
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(UGTheme.accent))
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(20)
                .background(UGTheme.background)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showURLInput = false }
                            .foregroundStyle(UGTheme.accent)
                    }
                }
            }
        }

        private func importFromURL() {
            let text = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: text), let scheme = url.scheme, scheme == "http" || scheme == "https" else {
                alert = AlertState(errorMessage: "Enter a valid http(s) link.")
                return
            }
            var error: NSError?
            if let remote = LibboxParseRemoteProfileImportLink(text, &error) {
                showURLInput = false
                importRequest = NewProfileView.ImportRequest(name: remote.name, url: remote.url)
                return
            }
            showURLInput = false
            importRequest = NewProfileView.ImportRequest(name: url.host ?? "Remote Profile", url: text)
        }

        private func importFromClipboard() {
            guard let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                alert = AlertState(errorMessage: "Clipboard is empty.")
                return
            }
            var error: NSError?
            if let remote = LibboxParseRemoteProfileImportLink(text, &error) {
                importRequest = NewProfileView.ImportRequest(name: remote.name, url: remote.url)
                return
            }
            if let url = URL(string: text), let scheme = url.scheme, scheme == "http" || scheme == "https" {
                importRequest = NewProfileView.ImportRequest(name: url.host ?? "Remote Profile", url: text)
                return
            }
            do {
                let content = try LibboxProfileContent.from(Data(text.utf8))
                alert = AlertState(
                    title: "Import Profile",
                    message: "Are you sure to import profile \(content.name)?",
                    primaryButton: .default("Import") {
                        Task {
                            do {
                                try await content.importProfile()
                                environments.profileUpdate.send()
                                dismiss()
                            } catch {
                                alert = AlertState(action: "import profile", error: error)
                            }
                        }
                    },
                    secondaryButton: .cancel()
                )
            } catch {
                alert = AlertState(errorMessage: "Clipboard has no valid profile link or config.")
            }
        }

        private func handleFileImport(_ result: Result<[URL], Error>) {
            Task { @MainActor in
                do {
                    let urls = try result.get()
                    guard let url = urls.first else { return }

                    if url.pathExtension.lowercased() == "json" {
                        let fileName = url.deletingPathExtension().lastPathComponent
                        localImportRequest = NewProfileView.LocalImportRequest(name: fileName, fileURL: url)
                        return
                    }

                    let data = try await BlockingIO.run {
                        try url.withRequiredSecurityScopedAccess(
                            or: NSError(domain: "UGImportSheet", code: 0, userInfo: [NSLocalizedDescriptionKey: "Missing access to selected file"])
                        ) {
                            try Data(contentsOf: url)
                        }
                    }
                    let content = try LibboxProfileContent.from(data)
                    alert = AlertState(
                        title: "Import Profile",
                        message: "Are you sure to import profile \(content.name)?",
                        primaryButton: .default("Import") {
                            Task {
                                do {
                                    try await content.importProfile()
                                    environments.profileUpdate.send()
                                    dismiss()
                                } catch {
                                    alert = AlertState(action: "import profile", error: error)
                                }
                            }
                        },
                        secondaryButton: .cancel()
                    )
                } catch {
                    alert = AlertState(action: "read imported profile file", error: error)
                }
            }
        }

        private func handleQRScanResult(_ result: QRScanResult) {
            showQRScanner = false
            switch result {
            case let .qrCode(string, _):
                handleQRCodeString(string)
            case let .qrsData(data):
                handleQRSData(data)
            }
        }

        private func handleQRCodeString(_ string: String) {
            var error: NSError?
            let remoteProfile = LibboxParseRemoteProfileImportLink(string, &error)
            if let error {
                alert = AlertState(action: "parse QR code profile link", error: error)
                return
            }
            guard let remoteProfile else {
                alert = AlertState(errorMessage: "The QR code does not contain a valid profile import link.")
                return
            }
            importRequest = NewProfileView.ImportRequest(name: remoteProfile.name, url: remoteProfile.url)
        }

        private func handleQRSData(_ data: Data) {
            do {
                let (actualData, _, _) = try BinaryMeta.readFileHeaderMeta(buffer: data)
                let content = try LibboxProfileContent.from(actualData)
                alert = AlertState(
                    title: "Import Profile",
                    message: "Are you sure to import profile \(content.name)?",
                    primaryButton: .default("Import") {
                        Task {
                            do {
                                try await BlockingIO.run {
                                    var error: NSError?
                                    LibboxCheckConfig(content.config, &error)
                                    if let error {
                                        throw error
                                    }
                                }
                                try await content.importProfile()
                                environments.profileUpdate.send()
                                dismiss()
                            } catch {
                                alert = AlertState(action: "import profile", error: error)
                            }
                        }
                    },
                    secondaryButton: .cancel()
                )
            } catch {
                alert = AlertState(action: "decode QRS profile data", error: error)
            }
        }
    }
#endif
