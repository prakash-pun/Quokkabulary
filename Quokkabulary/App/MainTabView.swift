import SwiftUI

struct MainTabView: View {
    @Environment(DeepLinkState.self) private var deepLinkState
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sparkles") }
                .tag(0)

            WordBankView()
                .tabItem { Label("Word Bank", systemImage: "books.vertical.fill") }
                .tag(1)

            FrenchHomeView()
                .tabItem { Label("French", systemImage: "globe") }
                .tag(2)
        }
        .onChange(of: deepLinkState.pendingWordID) { _, id in
            if id != nil { selectedTab = 0 }
        }
    }
}
