import SwiftUI

// TODO: replace with quokka mascot artwork
// All MascotState branches use SF Symbol placeholders.
// Swap Image(systemName:) for Image("quokka-\(state)") once illustrated assets are ready.
// MascotView is the single touch point — one file to change, not scattered calls.

enum MascotState: Equatable {
    case idle, happy, celebrating, sleepy, excited
}

struct MascotView: View {
    let state: MascotState
    var size: CGFloat = 80

    // Tracks bounce triggers — only increments on entry to .happy/.excited
    @State private var bounceID = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if state == .celebrating && !reduceMotion {
                ConfettiView()
            }
            mascotImage
        }
        .onChange(of: state) { _, new in
            if (new == .happy || new == .excited) && !reduceMotion { bounceID += 1 }
        }
    }

    // TODO: replace Image(systemName:) with illustrated asset
    private var mascotImage: some View {
        Image(systemName: "hare.fill")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(tint)
            .saturation(state == .sleepy ? 0.0 : 1.0)
            .opacity(state == .sleepy ? 0.45 : 1.0)
            .scaleEffect(state == .excited ? 1.2 : 1.0)
            .shadow(color: state == .excited ? tint.opacity(0.5) : .clear, radius: 14)
            .symbolEffect(.bounce, value: bounceID)
            .animation(.quokkaSpring, value: state)
    }

    private var tint: Color {
        switch state {
        case .idle:        Color("QuokkabularyPrimary")
        case .happy:       .green
        case .celebrating: .yellow
        case .sleepy:      .secondary
        case .excited:     Color("QuokkabularyPrimary")
        }
    }
}

// Particles expand outward and fade in ~0.7 s — no third-party library.
private struct ConfettiView: View {
    @State private var animating = false
    private let count = 12
    private let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple,
                                   Color("QuokkabularyPrimary")]

    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                let angle = Double(i) / Double(count) * 2 * .pi
                Circle()
                    .fill(colors[i % colors.count])
                    .frame(width: 8, height: 8)
                    .offset(
                        x: animating ? cos(angle) * 65 : 0,
                        y: animating ? sin(angle) * 65 : 0
                    )
                    .opacity(animating ? 0 : 1)
                    .scaleEffect(animating ? 0.4 : 1)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { animating = true }
        }
    }
}
