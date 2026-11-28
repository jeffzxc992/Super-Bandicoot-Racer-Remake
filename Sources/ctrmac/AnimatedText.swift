import SwiftUI

/// Texto cuyas letras aparecen una a una con una animación rápida y con rebote (spring).
struct AnimatedText: View {
    let text: String
    var font: Font = .title2.weight(.bold)
    var color: Color = .white
    var staggerMs: UInt64 = 35

    @State private var revealed: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { i, char in
                Text(String(char))
                    .font(font)
                    .foregroundColor(color)
                    .opacity(i < revealed ? 1 : 0)
                    .scaleEffect(i < revealed ? 1.0 : 0.4)
                    .rotationEffect(.degrees(i < revealed ? 0 : -12))
                    .animation(.spring(response: 0.28, dampingFraction: 0.55), value: revealed)
            }
        }
        .onAppear { animate() }
        .onChange(of: text) { _, _ in
            revealed = 0
            animate()
        }
    }

    private func animate() {
        revealed = 0
        Task {
            for i in 0...text.count {
                try? await Task.sleep(nanoseconds: staggerMs * 1_000_000)
                await MainActor.run { revealed = i }
            }
        }
    }
}

#Preview {
    AnimatedText(text: "CTR-Online on Mac")
        .padding()
        .background(Color.black)
}
