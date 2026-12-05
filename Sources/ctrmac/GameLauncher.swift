import Foundation
import AppKit

@MainActor
final class GameLauncher: ObservableObject {

    enum Status {
        case idle
        case starting
        case running
    }

    @Published var status: Status = .idle
    @Published var lastError: String?
    @Published var elapsedSeconds: Int = 0

    private var process: Process?

    var isRunning: Bool { status == .running }

    // MARK: - Resolución del ejecutable

    static func resolveGameExe(gameDir: String, gameExe: String = "") -> URL? {
        let envInfo = ProcessInfo.processInfo.environment
        if let fromEnv = envInfo["BB_GAME_EXE"], !fromEnv.isEmpty,
           FileManager.default.fileExists(atPath: fromEnv) {
            return URL(fileURLWithPath: fromEnv)
        }
        // Manual override from settings
        if !gameExe.isEmpty && FileManager.default.fileExists(atPath: gameExe) {
            return URL(fileURLWithPath: gameExe)
        }
        // Common locations of the port (installed app and checkouts)
        var candidates: [String] = []
        // Bundled port (self-contained app): Resources/port/bin/CTR-Online and Resources/bin/CTR-Online
        for b in [Bundle.module, Bundle.main] {
            if let res = b.resourceURL {
                candidates.append(res.appendingPathComponent("port/bin/CTR-Online").path)
                candidates.append(res.appendingPathComponent("port/bin/sacredfire").path)
                candidates.append(res.appendingPathComponent("bin/CTR-Online").path)
                candidates.append(res.appendingPathComponent("bin/sacredfire").path)
            }
        }
        if let res = Bundle.main.resourceURL {
            candidates.append(res.appendingPathComponent("port/bin/CTR-Online").path)
            candidates.append(res.appendingPathComponent("port/out/gpu-mac/sacredfire").path)
        }
        candidates += [
            "/Applications/CTR-Online on Mac.app/Contents/Resources/port/bin/CTR-Online",
            "/Applications/CTR-Online on Mac.app/Contents/Resources/port/out/gpu-mac/sacredfire",
            "/Users/jeffchord/ctr-on-mac/port/bin/CTR-Online",
            "/Users/jeffchord/ctr-on-mac/port/out/gpu-mac/sacredfire",
            (gameDir.isEmpty ? "" : gameDir + "/") + "bin/CTR-Online",
            (gameDir.isEmpty ? "" : gameDir + "/") + "out/gpu-mac/sacredfire",
        ]
        // Also search relative to a port checkout found via gameDir's parent
        if !gameDir.isEmpty {
            let parent = URL(fileURLWithPath: gameDir).deletingLastPathComponent()
            candidates.append(parent.appendingPathComponent("port/bin/CTR-Online").path)
            candidates.append(parent.appendingPathComponent("ctr-on-mac/port/bin/CTR-Online").path)
        }
        candidates.removeAll { $0.isEmpty }
        for c in candidates {
            let url = URL(fileURLWithPath: c)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        // Auto-search: find any CTR-Online binary in common roots
        for root in ["/Applications", "/Users/jeffchord", "/opt"] {
            if let found = Self.findBinary(named: "CTR-Online", under: root) { return found }
            if let found = Self.findBinary(named: "sacredfire", under: root) { return found }
        }
        return nil
    }

    private static func findBinary(named: String, under root: String, depth: Int = 4) -> URL? {
        guard depth > 0 else { return nil }
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: root) else { return nil }
        for entry in entries {
            let path = (root as NSString).appendingPathComponent(entry)
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDir) {
                if !isDir.boolValue {
                    if entry == named { return URL(fileURLWithPath: path) }
                } else if depth > 1 {
                    if let found = findBinary(named: named, under: path, depth: depth - 1) { return found }
                }
            }
        }
        return nil
    }

    // MARK: - Driver Vulkan (KosmicKrisp / MoltenVK)

    static func findICD(named: String) -> String? {
        let candidates = [
            (Bundle.module.resourceURL?.appendingPathComponent("port/bin/" + named).path) ?? "",
            (Bundle.module.resourceURL?.appendingPathComponent("bin/" + named).path) ?? "",
            (Bundle.main.resourceURL?.appendingPathComponent("port/bin/" + named).path) ?? "",
            (Bundle.main.resourceURL?.appendingPathComponent("bin/" + named).path) ?? "",
            "/Applications/CTR-Online on Mac.app/Contents/Resources/port/bin/" + named,
            "/Applications/CTR-Online on Mac.app/Contents/Resources/bin/" + named,
        ]
        for c in candidates {
            if !c.isEmpty && FileManager.default.fileExists(atPath: c) { return c }
        }
        return nil
    }

    static func resolveDriver(exeURL: URL, choice: String = "auto") -> String {
        let binDir = exeURL.deletingLastPathComponent()
        let kosmickrispLocal = binDir.appendingPathComponent("kosmickrisp_mesa_icd.json").path
        let moltenvkLocal = binDir.appendingPathComponent("MoltenVK_icd.json").path
        let kosmickrisp = Self.findICD(named: "kosmickrisp_mesa_icd.json") ?? (FileManager.default.fileExists(atPath: kosmickrispLocal) ? kosmickrispLocal : "")
        let moltenvk = Self.findICD(named: "MoltenVK_icd.json") ?? (FileManager.default.fileExists(atPath: moltenvkLocal) ? moltenvkLocal : moltenvkLocal)
        if choice == "kosmickrisp" {
            return kosmickrisp.isEmpty ? moltenvk : kosmickrisp
        }
        if choice == "moltenvk" { return moltenvk }
        let macMajor = Int(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
        if macMajor >= 26 && !kosmickrisp.isEmpty { return kosmickrisp }
        return moltenvk
    }

    static func driverIsKosmic(exeURL: URL) -> Bool {
        let macMajor = Int(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
        return macMajor >= 26 && Self.findICD(named: "kosmickrisp_mesa_icd.json") != nil
    }

    // MARK: - Lanzar / parar

    func launch(settings: Settings) {
        guard status == .idle || status == .starting else { return }
        status = .starting
        lastError = nil

        let gamePath = settings.gameDir.trimmingCharacters(in: .whitespaces)
        if gamePath.isEmpty || !FileManager.default.fileExists(atPath: gamePath + "/eboot.bin") {
            status = .idle
            lastError = "Elige una carpeta de juego valida (debe contener eboot.bin)."
            return
        }

        guard let exeURL = Self.resolveGameExe(gameDir: settings.gameDir, gameExe: settings.gameExe) else {
            status = .idle
            lastError = "No se encontró el ejecutable del juego (CTR-Online). Configúralo en Ajustes → Ejecutable."
            return
        }

        // Datos internos del port (bundled): parches y receta de shaders.
        var dataRoot: URL? = nil
        for b in [Bundle.module, Bundle.main] {
            if let res = b.resourceURL, FileManager.default.fileExists(atPath: res.appendingPathComponent("patches").path) {
                dataRoot = res
                break
            }
        }
        if dataRoot == nil, let exe = Bundle.main.executableURL {
            let dir = exe.deletingLastPathComponent()
            let bundle = dir.appendingPathComponent("ctrmac_ctrmac.bundle/Contents/Resources")
            if FileManager.default.fileExists(atPath: bundle.appendingPathComponent("patches").path) {
                dataRoot = bundle
            }
        }

        // Directorio escribible para out/, user/, bbport.ini.
        let writableData: URL
        if !settings.userDir.isEmpty {
            writableData = URL(fileURLWithPath: settings.userDir)
        } else {
            writableData = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/ctrmac")
        }
        try? FileManager.default.createDirectory(at: writableData, withIntermediateDirectories: true)

        var env = ProcessInfo.processInfo.environment
        env["BB_PREBUILT"] = "1"
        env["BB_PROBE"] = exeURL.path
        env["BB_WINDOW_ICON"] = exeURL.deletingLastPathComponent().appendingPathComponent("icon.png").path
        env["ROSETTA_ADVERTISE_AVX"] = "1"
        env["BB_GUEST_GPU_MEMORY"] = "0"
        env["BB_FRAMES_AHEAD"] = "1"
        env["BB_VK_RECORD_THREADS"] = "2"
        env["BB_TIMEOUT"] = "0"
        env["BB_LZMA_CACHE_MB"] = "512"
        env["BB_NEO"] = "0"
        env["BB_GC_BUDGET_MB"] = "256"
        env["BB_DMEM_MB"] = "2048"

        // Siempre fijar el ICD de Vulkan (KosmicKrisp si está disponible, si no MoltenVK).
        let effectiveDriver = (settings.macDriver == "auto") ? "kosmickrisp" : settings.macDriver
        let icd = Self.resolveDriver(exeURL: exeURL, choice: effectiveDriver)
        if FileManager.default.fileExists(atPath: icd) {
            env["VK_ICD_FILENAMES"] = icd
            env["VK_DRIVER_FILES"] = icd
            fputs("CustomApp: exeURL=\(exeURL.path)\n", stderr)
            fputs("CustomApp: VK_ICD_FILENAMES=\(icd)\n", stderr)
        } else {
            fputs("CustomApp: ICD not found at \(icd)\n", stderr)
        }
        // Asegurar que el loader encuentre libvulkan.1.dylib.
        let binDir = exeURL.deletingLastPathComponent().path
        let existingLd = env["DYLD_LIBRARY_PATH"] ?? ""
        env["DYLD_LIBRARY_PATH"] = binDir + (existingLd.isEmpty ? "" : ":" + existingLd)
        env["VK_DRIVER_FILES"] = icd

        env["BB_GAME_DIR"] = settings.gameDir
        if !settings.userDir.isEmpty { env["BB_USER_DIR"] = settings.userDir }
        env["BB_DATA_DIR"] = writableData.path

        // Runtime auto-contenido: usar el python3 y bash empaquetados en el bundle
        // (Resources/bin), para que el .app funcione sin Python/Homebrew instalados.
        let resourcesDir = exeURL
            .deletingLastPathComponent()             // .../Contents/MacOS
            .deletingLastPathComponent()             // .../Contents
            .appendingPathComponent("Resources")
        let bundledPython = resourcesDir.appendingPathComponent("bin/python3").path
        let bundledBash = resourcesDir.appendingPathComponent("bin/bash").path
        if FileManager.default.fileExists(atPath: bundledPython) {
            env["PYTHON"] = bundledPython
        }
        if FileManager.default.fileExists(atPath: bundledBash) {
            env["BB_BASH"] = bundledBash
        } else {
            env["BB_BASH"] = FileManager.default.fileExists(atPath: "/opt/homebrew/bin/bash")
                ? "/opt/homebrew/bin/bash" : "/bin/bash"
        }
        // Asegurar que python3 del bundle tenga prioridad en el PATH.
        env["PATH"] = resourcesDir.appendingPathComponent("bin").path + ":/opt/homebrew/bin:" + (env["PATH"] ?? "")
        if let root = dataRoot {
            env["BB_PATCHES_DIR"] = root.appendingPathComponent("patches").path
            let recipe = root.appendingPathComponent("shaders/recipe.zip").path
            if FileManager.default.fileExists(atPath: recipe) {
                env["BB_SHADER_RECIPE"] = recipe
            }
        }
        env["BB_LANGUAGE"] = settings.language
        env["BB_MENU_LANGUAGE"] = settings.menuLanguage
        env["BB_FULLSCREEN"] = settings.fullscreen ? "1" : "0"
        env["BB_PRESENT_MODE"] = settings.presentMode
        if !settings.upscaler.isEmpty { env["BB_UPSCALER"] = settings.upscaler }
        if !settings.display.isEmpty { env["BB_DISPLAY"] = settings.display }
        if !settings.gamepad.isEmpty { env["BB_GAMEPAD"] = settings.gamepad }
        env["BB_NEO"] = settings.neo ? "1" : "0"
        if settings.clearShaderCache { env["BB_CLEAR_SHADER_CACHE"] = "1" }
        if settings.frameStats { env["BB_FRAME_STATS"] = "1" }
        if settings.saveLog { env["BB_SAVE_LOG"] = "1" }
        if settings.mangohud { env["MANGOHUD"] = "1" }
        if settings.vkValidation { env["BB_VK_VALIDATION"] = "1" }

        if !settings.gpuPreference.isEmpty, settings.gpuPreference != "auto" {
            env["BB_GPU_PREFERENCE"] = settings.gpuPreference
        }

        let iniPath = self.iniPath(settings: settings)
        env["BB_CONFIG"] = iniPath
        self.writeIni(settings: settings, path: iniPath)

        // Buscar run.sh del port (instalado o checkout).
        var runScript: URL? = nil
        let runCandidates = [
            (Bundle.module.resourceURL?.appendingPathComponent("port/run.sh").path) ?? "",
            (Bundle.main.resourceURL?.appendingPathComponent("port/run.sh").path) ?? "",
            "/Applications/CTR-Online on Mac.app/Contents/Resources/port/run.sh",
            "/Users/jeffchord/ctr-on-mac/run.sh",
            "/Users/jeffchord/crash online. racing/ctr-on-mac/run.sh",
        ]
        for c in runCandidates {
            if FileManager.default.fileExists(atPath: c) { runScript = URL(fileURLWithPath: c); break }
        }
        // Auto-search run.sh
        if runScript == nil {
            for root in ["/Applications", "/Users/jeffchord"] {
                if let found = Self.findFile(named: "run.sh", under: root, depth: 6) {
                    runScript = found
                    break
                }
            }
        }
        if runScript == nil {
            status = .idle
            lastError = "No se encontró run.sh del port. Instala CTR-Online on Mac.app o indica la ruta."
            return
        }

        let proc = Process()
        // bash: prefer the port's bundled bash (bash 5), then homebrew, then system.
        var bashPath = "/bin/bash"
        let bashCandidates = [
            (Bundle.module.resourceURL?.appendingPathComponent("bin/bash").path) ?? "",
            (Bundle.main.resourceURL?.appendingPathComponent("bin/bash").path) ?? "",
            "/Applications/CTR-Online on Mac.app/Contents/Resources/bin/bash",
            "/opt/homebrew/bin/bash",
            "/bin/bash",
        ]
        for c in bashCandidates {
            if !c.isEmpty && FileManager.default.fileExists(atPath: c) { bashPath = c; break }
        }
        // python3: prefer the port's bundled python
        var pythonPath = ""
        let pythonCandidates = [
            (Bundle.module.resourceURL?.appendingPathComponent("bin/python3").path) ?? "",
            (Bundle.main.resourceURL?.appendingPathComponent("bin/python3").path) ?? "",
            "/Applications/CTR-Online on Mac.app/Contents/Resources/port/bin/python3",
            "/opt/homebrew/bin/python3",
        ]
        for c in pythonCandidates {
            if !c.isEmpty && FileManager.default.fileExists(atPath: c) { pythonPath = c; break }
        }
        if !pythonPath.isEmpty { env["PYTHON"] = pythonPath }
        if let script = runScript {
            proc.executableURL = URL(fileURLWithPath: bashPath)
            proc.arguments = [script.path]
        } else {
            // Fallback: run the binary directly (BB_PREBUILT).
            proc.executableURL = exeURL
            if !settings.gameDir.isEmpty { proc.arguments = [settings.gameDir] }
        }
        proc.environment = env
        proc.currentDirectoryURL = runScript?.deletingLastPathComponent()
        // Capturar salida en un log para depuración (en vez de /dev/null).
        let logURL = writableData.appendingPathComponent("last_run.log")
        try? "".write(to: logURL, atomically: true, encoding: .utf8)
        if let logHandle = try? FileHandle(forWritingTo: logURL) {
            proc.standardInput = nil
            proc.standardOutput = logHandle
            proc.standardError = logHandle
        }
        self.process = proc
        do {
            try proc.run()
            status = .running
            elapsedSeconds = 0
            let watched = proc
            Task { @MainActor in
                while watched.isRunning {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    if watched.isRunning { self.elapsedSeconds += 1 }
                }
                if self.process === watched {
                    self.process = nil
                    self.elapsedSeconds = 0
                    let code = watched.terminationStatus
                    if code != 0 {
                        let logURL = writableData.appendingPathComponent("last_run.log")
                        var tail = ""
                        if let content = try? String(contentsOf: logURL, encoding: .utf8) {
                            let lines = content.split(separator: "\n")
                            tail = lines.suffix(15).joined(separator: "\n")
                        }
                        self.lastError = "El juego se cerró (código \(code)).\n\(tail)"
                        // Abrir el log automáticamente para ver el error.
                        if FileManager.default.fileExists(atPath: logURL.path) {
                            NSWorkspace.shared.open(logURL)
                        }
                    }
                    self.status = .idle
                }
            }
        } catch {
            self.process = nil
            status = .idle
            lastError = "No se pudo iniciar el juego: \(error.localizedDescription)"
        }
    }

    func stop() {
        guard let proc = process else { return }
        process = nil
        if proc.isRunning {
            proc.terminate() // SIGTERM al proceso del juego
        }
        elapsedSeconds = 0
        status = .idle
    }

    // MARK: - bbport.ini (resolucion / aspecto / online)

    private func iniPath(settings: Settings) -> String {
        let base: URL
        if settings.userDir.isEmpty {
            base = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library", isDirectory: true)
                .appendingPathComponent("Application Support", isDirectory: true)
                .appendingPathComponent("ctrmac", isDirectory: true)
        } else {
            base = URL(fileURLWithPath: settings.userDir)
        }
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("bbport.ini").path
    }

    private func writeIni(settings: Settings, path: String) {
        var existing: [String: String] = [:]
        if let content = try? String(contentsOfFile: path, encoding: .utf8) {
            for line in content.split(separator: "\n") {
                let parts = line.split(separator: "=", maxSplits: 1)
                if parts.count == 2 {
                    existing[String(parts[0])] = String(parts[1])
                }
            }
        }
        existing["aspect_ratio"] = settings.aspectRatio
        existing["aspect_output"] = settings.outputResolution
        existing["output_res"] = settings.outputResolution
        existing["render_res"] = "480"
        existing["fps_limit"] = "30"
        existing["msaa"] = "0"
        existing["temporal"] = "fsr1"
        existing["graphics_tab"] = "1"
        existing["fullscreen"] = "1"
        existing["patch_60fps"] = "0"
        existing["patch_no_motion_blur"] = "1"
        existing["patch_pro_1080p"] = "0"
        existing["patch_unlock_all"] = "1"
        existing["effect_motion_blur"] = "0"
        existing["effect_chromatic_aberration"] = "0"
        existing["effect_dof"] = "0"
        existing["effect_ssao"] = "0"
        existing["effect_game_aa"] = "0"
        existing["effect_dynamic_shadows"] = "0"
        existing["effect_ssr"] = "0"
        existing["effect_chromatic_aberration"] = "0"
        existing["effect_dof"] = "0"
        existing["effect_motion_blur"] = "0"
        existing["effect_ssao"] = "0"
        existing["effect_game_aa"] = "0"
        existing["effect_dynamic_shadows"] = "0"
        existing["effect_ssr"] = "0"
        if !settings.display.isEmpty {
            existing["display"] = settings.display
        }
        let lines = existing.map { "\($0.key)=\($0.value)" }
        try? lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
    }

    private static func findFile(named: String, under root: String, depth: Int) -> URL? {
        guard depth > 0 else { return nil }
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: root) else { return nil }
        for entry in entries {
            let path = (root as NSString).appendingPathComponent(entry)
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDir) {
                if !isDir.boolValue && entry == named {
                    return URL(fileURLWithPath: path)
                } else if isDir.boolValue && depth > 1 {
                    if let found = findFile(named: named, under: path, depth: depth - 1) { return found }
                }
            }
        }
        return nil
    }
}
