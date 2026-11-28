import SwiftUI
import UniformTypeIdentifiers
import AppKit
import Foundation

struct SettingsView: View {
    @Binding var settings: Settings
    var onRerunSetup: () -> Void = {}

    @State private var showGamePicker = false
    @State private var showSavePicker = false
    @State private var showExePicker = false
    @State private var verifyResult: String = ""
    @State private var showVerifyAlert = false

    var body: some View {
        Form {
            Section("Partida") {
                // Carpeta del juego
                HStack {
                    Text(settings.gameDir.isEmpty ? "Sin seleccionar" : settings.gameDir)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Seleccionar...") { showGamePicker = true }
                    if !settings.gameDir.isEmpty && FileManager.default.fileExists(atPath: settings.gameDir) {
                        Button("Abrir") {
                            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: settings.gameDir)
                        }
                    }
                    if !settings.gameDir.isEmpty {
                        Button("Copiar") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(settings.gameDir, forType: .string)
                        }
                    }
                }
                .fileImporter(isPresented: $showGamePicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        settings.gameDir = url.path
                    }
                }

                Button("Verificar juego") {
                    let path = settings.gameDir.trimmingCharacters(in: .whitespaces)
                    if path.isEmpty {
                        verifyResult = "No se ha seleccionado carpeta."
                    } else if !FileManager.default.fileExists(atPath: path + "/eboot.bin") {
                        verifyResult = "No se encontró eboot.bin en la carpeta."
                    } else {
                        let hasSce = FileManager.default.fileExists(atPath: path + "/sce_sys")
                        verifyResult = "Juego válido.\nCarpeta: \(path)\nsce_sys: \(hasSce ? "sí" : "no")"
                    }
                    showVerifyAlert = true
                }
                .alert("Verificación", isPresented: $showVerifyAlert) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(verifyResult)
                }

                // Ejecutable
                HStack {
                    Text(settings.gameExe.isEmpty ? "Ejecutable: automático" : settings.gameExe)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Seleccionar ejecutable...") { showExePicker = true }
                        .buttonStyle(.bordered)
                    if !settings.gameExe.isEmpty {
                        Button("Limpiar") { settings.gameExe = "" }
                            .buttonStyle(.bordered)
                    }
                }
                .fileImporter(isPresented: $showExePicker, allowedContentTypes: [.executable, .application], allowsMultipleSelection: false) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        settings.gameExe = url.path
                    }
                }

                // Carpeta de guardados
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(settings.userDir.isEmpty ? "Por defecto" : settings.userDir)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Seleccionar...") { showSavePicker = true }
                        if !settings.userDir.isEmpty && FileManager.default.fileExists(atPath: settings.userDir) {
                            Button("Abrir") {
                                NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: settings.userDir)
                            }
                        }
                        if !settings.userDir.isEmpty {
                            Button("Copiar") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(settings.userDir, forType: .string)
                            }
                        }
                    }
                    Button("Usar por defecto") { settings.userDir = "" }
                        .buttonStyle(.bordered)
                }
                .fileImporter(isPresented: $showSavePicker, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        settings.userDir = url.path
                    }
                }
            }

            Section("Configuración inicial") {
                Button("Repetir configuración inicial") {
                    settings.onboardingDone = false
                    SettingsStore.save(settings)
                    onRerunSetup()
                }
                .buttonStyle(.bordered)
                Button("Restablecer ajustes") {
                    settings = Settings()
                    SettingsStore.save(settings)
                }
                .buttonStyle(.bordered)
                Button("Abrir carpeta de datos") {
                    let base: URL
                    if settings.userDir.isEmpty {
                        base = FileManager.default.homeDirectoryForCurrentUser
                            .appendingPathComponent("Library/Application Support/ctrmac")
                    } else {
                        base = URL(fileURLWithPath: settings.userDir)
                    }
                    try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
                    NSWorkspace.shared.open(base)
                }
                .buttonStyle(.bordered)
                Button("Ver log del juego") {
                    let base: URL
                    if settings.userDir.isEmpty {
                        base = FileManager.default.homeDirectoryForCurrentUser
                            .appendingPathComponent("Library/Application Support/ctrmac")
                    } else {
                        base = URL(fileURLWithPath: settings.userDir)
                    }
                    let log = base.appendingPathComponent("last_run.log")
                    if FileManager.default.fileExists(atPath: log.path) {
                        NSWorkspace.shared.open(log)
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Ajustes")
        .onChange(of: settings) { _, newValue in
            SettingsStore.save(newValue)
        }
    }
}

#Preview {
    SettingsView(settings: .constant(Settings()))
}
