import SwiftUI
import UserNotifications

struct NotificationPermissionView: View {
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: "bell.badge.fill")
                .font(.system(size: 88))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)
                .padding(.bottom, 40)

            Text("Stay on track")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 16)

            Text("Quokkabulary uses notifications to send you a new word each hour. We'll only notify you during the hours you choose — no surprise pings.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            VStack(spacing: 12) {
                Button("Enable Notifications") {
                    Task {
                        _ = try? await UNUserNotificationCenter.current()
                            .requestAuthorization(options: [.alert, .sound, .badge])
                        await MainActor.run { onNext() }
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                // Respects a decline — does not re-prompt on subsequent launches
                Button("Maybe Later", action: onNext)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .controlSize(.large)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
    }
}

#Preview {
    NotificationPermissionView(onNext: {})
}
