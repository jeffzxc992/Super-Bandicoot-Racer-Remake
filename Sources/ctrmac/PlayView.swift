import SwiftUI
import Foundation

struct PlayView: View {
    @Binding var settings: Settings
    @ObservedObject var launcher: GameLauncher

    @State private var logoImage: NSImage? = nil
    @State private var breathe = false

    var body: some View {
        VStack(spacing: 16) {
            // Logo (mitad superior, sin empujar el resto)
            if let img = logoImage {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 120)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .scaleEffect(breathe ? 1.04 : 1.0)
                    .shadow(color: .orange.opacity(breathe ? 0.7 : 0.25), radius: breathe ? 32 : 12)
                    .shadow(color: .blue.opacity(breathe ? 0.5 : 0.15), radius: breathe ? 24 : 8)
                    .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: breathe)
                    .padding(.top, 4)
            }

            // Título del juego (contenedor con altura suficiente, sin recorte)
            if !settings.gameDir.isEmpty {
                HStack(spacing: 10) {
                    if let icon = gameIcon {
                        Image(nsImage: icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 36, height: 36)
                            .clipShape(.rect(cornerRadius: 6))
                    } else {
                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(.orange)
                            .frame(width: 36, height: 36)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(gameTitle)
                            .font(.headline)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(settings.gameDir)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()
                }
                .padding(10)
                .frame(minHeight: 52)
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 0))
                .overlay(Rectangle().stroke(Color.white.opacity(0.08), lineWidth: 0.5))
            }

            // Botón principal
            Button {
                if launcher.isRunning { launcher.stop() } else { launcher.launch(settings: settings) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: launcher.isRunning ? "stop.fill" : "play.fill")
                        .font(.title2)
                    Text(launcher.isRunning ? "Detener" : "Jugar")
                        .font(.title2.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
            .buttonStyle(GlassProminentButtonStyle())
            .tint(.orange)
            .disabled(settings.gameDir.isEmpty || !FileManager.default.fileExists(atPath: settings.gameDir + "/eboot.bin"))
            .keyboardShortcut(.return, modifiers: .command)

            // Estado
            HStack(spacing: 8) {
                if launcher.status == .starting {
                    ProgressView()
                        .controlSize(.small)
                }
                Text(statusText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if launcher.isRunning && launcher.elapsedSeconds > 0 {
                Text(formatElapsed(launcher.elapsedSeconds))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            // Error (espacio reservado para evitar saltos)
            Group {
                if let err = launcher.lastError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                } else {
                    Text(" ")
                        .font(.caption)
                }
            }
            .frame(minHeight: 28)

            Spacer(minLength: 0)
        }
        .padding(20)
        .navigationTitle("Super Bandicoot Racer Remake")
        .onAppear {
            loadLogo()
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }

    private var statusText: String {
        switch launcher.status {
        case .idle: return "Listo para jugar"
        case .starting: return "Iniciando el juego…"
        case .running: return "El juego está en ejecución"
        }
    }

    private func formatElapsed(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let sec = seconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
        return String(format: "%02d:%02d", m, sec)
    }

    private var gameIcon: NSImage? {
        guard !settings.gameDir.isEmpty else { return nil }
        let url = URL(fileURLWithPath: settings.gameDir).appendingPathComponent("sce_sys/icon0.png")
        return NSImage(contentsOf: url)
    }

    private var gameTitle: String {
        if settings.gameDir.isEmpty { return "Sin juego seleccionado" }
        let name = URL(fileURLWithPath: settings.gameDir).lastPathComponent
        return name.isEmpty ? "Juego" : name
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

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

#Preview {
    PlayView(settings: .constant(Settings()), launcher: GameLauncher())
}
