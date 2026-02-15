import SwiftUI

/// Main container view with tab navigation
struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Group {
            if !appState.isOnboarded {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            ChatView(
                viewModel: ChatViewModel(
                    llmService: appState.llmService,
                    skillManager: appState.skillManager,
                    settings: appState.settingsManager
                )
            )
            .tabItem {
                Label("Chat", systemImage: "bubble.left.and.bubble.right")
            }
            .tag(AppState.Tab.chat)

            SkillsView(skillManager: appState.skillManager)
                .tabItem {
                    Label("Skills", systemImage: "puzzlepiece.extension")
                }
                .tag(AppState.Tab.skills)

            SettingsView(settings: appState.settingsManager)
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(AppState.Tab.settings)
        }
        .tint(.blue)
    }
}
