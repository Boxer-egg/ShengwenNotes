import SwiftUI

@main
struct ShengwenNotesApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// 应用主容器，提供底部 Tab 导航。
struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("首页", systemImage: "mic.fill")
                }

            HistoryListView()
                .tabItem {
                    Label("历史", systemImage: "clock.fill")
                }

            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gear")
                }
        }
    }
}

#Preview {
    ContentView()
}
