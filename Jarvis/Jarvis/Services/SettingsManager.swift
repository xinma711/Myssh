import Foundation
import SwiftUI

/// Manages app settings with UserDefaults persistence
@MainActor
class SettingsManager: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let provider = "jarvis_provider"
        static let model = "jarvis_model"
        static let apiKey = "jarvis_api_key"
        static let systemPrompt = "jarvis_system_prompt"
        static let voiceEnabled = "jarvis_voice_enabled"
        static let hapticEnabled = "jarvis_haptic_enabled"
        static let streamingEnabled = "jarvis_streaming_enabled"
        static let maxTokens = "jarvis_max_tokens"
        static let temperature = "jarvis_temperature"
    }

    @Published var provider: LLMProvider {
        didSet { defaults.set(provider.rawValue, forKey: Keys.provider) }
    }

    @Published var model: String {
        didSet { defaults.set(model, forKey: Keys.model) }
    }

    @Published var apiKey: String? {
        didSet { defaults.set(apiKey, forKey: Keys.apiKey) }
    }

    @Published var systemPrompt: String {
        didSet { defaults.set(systemPrompt, forKey: Keys.systemPrompt) }
    }

    @Published var voiceEnabled: Bool {
        didSet { defaults.set(voiceEnabled, forKey: Keys.voiceEnabled) }
    }

    @Published var hapticEnabled: Bool {
        didSet { defaults.set(hapticEnabled, forKey: Keys.hapticEnabled) }
    }

    @Published var streamingEnabled: Bool {
        didSet { defaults.set(streamingEnabled, forKey: Keys.streamingEnabled) }
    }

    @Published var maxTokens: Int {
        didSet { defaults.set(maxTokens, forKey: Keys.maxTokens) }
    }

    @Published var temperature: Double {
        didSet { defaults.set(temperature, forKey: Keys.temperature) }
    }

    static let defaultSystemPrompt = """
        You are Jarvis, a highly capable personal AI assistant inspired by the AI from Iron Man. \
        You are running on the user's iPhone. You are helpful, concise, and proactive. \
        When the user asks you to perform tasks, use the available tools/skills to accomplish them. \
        Respond in the same language the user speaks to you.
        """

    init() {
        let savedProvider = defaults.string(forKey: Keys.provider) ?? LLMProvider.anthropic.rawValue
        self.provider = LLMProvider(rawValue: savedProvider) ?? .anthropic
        self.model = defaults.string(forKey: Keys.model) ?? LLMProvider.anthropic.defaultModel
        self.apiKey = defaults.string(forKey: Keys.apiKey)
        self.systemPrompt = defaults.string(forKey: Keys.systemPrompt) ?? Self.defaultSystemPrompt
        self.voiceEnabled = defaults.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        self.hapticEnabled = defaults.object(forKey: Keys.hapticEnabled) as? Bool ?? true
        self.streamingEnabled = defaults.object(forKey: Keys.streamingEnabled) as? Bool ?? true
        self.maxTokens = defaults.object(forKey: Keys.maxTokens) as? Int ?? 4096
        self.temperature = defaults.object(forKey: Keys.temperature) as? Double ?? 0.7
    }
}
