import SwiftUI
import AppKit

struct LanguageView: View {
    @Binding var settings: Settings
    let onContinue: () -> Void

    @State private var logoImage: NSImage? = nil
    @State private var breathe = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                // Logo centrado en la mitad superior, escalado proporcionalmente
                if let img = logoImage {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: geo.size.width * 0.82,
                               maxHeight: geo.size.height * 0.42)
                        .padding(.top, 12)
                        .scaleEffect(breathe ? 1.04 : 1.0)
                        .shadow(color: .orange.opacity(breathe ? 0.7 : 0.25), radius: breathe ? 32 : 12)
                        .shadow(color: .blue.opacity(breathe ? 0.5 : 0.15), radius: breathe ? 24 : 8)
                        .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: breathe)
                } else {
                    // Fallback
                    Image(systemName: "flag.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                        .padding(.top, 24)
                }

                // Contenido (no se empuja hacia abajo)
                VStack(spacing: 20) {
                    Spacer(minLength: geo.size.height * 0.44)
                    Text("Idioma / Language")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)

                    VStack(spacing: 12) {
                        langButton("English", tag: "1")
                        langButton("Español", tag: "20")
                    }

                    Text("Seleccionado: \(settings.language == "20" ? "Español" : "English")")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Button("Continuar") {
                        if settings.language.isEmpty { settings.language = "1" }
                        if settings.menuLanguage.isEmpty { settings.menuLanguage = "en" }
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

    private func langButton(_ title: String, tag: String) -> some View {
        Button {
            settings.language = tag
        } label: {
            HStack {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                if settings.language == tag {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.orange)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(settings.language == tag ? Color.orange.opacity(0.25) : Color(white: 0.12))
            .overlay(
                Rectangle()
                    .stroke(settings.language == tag ? Color.orange : Color(white: 0.3), lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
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
    LanguageView(settings: .constant(Settings())) { }
}
