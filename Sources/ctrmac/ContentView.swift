import SwiftUI

enum OnboardingStep: Equatable {
    case language
    case game
    case done
}

struct ContentView: View {
    @StateObject private var launcher = GameLauncher()
    @State private var settings = SettingsStore.load()
    @State private var step: OnboardingStep = .language
    @State private var tab: Int = 0
    @State private var showIntro = true

    var body: some View {
        Group {
            if showIntro {
                IntroView {
                    withAnimation(.easeInOut(duration: 0.5)) { showIntro = false }
                }
                .transition(.opacity)
            } else if step == .language {
                LanguageView(settings: $settings) {
                    withAnimation(.easeInOut(duration: 0.35)) { step = .game }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else if step == .game {
                GameSetupView(settings: $settings) {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        settings.onboardingDone = true
                        SettingsStore.save(settings)
                        step = .done
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                mainUI
            }
        }
        .animation(.easeInOut(duration: 0.5), value: showIntro)
        .saturation(1.1)
        .onAppear {
            if settings.onboardingDone { step = .done }
        }
    }

    // MARK: Menú principal (NavigationSplitView nativo)

    private var mainUI: some View {
        NavigationSplitView {
            List(selection: $tab) {
                Label("Jugar", systemImage: "play.fill")
                    .tag(0)
                Label("Ajustes", systemImage: "gearshape")
                    .tag(1)
            }
            .listStyle(.sidebar)
            .padding(.top, 40)
            .glassEffect(.regular, in: .rect(cornerRadius: 0))
            .navigationTitle("Super Bandicoot Racer Remake")
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 220)
        } detail: {
            Group {
                if tab == 0 {
                    PlayView(settings: $settings, launcher: launcher)
                } else {
                    SettingsView(settings: $settings, onRerunSetup: { step = .language })
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.background)

        }
    }

}

#Preview {
    ContentView()
}
