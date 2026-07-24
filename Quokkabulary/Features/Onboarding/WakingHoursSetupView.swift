import SwiftUI

struct WakingHoursSetupView: View {
    let onComplete: () -> Void

    @AppStorage("wakingStartHour") private var wakingStartHour = 8
    @AppStorage("wakingStartMinute") private var wakingStartMinute = 0
    @AppStorage("wakingEndHour") private var wakingEndHour = 22
    @AppStorage("wakingEndMinute") private var wakingEndMinute = 0

    @State private var startTime = Self.makeTime(hour: 8, minute: 0)
    @State private var endTime = Self.makeTime(hour: 22, minute: 0)

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: "clock.fill")
                .font(.system(size: 88))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)
                .padding(.bottom, 40)

            Text("When should we nudge you?")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 12)

            Text("Words arrive once an hour, only during your chosen window.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 40)

            VStack(spacing: 0) {
                HStack {
                    Label("Start", systemImage: "sunrise.fill")
                    Spacer()
                    DatePicker("Start time", selection: $startTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)

                Divider()
                    .padding(.leading, 56)

                HStack {
                    Label("End", systemImage: "moon.fill")
                    Spacer()
                    DatePicker("End time", selection: $endTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 24)

            Spacer()

            Button("Get Started") {
                saveWakingHours()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onComplete()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
    }

    private func saveWakingHours() {
        let cal = Calendar.current
        let startComps = cal.dateComponents([.hour, .minute], from: startTime)
        let endComps = cal.dateComponents([.hour, .minute], from: endTime)
        wakingStartHour = startComps.hour ?? 8
        wakingStartMinute = startComps.minute ?? 0
        wakingEndHour = endComps.hour ?? 22
        wakingEndMinute = endComps.minute ?? 0
    }

    private static func makeTime(hour: Int, minute: Int) -> Date {
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        return Calendar.current.date(from: comps) ?? .now
    }
}

#Preview {
    WakingHoursSetupView(onComplete: {})
}
