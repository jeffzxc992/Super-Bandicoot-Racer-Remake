import SwiftUI
import UniformTypeIdentifiers
import AppKit
import Foundation

struct GameSetupView: View {
    @Binding var settings: Settings
    let onContinue: () -> Void

    @State private var showGamePicker = false
    @State private var showSavePicker = false
    @State private var errorMessage: String? = nil
    @State private var logoImage: NSImage? = nil
    @State private var breathe = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                if let img = logoImage {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: geo.size.width * 0.7,
                               maxHeight: geo.size.height * 0.32)
                        .padding(.top, 12)
                        .scaleEffect(breathe ? 1.04 : 1.0)
                        .shadow(color: .orange.opacity(breathe ? 0.7 : 0.25), radius: breathe ? 32 : 12)
                        .shadow(color: .blue.opacity(breathe ? 0.5 : 0.15), radius: breathe ? 24 : 8)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: breathe)
                }

                VStack(spacing: 24) {
                    Spacer(minLength: geo.size.height * 0.34)
                    Text("Configura la partida")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    VStack(alignment: .leading, spacing: 18) {
                        folderRow(
                            title: "Carpeta del juego",
                            value: settings.gameDir,
                            placeholder: "Sin seleccionar",
                            onPick: { showGamePicker = true }
                        )
                        .fileImporter(isPresented: $showGamePicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                            if case .success(let urls) = result, let url = urls.first {
                                settings.gameDir = url.path
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            folderRow(
                                title: "Carpeta de guardados",
                                value: settings.userDir.isEmpty ? "Por defecto" : settings.userDir,
                                placeholder: "Por defecto",
                                onPick: { showSavePicker = true }
                            )
                            Button("Usar por defecto") {
                                settings.userDir = ""
                            }
                            .buttonStyle(.bordered)
                        }
                        .fileImporter(isPresented: $showSavePicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                            if case .success(let urls) = result, let url = urls.first {
                                settings.userDir = url.path
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassEffect(.regular, in: .rect(cornerRadius: 0))

                    if let err = errorMessage {
                        Text(err).font(.caption).foregroundColor(.red)
                    }

                    Button("Empezar a jugar") {
                        let path = settings.gameDir.trimmingCharacters(in: .whitespaces)
                        if path.isEmpty || !FileManager.default.fileExists(atPath: path + "/eboot.bin") {
                            errorMessage = "Elige una carpeta de juego valida (debe contener eboot.bin)."
                            return
                        }
                        errorMessage = nil
                        SettingsStore.save(settings)
                        onContinue()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.return, modifiers: .command)
                }
                .padding(28)
            }
        }
        .onAppear {
            loadLogo()
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }

    private func folderRow(title: String, value: String, placeholder: String, onPick: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            HStack(spacing: 8) {
                Text(value.isEmpty ? placeholder : value)
                    .font(.subheadline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color(white: 0.12))
                Button("Seleccionar...") {
                    onPick()
                }
                .buttonStyle(.bordered)
                if !value.isEmpty && FileManager.default.fileExists(atPath: value) {
                    Button("Abrir") {
                        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: value)
                    }
                    .buttonStyle(.bordered)
                }
                if !value.isEmpty {
                    Button("Copiar") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(value, forType: .string)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private func loadLogo() {
        let candidates: [URL?] = [
            Bundle.module.url(forResource: "logo", withExtension: "png"),
            Bundle.main.url(forResource: "logo", withExtension: "png"),
        ]
        for url in candidates {
            if let u = url, let img = NSImage(contentsOf: u) {
                logoImage = img
                return
            }
        }
        if let exe = Bundle.main.executableURL {
            let dir = exe.deletingLastPathComponent()
            let bundle = dir.appendingPathComponent("ctrmac_ctrmac.bundle/Contents/Resources/logo.png")
            if let img = NSImage(contentsOf: bundle) { logoImage = img }
        }
    }
}

#Preview {
    GameSetupView(settings: .constant(Settings())) { }
}
