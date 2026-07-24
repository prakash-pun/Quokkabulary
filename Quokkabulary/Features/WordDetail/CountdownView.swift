import SwiftUI

struct CountdownView: View {
    let target: Date
    @State private var label = ""

    var body: some View {
        Text("Next word in \(label)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .onAppear(perform: refresh)
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(60))
                    refresh()
                }
            }
    }

    private func refresh() {
        let secs = max(0, target.timeIntervalSinceNow)
        if secs < 60 {
            label = "less than a minute"
        } else {
            let mins = Int(secs / 60)
            let hrs = mins / 60
            label = hrs > 0 ? "\(hrs) hr \(mins % 60) min" : "\(mins) min"
        }
    }
}
