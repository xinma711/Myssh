import Foundation

/// Supported LLM providers
enum LLMProvider: String, Codable, CaseIterable, Identifiable {
    case anthropic = "Anthropic"
    case openAI = "OpenAI"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var defaultModel: String {
        switch self {
        case .anthropic: return "claude-sonnet-4-20250514"
        case .openAI: return "gpt-4o"
        }
    }

    var availableModels: [String] {
        switch self {
        case .anthropic:
            return [
                "claude-opus-4-20250514",
                "claude-sonnet-4-20250514",
                "claude-haiku-3-20250307",
            ]
        case .openAI:
            return [
                "gpt-4o",
                "gpt-4o-mini",
                "gpt-4-turbo",
            ]
        }
    }

    var baseURL: String {
        switch self {
        case .anthropic: return "https://api.anthropic.com/v1"
        case .openAI: return "https://api.openai.com/v1"
        }
    }
}
