import SwiftUI

struct SettingsView: View {
    @AppStorage("wakingStartHour") private var wakingStartHour = 8
    @AppStorage("wakingStartMinute") private var wakingStartMinute = 0
    @AppStorage("wakingEndHour") private var wakingEndHour = 22
    @AppStorage("wakingEndMinute") private var wakingEndMinute = 0
    @AppStorage("notificationFrequencyMinutes") private var frequencyMinutes = 60
    @AppStorage("notificationsPaused") private var notificationsPaused = false
    @AppStorage("onboardingComplete") private var onboardingComplete = true
    @AppStorage("appColorScheme") private var colorSchemeRaw = "system"

    @State private var startTime = Date.now
    @State private var endTime = Date.now

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }

    var body: some View {
        Form {
            Section("Waking Hours") {
                HStack {
                    Label("Start", systemImage: "sunrise.fill")
                    Spacer()
                    DatePicker("Start", selection: $startTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .onChange(of: startTime) { _, v in saveStart(v) }
                }
                HStack {
                    Label("End", systemImage: "moon.fill")
                    Spacer()
                    DatePicker("End", selection: $endTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .onChange(of: endTime) { _, v in saveEnd(v) }
                }
            }

            Section("Notifications") {
                Picker("Frequency", selection: $frequencyMinutes) {
                    Text("Every 30 min").tag(30)
                    Text("Every hour").tag(60)
                    Text("Every 2 hours").tag(120)
                }
                .onChange(of: frequencyMinutes) { _, _ in reschedule() }

                Toggle("Pause notifications", isOn: $notificationsPaused)
                    .onChange(of: notificationsPaused) { _, paused in
                        if !paused { reschedule() }
                    }
            }

            Section("Appearance") {
                Picker("Theme", selection: $colorSchemeRaw) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }

            Section("Playback") {
                NavigationLink {
                    VoicePickerView()
                } label: {
                    Label("Voice", systemImage: "waveform")
                }
            }

            Section("Personal") {
                NavigationLink {
                    AffirmationsView()
                } label: {
                    Label("My affirmations", systemImage: "quote.opening")
                }
            }

            Section("Debug") {
                Button("Reset onboarding", role: .destructive) {
                    onboardingComplete = false
                }
            }

            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("\(appVersion) (\(buildNumber))")
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Quokkabulary · Learn a word every hour.")
                    .font(.footnote)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadTimes() }
    }

    private func loadTimes() {
        startTime = makeTime(hour: wakingStartHour, minute: wakingStartMinute)
        endTime = makeTime(hour: wakingEndHour, minute: wakingEndMinute)
    }

    private func saveStart(_ date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        wakingStartHour = c.hour ?? 8
        wakingStartMinute = c.minute ?? 0
        reschedule()
    }

    private func saveEnd(_ date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        wakingEndHour = c.hour ?? 22
        wakingEndMinute = c.minute ?? 0
        reschedule()
    }

    private func reschedule() {
        Task { await NotificationScheduler.shared.scheduleNotifications() }
    }

    private func makeTime(hour: Int, minute: Int) -> Date {
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        return Calendar.current.date(from: comps) ?? .now
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
