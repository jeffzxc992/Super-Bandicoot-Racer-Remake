import SwiftUI
import AppKit

struct IntroView: View {
    let onFinished: () -> Void

    @State private var appeared = false
    @State private var dismissed = false
    @State private var image: NSImage? = nil

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let img = image {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .opacity(appeared && !dismissed ? 1 : 0)
                    .blur(radius: appeared && !dismissed ? 0 : 12)
                    .animation(.easeOut(duration: 1.0), value: appeared)
                    .animation(.easeIn(duration: 0.7), value: dismissed)
            } else {
                VStack(spacing: 16) {
                    Text("Super Bandicoot Racer Remake")
                        .font(.largeTitle.bold())
                        .foregroundColor(.white)
                }
                .opacity(appeared && !dismissed ? 1 : 0)
                .animation(.easeOut(duration: 1.0), value: appeared)
            }

        }
        .saturation(1.1)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeIn(duration: 0.4)) { dismissed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { onFinished() }
        }
        .onAppear {
            loadImage()
            withAnimation(.easeOut(duration: 1.0)) { appeared = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
                withAnimation(.easeIn(duration: 0.7)) { dismissed = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    onFinished()
                }
            }
        }
    }

    private func loadImage() {
        // Try multiple sources: resource bundle, main bundle, file system.
        let candidates: [URL?] = [
            Bundle.module.url(forResource: "intro", withExtension: "jpg"),
            Bundle.module.url(forResource: "intro", withExtension: "jpeg"),
            Bundle.main.url(forResource: "intro", withExtension: "jpg"),
            Bundle.main.url(forResource: "intro", withExtension: "jpeg"),
        ]
        for url in candidates {
            if let u = url, let img = NSImage(contentsOf: u) {
                image = img
                resizeWindow(to: NSSize(width: 933, height: 700))
                return
            }
        }
        // Last resort: search next to the executable
        if let exe = Bundle.main.executableURL {
            let dir = exe.deletingLastPathComponent()
            for name in ["intro.jpg", "intro.jpeg"] {
                let url = dir.appendingPathComponent(name)
                if let img = NSImage(contentsOf: url) { image = img; resizeWindow(to: NSSize(width: 933, height: 700)); return }
            }
            // resource bundle next to executable
            let bundle = dir.appendingPathComponent("ctrmac_ctrmac.bundle/Contents/Resources/intro.jpg")
            if let img = NSImage(contentsOf: bundle) { image = img; resizeWindow(to: NSSize(width: 933, height: 700)); return }
        }
    }

    private func resizeWindow(to size: NSSize) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let window = NSApp.windows.first {
                window.setContentSize(size)
                window.center()
            }
        }
    }
}

#Preview {
    IntroView { }
}
