import SwiftUI
import Observation

@Observable
final class MascotManager {
    static let shared = MascotManager()
    private init() {}

    private(set) var state: MascotState = .idle
    private var resetTask: Task<Void, Never>? = nil

    func setState(_ newState: MascotState, duration: Double = 1.2) {
        resetTask?.cancel()
        withAnimation(.quokkaSpring) {
            state = newState
        }
        resetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            withAnimation(.quokkaQuick) { self.state = .idle }
        }
    }
}
