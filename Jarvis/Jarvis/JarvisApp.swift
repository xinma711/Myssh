import SwiftUI

@main
struct JarvisApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
    }
}

/// Global app state managing navigation and shared services
@MainActor
class AppState: ObservableObject {
    @Published var selectedTab: Tab = .chat
    @Published var isOnboarded: Bool

    let settingsManager: SettingsManager
    let llmService: LLMService
    let skillManager: SkillManager

    enum Tab: String, CaseIterable {
        case chat = "Chat"
        case skills = "Skills"
        case settings = "Settings"
    }

    init() {
        let settings = SettingsManager()
        self.settingsManager = settings
        self.llmService = LLMService(settings: settings)
        self.skillManager = SkillManager()
        self.isOnboarded = settings.apiKey != nil
    }
}
