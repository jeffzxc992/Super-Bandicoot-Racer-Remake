import Foundation

/// Ajustes de la partida tal como los entiende el runtime del port (variables BB_*).
/// Interfaz: se persiste en JSON y se traduce al entorno del proceso del juego al lanzar.
struct Settings: Codable, Equatable {
    // MARK: Rutas

    var gameDir: String = ""
    var gameExe: String = ""
    var userDir: String = ""

    // MARK: Idioma

    var language: String = "1"
    var menuLanguage: String = "en"

    // MARK: Presentación / render

    var fullscreen: Bool = false
    var presentMode: String = "Fifo"
    var upscaler: String = "fsr3"  // BB_UPSCALER: off, fsr1, fsr3, fsr4, fsr411, taa
    var display: String = ""
    var outputResolution: String = "1280x720"
    var aspectRatio: String = "16x9"
    var gamepad: String = ""
    var neo: Bool = false

    // MARK: Estado de la app

    var onboardingDone: Bool = false

    // MARK: Diagnóstico y extras

    var clearShaderCache: Bool = false
    var frameStats: Bool = false
    var saveLog: Bool = false
    var mangohud: Bool = false
    var vkValidation: Bool = false

    // MARK: GPU (Mac)

    var gpuPreference: String = "" // "", "integrated" o "discrete"
    var macDriver: String = "kossmickrisp" // "auto", "kossmickrisp" o "moltenvk"
    var mvkForceRetain: Bool = true
}
