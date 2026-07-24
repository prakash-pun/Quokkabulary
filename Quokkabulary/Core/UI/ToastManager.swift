import SwiftUI

struct Toast {
    var message: String
    var icon: String
    var iconColor: Color

    static func learned(_ word: String) -> Toast {
        Toast(message: "Learned: \(word)", icon: "checkmark.circle.fill", iconColor: .accentColor)
    }
}

@Observable
final class ToastManager {
    static let shared = ToastManager()
    private init() {}

    private(set) var current: Toast? = nil
    private var dismissTask: Task<Void, Never>? = nil

    func show(
        _ message: String,
        icon: String = "checkmark.circle.fill",
        iconColor: Color = Color.accentColor
    ) {
        dismissTask?.cancel()
        withAnimation(.quokkaSpring) {
            current = Toast(message: message, icon: icon, iconColor: iconColor)
        }
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            withAnimation(.quokkaQuick) {
                self.current = nil
            }
        }
    }
}
